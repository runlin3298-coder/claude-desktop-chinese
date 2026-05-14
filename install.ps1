param(
  [switch]$NoRestart,
  [switch]$NoForceEnglishSlot,
  [string]$ClaudeAppDir
)

$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [Text.Encoding]::UTF8

$Host.UI.RawUI.ForegroundColor = "Cyan"
Write-Host "======================================"
Write-Host "  Claude Desktop Chinese Localization"
Write-Host "======================================"
$Host.UI.RawUI.ForegroundColor = "White"

function Write-Color {
  param([string]$Text, [string]$Color = "White")
  $Host.UI.RawUI.ForegroundColor = $Color
  Write-Host $Text
  $Host.UI.RawUI.ForegroundColor = "White"
}

function Assert-Admin {
  $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
  $principal = [Security.Principal.WindowsPrincipal]::new($identity)
  if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Color "[ERROR] Administrator privileges required." Red
    Write-Color "        Right-click and select 'Run as administrator'." Yellow
    throw "Admin required"
  }
}

function Get-RepoRoot {
  if ($PSScriptRoot) { return $PSScriptRoot }
  return (Get-Location).Path
}

function Resolve-ClaudeAppDir {
  param([string]$ExplicitDir)

  if ($ExplicitDir) {
    if (-not (Test-Path -LiteralPath (Join-Path $ExplicitDir "resources"))) {
      throw "Invalid Claude directory: $ExplicitDir (no 'resources' subfolder)"
    }
    return (Resolve-Path -LiteralPath $ExplicitDir).Path
  }

  # 1) Microsoft Store version
  $packages = @(Get-AppxPackage -ErrorAction SilentlyContinue | Where-Object {
    $_.Name -eq "Claude" -or $_.PackageFamilyName -like "Claude_*" -or $_.InstallLocation -like "*\Claude_*"
  })
  foreach ($package in $packages) {
    if ($package.InstallLocation) {
      $candidate = Join-Path $package.InstallLocation "app"
      if (Test-Path -LiteralPath (Join-Path $candidate "resources")) {
        Write-Color "  [Store] $candidate" Green
        return $candidate
      }
    }
  }

  # 2) WindowsApps directory
  $windowsApps = Join-Path $env:ProgramFiles "WindowsApps"
  $candidate = Get-ChildItem -LiteralPath $windowsApps -Directory -Filter "Claude_*" -ErrorAction SilentlyContinue |
    Sort-Object Name -Descending |
    ForEach-Object { Join-Path $_.FullName "app" } |
    Where-Object { Test-Path -LiteralPath (Join-Path $_ "resources") } |
    Select-Object -First 1
  if ($candidate) {
    Write-Color "  [WindowsApps] $candidate" Green
    return $candidate
  }

  # 3) Direct install version
  $directPaths = @(
    "${env:ProgramFiles}\Claude",
    "${env:ProgramFiles(x86)}\Claude",
    "${env:LOCALAPPDATA}\Programs\Claude"
  )
  foreach ($base in $directPaths) {
    if (Test-Path -LiteralPath $base) {
      $subdirs = Get-ChildItem -LiteralPath $base -Directory -Filter "app-*" -ErrorAction SilentlyContinue |
        Sort-Object Name -Descending
      foreach ($subdir in $subdirs) {
        $candidate = Join-Path $subdir.FullName "resources"
        if (Test-Path -LiteralPath $candidate) {
          Write-Color "  [Direct] $($subdir.FullName)" Green
          return $subdir.FullName
        }
      }
      if (Test-Path -LiteralPath (Join-Path $base "resources")) {
        Write-Color "  [Direct] $base" Green
        return $base
      }
    }
  }

  throw "Claude Desktop installation not found. Make sure it's installed, or use -ClaudeAppDir to specify the path."
}

function Grant-WriteAccess {
  param([string]$Path)
  if (-not (Test-Path -LiteralPath $Path)) { return }
  Write-Color "  Granting write access: $Path" Yellow
  & takeown.exe /F $Path /A /R /D Y 2>$null | Out-Null
  & icacls.exe $Path /grant "${env:USERNAME}:(OI)(CI)F" /T /C 2>$null | Out-Null
}

function Safe-Copy {
  param([string]$From, [string]$To)
  $parent = Split-Path -Parent $To
  New-Item -ItemType Directory -Force -Path $parent | Out-Null

  $fromResolved = Resolve-Path -LiteralPath $From -ErrorAction SilentlyContinue
  if (-not $fromResolved) { return }
  $fromPath = $fromResolved.Path

  # Decrypt EFS file before copying
  Write-Color "  Decrypting (EFS): $fromPath" Gray
  cmd /c "cipher.exe /d `"$fromPath`" >nul 2>nul"

  try {
    # Use FileStream for EFS compatibility
    $fs = [System.IO.File]::OpenRead($fromPath)
    $ms = New-Object System.IO.MemoryStream
    $fs.CopyTo($ms)
    $fs.Close()
    $bytes = $ms.ToArray()
    $ms.Close()
    [IO.File]::WriteAllBytes($To, $bytes)
    Write-Color "  Copied: $To" Gray
  } catch {
    Write-Color "  Retry with cmd copy..." Yellow
    $src8 = [System.Text.Encoding]::UTF8.GetString([System.Text.Encoding]::Default.GetBytes($fromPath))
    $dst8 = [System.Text.Encoding]::UTF8.GetString([System.Text.Encoding]::Default.GetBytes($To))
    cmd /c "copy /y `"$src8`" `"$dst8`" >nul 2>nul"
  }
}

