<p align="center">
  <img src="https://img.shields.io/badge/Windows-0078D6?style=for-the-badge&logo=windows&logoColor=white" alt="Windows">
  <img src="https://img.shields.io/badge/PowerShell-5391FE?style=for-the-badge&logo=powershell&logoColor=white" alt="PowerShell">
  <img src="https://img.shields.io/github/license/runlin3298-coder/claude-desktop-chinese" alt="License">
  <img src="https://img.shields.io/badge/Claude%20Desktop-1.6.x-blue?style=for-the-badge" alt="Claude Desktop">
</p>

<h1 align="center">Claude Desktop 简体中文汉化工具</h1>
<p align="center">
  <b>Claude Desktop Chinese Localization Tool</b><br>
  一键汉化 Claude Desktop 为简体中文界面
</p>

---

## 📖 简介 | Introduction

本工具用于将 **Claude Desktop** 的用户界面一键汉化为简体中文。它自动检测 Claude 安装位置、备份原始文件、部署中文语言包，并重启 Claude 使汉化生效。

This tool provides a one-click Chinese localization for **Claude Desktop**. It automatically detects the Claude installation, backs up original files, deploys the Chinese language pack, and restarts Claude.

> **🔤 关于翻译文件**：本项目的 `patch/` 目录包含**预下载的中文翻译语言包**，这些翻译文件来源于社区项目 [zhaoxuya520/Claude-Desktop-Chinese-1.6259.1-patched](https://github.com/zhaoxuya520/Claude-Desktop-Chinese-1.6259.1-patched)。首次运行脚本也会尝试从该源下载最新版本。详见下文「翻译文件说明」章节。

> **💡 汉化原理**：Claude Desktop 基于 Electron 构建，其界面文本存储在 JSON 语言文件中。本工具替换这些语言文件并设置 `locale: "zh-CN"`，从而实现界面汉化。这**不会修改任何 Claude 的二进制文件**，安全性有保障。

---

<p align="center">
  <img src="patch/screenshot-settings.png" alt="Claude Desktop 汉化效果 - 设置页面" width="80%" style="border-radius: 8px; box-shadow: 0 4px 12px rgba(0,0,0,0.15);">
  <br>
  <em>👆 Claude Desktop 汉化后的设置页面（简体中文界面）</em>
</p>

## ✨ 功能特点 | Features

- ✅ **一键汉化** — 双击 `.bat` 文件即可，操作简单
- ✅ **自动检测** — 自动查找 Claude Desktop 安装位置
- ✅ **自动备份** — 汉化前自动原样备份，一键可还原
- ✅ **无损还原** — 提供还原脚本，轻松恢复原始状态
- ✅ **双重兼容** — 同时支持 **Microsoft Store** 版和 **直接安装版**
- ✅ **更新兼容** — Claude 更新后重新运行即可恢复汉化
- ✅ **完整覆盖** — 汉化范围覆盖主界面、设置、对话等所有界面区域

---

## 📋 系统要求 | Requirements

| 要求 | 说明 |
|------|------|
| 操作系统 | **Windows 10 / Windows 11**（仅限 Windows） |
| 必备软件 | Claude Desktop **已安装**（[下载地址](https://claude.ai/download)） |
| 权限 | **管理员权限**（需要修改 Program Files 下的文件） |
| 网络 | 首次运行需联网下载语言包（后续使用本地缓存） |

---

## 🚀 使用方法 | Usage

### 汉化步骤

1. **下载** 本项目到本地（[点此下载 ZIP](https://github.com/runlin3298-coder/claude-desktop-chinese/archive/refs/heads/main.zip)）
2. **解压** 到任意文件夹（如 `D:\claude-汉化`）
3. **双击** 运行 **`汉化Claude.bat`**
4. **允许** 弹出的用户账户控制 (UAC) 窗口
5. **等待** 汉化完成，Claude 将自动重启
6. **查看** 重启后界面即为简体中文 ✅

### 还原步骤

1. **双击** 运行 **`还原Claude.bat`**
2. **允许** 弹出的 UAC 窗口
3. 等待还原完成，Claude 自动重启即为英文原版

### 手动指定 Claude 安装目录

如果脚本未能自动检测到 Claude 安装位置，可以手动指定：

```powershell
# 以管理员身份运行 PowerShell
.\install.ps1 -ClaudeAppDir "C:\Program Files\Claude\app-1.6.x"
```

---

## 📁 文件说明 | File Structure

```
claude-desktop-chinese/
├── 汉化Claude.bat          # 👈 双击运行，开始汉化
├── 还原Claude.bat          # 👈 双击运行，还原英文原版
├── install.ps1             # 汉化核心脚本
├── restore.ps1             # 还原核心脚本
├── patch/                  # 中文语言包目录
│   └── resources/          # JSON 语言文件
│       ├── zh-CN.json      # 主界面中文语言包
│       ├── en-US.json      # 英文语言包（用于强制 en-US 语言槽）
│       ├── ion-dist/i18n/  # 前端组件中文语言包
│       └── statsig/        # 统计功能中文语言包
├── backups/                # 备份目录（汉化时自动生成）
├── README.md               # 本文件
└── .gitignore
```

---

## 🔧 技术细节 | Technical Details

### 工作原理

1. **检测安装路径** — 脚本按优先级搜索注册表和常见路径，定位 Claude 安装目录
2. **获取语言包** — 从 GitHub 下载包含 **13,000+ 条中文翻译**的语言包
3. **备份原文件** — 将原始语言文件复制到 `backups/` 并记录还原清单
4. **部署文件** — 将中文语言包覆盖到 Claude 的 `resources/` 目录
5. **修改配置** — 在 `claude_desktop_config.json` 中设置 `locale: "zh-CN"`
6. **重启应用** — 终止 Claude 进程并重新启动

### 语言包覆盖范围

| 文件 | 翻译条目 | 翻译覆盖率 |
|------|---------|-----------|
| `frontend-zh-CN.json` | ~13,633 条 | ~98% |
| `desktop-zh-CN.json` | ~361 条 | ~98% |
| `statsig-zh-CN.json` | ~46 条 | 100% |

---

## 🌐 翻译文件说明 | Translation Files

本项目的汉化能力依赖于社区提供的**中文翻译语言包**，以下是对其来源和使用的说明。

### 文件来源

| 文件 | 来源 | 说明 |
|------|------|------|
| `patch/resources/zh-CN.json` | [zhaoxuya520/Claude-Desktop-Chinese-1.6259.1-patched](https://github.com/zhaoxuya520/Claude-Desktop-Chinese-1.6259.1-patched) | 主界面 + 桌面端翻译（~98% 覆盖率） |
| `patch/resources/ion-dist/i18n/zh-CN.json` | 同上 | 前端组件翻译（~13,600+ 条） |
| `patch/resources/statsig/zh-CN.json` | 同上 | 统计功能翻译（100% 覆盖率） |
| `patch/resources/en-US.json` | 由 zh-CN 复制生成 | 用于强制 Claude 加载 en-US 语言槽，内容为中文 |

### 使用方式

- **预下载到本地**：`patch/` 目录中的 JSON 文件已预先下载并包含在本仓库中，用户即使离线也能完成汉化
- **在线更新**：首次运行 `i