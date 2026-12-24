# This is your copy of Freefall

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

Everything else, including every "Freefall" string inside the app, the menu bar
labels and the onboarding text, is upstream's and stays as it is. That is what
keeps their releases merging cleanly. Change the in-app text and every release
becomes a conflict to settle by hand.

## First build

```sh
git clone https://github.com/OmarFoodhub/sayless
cd sayless
git remote add upstream https://github.com/walidboulanouar/freefall 2>/dev/null || git remote set-url upstream https://github.com/walidboulanouar/freefall
make app                    # their build, unchanged
sh fork/rebrand.sh          # name, icon, bundle id, re-sign
sh fork/defaults.sh         # your provider
sh fork/verify.sh           # proves it runs
open "app/build/SayLess.app"
```

`make app` needs the Command Line Tools (`xcode-select --install`) and Python
3.11 or newer. It writes its Python brain into `.venv/` inside the folder and a
pointer to it in `~/Library/Application Support/Freefall/brain.json`.

## Keeping up with their releases

```sh
sh fork/update.sh           # latest upstream main
sh fork/update.sh v0.3.2    # a named release tag
```

That fetches upstream, merges it, rebuilds, rebrands and runs the self-test. A
merge conflict means they touched something you changed, which here is at most
that one line in `update.py`: take their version and put `FEED_REPO` back.

## The files

- `branding.env` - the name, bundle id, monogram and default provider. One place.
- `rebrand.sh` - turns `app/build/Freefall.app` into your copy. Works on the
  built bundle, so it never edits upstream files.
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
