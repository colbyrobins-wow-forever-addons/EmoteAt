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

## 2026-11-28: 1.2.0 release preparation

- User asked to release after being told nothing in 1.2.0 has been tried in
  game. Recorded as release authorization, not in-game confirmation. All
  items in the entries below remain pending in game, as do those carried
  forward from 1.1.0.
- Version 1.2.0 (minor: new features). Updated the TOC version and notes,
  `EmoteAt/CHANGELOG.md`, root README, `release/changelog-1.2.0.md`,
  `release/curseforge-description.md`, and `release/UPLOAD-GUIDE.md`.
- Runtime files match commit `cdf91ef` apart from the TOC version and notes.

## 2026-11-28: Wheel key and target-frame placement

- Requested after the action bar button: a configurable key (e.g. R) that
  opens the wheel for the target, and the wheel opening on the target frame
  whenever it is for the current target, by any method.
- The wheel key sets the `EMOTEAT_OPEN` binding with `SetBinding` and
  `SaveBindings(GetCurrentBindingSet())`, clearing the binding's old key. It
  replaces the key's existing action (and says which), refuses the custom
  right-click key, and refuses in combat. The hold-and-right-click shortcut
  still refuses bound keys, so the two can't collide.
- Placement uses Blizzard's `TargetFrame` only. With a unit frame addon that
  hides it, the wheel falls back to the cursor or screen centre.
- Local checks passed in Docker (luacheck, both test suites, TOC check).
- Pending in game: the Wheel key box below the action bar button (layout,
  recording, right-click clear), the binding surviving `/reload` and a
  relog, which binding set it saves to, the "It was ..." message for a
  bound key such as R, and the wheel's position on the target frame at
  different UI scales and frame positions.
- No version change.

## 2026-11-28: Test session, action bar button

- Base commit `2865de5`; `git status --short` clean. The client junction
  already pointed at this repository's `EmoteAt` folder, so no link was
  created and no backup was needed. The client was running: restart it (not
  just `/reload`) so it loads the new `Bindings.xml`.
- Checklist:
  - `/ea config`: the Action bar button icon and hint below the preview, not
    clipped; dragging and clicking the icon put the macro on the cursor.
  - `/ea button`: creates the "Emote At" general macro with its icon; a second
    use reuses it; refused in combat.
  - The bar button opens the wheel at screen centre for the target, and a
    second press closes it; emotes still go to the target.
  - With the Action Button Use Key Down option on, a mouse click on the bar
    button leaves the wheel open.
  - Key Bindings > Emote At lists the binding; a bound key toggles the wheel.
  - Controller Forever: the button on a controller page, trigger paging, and
    reaching the wheel with its cursor.
- In-game acceptance pending.

## 2026-11-28: Action bar button and key binding

- Requested by controller players (Controller Forever and similar), who map
  controller buttons and trigger pages to action bars. Addons can't add a new
  kind of bar action, so the button is a general macro "Emote At" running
  `/ea open`, created on demand (`/ea button` or the icon in `/ea config`)
  and put on the cursor. Plus a Key Bindings entry (`Bindings.xml`).
- `/ea open` toggles, and opens the wheel at screen centre; `/ea` and the
  right-click paths still open at the cursor.
- The click-outside catcher now only closes on a click that is pressed after
  the wheel opens, so an action button that fires on mouse down (the
  ActionButtonUseKeyDown setting) doesn't close the wheel on release.
- Local checks passed in Docker (luacheck, both test suites, TOC check).
- Pending in game: macro creation and the icon name
  `Spell_Shadow_SoothingKiss` on this client, dragging from the settings
  window (Options panel and standalone), the hint text fitting beside the
  icon, the Key Bindings entry and its header, centred opening, the second
  press closing, mouse-down action buttons, and use with Controller Forever
  (cursor while the wheel is open; picking an emote still needs the cursor).
- No version change.

## 2026-11-28: 1.1.0 published

- Published 1.1.0 by pushing tag `v1.1.0` (commit `ec45f09`). CI run
  46167111485 passed, created the GitHub Release, and uploaded
  `EmoteAt-v1.1.0-forever.zip` (28 KB; only the addon's 8 files, no
  `assets/`) to CurseForge project 1834297 as game version 1.60.1, type
  Release ("Success!" in the log). Moderation and the CurseForge listing not
  yet checked. Released on the user's request without in-game confirmation
  of most features.
- Release log entries moved to `docs/development-history.md`.
- Still pending in game, carried forward:
  - Settings window: layout at width 568 in the Options area (preview box
    not clipped), shortcut choices row, Custom key box (records only after
    a click; keys, combinations, mouse buttons; bound keys refused, which
    depends on `GetBindingAction`), design dropdown with headings, scroll,
    and arrows, slot move arrows (scroll-arrow templates), and the preview.
  - Shortcut: Ctrl, Alt, and custom keys/combinations on world players,
    unit frames, the friends list, and chat names.
  - All 26 designs, especially Diamond (texture rotation), Pie Menu (wedge
    fill), Sci-fi HUD and Steampunk (spinning outlines, frame rate), Class
    Color, and dark-text designs; 16 slots fit.
  - From 1.0.0: enemy players, party/raid frames, Shift + right-click on the
    friends list and chat names, Shift + right-drag camera turning, combat
    and instances, the Battle.net friend menu.
