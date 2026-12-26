#!/bin/bash
# bash build.sh        tests, builds and installs Clack into ~/Applications, then opens it
# bash build.sh --dmg  tests, builds and makes dist/Clack-<version>.dmg to share
set -euo pipefail
cd "$(dirname "$0")"

MODE="${1:-install}"
if [ "$MODE" != "install" ] && [ "$MODE" != "--dmg" ]; then
    echo "Usage: bash build.sh [--dmg]"
    exit 2
fi
exec > >(tee build.log) 2>&1

if ! xcrun --find swiftc >/dev/null 2>&1; then
    echo "Apple's free Command Line Tools are needed. Run:  xcode-select --install"
    echo "Then run this script again."
    exit 1
fi

plist() { /usr/libexec/PlistBuddy -c "Print :$1" "$2" 2>/dev/null || true; }
APP_ID="$(plist CFBundleIdentifier Resources/Info.plist)"
VERSION="$(plist CFBundleShortVersionString Resources/Info.plist)"

# Not in this folder: iCloud can tag files in Documents, and codesign refuses tagged files.
BUILD="$(mktemp -d)"
trap 'rm -rf "$BUILD"' EXIT
APP="$BUILD/disk/Clack.app"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

echo "1/3 Testing..."
bash test.sh

echo "2/3 Building for Apple silicon and Intel..."
PIDS=()
for ARCH in arm64 x86_64; do
    xcrun swiftc -swift-version 5 -O -target "$ARCH-apple-macos14.0" \
        Sources/Core/*.swift Sources/App/*.swift -o "$BUILD/Clack-$ARCH" &
    PIDS+=($!)
done
for PID in "${PIDS[@]}"; do wait "$PID"; done
xcrun lipo -create "$BUILD/Clack-arm64" "$BUILD/Clack-x86_64" -output "$APP/Contents/MacOS/Clack"
xcrun strip -x "$APP/Contents/MacOS/Clack" 2>/dev/null
cp Resources/Info.plist "$APP/Contents/"
cp Resources/*.wav Resources/AppIcon.icns LICENSE "$APP/Contents/Resources/"
xattr -cr "$APP"

# A fixed certificate keeps the Accessibility permission across updates. "-" means no certificate.
SIGNER="Clack Local Signing"
if ! security find-identity -p codesigning | grep -qF "\"$SIGNER\""; then
    echo "No signing certificate, so macOS may ask for permission again after an update. See CONTRIBUTING.md."
    SIGNER="-"
fi
# The hardened runtime stops other programs from loading code into Clack and using its permission.
codesign --force --options runtime --sign "$SIGNER" "$APP"
codesign --verify --strict "$APP"

if [ "$MODE" = "--dmg" ]; then
    echo "3/3 Packing..."
    ln -s /Applications "$BUILD/disk/Applications"
    cp Resources/if-macos-blocks-clack.txt "$BUILD/disk/If macOS blocks Clack.txt"
    mkdir -p dist
    rm -f "dist/Clack-$VERSION.dmg"
    hdiutil create -quiet -volname Clack -srcfolder "$BUILD/disk" -format UDZO "$BUILD/Clack.dmg"
    cp "$BUILD/Clack.dmg" "dist/Clack-$VERSION.dmg"
    echo "Done: dist/Clack-$VERSION.dmg"
    exit 0
fi

echo "3/3 Installing..."
DEST="$HOME/Applications/Clack.app"
if [ -e "$DEST" ] && [ "$(plist CFBundleIdentifier "$DEST/Contents/Info.plist")" != "$APP_ID" ]; then
    echo "A different app already sits at $DEST. Move it, then run this again."
    exit 1
fi
pkill -x Clack 2>/dev/null && sleep 1 || true
rm -rf "$DEST"
mkdir -p "$HOME/Applications"
cp -R "$APP" "$DEST"
open "$DEST"
echo "Done. Look for the keyboard icon in your menu bar, then press Shift-Command-V."
