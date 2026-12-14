#!/bin/bash
# Build a drag-install DMG and an advanced-script ZIP into dist/.
set -euo pipefail
cd "$(dirname "$0")"

VERSION="$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" Info.plist)"
APP="build/Aspectra.app"
DIST="dist"
ZIP_STAGE="$DIST/stage/Aspectra"
DMG_STAGE="$DIST/dmg-stage"
DMG_RW="$DIST/Aspectra-$VERSION-rw.dmg"
DMG_OUT="$DIST/Aspectra-$VERSION.dmg"
ATTACH_PLIST="$DIST/attach.plist"
MOUNTED=0
DEVICE=""
MOUNT=""

./build.sh
codesign --verify --deep --strict "$APP"
MINOS="$(vtool -show-build "$APP/Contents/MacOS/Aspectra" | awk '/minos/{print $2; exit}')"
if [ "$MINOS" != "14.0" ]; then
  echo "Unexpected deployment target: $MINOS (expected 14.0)" >&2
  exit 1
fi

rm -rf "$DIST/stage" "$DMG_STAGE"
rm -f "$DMG_RW" "$DMG_OUT" "$DIST/Aspectra-$VERSION.zip" "$ATTACH_PLIST"
mkdir -p "$ZIP_STAGE" "$DMG_STAGE"

# Advanced ZIP: scripts, bilingual guides, and documentation.
cp -R "$APP" "$ZIP_STAGE/"
cp package/Install.command "$ZIP_STAGE/"
cp package/Uninstall.command "$ZIP_STAGE/"
cp package/INSTALL.txt "$ZIP_STAGE/"
cp package/INSTALL.zh-CN.txt "$ZIP_STAGE/"
cp README.md "$ZIP_STAGE/README.md"
cp README.zh-CN.md "$ZIP_STAGE/README.zh-CN.md"
cp LICENSE "$ZIP_STAGE/LICENSE"
cp RELEASE_NOTES.md "$ZIP_STAGE/RELEASE_NOTES.md"
cp RELEASE_NOTES.zh-CN.md "$ZIP_STAGE/RELEASE_NOTES.zh-CN.md"
cp -R docs "$ZIP_STAGE/"
mkdir -p "$ZIP_STAGE/Resources"
cp Resources/AppIcon-1024.png "$ZIP_STAGE/Resources/"
ln -s /Applications "$ZIP_STAGE/Applications"
if command -v SetFile >/dev/null 2>&1; then
  cp Resources/AppIcon.icns "$ZIP_STAGE/.VolumeIcon.icns"
  SetFile -a C "$ZIP_STAGE" >/dev/null 2>&1 || true
fi
chmod 755 "$ZIP_STAGE/Install.command" "$ZIP_STAGE/Uninstall.command"
chmod 644 "$ZIP_STAGE/INSTALL.txt" "$ZIP_STAGE/INSTALL.zh-CN.txt" "$ZIP_STAGE/README.md" "$ZIP_STAGE/README.zh-CN.md" "$ZIP_STAGE/LICENSE" "$ZIP_STAGE/RELEASE_NOTES.md" "$ZIP_STAGE/RELEASE_NOTES.zh-CN.md" "$ZIP_STAGE/Resources/AppIcon-1024.png"
chmod 644 "$ZIP_STAGE/.VolumeIcon.icns" 2>/dev/null || true
chmod -R go+rX "$ZIP_STAGE"

# Standard DMG: only the app and an Applications drop target are visible.
cp -R "$APP" "$DMG_STAGE/"
ln -s /Applications "$DMG_STAGE/Applications"
cp Resources/AppIcon.icns "$DMG_STAGE/.VolumeIcon.icns"
mkdir -p "$DMG_STAGE/.background"
cp Resources/InstallBackground.png "$DMG_STAGE/.background/InstallBackground.png"
chmod 644 "$DMG_STAGE/.background/InstallBackground.png"
chmod -R go+rX "$DMG_STAGE"

hdiutil create -volname "Aspectra $VERSION" -srcfolder "$DMG_STAGE" -ov -format UDRW "$DMG_RW" >/dev/null

cleanup_mount() {
  status=$?
  if [ "${MOUNTED:-0}" = 1 ]; then
    if [ -n "${DEVICE:-}" ]; then
      hdiutil detach "$DEVICE" >/dev/null 2>&1 || true
    else
      echo "No volume was detached because this attach's device could not be parsed." >&2
    fi
  fi
  if [ -n "${MOUNT:-}" ]; then
    rmdir "$MOUNT" >/dev/null 2>&1 || true
  fi
  exit "$status"
}
trap cleanup_mount EXIT

# Never detach somebody else's same-named volume. Abort instead.
MOUNT="/Volumes/Aspectra $VERSION"
if [ -e "$MOUNT" ]; then
  echo "Volume already mounted: $MOUNT. Eject it manually before packaging." >&2
  exit 1
fi
hdiutil attach -plist -nobrowse "$DMG_RW" >"$ATTACH_PLIST"
MOUNTED=1
ATTACH_RECORD="$(awk '
  /<key>dev-entry<\/key>/ {
    getline
    gsub(/.*<string>|<\/string>.*/, "", $0)
    device = $0
  }
  /<key>mount-point<\/key>/ {
    getline
    gsub(/.*<string>|<\/string>.*/, "", $0)
    print device "|" $0
    exit
  }
' "$ATTACH_PLIST")"
DEVICE="${ATTACH_RECORD%%|*}"
ACTUAL_MOUNT="${ATTACH_RECORD#*|}"
if [ -z "$DEVICE" ] || [ -z "$ACTUAL_MOUNT" ] || [ "$ACTUAL_MOUNT" = "$ATTACH_RECORD" ]; then
  echo "Unable to parse this attach's device and mount point; no volume will be detached automatically." >&2
  exit 1
fi
if [ "$ACTUAL_MOUNT" != "$MOUNT" ]; then
  echo "Unexpected mount point: $ACTUAL_MOUNT (expected $MOUNT)" >&2
  exit 1
fi

osascript <<EOF
tell application "Finder"
  tell disk "Aspectra $VERSION"
    open
    delay 1
    set current view of container window to icon view
    set toolbar visible of container window to false
    set statusbar visible of container window to false
    set bounds of container window to {100, 100, 820, 540}
    set opts to icon view options of container window
    set arrangement of opts to not arranged
    set icon size of opts to 96
    set background picture of opts to file ".background:InstallBackground.png"
    set position of item "Aspectra.app" of container window to {180, 235}
    set position of item "Applications" of container window to {540, 235}
    close container window
  end tell
end tell
EOF

hdiutil detach "$DEVICE" >/dev/null
MOUNTED=0
rmdir "$MOUNT" >/dev/null 2>&1 || true
trap - EXIT
hdiutil convert "$DMG_RW" -format UDZO -ov -o "$DMG_OUT" >/dev/null

ditto -c -k --norsrc --keepParent "$ZIP_STAGE" "$DIST/Aspectra-$VERSION.zip"
rm -rf "$DIST/stage" "$DMG_STAGE"
rm -f "$DMG_RW" "$ATTACH_PLIST"

( cd "$DIST" && shasum -a 256 "Aspectra-$VERSION.dmg" "Aspectra-$VERSION.zip" > "SHA256SUMS-$VERSION.txt" )

echo "DMG: $(pwd)/$DMG_OUT"
echo "ZIP: $(pwd)/$DIST/Aspectra-$VERSION.zip"
echo "SHA256: $(pwd)/$DIST/SHA256SUMS-$VERSION.txt"
