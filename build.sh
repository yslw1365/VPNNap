#!/bin/zsh
set -eu
cd "$(dirname "$0")"
app=VPNNap.app
mkdir -p "$app/Contents/MacOS"
cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>VPNNap</string>
<key>CFBundleIdentifier</key><string>local.wangxin.VPNNap</string>
<key>CFBundleName</key><string>VPNNap</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>1.1.1</string>
<key>CFBundleVersion</key><string>3</string>
<key>LSUIElement</key><true/>
</dict></plist>
PLIST
swiftc -swift-version 6 main.swift Awake.swift StatusIcon.swift -o "$app/Contents/MacOS/VPNNap"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
