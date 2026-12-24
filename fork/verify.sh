#!/bin/sh
# Prove the built copy runs.
#
# The app's own --self-test walks onboarding to the Demo model and finishes a
# dry run in a throwaway settings suite: no permission is asked, no screen is
# recorded, nothing is clicked or typed. Exit 0 means this build works on this Mac.
set -eu
cd "$(dirname "$0")/.."
. fork/branding.env

APP="app/build/$APP_NAME.app"
OUT="${TMPDIR:-/tmp}/$BUNDLE_ID-selftest"
rm -rf "$OUT"

"$APP/Contents/MacOS/$APP_NAME" --self-test "$OUT"

if grep -q '"ok"[[:space:]]*:[[:space:]]*true' "$OUT/result.json"; then
  echo "self-test: ok ($OUT)"
else
  echo "self-test: FAILED, see $OUT/result.json and $OUT/brain.log" >&2
  exit 1
fi
