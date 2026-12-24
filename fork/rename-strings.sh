#!/bin/sh
# Rename what a person reads from Freefall to SayLess, everywhere it is read.
#
# It edits the working tree, not the merge: upstream's files arrive untouched
# and this runs over them afterwards, so their releases keep merging cleanly.
# Run it after every merge, before the build:
#
#   sh fork/rename-strings.sh          rename (safe to run again)
#   sh fork/rename-strings.sh --check  report what is left, change nothing
#
# The rule is the word Freefall, in every text file a person can read: the
# Swift sources and tests, the app's plist, the Python brain's messages and
# docstrings, the docs, the scripts and the other clients. What must not change
# is listed in fork/rename-strings.tsv: the keychain service, the bundle and
# Application Support paths, the log path, the UserDefaults key, the module and
# product names and the code references. Renaming any of those breaks saved
# keys, updates, logs or the build.
#
# Left alone on purpose: LICENSE (upstream's copyright line has to survive),
# fork/ (this fork's own notes, which talk about upstream by name) and
# anything binary.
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

# Every text file a person can read. Binary files are skipped by content, not
# by name, so a new asset type never gets mangled.
SKIP_DIRS = {".git", "fork", "homebrew", "node_modules", ".venv", "__pycache__", ".pytest_cache",
             "dist", "build"}
SKIP_FILES = {"LICENSE"}
TEXT_SUFFIXES = {
    ".swift", ".py", ".md", ".sh", ".html", ".json", ".toml", ".yml", ".yaml", ".rs",
    ".plist", ".txt", ".ps1", ".cmd", ".css", ".js", ".mjs", ".ts", ".tsx", ".cfg", ".ini",
    ".strings", ".entitlements", ".env", ".example", ".wxs", ".wxi", ".desktop", ".xml",
    ".conf", ".service", ".spec", ".rb",
}
TEXT_NAMES = {"Makefile", "Dockerfile", "Procfile", ".env.example", "AppRun"}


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


def text_files():
    found = []
    for path in sorted(root.rglob("*")):
        if not path.is_file():
            continue
        parts = set(path.relative_to(root).parts[:-1])
        if parts & SKIP_DIRS or path.name in SKIP_FILES:
            continue
        if path.suffix.lower() not in TEXT_SUFFIXES and path.name not in TEXT_NAMES:
            continue
        try:
            if b"\0" in path.read_bytes()[:4096]:
                continue  # binary that happens to have a text suffix
        except OSError:
            continue
        found.append(path)
    return found


sources = text_files()
changed = []

for path in sources:
    text = path.read_text(encoding="utf-8", errors="strict")
    if path == PLIST:
        shielded = shield_executable(text)
        new, _ = rename(shielded, re.compile("Freefall"))
        new = new.replace(TOKEN, "Freefall")
    else:
        new, _ = rename(text, WORD)
    if new != text:
        changed.append(path)
        if not check_only:
            path.write_text(new, encoding="utf-8")

# The Dock icon. Upstream ships a menu-bar-only app: LSUIElement in the plist
# and .accessory at launch. This fork wants both, so the launch policy is
# switched here, in the source the build compiles, and rebrand.sh clears
# LSUIElement in the built bundle. Idempotent: a second run finds .regular.
MAIN = root / "app/Sources/FreefallApp/main.swift"
if MAIN.exists():
    text = MAIN.read_text(encoding="utf-8")
    new = text.replace("app.setActivationPolicy(.accessory)", "app.setActivationPolicy(.regular)")
    if new != text:
        if MAIN not in changed:
            changed.append(MAIN)
        if not check_only:
            MAIN.write_text(new, encoding="utf-8")

print(f"{len(changed)} file(s) {'would change' if check_only else 'changed'}")
for path in changed:
    print("  ", path)

left = []
for path in sources:
    text = path.read_text(encoding="utf-8", errors="strict")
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