function Copy-WithBackup {
  param(
    [string]$Source,
    [string]$Destination,
    [string]$BackupDir
  )

  if (-not (Test-Path -LiteralPath $Source)) {
    Write-Color "  Skip (not found): $Source" Yellow
    return $false
  }

  New-Item -ItemType Directory -Force -Path (Split-Path -Parent $Destination) | Out-Null
  if (Test-Path -LiteralPath $Destination) {
    $backupName = "{0}.bak" -f ([Guid]::NewGuid().ToString("N"))
    $backupPath = Join-Path $BackupDir $backupName
    Write-Color "  Backing up: $Destination" Yellow
    Safe-Copy -From $Destination -To $backupPath
    $script:RestoreManifest += [pscustomobject]@{
      backup = $backupName
      destination = $Destination
    }
  }

  Safe-Copy -From $Source -To $Destination
  return $true
}

function Download-File {
  param(
    [string]$Url,
    [string]$OutFile
  )
  try {
    Invoke-WebRequest -Uri $Url -OutFile $OutFile -UseBasicParsing -ErrorAction Stop
    return $true
  } catch {
    return $false
  }
}

# ============================================================
# Main
# ============================================================

Assert-Admin

$repoRoot = Get-RepoRoot
$patchRoot = Join-Path $repoRoot "patch\resources"
$patchIon = Join-Path $patchRoot "ion-dist\i18n"

Write-Color "Detecting Claude installation..." Yellow
$targetApp = Resolve-ClaudeAppDir -ExplicitDir $ClaudeAppDir
$targetResources = Join-Path $targetApp "resources"
$targetIon = Join-Path $targetResources "ion-dist\i18n"
$targetStatsig = Join-Path $targetResources "statsig"

Write-Color "Claude directory: $targetApp" Green
Write-Color "Resources: $targetResources" Green

if (-not (Test-Path -LiteralPath $targetIon)) {
  Write-Color "Creating ion i18n directory: $targetIon" Yellow
  New-Item -ItemType Directory -Force -Path $targetIon | Out-Null
}
if (-not (Test-Path -LiteralPath $targetStatsig)) {
  Write-Color "Creating statsig directory: $targetStatsig" Yellow
  New-Item -ItemType Directory -Force -Path $targetStatsig | Out-Null
}

# Download locale files (98%+ translation coverage from zhaoxuya520 project)
New-Item -ItemType Directory -Force -Path $patchIon | Out-Null
$patchStatsig = Join-Path $patchRoot "statsig"
New-Item -ItemType Directory -Force -Path $patchStatsig | Out-Null
$ionZh = Join-Path $patchIon "zh-CN.json"
$ionEn = Join-Path $patchIon "en-US.json"
$rootZh = Join-Path $patchRoot "zh-CN.json"
$rootEn = Join-Path $patchRoot "en-US.json"
$statsigZh = Join-Path $patchStatsig "zh-CN.json"
$statsigEn = Join-Path $patchStatsig "en-US.json"

# Download ion-zh-CN.json (13,633 keys, 98% Chinese)
if (-not (Test-Path $ionZh)) {
  Write-Color "Downloading frontend-zh-CN.json (13,633 keys, 98% translated)..." Yellow
  Download-File -Url "https://raw.githubusercontent.com/zhaoxuya520/Claude-Desktop-Chinese-1.6259.1-patched/main/resources/frontend-zh-CN.json" -OutFile $ionZh | Out-Null
}

# Download desktop-zh-CN.json (361 keys, 98% Chinese)
if (-not (Test-Path $rootZh)) {
  Write-Color "Downloading desktop-zh-CN.json..." Yellow
  Download-File -Url "https://raw.githubusercontent.com/zhaoxuya520/Claude-Desktop-Chinese-1.6259.1-patched/main/resources/desktop-zh-CN.json" -OutFile $rootZh | Out-Null
}

# Download statsig-zh-CN.json (46 keys, 100% Chinese)
if (-not (Test-Path $statsigZh)) {
  Write-Color "Downloading statsig-zh-CN.json..." Yellow
  Download-File -Url "https://raw.githubusercontent.com/zhaoxuya520/Claude-Desktop-Chinese-1.6259.1-patched/main/resources/statsig-zh-CN.json" -OutFile $statsigZh | Out-Null
}

# Create en-US.json copies (same Chinese content, to force en-US slot)
if ((Test-Path $ionZh) -and (-not (Test-Path $ionEn))) {
  Copy-Item -LiteralPath $ionZh -Destination $ionEn -Force
}
if ((Test-Path $rootZh) -and (-not (Test-Path $rootEn))) {
  Copy-Item -LiteralPath $rootZh -Destination $rootEn -Force
}
if ((Test-Path $statsigZh) -and (-not (Test-Path $statsigEn))) {
  Copy-Item -LiteralPath $statsigZh -Destination $statsigEn -Force
}

