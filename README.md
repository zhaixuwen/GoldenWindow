<p align="center">
  <img src="docs/assets/icon.png" width="128" alt="GoldenWindow icon">
</p>

<h1 align="center">GoldenWindow · 黄金比例窗口</h1>

<p align="center">
  macOS 菜单栏小工具：一键把窗口调整为黄金比例（长边 : 短边 = φ ≈ 1.618），并可在窗口打开 / 手动缩放后自动校正。
</p>

<p align="center">
  <a href="https://github.com/zhaixuwen/GoldenWindow/releases/latest">⬇︎ 下载最新版</a> ·
  <a href="https://zhaixuwen.github.io/GoldenWindow/">官网</a> ·
  <a href="CHANGELOG.md">更新日志</a>
</p>

## 功能

- **一键调整**：快捷键 `⌥⌘G` 把前台窗口调成黄金比例，保持窗口中心不动
- **三种缩放方式**：面积不变（围绕中心）、高度不变改宽度、宽度不变改高度
- **自动调整**：新窗口打开时自动调整；手动拖动改变窗口大小、松手约 0.6 秒后自动恢复黄金比例
- **多显示器 & 边界保护**：自动识别窗口所在屏幕，结果不会越过菜单栏 / Dock，放不下时等比缩小
- 横屏窗口得到 `宽:高 = 1.618:1`，竖屏窗口得到 `高:宽 = 1.618:1`
- 原生 Swift + AppKit，常驻菜单栏，不占 Dock，不联网

## 安装

1. 从 [Releases](https://github.com/zhaixuwen/GoldenWindow/releases/latest) 下载 `GoldenWindow-1.0.0.dmg`（首选）或 `.zip`，把 App 拖进「Applications」。GitHub Release 会自动附带源码压缩包（Source code.zip / .tar.gz）和 `SHA256SUMS.txt` 校验文件
2. 首次打开需绕过 Gatekeeper（当前为 ad-hoc 签名）：右键 →「打开」；macOS 15+ 到 系统设置 → 隐私与安全性 → 点「仍要打开」
3. 按提示授予「辅助功能」权限（系统设置 → 隐私与安全性 → 辅助功能 → 勾选 GoldenWindow），授权后建议重启一次 App

## 使用

| 操作 | 说明 |
| --- | --- |
| `⌥⌘G` | 把当前前台窗口调整为黄金比例 |
| 菜单「调整为黄金比例」 | 同上 |
| 菜单「自动调整（打开窗口 / 手动缩放后）」 | 勾选后对之后新开的窗口、手动缩放过的窗口自动校正，状态会记住 |
| 菜单「缩放方式」 | 切换三种尺寸计算方式 |
| 菜单「打开辅助功能授权设置…」 | 跳转到系统设置授予权限 |

注意：全屏、最小化、对话框 / 面板、不可缩放的窗口会自动跳过；个别 App 有最小尺寸限制时调整可能失败（会响一声提示音）。

## 从源码构建

需要 macOS 13+ 与 Xcode Command Line Tools（`swiftc`、`iconutil`、`codesign`）。

```bash
./build.sh      # 生成图标 + 编译 arm64/x86_64 通用二进制 + ad-hoc 签名 → build/GoldenWindow.app
./package.sh    # 再打包出 dist/GoldenWindow-<版本>.dmg 和 .zip
open build/GoldenWindow.app
```

版本号在 `Info.plist` 的 `CFBundleShortVersionString` 中维护，打包文件名会跟随版本号。

### 图标

`make_icon.swift` 用 CoreGraphics 生成 1024 设计稿（深色圆角底 + 金色黄金矩形与螺旋），输出 `AppIcon.iconset/`，由 `iconutil` 打成 `AppIcon.icns`，`build.sh` 每次自动执行。换图标直接改 `make_icon.swift`。

## 发布新版本

1. 修改 `Info.plist` 的 `CFBundleShortVersionString`（如 `1.0.1`），在 `CHANGELOG.md` 顶部补充记录并提交
2. 打标签并推送：
   ```bash
   git tag v1.0.1
   git push origin main --tags
   ```
3. GitHub Actions（`.github/workflows/release.yml`）会在 macOS runner 上自动构建，并把 DMG / ZIP 附到对应的 GitHub Release

官网是 `docs/index.html` 静态页。在仓库 Settings → Pages 里选择 `main` 分支的 `/docs` 目录即可启用，地址为 <https://zhaixuwen.github.io/GoldenWindow/>。

## 签名与公证（可选）

当前为 ad-hoc 签名。若想消除用户的 Gatekeeper 提示，需要 Apple Developer Program（$99/年）：

1. 安装 Developer ID Application 证书
2. `build.sh` 中的签名改为：
   `codesign --force --options runtime --timestamp --sign "Developer ID Application: 你的名字 (TEAMID)" "$APP"`
3. 打包后公证并装订：
   ```bash
   xcrun notarytool submit dist/GoldenWindow-1.0.0.zip --keychain-profile <配置名> --wait
   xcrun stapler staple dist/GoldenWindow-1.0.0.dmg
   ```

## 许可证

[MIT](LICENSE) © 2026 zhaixuwen