#!/bin/sh
# Your defaults for your own copy. Safe to run again: it only sets what it names.
# Run it once after the first build, then launch the app.
set -eu
cd "$(dirname "$0")/.."
. fork/branding.env

defaults write "$BUNDLE_ID" provider -string "$DEFAULT_PROVIDER"
echo "set provider=$DEFAULT_PROVIDER for $BUNDLE_ID"
