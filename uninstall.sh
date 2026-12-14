#!/bin/bash
# Remove Aspectra login agent and installed app. Config is kept.
set -uo pipefail
UID_NUM="$(id -u)"
PLIST="$HOME/Library/LaunchAgents/com.cheng.Aspectra.plist"
APP_DST="$HOME/Applications/Aspectra.app"

launchctl bootout "gui/$UID_NUM" "$PLIST" >/dev/null 2>&1 || true
pkill -x Aspectra >/dev/null 2>&1 || true
rm -f "$PLIST"
rm -rf "$APP_DST"
echo "Removed Aspectra app and LaunchAgent. Config kept at:"
echo "  $HOME/Library/Application Support/Aspectra/config.json"