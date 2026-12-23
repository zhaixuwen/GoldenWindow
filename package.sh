#!/bin/bash
# 生成可分发的 zip 和 dmg，输出到 ./dist
set -euo pipefail
cd "$(dirname "$0")"

./build.sh
VERSION=$(/usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" Info.plist)
APP="build/GoldenWindow.app"
mkdir -p dist
rm -f "dist/GoldenWindow-$VERSION.zip" "dist/GoldenWindow-$VERSION.dmg"

# zip（保留 .app 包内权限与签名）
ditto -c -k --keepParent "$APP" "dist/GoldenWindow-$VERSION.zip"

# dmg（内含 App 和 Applications 快捷方式，方便拖拽安装）
STAGE=$(mktemp -d)
cp -R "$APP" "$STAGE/"
ln -s /Applications "$STAGE/Applications"
hdiutil create -volname "GoldenWindow" -srcfolder "$STAGE" -ov -format UDZO \
       "dist/GoldenWindow-$VERSION.dmg" >/dev/null
rm -rf "$STAGE"

# 校验文件
(cd dist && shasum -a 256 "GoldenWindow-$VERSION.dmg" "GoldenWindow-$VERSION.zip" > SHA256SUMS.txt)

echo "分发文件已生成："
ls -lh dist
echo "SHA256SUMS.txt:"
cat dist/SHA256SUMS.txt