Claude Desktop 简体中文汉化工具
=================================

使用方法：
1. 打开 D:\claude 文件夹
2. 双击「汉化Claude.bat」
3. 在弹出的用户账户控制(UAC)窗口中点击「是」
4. 等待汉化完成，Claude 将自动重启
5. 重启后即可看到中文界面

如需还原到汉化前状态：
1. 双击「还原Claude.bat」
2. 在弹出的UAC窗口中点击「是」
3. 等待还原完成，Claude 将自动重启

注意：
- 需要管理员权限（首次运行会提示）
- 如果 Claude 后续更新版本，重新双击「汉化Claude.bat」即可
- 汉化前会自动备份原文件，可通过「还原Claude.bat」恢复
- 支持 Microsoft Store 版和直接安装版 Claude Desktop

文件说明：
- 汉化Claude.bat   — 双击运行汉化
- 还原Claude.bat   — 双击还原到汉化前
- install.ps1       — 汉化安装脚本
- restore.ps1       — 还原脚本
- patch/resources/  — 中文语言包文件
- backups/          — 备份目录（汉化时自动生成）
