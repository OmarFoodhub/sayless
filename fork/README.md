# This is your copy of Freefall

## Quickstart

```sh
git clone https://github.com/OmarFoodhub/sayless
cd sayless && sh fork/install.sh
ollama pull qwen3-vl:8b
```

That is the whole install. The script checks what the Mac needs, renames what a
person reads, builds, signs, self-tests and opens the app; the third line gives
it a local model, so there is no key and no rate limit. Nothing below is needed
for a first run.

Freefall is MIT licensed: this fork keeps their copyright line in `LICENSE` and
adds nothing else to it. Everything here is built from upstream
`walidboulanouar/freefall` plus the thin layer below.

## What differs from upstream

Only these, and nothing in their code except one line:

| Change | Where | Why |
| --- | --- | --- |
| Name, bundle id, icon | `fork/branding.env`, applied by `fork/rebrand.sh` after the build | Your copy is yours: its own name in Finder and the Dock, its own settings, its own permission grants |
| The update feed | `src/freefall/update.py` line 45, `FEED_REPO` | Otherwise "Check for Updates" would download the official build and install it over yours |
| Your defaults | `fork/defaults.sh` | Starts on the provider you actually use |

Everything else is upstream's, untouched in the merge: the text a person reads
is renamed by `fork/rename-strings.sh` after the merge, in the working tree, so
their files still arrive clean. A few strings keep the word Freefall on purpose,
because they name real things rather than the app: the keychain service
`ai.freefall.app` where his model keys live, `~/Library/Application Support/Freefall`
and `~/Library/Logs/Freefall`, the `.app` names the updater and installer use,
the `Freefall.dmg` the two on-device-speech messages mention, and the code
references (`Freefall.version`, `Freefall.eventTag`).

## What that one command runs

`sh fork/install.sh` does exactly this, and stops at the first failure with one
sentence saying what to do about it:

```sh
sh fork/rename-strings.sh   # what a person reads becomes SayLess
make app                    # their build, unchanged
sh fork/rebrand.sh          # name, icon, bundle id, Dock icon, stable signature
sh fork/defaults.sh         # your provider
sh fork/verify.sh           # the app's own self-test
open "app/build/SayLess.app"
```

Run them by hand only when you want to see each step. `make app` needs the
Command Line Tools (`xcode-select --install`) and Python 3.11 or newer; it
writes its Python brain into `.venv/` inside the folder and a pointer to it in
`~/Library/Application Support/Freefall/brain.json`. For keeping up with their
releases afterwards, `sh fork/update.sh` does the same sequence around a merge.

## Running on a local model

This copy starts on a model on this Mac when one is there: no key, no rate
limit, nothing sent to a company. The model server is Ollama, which SayLess
never starts itself, so set it up once:

- Install Ollama from <https://ollama.com/download>.
- In Terminal: `ollama pull qwen3-vl:8b`

With that pulled, Settings > Models shows Local and `qwen3-vl:8b`, and the
brain starts on it. If Ollama is not answering, Settings > Models says so and
names those same two commands instead of showing a connection error, and the
brain's own error says the same thing.

`qwen3-vl:8b` is the vision model, which is what a screen agent needs. A text
model such as `qwen3:8b` cannot see the screen, so it is never picked for you:
pull it if you like, but pick `qwen3-vl:8b` for SayLess.

Every hosted provider is still there and still selectable in Settings > Models;
choosing one makes this copy behave exactly like upstream.

## Keeping up with their releases

```sh
sh fork/update.sh           # latest upstream main
sh fork/update.sh v0.3.2    # a named release tag
```

That undoes the last rename, fetches upstream, merges it, redoes the rename,
rebuilds, rebrands and runs the self-test. The rename is a working-tree edit
that touches a few hundred files, so `git status` looks busy after it runs:
that is expected, and it is why a plain `git pull` needs `git checkout -- .`
first. A merge conflict means they touched something you changed, which here
is at most that one line in `update.py`: take their version and put
`FEED_REPO` back.

## The files

- `install.sh` - the one command from a clean clone: checks, renames, builds,
  signs, self-tests and opens the app. Safe to run again.
- `branding.env` - the name, bundle id, monogram and default provider. One place.
- `rebrand.sh` - turns `app/build/Freefall.app` into your copy. Works on the
  built bundle, so it never edits upstream files. It also clears `LSUIElement`
  so the app shows in the Dock; `rename-strings.sh` switches the launch policy
  to `.regular` for the same reason. The menu-bar icon stays either way, and
  clicking the Dock icon opens the command box. It also removes the stock
  `Freefall.app` from `app/build` once the copy is made, so there is only one
  app there to open. It signs with the same local identity `make app` used, so
  the Screen Recording and Accessibility grants survive rebuilds; ad-hoc only
  when that identity is not on the Mac, and it says which it did.
- `rename-strings.sh` and `rename-strings.tsv` - the text rebrand. The script
  turns every `Freefall` a person reads into `SayLess`: the Swift sources and
  tests, the app's plist, the Python brain's messages and docstrings, the docs,
  the scripts and the other clients. The tsv lists what must not change and
  why. Safe to run again, and it reports anything it could not rename after a
  merge.
- `icon/app-icon-1024.png` - the app icon, used as is: `rebrand.sh` cuts every
  size macOS wants out of it with `sips` and `iconutil`.
- `make_icon.swift` - fallback icon, drawn from the monogram in `branding.env`,
  used only if the PNG above is missing.
- `defaults.sh` - writes your defaults for your bundle id.
- `verify.sh` - the app's own `--self-test`: onboarding to the Demo model and a
  dry run, in a throwaway settings suite, with no permission asked.
- `update.sh` - the routine above.

## Two things to know

- The official Freefall and this copy share the keychain entries (service
  `ai.freefall.app`) and the brain pointer in Application Support. Build one,
  and the other uses the same brain. If you want them fully separate, say so:
  it is two small edits.
- This copy is not signed with an Apple Developer ID. The first launch needs
  System Settings > Privacy & Security > "Open Anyway", and each rebuild asks
  for Screen Recording and Microphone again unless you build with
  `make app` (which signs with a local identity that survives rebuilds).
