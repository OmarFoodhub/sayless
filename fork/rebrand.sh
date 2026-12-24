#!/bin/sh
# Turn the stock build (app/build/Freefall.app) into your own copy.
#
# Run it after `make app`. It never edits upstream files: it works on the
# bundle that was just built, so their releases keep merging in untouched.
set -eu
cd "$(dirname "$0")/.."
. fork/branding.env

SRC="app/build/Freefall.app"
DST="app/build/$APP_NAME.app"
PLIST="$DST/Contents/Info.plist"

[ -d "$SRC" ] || { echo "error: $SRC missing. Run 'make app' first." >&2; exit 1; }

rm -rf "$DST"
cp -R "$SRC" "$DST"

# 1. The icon. Drawn fresh from the monogram, so the fork carries no binary asset.
swift fork/make_icon.swift "$DST/Contents/Resources/AppIcon.icns" "$MONOGRAM"

# 2. The name and the bundle id. The id has to differ from the official app:
#    that is what gives this copy its own settings and its own permission
#    grants, and what stops macOS confusing the two.
mv "$DST/Contents/MacOS/Freefall" "$DST/Contents/MacOS/$APP_NAME"
/usr/libexec/PlistBuddy -c "Set :CFBundleExecutable $APP_NAME" "$PLIST"
/usr/libexec/PlistBuddy -c "Set :CFBundleName $APP_NAME" "$PLIST"
/usr/libexec/PlistBuddy -c "Set :CFBundleDisplayName $APP_NAME" "$PLIST"
/usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier $BUNDLE_ID" "$PLIST"

# 3. Re-sign. Editing the bundle invalidates the build's signature and macOS
#    will refuse to launch it. Ad-hoc is enough for a copy you build yourself.
codesign --force --options runtime \
  --entitlements app/Resources/Freefall.entitlements \
  --sign - "$DST"
codesign --verify --strict "$DST"
plutil -lint "$PLIST" >/dev/null

echo "==> $DST"
echo "    open \"$DST\""
