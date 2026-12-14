#!/bin/bash
# Aspectra per-user installer (run from the DMG or a folder next to Aspectra.app).
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
APP_SRC="$HERE/Aspectra.app"
APP_DST="$HOME/Applications/Aspectra.app"
PLIST="$HOME/Library/LaunchAgents/com.cheng.Aspectra.plist"
UID_NUM="$(id -u)"

if [ ! -d "$APP_SRC" ]; then
  echo "找不到 Aspectra.app，请确认它和本脚本在同一目录。"
  exit 1
fi

mkdir -p "$HOME/Applications" "$HOME/Library/LaunchAgents"

# Stop an existing copy before replacing it.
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

LSREGISTER="/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"
if [ -x "$LSREGISTER" ]; then
  "$LSREGISTER" -f "$APP_DST" >/dev/null 2>&1 || true
fi

launchctl bootstrap "gui/$UID_NUM" "$PLIST"
sleep 1

echo
echo "Aspectra 已安装到: $APP_DST"
echo "登录自启: $PLIST"
echo "菜单栏里应该已经出现当前分辨率。"
echo "如果 macOS 提示无法验证开发者：右键 Aspectra.app 选“打开”，或执行"
echo "  xattr -dr com.apple.quarantine \"$APP_DST\""
