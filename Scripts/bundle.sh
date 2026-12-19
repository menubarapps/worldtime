#!/bin/bash
# Builds World Time and packages it as build/WorldTime.app, signed ad hoc (no Apple developer account needed).
# Usage: Scripts/bundle.sh [--universal] [--open]
#   --universal  build for both Apple silicon and Intel (default: this Mac's architecture only)
#   --open       launch the app when it's built
set -euo pipefail
cd "$(dirname "$0")/.."

UNIVERSAL=0; OPEN=0
for arg in "$@"; do
  case "$arg" in
    --universal) UNIVERSAL=1 ;;
    --open) OPEN=1 ;;
    *) sed -n '2,5p' "$0" | sed 's/^# \{0,1\}//'; exit 1 ;;
  esac
done

ARCH_FLAGS=()
if [ $UNIVERSAL -eq 1 ]; then ARCH_FLAGS=(--arch arm64 --arch x86_64); fi

echo "Building…"
# Both calls need the same flags: the output folder differs between native and universal builds.
swift build -c release --product WorldTime ${ARCH_FLAGS[@]+"${ARCH_FLAGS[@]}"}
BIN="$(swift build -c release --show-bin-path ${ARCH_FLAGS[@]+"${ARCH_FLAGS[@]}"})"

APP="build/WorldTime.app"
echo "Packaging $APP…"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$APP/Contents/Frameworks"
cp "$BIN/WorldTime" "$APP/Contents/MacOS/WorldTime"
cp Resources/Info.plist "$APP/Contents/Info.plist"
cp Resources/AppIcon.icns "$APP/Contents/Resources/"
for b in "$BIN"/*.bundle; do if [ -e "$b" ]; then cp -R "$b" "$APP/Contents/Resources/"; fi; done
ditto "$BIN/Sparkle.framework" "$APP/Contents/Frameworks/Sparkle.framework"
install_name_tool -add_rpath @executable_path/../Frameworks "$APP/Contents/MacOS/WorldTime" 2>/dev/null || true

echo "Signing ad hoc…"
# Innermost first: Sparkle's helpers, then the framework, then the app.
SPARKLE="$APP/Contents/Frameworks/Sparkle.framework/Versions/B"
codesign --force --sign - "$SPARKLE/XPCServices/Installer.xpc"
codesign --force --sign - --preserve-metadata=entitlements "$SPARKLE/XPCServices/Downloader.xpc"
codesign --force --sign - "$SPARKLE/Autoupdate"
codesign --force --sign - "$SPARKLE/Updater.app"
codesign --force --sign - "$APP/Contents/Frameworks/Sparkle.framework"
codesign --force --sign - "$APP"
codesign --verify --deep --strict "$APP"

echo "Built $APP"
if [ $OPEN -eq 1 ]; then open "$APP"; fi
