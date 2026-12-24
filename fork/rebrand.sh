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
#    refuses to launch it. Sign with the same stable local identity `make app`
#    used: macOS ties Screen Recording, Accessibility and Microphone to the
#    signature, and an ad-hoc signature is different on every build, so the
#    switches in System Settings stay on while the app behaves as if they were
#    off. Ad-hoc only when that identity is not on this Mac.
LOCAL_KC="$HOME/Library/Keychains/freefall-signing.keychain-db"
keychains() { security list-keychains -d user | sed -e 's/^[[:space:]]*"//' -e 's/"[[:space:]]*$//'; }
set_keychains() {
  set --
  while IFS= read -r kc; do
    [ -n "$kc" ] && set -- "$@" "$kc"
  done
  security list-keychains -d user -s "$@"
}
SIGNED=""
if [ -f "$LOCAL_KC" ]; then
  ID="$(scripts/local-identity.sh 2>/dev/null || true)"
fi
if [ -n "${ID:-}" ]; then
  # codesign only finds identities on the keychain search list: add the signing
  # keychain while this runs, and put the user's list back on exit.
  OLD_KCS="$(keychains)"
  trap 'printf "%s\n" "$OLD_KCS" | set_keychains' EXIT
  printf '%s\n%s\n' "$OLD_KCS" "$LOCAL_KC" | set_keychains
  codesign --keychain "$LOCAL_KC" --force --options runtime --timestamp=none \
    --entitlements app/Resources/Freefall.entitlements \
    --sign "$ID" "$DST"
  SIGNED="signed with the local identity \"Freefall Local Signing\": Screen Recording and Accessibility survive rebuilds"
else
  codesign --force --options runtime \
    --entitlements app/Resources/Freefall.entitlements \
    --sign - "$DST"
  SIGNED="ad-hoc signed: no local identity on this Mac, so macOS will ask for Screen Recording and Accessibility again after every rebuild"
fi
codesign --verify --strict "$DST"
plutil -lint "$PLIST" >/dev/null

# 5. Leave one app in app/build. The stock Freefall.app is a different app (its
#    own bundle id, its own settings, not onboarded), and opening it by mistake
#    looks like the rebrand did nothing. Safe to run again: rm -rf on a path
#    that is already gone is a no-op.
rm -rf "$SRC"

echo "==> $DST"
echo "    $SIGNED"
echo "    open \"$DST\"    # this one: SayLess.app. The stock Freefall.app is gone."
