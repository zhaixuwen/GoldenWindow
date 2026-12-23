# Changelog

本项目遵循 [语义化版本](https://semver.org/lang/zh-CN/)（`主版本.次版本.修订号`）。

## [1.0.1] - 2026-12-23

### 新增

- 应用界面多语言：简体中文 / English，默认跟随系统语言（其他语言回落 English）
- 菜单新增「语言 / Language」子菜单，可随时切换并记住选择
- 应用显示名随语言本地化（Finder / 辅助功能列表显示 GoldenWindow 或 黄金比例窗口）

### 文档

- 英文 README（`README.en.md`）与英文官网（`/en/`）同步更新为英文菜单名称，官网中英文页可互相切换

## [1.0.0] - 2026-12-23

### 新增

- 菜单栏常驻应用，快捷键 `⌥⌘G` 一键把前台窗口调整为黄金比例（长边 : 短边 = φ ≈ 1.618）
- 三种缩放方式：面积不变（围绕中心）、高度不变改宽度、宽度不变改高度
- 横屏 / 竖屏自动识别为对应黄金比例；结果自动夹在所在屏幕可见区域内
- 自动调整模式：新窗口打开时、用户手动缩放窗口后自动恢复为黄金比例
- 多显示器支持
- 应用图标（金色黄金矩形与连续黄金螺旋），通用二进制（arm64 + x86_64）
- `package.sh` 生成 DMG / ZIP 安装包和 `SHA256SUMS.txt` 校验文件
- `CONTRIBUTING.md` 收录开发、构建、发布与签名公证说明

[1.0.1]: https://github.com/zhaixuwen/GoldenWindow/releases/tag/v1.0.1
[1.0.0]: https://github.com/zhaixuwen/GoldenWindow/releases/tag/v1.0.0