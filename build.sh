#!/bin/bash
# 构建 GoldenWindow.app（通用二进制 arm64 + x86_64，输出到 ./build/GoldenWindow.app）
set -euo pipefail
cd "$(dirname "$0")"

APP="build/GoldenWindow.app"
SRC="GoldenWindow.swift"
FW="-framework AppKit -framework ApplicationServices -framework Carbon"

mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" build/obj
printf 'APPL????' > "$APP/Contents/PkgInfo"
cp Info.plist "$APP/Contents/Info.plist"

# 1. 生成图标并打包为 .icns
swift make_icon.swift AppIcon.iconset >/dev/null
iconutil -c icns AppIcon.iconset -o AppIcon.icns
cp AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"

# 1.5 多语言资源（en.lproj / zh-Hans.lproj）
cp -R Resources/en.lproj Resources/zh-Hans.lproj "$APP/Contents/Resources/"

# 2. 编译 arm64 与 x86_64，再合并为通用二进制
swiftc -O -swift-version 5 -target arm64-apple-macos13.0  $FW "$SRC" -o build/obj/GoldenWindow-arm64
swiftc -O -swift-version 5 -target x86_64-apple-macos13.0 $FW "$SRC" -o build/obj/GoldenWindow-x86_64
lipo -create build/obj/GoldenWindow-arm64 build/obj/GoldenWindow-x86_64 \
     -output "$APP/Contents/MacOS/GoldenWindow"

# 3. ad-hoc 签名（无需开发者账号，本机可运行）
codesign --force --sign - --identifier local.goldenwindow.GoldenWindow "$APP"

echo "构建完成：$(pwd)/$APP"
lipo -archs "$APP/Contents/MacOS/GoldenWindow"
echo "运行：open \"$(pwd)/$APP\""