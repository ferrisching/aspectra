#!/bin/bash
# Install Aspectra as a per-user login agent (no admin rights needed).
set -euo pipefail
cd "$(dirname "$0")"

APP_SRC="build/Aspectra.app"
APP_DST="$HOME/Applications/Aspectra.app"
PLIST="$HOME/Library/LaunchAgents/com.cheng.Aspectra.plist"
UID_NUM="$(id -u)"

./build.sh

mkdir -p "$HOME/Applications" "$HOME/Library/LaunchAgents"

# stop an existing copy before replacing it
launchctl bootout "gui/$UID_NUM" "$PLIST" >/dev/null 2>&1 || true
pkill -x Aspectra >/dev/null 2>&1 || true
sleep 0.5

rm -rf "$APP_DST"
cp -R "$APP_SRC" "$APP_DST"

cat > "$PLIST" <<PLIST_EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>com.cheng.Aspectra</string>
  <key>AssociatedBundleIdentifiers</key>
  <array>
    <string>com.cheng.Aspectra</string>
  </array>
  <key>ProgramArguments</key>
  <array>
    <string>$APP_DST/Contents/MacOS/Aspectra</string>
  </array>
  <key>RunAtLoad</key><true/>
  <key>KeepAlive</key>
  <dict>
    <key>SuccessfulExit</key><false/>
  </dict>
  <key>ProcessType</key><string>Interactive</string>
  <key>LimitLoadToSessionType</key><string>Aqua</string>
</dict>
</plist>
PLIST_EOF

plutil -lint "$PLIST" >/dev/null

# Register the bundle with LaunchServices so the aspectra:// URL scheme works
LSREGISTER="/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"
if [ -x "$LSREGISTER" ]; then
  "$LSREGISTER" -f "$APP_DST" >/dev/null 2>&1 || true
fi

launchctl bootstrap "gui/$UID_NUM" "$PLIST"
sleep 1
launchctl print "gui/$UID_NUM/com.cheng.Aspectra" | sed -n "1,12p" || true
echo
echo "Installed: $APP_DST"
echo "LaunchAgent: $PLIST"
echo "Aspectra should now be running (menu bar shows the current resolution)."
