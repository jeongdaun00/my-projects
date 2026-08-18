#!/bin/bash
set -e
cd "$(dirname "$0")"

echo "Building release binary..."
swift build -c release

APP_NAME="Pong Overlay.app"
rm -rf "$APP_NAME"
mkdir -p "$APP_NAME/Contents/MacOS"
mkdir -p "$APP_NAME/Contents/Resources"

cp .build/release/PongOverlay "$APP_NAME/Contents/MacOS/PongOverlay"
cp Info.plist "$APP_NAME/Contents/Info.plist"

echo "Built: $(pwd)/$APP_NAME"
