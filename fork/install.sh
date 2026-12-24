#!/bin/sh
# One command from a clean clone to a working SayLess.app.
#
#   sh fork/install.sh
#
# It checks what this Mac needs, renames what a person reads, builds the app,
# rebrands and signs it, sets your defaults, runs the app's own self-test and
# opens it. Safe to run again: every step is idempotent.
#
# Nothing is installed system-wide except the app's own folder and the two
# small files the build keeps in ~/Library (the brain pointer and the local
# signing identity). No key is asked for.
set -eu
cd "$(dirname "$0")/.."

step() { printf '\n==> %s\n' "$1"; }
fail() { printf '\nSayLess could not finish: %s\n' "$1" >&2; exit 1; }

. fork/branding.env
APP="app/build/$APP_NAME.app"

# 1. What this Mac needs, in plain words, before anything is built.
step "Checking what this Mac needs"
if ! xcode-select -p >/dev/null 2>&1; then
  fail "the Command Line Tools are missing. Run: xcode-select --install
       Click Install, wait for it to finish, then run this script again."
fi
if ! command -v swift >/dev/null 2>&1; then
  fail "Swift is missing even though the Command Line Tools are installed.
       Run: sudo xcode-select --reset    then run this script again."
fi
PY_OK=""
for name in python3.13 python3.12 python3.11 python3; do
  if command -v "$name" >/dev/null 2>&1 &&
     "$name" -c 'import sys; sys.exit(0 if sys.version_info >= (3, 11) else 1)' 2>/dev/null; then
    PY_OK="$name"
    break
  fi
done
if [ -z "$PY_OK" ] && ! command -v uv >/dev/null 2>&1; then
  fail "Python 3.11 or newer is missing. Install Python 3.13 from
       https://www.python.org/downloads/ and run this script again.
       (Installing uv from https://docs.astral.sh/uv/ works too.)"
fi
echo "    Swift and $([ -n "$PY_OK" ] && "$PY_OK" --version 2>&1 || echo uv) are here"

# 2. The steps. Each one stops the whole run and says what to do about it.
step "Renaming what a person reads to SayLess"
sh fork/rename-strings.sh >/dev/null || fail "the rename step failed. Run it by itself to see why: sh fork/rename-strings.sh"

step "Building the app (the first build takes a few minutes)"
make app || fail "the build failed. The lines above say which file; the fork notes in fork/README.md explain what may be out of date."

step "Renaming the app and signing it"
sh fork/rebrand.sh || fail "the rebrand step failed. Run it by itself to see why: sh fork/rebrand.sh"

step "Setting your defaults"
sh fork/defaults.sh || fail "setting the defaults failed. Run it by itself: sh fork/defaults.sh"

step "Proving it runs"
sh fork/verify.sh || fail "the app built but did not pass its own self-test. Its log is in ${TMPDIR:-/tmp}/$BUNDLE_ID-selftest/brain.log"

step "Opening $APP_NAME"
open "$APP" || fail "the app is built but macOS would not open it. Open it once by hand: $APP"

# 3. The model it runs on: Ollama on this Mac, no key, no rate limit.
MODEL="qwen3-vl:8b"
if curl -fsS --max-time 2 http://127.0.0.1:11434/api/tags >/dev/null 2>&1; then
  if curl -fsS --max-time 2 http://127.0.0.1:11434/api/tags | grep -q "${MODEL%%:*}"; then
    echo "    Ollama is running with a model pulled: SayLess has a brain."
  else
    echo "    Ollama is running, but $MODEL is not pulled yet. In Terminal: ollama pull $MODEL"
  fi
else
  echo "    Ollama is not running yet. Install it from https://ollama.com/download,"
  echo "    then in Terminal: ollama pull $MODEL"
fi

printf '\n%s is built and open.\n' "$APP_NAME"
echo "First run: macOS asks for Screen Recording and Accessibility. Turn both on for $APP_NAME,"
echo "then quit and open it again. After that the grants stay, because the app keeps one signature."
