#!/bin/bash
# Build Aspectra.app DMG + ZIP into dist/.
set -euo pipefail
cd "$(dirname "$0")"

VERSION="$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" Info.plist)"
APP="build/Aspectra.app"
DIST="dist"
STAGE="$DIST/stage/Aspectra"

./build.sh

rm -rf "$DIST/stage"
mkdir -p "$STAGE"
cp -R "$APP" "$STAGE/"
cp package/Install.command "$STAGE/"
cp package/Uninstall.command "$STAGE/"
cp package/INSTALL.txt "$STAGE/"
cp package/INSTALL.zh-CN.txt "$STAGE/"
cp README.md "$STAGE/README.md"
cp README.zh-CN.md "$STAGE/README.zh-CN.md"
cp LICENSE "$STAGE/LICENSE"
cp RELEASE_NOTES.md "$STAGE/RELEASE_NOTES.md"
cp RELEASE_NOTES.zh-CN.md "$STAGE/RELEASE_NOTES.zh-CN.md"
cp -R docs "$STAGE/"
mkdir -p "$STAGE/Resources"
cp Resources/AppIcon-1024.png "$STAGE/Resources/"
ln -s /Applications "$STAGE/Applications"
if command -v SetFile >/dev/null 2>&1; then
  cp Resources/AppIcon.icns "$STAGE/.VolumeIcon.icns"
  SetFile -a C "$STAGE" >/dev/null 2>&1 || true
fi
chmod 755 "$STAGE/Install.command" "$STAGE/Uninstall.command"
chmod 644 "$STAGE/INSTALL.txt" "$STAGE/INSTALL.zh-CN.txt" "$STAGE/README.md" "$STAGE/README.zh-CN.md" "$STAGE/LICENSE" "$STAGE/RELEASE_NOTES.md" "$STAGE/RELEASE_NOTES.zh-CN.md" "$STAGE/Resources/AppIcon-1024.png"
chmod 644 "$STAGE/.VolumeIcon.icns" 2>/dev/null || true
chmod -R go+rX "$STAGE"

mkdir -p "$DIST"
rm -f "$DIST/Aspectra-$VERSION.dmg" "$DIST/Aspectra-$VERSION.zip"
hdiutil create -volname "Aspectra $VERSION" -srcfolder "$STAGE" -ov -format UDZO "$DIST/Aspectra-$VERSION.dmg" >/dev/null
ditto -c -k --norsrc --keepParent "$STAGE" "$DIST/Aspectra-$VERSION.zip"
rm -rf "$DIST/stage"

( cd "$DIST" && shasum -a 256 "Aspectra-$VERSION.dmg" "Aspectra-$VERSION.zip" > "SHA256SUMS-$VERSION.txt" )

echo "DMG: $(pwd)/$DIST/Aspectra-$VERSION.dmg"
echo "ZIP: $(pwd)/$DIST/Aspectra-$VERSION.zip"
echo "SHA256: $(pwd)/$DIST/SHA256SUMS-$VERSION.txt"