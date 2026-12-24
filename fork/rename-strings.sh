#!/bin/sh
# Rename what a person reads from Freefall to SayLess, in the app only.
#
# It edits the working tree, not the merge: upstream's files arrive untouched
# and this runs over them afterwards, so their releases keep merging cleanly.
# Run it after every merge, before the build:
#
#   sh fork/rename-strings.sh          rename (safe to run again)
#   sh fork/rename-strings.sh --check  report what is left, change nothing
#
# The rule is the word Freefall, in Swift sources and in the app's plist. What
# must not change is listed in fork/rename-strings.tsv: the keychain service,
# the bundle and Application Support paths, the log path, the UserDefaults key
# and the code references. Renaming any of those breaks saved keys, updates or
# logs.
set -eu
cd "$(dirname "$0")/.."

python3 - "$@" <<'PY'
import pathlib, re, sys

check_only = "--check" in sys.argv[1:]
root = pathlib.Path(".")

# The protections: a pattern that must survive, and why.
protect = []
for line in (root / "fork/rename-strings.tsv").read_text().splitlines():
    if not line.strip() or line.lstrip().startswith("#"):
        continue
    pat, _, why = line.partition("\t")
    regex = pat[3:] if pat.startswith("re:") else re.escape(pat)
    protect.append((re.compile(regex), why.strip()))

WORD = re.compile(r"\bFreefall\b")
PLIST = root / "app/Resources/Freefall-Info.plist"
TOKEN = "KEEPTHESEBYTES"  # stands in for the bundle's executable name

def overlaps(text, start, end):
    for pat, why in protect:
        for m in pat.finditer(text):
            if m.start() < end and start < m.end():
                return why
    return None

def rename(text, pattern):
    out, last, skipped = [], 0, []
    for m in pattern.finditer(text):
        why = overlaps(text, m.start(), m.end())
        if why:
            skipped.append((text[max(0, m.start() - 25):m.end() + 25].strip(), why))
            continue
        out.append(text[last:m.start()])
        out.append("SayLess")
        last = m.end()
    out.append(text[last:])
    return "".join(out), skipped

def shield_executable(text):
    """The value of CFBundleExecutable has to stay Freefall: it names the binary
    the build produces. Hide it from the rename instead of special-casing it."""
    out, hide = [], False
    for line in text.splitlines(keepends=True):
        if "<key>CFBundleExecutable</key>" in line:
            hide = True
            out.append(line)
            continue
        if hide:
            hide = False
            out.append(line.replace("Freefall", TOKEN))
            continue
        out.append(line)
    return "".join(out)

sources = sorted(root.glob("app/Sources/**/*.swift")) + sorted(root.glob("app/Tests/**/*.swift"))
changed = []

for path in sources:
    text = path.read_text()
    new, _ = rename(text, WORD)
    if new != text:
        changed.append(path)
        if not check_only:
            path.write_text(new)

if PLIST.exists():
    text = PLIST.read_text()
    shielded = shield_executable(text)
    new, _ = rename(shielded, re.compile("Freefall"))
    if new != shielded:
        changed.append(PLIST)
        if not check_only:
            PLIST.write_text(new.replace(TOKEN, "Freefall"))

print(f"{len(changed)} file(s) {'would change' if check_only else 'changed'}")
for path in changed:
    print("  ", path)

left = []
for path in sources + ([PLIST] if PLIST.exists() else []):
    text = path.read_text()
    if path == PLIST:
        text = shield_executable(text)
    for i, line in enumerate(text.splitlines(), 1):
        for m in WORD.finditer(line):
            if not overlaps(line, m.start(), m.end()):
                left.append(f"{path}:{i}: {line.strip()[:110]}")

if left:
    print("still to rename:")
    for entry in left:
        print("  ", entry)
else:
    print("nothing left to rename outside the protected patterns")
PY
