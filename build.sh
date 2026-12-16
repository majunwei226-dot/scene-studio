#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

swift build -c release
bin="$(swift build -c release --show-bin-path)"
app="dist/SceneStudio.app"
mkdir -p "$app/Contents/MacOS"
install -m 755 "$bin/SceneStudio" "$app/Contents/MacOS/SceneStudio"
cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key><string>SceneStudio</string>
    <key>CFBundleIdentifier</key><string>local.junwei.SceneStudio</string>
    <key>CFBundleName</key><string>SceneStudio</string>
    <key>CFBundleDisplayName</key><string>商品场景图</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>1.0</string>
    <key>CFBundleVersion</key><string>1</string>
    <key>LSMinimumSystemVersion</key><string>14.0</string>
</dict>
</plist>
PLIST
plutil -lint "$app/Contents/Info.plist"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
