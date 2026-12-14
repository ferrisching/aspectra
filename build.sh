#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
APP_NAME="Aspectra"
BUILD_DIR="build"
MACOSX_DEPLOYMENT_TARGET="${MACOSX_DEPLOYMENT_TARGET:-14.0}"
export MACOSX_DEPLOYMENT_TARGET
rm -rf "$BUILD_DIR/$APP_NAME.app"
mkdir -p "$BUILD_DIR/$APP_NAME.app/Contents/MacOS"
clang -fobjc-arc -Os -Wall -Wno-deprecated-declarations -mmacosx-version-min="$MACOSX_DEPLOYMENT_TARGET" \
  -framework Foundation -framework AppKit -framework CoreGraphics \
  -o "$BUILD_DIR/$APP_NAME.app/Contents/MacOS/$APP_NAME" Sources/*.m
clang -fno-objc-arc -Os -Wall -Wno-deprecated-declarations -mmacosx-version-min="$MACOSX_DEPLOYMENT_TARGET" \
  -framework Foundation -framework CoreGraphics \
  -o "$BUILD_DIR/displayinfo" tools/displayinfo.m
cp Info.plist "$BUILD_DIR/$APP_NAME.app/Contents/Info.plist"
RESOURCES_DIR="$BUILD_DIR/$APP_NAME.app/Contents/Resources"
mkdir -p "$RESOURCES_DIR"
cp Resources/AppIcon.icns "$RESOURCES_DIR/"
cp Resources/MenuIcon.png "$RESOURCES_DIR/"
cp Resources/MenuIcon@2x.png "$RESOURCES_DIR/"
codesign --force --sign - "$BUILD_DIR/$APP_NAME.app" >/dev/null
codesign --verify --deep --strict "$BUILD_DIR/$APP_NAME.app"
echo "Built: $(pwd)/$BUILD_DIR/$APP_NAME.app"