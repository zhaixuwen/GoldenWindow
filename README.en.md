<p align="center">
  <img src="docs/assets/icon.png" width="128" alt="GoldenWindow icon">
</p>

<h1 align="center">GoldenWindow</h1>

<p align="center">
  <a href="README.md">简体中文</a> · <strong>English</strong>
</p>

<p align="center">
  A tiny macOS menu bar utility that resizes windows to the golden ratio (long side : short side = φ ≈ 1.618) with a single click — and keeps them that way.
</p>

<p align="center">
  <a href="https://github.com/zhaixuwen/GoldenWindow/releases/latest"><strong>⬇︎ Download latest release</strong></a> ·
  <a href="https://zhaixuwen.github.io/GoldenWindow/en/">Website</a> ·
  <a href="CHANGELOG.md">Changelog</a>
</p>

> The app follows your system language automatically (English or Simplified Chinese; other languages fall back to English), and you can switch language anytime from **Language** in the menu.

## What it does

The golden ratio φ ≈ 1.618 is one of the most visually balanced rectangle proportions. GoldenWindow lives in your menu bar and reshapes windows to that ratio:

- **Landscape windows** become width : height = 1.618 : 1, e.g. 1294 × 800
- **Portrait windows** become height : width = 1.618 : 1

The window keeps its center, never crosses the menu bar or the Dock, and shrinks proportionally if the screen is too small.

## Features

- **One-click resize**: press `⌥⌘G` to snap the frontmost window to the golden ratio
- **Three resize modes**, switchable from the menu at any time:
  - Keep area (around the center) — default, overall window size stays roughly the same
  - Keep height, change width
  - Keep width, change height
- **Auto-adjust**: when enabled,
  - every newly opened window is resized to the golden ratio automatically
  - when you drag a window edge to resize it manually, it snaps back to the golden ratio about 0.6 s after you let go
- **Multi-display friendly**: automatically detects which screen the window is on
- **Quiet and lightweight**: one small menu bar icon, no Dock icon, no network access, collects no data

## Installation

Requires macOS 13 or later. Works on both Apple Silicon (M-series) and Intel Macs.

1. Open [Releases](https://github.com/zhaixuwen/GoldenWindow/releases/latest) and download `GoldenWindow-1.0.1.dmg` (or `.zip`)
2. Open the DMG and drag **GoldenWindow** into the Applications folder
3. **First launch**: the app is not signed with a paid Apple Developer certificate, so macOS will block it once
   - macOS 14 and earlier: right-click GoldenWindow in Applications → Open → Open again
   - macOS 15 and later: double-click once, then go to **System Settings → Privacy & Security**, scroll down to GoldenWindow and click **Open Anyway**
4. **Grant permission**: on first launch a prompt appears; click "Open System Settings" and tick **GoldenWindow** under **Privacy & Security → Accessibility**. If no prompt appears, click the ◫ menu bar icon → **Open Accessibility Settings…**
5. After granting permission, quit from the ◫ menu and reopen the app once

> Use the `SHA256SUMS.txt` attached to the Release to verify your download.

## Usage

After launch you'll see a ◫ icon on the right side of the menu bar (no Dock icon, no main window). Click it to open the menu:

| Menu item | Description |
| --- | --- |
| Status line at top | Shows the frontmost window's app, size and current ratio, e.g. `Safari · 1400×900 · current 1.556 → target 1.618` |
| **Snap Window to Golden Ratio** `⌥⌘G` | Snap the frontmost window to the golden ratio |
| **Auto-adjust (new windows / manual resize)** | Toggle auto-adjust (on new windows / after manual resize); stays enabled across launches, click again to turn off |
| **Resize Mode** | Choose one of the three resize modes above |
| **Language** | Follow System / 简体中文 / English — takes effect immediately and is remembered |
| **Open Accessibility Settings…** | Jump to System Settings to grant Accessibility permission |
| **Quit GoldenWindow** | Quit the app |

### About auto-adjust

- Uses whichever resize mode is selected under **Resize Mode**
- Only touches windows **opened after** enabling it and windows **you manually resized**; other existing windows are left alone
- Windows already at the golden ratio (within 1%) are not re-adjusted
- Full-screen, Split View, minimized, dialog and panel windows are skipped automatically

## FAQ

**Why can't some windows be resized?**
Some apps enforce minimum or maximum sizes, or don't allow external resizing; full-screen and Split View windows can't be resized either. You'll hear a beep when an adjustment fails.

**The status line says "No frontmost window found"?**
Click the window you want to adjust first so it becomes frontmost, then press `⌥⌘G`.

**It asks for "Accessibility" permission?**
macOS requires this for any app that resizes other apps' windows, and only you can grant it: System Settings → Privacy & Security → Accessibility → tick GoldenWindow. After granting, quit and reopen the app once.

**The hotkey stopped working after updating the app?**
If you had granted Accessibility permission before the update, you may need to untick and re-tick GoldenWindow in the Accessibility list.

**Will it modify my files or upload data?**
No. GoldenWindow makes no network requests; all it does is change window size and position through the system Accessibility API.

## License

[MIT](LICENSE) © 2026 zhaixuwen

Want to contribute or build from source? See [CONTRIBUTING.md](CONTRIBUTING.md).
