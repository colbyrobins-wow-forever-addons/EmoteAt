# Development and release workflow

## Purpose

Emote At adds an **Emote At** entry to player and friend right-click
menus that opens a clickable ring of emotes. Features are tested in game before
a release version is assigned.

## Development cycle

1. Make a focused change with regression tests for changed behavior.
2. Run the local checks and record what passed and what still needs the client.
3. Commit focused changes after checks pass.
4. Test in game through a junction from the client's
   `Interface/AddOns/EmoteAt` to this repository's `EmoteAt` folder, set
   up only when asked. `/reload` picks up edits; restart the client after adding
   files or changing the TOC. Remove the link only with
   `cmd /c rmdir "<client addon folder>"`.
5. Record each test session below with the base commit, `git status --short`,
   the checklist, and results.

## Local checks

```powershell
scripts/check.ps1
```

Runs `scripts/check.sh` in Docker (Ubuntu 24.04, as CI): luacheck, the Lua
tests in `tests/`, and the TOC file check.

## Release gate

Follow the release gate in `../WOW-ADDON-PRACTICES.md`. Assign a version, tag,
or build an archive only after in-game acceptance and a release request.
The CurseForge project ID (1834297) is in the TOC, and the `CF_API_TOKEN`
secret is set on https://github.com/colbyrobins-wow-forever-addons/EmoteAt.
Pushing a `v<version>` tag publishes through `.github/workflows/ci-release.yml`.

## 2026-11-28: 1.2.0 published

- Published 1.2.0 by pushing `main` and tag `v1.2.0` (commit `06404e9`).
  CI run 46208783325 passed, created the GitHub Release, and uploaded
  `EmoteAt-v1.2.0-forever.zip` (33 KB; the addon's 9 files including
  `Bindings.xml`) to CurseForge project 1834297 as game version 1.60.1,
  type Release ("Success!" in the log). Moderation, the CurseForge listing,
  and the project description (paste `release/curseforge-description.md`
  by hand) not yet checked. Released on the user's request without
  in-game confirmation.
- Release log entries moved to `docs/development-history.md`.
- Still pending in game, carried forward:
  - 1.2.0: the action bar button (macro creation, the
    `Spell_Shadow_SoothingKiss` icon, dragging from the settings window,
    centred toggle, mouse-down action buttons), the Key Bindings entry, the
    Wheel key box (recording, right-click clear, surviving `/reload` and
    relog, the "It was ..." message), target-frame placement at different
    UI scales, and use with Controller Forever.
  - Everything carried forward from 1.1.0 (see its published entry in
    `docs/development-history.md`).
