# Development and release workflow

## Purpose

Emote Wheel adds an **Emote Wheel** entry to player and friend right-click
menus that opens a clickable ring of emotes. Features are tested in game before
a release version is assigned.

## Development cycle

1. Make a focused change with regression tests for changed behavior.
2. Run the local checks and record what passed and what still needs the client.
3. Commit focused changes after checks pass.
4. Test in game through a junction from the client's
   `Interface/AddOns/EmoteWheel` to this repository's `EmoteWheel` folder, set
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

## 2026-11-26: Release preparation 1.0.0

- Renamed the addon from Emote Wheel to **Emote At** to match the CurseForge
  project: folder and TOC `EmoteAt`, menu entry and title "Emote At",
  commands `/ea` and `/emoteat` (`/ew` clashed with Radial Emote Wheel),
  saved settings `EmoteAtDB` (the old `EmoteWheelDB` held only defaults and
  is not migrated), wheel frame `EmoteAtFrame`. The in-game test link moved
  to the new folder.
- The user accepted the latest look in game (no backdrop, no center disc or
  text, smaller buttons) and asked to release. The rename itself is not yet
  confirmed in game; behavior is otherwise unchanged from the accepted build.
- Version 1.0.0: TOC, `EmoteAt/CHANGELOG.md`, READMEs,
  `release/changelog-1.0.0.md`, `release/curseforge-description.md`, and
  `release/UPLOAD-GUIDE.md`.
- Local: luacheck clean; both Lua suites and the TOC check pass via
  `scripts/check.ps1`.

## 2026-11-26: No center text

- At the user's request, removed the center caption and name. The wheel is
  now only the emote buttons and the hover pointer. Class-color lookup, which
  only fed the center name, was removed with it.
- Local: luacheck clean; both Lua suites pass via `scripts/check.ps1`.
- In game: pending.
- No version change.

## 2026-11-26: No center disc, smaller buttons

- At the user's request, removed the center disc; the "Emote at" caption and
  name (or hovered emote) still float in the middle. Buttons shrink from 62 to
  52 pixels across (58 when hovered), on a ring of radius 108 instead of 122.
- Local: luacheck clean; both Lua suites pass via `scripts/check.ps1`.
- In game: pending. Check that the longest labels (Applaud, Salute) fit.
- No version change.

## 2026-11-26: Wheel without a backdrop

- At the user's request, removed the large background disc and its rings: the
  buttons and the center display float on their own. Clicks in the gaps
  between buttons now close the wheel, like clicks outside it.
- Local: luacheck clean; both Lua suites pass via `scripts/check.ps1`.
- In game: pending.
- No version change.

## 2026-11-26: Wheel visual redesign

- Restyled in the modern game interface look: metallic gold gradient trim on
  every button and on the wheel's rim, dark bronze fills, a soft gold glow and
  smooth grow on hover, a gold pointer line from the center to the hovered
  emote, and a fade-and-zoom on open with the game's menu sounds. The center
  shows "Emote at" plus the target's name in their class color, and switches
  to the hovered emote and its command. Hover tooltips removed.
- Drawn only from masked solid textures (`TempPortraitAlphaMask`), gradients,
  lines, and game fonts; no art files or atlases. Gradients, lines, and
  animations fall back to plain drawing if the client lacks them.
- Local: luacheck clean; both Lua suites pass via `scripts/check.ps1`.
- In game: pending. Check that circles are round with smooth edges, the
  gradient direction (bright gold on top), the glow strength, the open
  animation, the pointer position, class colors on targets, text fit in each
  slot, and the sounds.
- No version change.

## 2026-11-26: Shift + right-click fix for unit frames and the world

- In game (user report, commit `1420cae`): Shift + right-click on the target
  frame and on a player in the world did nothing, with no menu and no wheel.
  The plain menu entry worked. With Shift held, the client opens no menu
  there, so the menu hook never ran.
- Fix: watch `GLOBAL_MOUSE_UP`. On a Shift + right-click release, the wheel
  opens for the player under the cursor (`mouseover`, for clicks on
  WorldFrame) or the unit frame's unit. It opens one frame later so the
  release cannot close it. Players only. The menu path stays for menus that
  still open with Shift held (friends list, chat).
- Local: luacheck clean; both Lua suites pass via `scripts/check.ps1`.
- In game (user report, commit `7309633`): Shift + right-click opens the wheel
  on same-faction players. NPCs do not open it, as designed. Enemy players not
  tried yet.
- Still pending: enemy players, party/raid frames, friends list, chat names,
  camera turning, and the other cases below.
- Original checklist: retest on the target frame, world players, party/raid
  frames, the friends list, and chat names. Also check that `GLOBAL_MOUSE_UP`
  fires on this client after a right-click in the world, and that Shift +
  right-click camera turning does not open the wheel.
- No version change.

## 2026-11-26: Shift + right-click shortcut

- Holding Shift while right-clicking a player or friend closes the menu on the
  next frame and opens the wheel instead (`Menu.GetManager():CloseMenus()`).
  On by default; `/ew shift on|off` toggles it and is saved.
- Local: luacheck clean; both Lua suites pass via `scripts/check.ps1`.
- In game: pending. To verify: the menu closes cleanly and how briefly it
  flashes; the wheel opens at the cursor; Shift + right-click on friends list,
  chat names, and unit frames; `/ew shift off` restores the normal menu and
  persists after `/reload`; no clash with click-casting addons.
- No version change.

## 2026-11-26: Test session setup

- Junction created: `C:/Program Files (x86)/World of Warcraft/_forever_/Interface/AddOns/EmoteWheel`
  -> this repository's `EmoteWheel` folder. No folder existed there, so no
  backup was needed. All 6 files read through the link match the source
  (SHA-256).
- Base commit `a7c5589`, no uncommitted addon changes.
- The client was running when the link was made; a full restart is needed
  before the addon loads.
- Checklist: see the initial entry below. In-game acceptance pending.

## 2026-11-26: Initial Emote Wheel

- Right-click menu entry (target, focus, party, raid, world players, chat,
  friends incl. offline and Battle.net, guild, communities, recent allies)
  opens a 12-emote wheel at the cursor. Click performs `DoEmote` at the player:
  the unit while it is still the same player, otherwise the name. Escape,
  right-click, or clicking outside closes it. `/ew` opens it for the target;
  `/ew list|set|add|remove|reset` customize slots (4 to 16).
- Local: luacheck clean; `emote_logic_test.lua` and `addon_wiring_test.lua`
  pass in Docker via `scripts/check.ps1`.
- In game: pending. To verify: the entry appears on each menu type and not on
  your own; round buttons render (mask texture) and the wheel stays on screen
  near edges; emotes name a nearby friend picked from the friends list; the
  Battle.net friend menu tag (`MENU_UNIT_BN_FRIEND`) exists on this client;
  emotes work in combat and in instances; slot changes persist after `/reload`.
- No version change; nothing released. No test link set up.
