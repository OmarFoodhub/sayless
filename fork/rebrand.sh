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

# 1. The icon: the committed art if it is there, otherwise drawn from the monogram.
ICON_PNG="fork/icon/app-icon-1024.png"
ICNS="$DST/Contents/Resources/AppIcon.icns"
if [ -f "$ICON_PNG" ]; then
  ICONSET="$(mktemp -d)/AppIcon.iconset"
  mkdir -p "$ICONSET"
  for pt in 16 32 128 256 512; do
    sips -z "$pt" "$pt" "$ICON_PNG" --out "$ICONSET/icon_${pt}x${pt}.png" >/dev/null
    sips -z "$((pt * 2))" "$((pt * 2))" "$ICON_PNG" --out "$ICONSET/icon_${pt}x${pt}@2x.png" >/dev/null
  done
  iconutil -c icns "$ICONSET" -o "$ICNS"
  rm -rf "$(dirname "$ICONSET")"
else
  swift fork/make_icon.swift "$ICNS" "$MONOGRAM"
fi

# 2. The name and the bundle id. The id has to differ from the official app:
#    that is what gives this copy its own settings and its own permission
#    grants, and what stops macOS confusing the two.
mv "$DST/Contents/MacOS/Freefall" "$DST/Contents/MacOS/$APP_NAME"
/usr/libexec/PlistBuddy -c "Set :CFBundleExecutable $APP_NAME" "$PLIST"
/usr/libexec/PlistBuddy -c "Set :CFBundleName $APP_NAME" "$PLIST"
/usr/libexec/PlistBuddy -c "Set :CFBundleDisplayName $APP_NAME" "$PLIST"
/usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier $BUNDLE_ID" "$PLIST"

# 3. A Dock icon as well as the menu-bar one. Upstream is a menu-bar-only app
#    (LSUIElement); rename-strings.sh switches the launch policy, this clears
#    the plist key so the Dock shows it too.
/usr/libexec/PlistBuddy -c "Set :LSUIElement false" "$PLIST" 2>/dev/null \
  || /usr/libexec/PlistBuddy -c "Add :LSUIElement bool false" "$PLIST"

# 4. Re-sign. Editing the bundle invalidates the build's signature and macOS
#    will refuse to launch it. Ad-hoc is enough for a copy you build yourself.
codesign --force --options runtime \
  --entitlements app/Resources/Freefall.entitlements \
  --sign - "$DST"
codesign --verify --strict "$DST"
plutil -lint "$PLIST" >/dev/null

# 5. Leave one app in app/build. The stock Freefall.app is a different app (its
#    own bundle id, its own settings, not onboarded), and opening it by mistake
#    looks like the rebrand did nothing. Safe to run again: rm -rf on a path
#    that is already gone is a no-op.
rm -rf "$SRC"

echo "==> $DST"
echo "    open \"$DST\"    # this one: SayLess.app. The stock Freefall.app is gone."
