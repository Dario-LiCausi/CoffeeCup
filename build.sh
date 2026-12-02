#!/bin/zsh
# Builds CoffeeCup.app and installs it into /Applications
set -e
cd "$(dirname "$0")"
APP=build/CoffeeCup.app
rm -rf build
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

swiftc -O Sources/*.swift -o "$APP/Contents/MacOS/CoffeeCup"

"$APP/Contents/MacOS/CoffeeCup" --render-iconset build/AppIcon.iconset
iconutil -c icns build/AppIcon.iconset -o "$APP/Contents/Resources/AppIcon.icns"

cat > "$APP/Contents/Info.plist" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>CoffeeCup</string>
  <key>CFBundleDisplayName</key><string>CoffeeCup</string>
  <key>CFBundleIdentifier</key><string>local.coffeecup</string>
  <key>CFBundleExecutable</key><string>CoffeeCup</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>LSMinimumSystemVersion</key><string>13.0</string>
  <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
EOF

codesign --force --deep -s - "$APP"

pkill -x CoffeeCup 2>/dev/null || true
rm -rf /Applications/CoffeeCup.app
cp -R "$APP" /Applications/
touch /Applications/CoffeeCup.app
echo "Installed /Applications/CoffeeCup.app"