# Create backup
$stamp = Get-Date -Format "yyyyMMdd-HHmmss"
$backupDir = Join-Path $repoRoot "backups\claude-zh-cn.$stamp"
New-Item -ItemType Directory -Force -Path $backupDir | Out-Null
$script:RestoreManifest = @()
Write-Color "Backup: $backupDir" Green

# Stop Claude
if (-not $NoRestart) {
  Write-Color "Stopping Claude..." Yellow
  taskkill.exe /IM Claude.exe /F 2>$null | Out-Null
  Start-Sleep -Seconds 2
}

# Grant write permission
Write-Color "Granting file permissions..." Yellow
Grant-WriteAccess $targetResources
Grant-WriteAccess $targetIon
Grant-WriteAccess $targetStatsig

# Decrypt EFS-encrypted files before copying
Write-Color "Checking EFS encryption..." Yellow
$targetFiles = @(
  (Join-Path $targetResources "zh-CN.json"),
  (Join-Path $targetResources "en-US.json"),
  (Join-Path $targetIon "zh-CN.json"),
  (Join-Path $targetIon "en-US.json"),
  (Join-Path $targetStatsig "zh-CN.json"),
  (Join-Path $targetStatsig "en-US.json")
)
foreach ($tf in $targetFiles) {
  if (Test-Path -LiteralPath $tf) {
    $tfResolved = Resolve-Path -LiteralPath $tf -ErrorAction SilentlyContinue
    if ($tfResolved) {
      cmd /c "cipher.exe /d `"$($tfResolved.Path)`" >nul 2>nul"
      Write-Color "  Decrypted: $tf" Gray
    }
  }
}

# Copy locale files
Write-Color "Deploying Chinese language pack..." Cyan

Copy-WithBackup (Join-Path $patchRoot "zh-CN.json") (Join-Path $targetResources "zh-CN.json") $backupDir
if (-not $NoForceEnglishSlot) {
  Copy-WithBackup (Join-Path $patchRoot "en-US.json") (Join-Path $targetResources "en-US.json") $backupDir
}

if (Test-Path $ionZh) {
  Copy-WithBackup $ionZh (Join-Path $targetIon "zh-CN.json") $backupDir
}
if (Test-Path $ionEn) {
  Copy-WithBackup $ionEn (Join-Path $targetIon "en-US.json") $backupDir
}

# Copy statsig locale files
if (Test-Path $statsigZh) {
  Copy-WithBackup $statsigZh (Join-Path $targetStatsig "zh-CN.json") $backupDir
}
if (Test-Path $statsigEn) {
  Copy-WithBackup $statsigEn (Join-Path $targetStatsig "en-US.json") $backupDir
}

# Write restore manifest
$manifestText = $script:RestoreManifest | ConvertTo-Json -Depth 10
[IO.File]::WriteAllText((Join-Path $backupDir "restore-manifest.json"), $manifestText, [Text.UTF8Encoding]::new($false))

# Set locale in config files
Write-Color "Setting locale in config files..." Yellow
$configPaths = @(
  (Join-Path $env:LOCALAPPDATA "Claude\claude_desktop_config.json"),
  (Join-Path $env:APPDATA "Claude\claude_desktop_config.json"),
  (Join-Path $env:LOCALAPPDATA "Claude-3p\claude_desktop_config.json"),
  (Join-Path $env:APPDATA "Claude-3p\claude_desktop_config.json")
)

foreach ($configPath in $configPaths) {
  if (Test-Path -LiteralPath $configPath) {
    try {
      $raw = [IO.File]::ReadAllText($configPath).TrimStart([char]0xFEFF)
      $json = $raw | ConvertFrom-Json
      $json | Add-Member -NotePropertyName locale -NotePropertyValue "zh-CN" -Force
      $json | Add-Member -NotePropertyName language -NotePropertyValue "zh-CN" -Force
      $jsonText = $json | ConvertTo-Json -Depth 100
      [IO.File]::WriteAllText($configPath, $jsonText, [Text.UTF8Encoding]::new($false))
      Write-Color "  Updated: $configPath" Green
    } catch {
      Write-Warning "  Skipped (invalid): $configPath"
    }
  }
}

# Start Claude
if (-not $NoRestart) {
  Write-Color "Starting Claude..." Yellow
  $claudeExe = Join-Path $targetApp "Claude.exe"
  if (Test-Path -LiteralPath $claudeExe) {
    Start-Process -FilePath $claudeExe
  } else {
    Write-Color "[WARN] Claude.exe not found, please start Claude manually." Yellow
  }
}

Write-Color "======================================" Cyan
Write-Color "  Chinese localization installed!" Green
Write-Color "======================================" Cyan
Write-Color "Target: $targetApp" White
Write-Color "Backup: $backupDir" White
Write-Color "" White
Write-Color "To restore, run: restore.ps1" Yellow
Write-Color "======================================" Cyan
