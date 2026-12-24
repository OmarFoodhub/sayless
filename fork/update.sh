#!/bin/sh
# Pull a new upstream release into your copy, rebuild, rebrand, prove it runs.
#
#   sh fork/update.sh            the latest upstream main
#   sh fork/update.sh v0.3.2     a named release tag
#
# One-time setup, once, in your clone:
#   git remote add upstream https://github.com/walidboulanouar/freefall
set -eu
cd "$(dirname "$0")/.."
TARGET="${1:-upstream/main}"

git fetch upstream --tags
git merge --no-edit "$TARGET"
make app
sh fork/rebrand.sh
sh fork/verify.sh
echo "updated to $TARGET"
