#!/bin/bash
set -euo pipefail

# Build VBoard (Core Vietnamese Telex + Unicode) for macOS Apple Silicon (arm64 only)
# Works directly with macOS Command Line Tools — no Xcode.app required.

APP_NAME="VBoard"
BUNDLE_ID="com.local.VBoard"
ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
APP_BUNDLE="$ROOT_DIR/Release/$APP_NAME.app"
BUILD_CACHE="${TMPDIR:-/tmp}/vboard-spm-cache"
MODULE_CACHE="${TMPDIR:-/tmp}/vboard-module-cache"

mkdir -p "$BUILD_CACHE" "$MODULE_CACHE" "$ROOT_DIR/Release"

echo "🔨 Building $APP_NAME (Release, arm64 only)..."
CLANG_MODULE_CACHE_PATH="$MODULE_CACHE" \
swift build \
    --disable-sandbox \
    -c release \
    --arch arm64 \
    --cache-path "$BUILD_CACHE" \
    --product "$APP_NAME"

BIN_DIR="$(CLANG_MODULE_CACHE_PATH="$MODULE_CACHE" swift build --disable-sandbox -c release --arch arm64 --cache-path "$BUILD_CACHE" --show-bin-path)"
BIN_PATH="$BIN_DIR/$APP_NAME"

if [ ! -x "$BIN_PATH" ]; then
    echo "❌ Binary not found at $BIN_PATH"
    exit 1
fi

echo "📦 Packaging $APP_BUNDLE..."
rm -rf "$APP_BUNDLE"
mkdir -p "$APP_BUNDLE/Contents/MacOS" "$APP_BUNDLE/Contents/Resources"

cp "$BIN_PATH" "$APP_BUNDLE/Contents/MacOS/$APP_NAME"
cp "$ROOT_DIR/Resources/Info.plist" "$APP_BUNDLE/Contents/Info.plist"
if [ -f "$ROOT_DIR/Resources/AppIcon.icns" ]; then
    cp "$ROOT_DIR/Resources/AppIcon.icns" "$APP_BUNDLE/Contents/Resources/AppIcon.icns"
fi
printf 'APPL????' > "$APP_BUNDLE/Contents/PkgInfo"

echo "🔐 Ad-hoc signing $APP_NAME.app (bundle id: $BUNDLE_ID)..."
codesign --force --sign - --identifier "$BUNDLE_ID" "$APP_BUNDLE"

echo "🔍 Verifying signature & architecture..."
codesign -vvv --strict "$APP_BUNDLE"
lipo -info "$APP_BUNDLE/Contents/MacOS/$APP_NAME"

echo ""
echo "✅ Build thành công!"
echo "   App:  $APP_BUNDLE"
echo "   Size: $(du -sh "$APP_BUNDLE" | awk '{print $1}')"

if [ "${1:-}" = "--install" ]; then
    echo ""
    echo "📲 Installing to /Applications/$APP_NAME.app..."
    pkill -x "$APP_NAME" 2>/dev/null || true
    rm -rf "/Applications/$APP_NAME.app"
    cp -R "$APP_BUNDLE" "/Applications/$APP_NAME.app"
    echo "✅ Installed at /Applications/$APP_NAME.app"
fi
