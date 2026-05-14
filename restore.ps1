$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [Text.Encoding]::UTF8

$Host.UI.RawUI.ForegroundColor = "Cyan"
Write-Host "======================================"
Write-Host "  Claude Desktop Localization Restore"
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

Assert-Admin

$repoRoot = Get-RepoRoot
$backupRoot = Join-Path $repoRoot "backups"

$backups = @(Get-ChildItem -LiteralPath $backupRoot -Directory -Filter "claude-zh-cn.*" -ErrorAction SilentlyContinue |
  Sort-Object Name -Descending)

if ($backups.Count -eq 0) {
  Write-Color "[ERROR] No backup found. Cannot restore." Red
  Write-Color "        Try reinstalling Claude Desktop." Yellow
  exit 1
}

$latestBackup = $backups[0].FullName
Write-Color "Latest backup: $latestBackup" Green

$manifestPath = Join-Path $latestBackup "restore-manifest.json"
if (-not (Test-Path -LiteralPath $manifestPath)) {
  Write-Color "[ERROR] Restore manifest not found." Red
  exit 1
}

Write-Color "Stopping Claude..." Yellow
taskkill.exe /IM Claude.exe /F 2>$null | Out-Null
Start-Sleep -Seconds 2

Write-Color "Restoring files..." Cyan

$manifest = Get-Content -LiteralPath $manifestPath -Raw -Encoding UTF8 | ConvertFrom-Json
$restored = 0
$failed = 0

foreach ($entry in $manifest) {
  $backupFile = Join-Path $latestBackup $entry.backup
  $destination = $entry.destination

  if (Test-Path -LiteralPath $backupFile) {
    try {
      $parentDir = Split-Path -Parent $destination
      New-Item -ItemType Directory -Force -Path $parentDir | Out-Null
      Copy-Item -LiteralPath $backupFile -Destination $destination -Force
      Write-Color "  Restored: $destination" Green
      $restored++
    } catch {
      Write-Color "  Failed: $destination - $_" Red
      $failed++
    }
  } else {
    Write-Color "  Backup file missing: $backupFile" Yellow
    $failed++
  }
}

Write-Color "Restore complete: $restored succeeded, $failed failed" Cyan

if ($failed -eq 0) {
  Write-Color "Claude has been restored to its original state." Green
} else {
  Write-Color "Some files could not be restored. Consider reinstalling Claude." Yellow
}

# Restart Claude
$claudeExe = Join-Path (Split-Path -Parent (Split-Path -Parent $destination)) "Claude.exe" 2>$null
if (-not (Test-Path -LiteralPath $claudeExe)) {
  $claudeExe = "${env:LOCALAPPDATA}\Programs\Claude\Claude.exe"
}
if (Test-Path -LiteralPath $claudeExe) {
  Write-Color "Starting Claude..." Yellow
  Start-Process -FilePath $claudeExe
}
