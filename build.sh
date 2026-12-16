#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

swift build -c release
bin="$(swift build -c release --show-bin-path)"
app="dist/SceneStudio.app"
mkdir -p "$app/Contents/MacOS"
mkdir -p "$app/Contents/Resources"
cp Assets/Scenes.png Assets/Mascot.png "$app/Contents/Resources/"
swift Scripts/AppIcon.swift
icons=".build/SceneStudio.iconset"
mkdir -p "$icons"
for size in 16 32 128 256 512; do
    sips -z "$size" "$size" .build/AppIcon.png --out "$icons/icon_${size}x${size}.png" >/dev/null
    double=$((size * 2))
    sips -z "$double" "$double" .build/AppIcon.png --out "$icons/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$icons" -o "$app/Contents/Resources/SceneStudio.icns"
install -m 755 "$bin/SceneStudio" "$app/Contents/MacOS/SceneStudio"
cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key><string>SceneStudio</string>
    <key>CFBundleIdentifier</key><string>local.junwei.SceneStudio</string>
    <key>CFBundleName</key><string>SceneStudio</string>
    <key>CFBundleDisplayName</key><string>商品场景图</string>
    <key>CFBundleIconFile</key><string>SceneStudio.icns</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>1.0</string>
    <key>CFBundleVersion</key><string>3</string>
    <key>LSMinimumSystemVersion</key><string>14.0</string>
</dict>
</plist>
PLIST
plutil -lint "$app/Contents/Info.plist"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
