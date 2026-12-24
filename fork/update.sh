#!/bin/sh
# Pull a new upstream release into your copy, rebuild, rebrand, prove it runs.
#
#   sh fork/update.sh            the latest upstream main
#   sh fork/update.sh v0.3.2     a named release tag
#
# It points the upstream remote itself, so it works in a fresh clone and a
# second run does not fail on an existing one.
set -eu
cd "$(dirname "$0")/.."
TARGET="${1:-upstream/main}"
UPSTREAM=https://github.com/walidboulanouar/freefall

git remote add upstream "$UPSTREAM" 2>/dev/null || git remote set-url upstream "$UPSTREAM"
git fetch upstream --tags
git merge --no-edit "$TARGET"
sh fork/rename-strings.sh
make app
sh fork/rebrand.sh
sh fork/verify.sh
echo "updated to $TARGET"
