# 开发与发布指南

面向维护者。普通用户请直接看 [README](README.md)。

## 项目结构

| 文件 | 说明 |
| --- | --- |
| `GoldenWindow.swift` | 全部应用逻辑：菜单栏 UI、窗口几何计算、辅助功能权限、Carbon 全局热键、自动调整（AXObserver + 去抖） |
| `Info.plist` | Bundle 元数据；版本号在 `CFBundleShortVersionString` 维护，也是打包文件名的来源；开发语言为 `en` |
| `Resources/{en,zh-Hans}.lproj/` | 多语言资源：`Localizable.strings`（界面文案）和 `InfoPlist.strings`（应用显示名），由 `build.sh` 复制进 App 包 |
| `make_icon.swift` | 用 CoreGraphics 生成 1024 设计稿图标，输出 `AppIcon.iconset/` |
| `build.sh` | 生成图标 → 编译 arm64/x86_64 → `lipo` 合成通用二进制 → ad-hoc 签名 |
| `package.sh` | 调用 `build.sh`，生成 `dist/*.dmg`、`dist/*.zip` 和 `dist/SHA256SUMS.txt` |
| `docs/` | GitHub Pages 官网（纯静态 HTML，`main` 分支 `/docs` 目录） |
| `.github/workflows/release.yml` | 推送 `v*` tag 时在 macOS runner 构建并把 DMG/ZIP/SHA256SUMS 附到 Release |

生成的目录（已在 `.gitignore` 中忽略）：`build/`、`dist/`、`AppIcon.iconset/`、`AppIcon.icns`。

## 从源码构建

需要 macOS 13+ 与 Xcode Command Line Tools（`swiftc`、`iconutil`、`codesign`、`lipo`）。

```bash
./build.sh      # → build/GoldenWindow.app
./package.sh    # → dist/GoldenWindow-<版本>.dmg / .zip / SHA256SUMS.txt
open build/GoldenWindow.app
```

## 实现要点

- 窗口操作全部通过 Accessibility API（`AXUIElement`）：读取 `kAXSizeAttribute` / `kAXPositionAttribute`，写回 `AXSize` 后写 `AXPosition`；坐标在 AX 的左上原点和 Cocoa 的左下原点之间换算
- 只处理 `AXStandardWindow` 子角色、非全屏、未最小化、且 `AXSize` 可写的窗口
- 自动调整：对每个 App 挂 `AXObserver`，监听 `kAXWindowCreatedNotification`（App 元素）与 `kAXWindowResizedNotification`（窗口元素，用私有符号 `_AXUIElementGetWindow` 取 CGWindowID 做键）；缩放通知去抖 0.6 秒；自己设置尺寸后 0.8 秒内忽略缩放通知，比例误差 < 1% 直接跳过，避免自我触发循环
- 全局热键使用 Carbon `RegisterEventHotKey`（`⌥⌘G`）；应用为 `LSUIElement`，无 Dock 图标

## 多语言

- 界面文案全部通过 `L("key")` 读取，不要硬编码字符串；新增文案时同时往 `Resources/en.lproj/Localizable.strings` 和 `Resources/zh-Hans.lproj/Localizable.strings` 添加同名 key（`plutil -lint Resources/*.lproj/*.strings` 可校验格式）
- 默认跟随系统语言：`Bundle.main` 按 `preferredLocalizations` 选 `zh-Hans` 或 `en`，其他语言回落到开发语言 `en`
- 菜单「语言」可在「跟随系统 / 简体中文 / English」间切换，存 `UserDefaults` 的 `language`，切换后 `buildMenu()` 重建菜单
- 测试英文界面：菜单里选 English；或命令行 `open -a build/GoldenWindow.app --args -AppleLanguages '(en)'`（需先删除 `language` 偏好）
- 新增语言：加 `Resources/<code>.lproj/Localizable.strings` 并在 `AppLanguage` 中加一个 case，`build.sh` 里把新 lproj 加进复制列表

## 发布新版本

1. 修改 `Info.plist` 的 `CFBundleShortVersionString`（如 `1.0.1`），在 `CHANGELOG.md` 顶部补充记录并提交
2. 打标签并推送：
   ```bash
   git tag v1.0.1
   git push origin main --tags
   ```
3. GitHub Actions 自动构建并创建 Release，附带 DMG、ZIP 和 `SHA256SUMS.txt`（源码压缩包由 GitHub 自动生成）
4. 如需更新官网下载文案里的版本号，同步改 `docs/index.html`

## 官网

`docs/index.html` 为单页静态站。在仓库 Settings → Pages 中选择 `Deploy from a branch`，分支 `main`、目录 `/docs`，地址为 <https://zhaixuwen.github.io/GoldenWindow/>。

## 签名与公证（可选）

当前使用 ad-hoc 签名，用户首次打开需绕过 Gatekeeper。若想消除该提示，需要 Apple Developer Program（$99/年）：

1. 安装 Developer ID Application 证书
2. 将 `build.sh` 中的签名改为：
   `codesign --force --options runtime --timestamp --sign "Developer ID Application: 你的名字 (TEAMID)" "$APP"`
3. 打包后公证并装订：
   ```bash
   xcrun notarytool submit dist/GoldenWindow-<版本>.zip --keychain-profile <配置名> --wait
   xcrun stapler staple dist/GoldenWindow-<版本>.dmg
   ```
4. 证书和凭据仅放在本地钥匙串 / GitHub Secrets，不要提交进仓库

## 本地 Git 配置

本机全局 `user.email` 是公司邮箱，本仓库在 `.git/config` 中单独覆盖为个人邮箱；远程 `origin` 使用 `~/.ssh/config` 的 `github-personal` 别名（个人 SSH 密钥），与公司 GitLab 凭据互不影响。