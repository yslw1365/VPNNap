#!/bin/zsh
set -eu
cd "$(dirname "$0")"
app=VPNNap.app
temp=$(mktemp -d "${TMPDIR:-/tmp}/vpnnap-build.XXXXXXXX")
trap 'rm -rf "$temp"' EXIT

# Keep the two thin binaries outside the signed application.
for arch in arm64 x86_64; do
  swiftc -swift-version 6 -O -target "$arch-apple-macosx14.0" \
    main.swift Awake.swift StatusIcon.swift CodexMode.swift AutoDisconnect.swift -o "$temp/$arch"
done
lipo -create "$temp/arm64" "$temp/x86_64" -output "$temp/VPNNap"
lipo "$temp/VPNNap" -verify_arch arm64
lipo "$temp/VPNNap" -verify_arch x86_64

mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>VPNNap</string>
<key>CFBundleIdentifier</key><string>local.wangxin.VPNNap</string>
<key>CFBundleName</key><string>VPNNap</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>1.2.0</string>
<key>CFBundleVersion</key><string>5</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>LSUIElement</key><true/>
</dict></plist>
PLIST
mv "$temp/VPNNap" "$app/Contents/MacOS/VPNNap"
cp LICENSE NOTICE "$app/Contents/Resources/"
codesign --force --sign - "$app"
codesign --verify --strict --all-architectures "$app"
