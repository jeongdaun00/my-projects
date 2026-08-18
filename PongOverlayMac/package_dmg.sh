#!/bin/bash
set -e
cd "$(dirname "$0")"

./package_app.sh

APP_NAME="Pong Overlay.app"
DMG_NAME="Pong Overlay.dmg"
STAGING_DIR="dmg-staging"

rm -rf "$STAGING_DIR" "$DMG_NAME"
mkdir -p "$STAGING_DIR"
cp -R "$APP_NAME" "$STAGING_DIR/"
ln -s /Applications "$STAGING_DIR/Applications"

hdiutil create -volname "Pong Overlay" -srcfolder "$STAGING_DIR" -ov -format UDZO "$DMG_NAME"

rm -rf "$STAGING_DIR"

echo "Built: $(pwd)/$DMG_NAME"
