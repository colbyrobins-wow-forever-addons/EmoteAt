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

## 2026-11-26: 1.0.0 published; packaging fix

- Published 1.0.0 by pushing tag `v1.0.0` (commit `646f180`). CI run
  45945299937 passed, created the GitHub Release, and uploaded
  `EmoteAt-v1.0.0-forever.zip` to CurseForge project 1834297 as game version
  1.60.1, type Release ("Success!" in the log). Moderation and the file's
  listing on CurseForge not yet checked.
- Problem found in the published ZIP: it also contains `assets/` (the logo
  files and the user's in-game screenshot `assets/EmoteWheel.png`, about
  1.1 MB), because `.pkgmeta` did not ignore `assets`. The addon works; the
  files are unused. Fixed for future packages by adding `assets` to the
  `.pkgmeta` ignore list. A 1.0.1 repackage is up to the user.
- Release log entries moved to `docs/development-history.md`.
- Still pending in game, carried forward: the rename (menu entry "Emote At",
  `/ea`, after a client restart), enemy players, party/raid frames, Shift +
  right-click on the friends list and chat names, Shift + right-drag camera
  turning, combat and instances, and the Battle.net friend menu.

## 2026-11-27: choosable shortcut key (unreleased)

- `/ea key shift|ctrl|alt|off` picks the key held with right-click to open
  the wheel. Saved as `openKey`; 1.0.0's `shiftOpen = false` becomes `OFF`.
  `/ea shift on|off` still works. Both shortcut paths (the menu hook and
  `GLOBAL_MOUSE_UP`) share one deferred open, so a click seen by both opens
  one wheel.
- Local checks pass (luacheck, both test suites, TOC check).
- In game, to test: `/ea key ctrl` and `/ea key alt` on a world player, the
  target frame, the friends list, and a chat name. Unknown: whether Ctrl or
  Alt + right-click opens a menu there (if it does, the wheel should replace
  it). Also confirm Shift then does nothing, `/ea key off`, and that the
  setting survives `/reload`.

## 2026-11-27: settings window (unreleased)

- New `Settings.lua` (added to the TOC; restart the client to load it). A
  canvas panel registered under Options > AddOns > Emote At, opened by
  `/ea config` (also `options`, `settings`), following the pattern
  PallySealCooldowns and EverXP use on this client. A standalone movable
  window is the fallback when the client has no AddOns options list.
- Contents: Shift / Ctrl / Alt / Off key choice; one input box per slot (two
  columns of 8), saved on Enter or leaving the box, Escape puts the old
  emote back; Add slot, Remove last, Reset emotes. Editing closes an open
  wheel. Slash commands refresh an open window. Not opened in combat.
- `RunCommand` now returns `"wheel"` or `"settings"` as its action.
- Local checks pass (luacheck on 4 files, both test suites, TOC check).
- In game, to test: the panel appears under AddOns and `/ea config` opens it;
  layout fits (boxes, slot numbers, buttons, hint wrapping); typing in a box
  and pressing Enter or clicking away saves, Escape reverts; key choice and
  slot changes take effect on the next wheel and survive `/reload`.

## 2026-11-27: any key as the shortcut (unreleased)

- `openKey = "CUSTOM"` with `customKey` (an `IsKeyDown` name: single
  characters, F1-F24, NUMPAD0-9 and named numpad keys, SPACE, TAB, arrows and
  similar, BUTTON3-BUTTON31). Escape and mouse buttons 1-2 are refused.
  `/ea key <key>` sets it; Shift/Ctrl/Alt names (including LSHIFT etc.) pick
  the modifier choices. `IsKeyDown` exists on this client (the installed
  WhatsTraining addon uses it); calls are pcall-guarded and a client without
  it never opens on a custom key.
- Settings window: an **Other key** choice and a record button. Clicking the
  button takes the keyboard (input not passed to the game) until a key or an
  extra mouse button is pressed; Escape or right-click cancels; closing the
  window stops recording.
- Known trade-off: a non-modifier key still performs its own binding while
  held. The hint says to pick one not used for moving.
- Local checks pass.
- In game, to test: record a key in the window (letter, F-key, mouse button
  4/5) and confirm the key isn't sent to the game while recording; hold it
  and right-click a world player, the target frame, the friends list, and a
  chat name; confirm Shift no longer opens the wheel; `/reload` keeps it.

## 2026-11-27: Other key must be selected; bound keys refused (unreleased)

- The record button is enabled only while **Other key** is the chosen
  shortcut. Selecting Other key no longer starts recording by itself; with
  no key set yet the button reads "Set key" and the shortcut does nothing
  until one is set (`openKey = "CUSTOM"`, `customKey = nil` is now kept).
  Choosing another option stops recording. Shift/Ctrl/Alt presses are
  ignored while recording.
- A key with a binding is refused, in the window (red note under the button,
  plus chat) and by `/ea key <key>`. Uses `GetBindingAction(key, true)` so
  addon override bindings count, and shows the `BINDING_NAME_*` text when
  there is one. Without `GetBindingAction` no check is made. Bindings made
  after the key is chosen are not re-checked.
- Local checks pass.
- In game, to test: the button is greyed out until Other key is selected;
  pressing W (or 1) is refused with "already bound to ..."; an unbound key or
  mouse button 4/5 is accepted; `GetBindingAction` works on this client (if
  bound keys are accepted, it doesn't).

## 2026-11-27: modifier combinations for Other key (unreleased)

- `customKey` may carry modifiers in binding form: `SHIFT-G`,
  `CTRL-SHIFT-F5` (order ALT, CTRL, SHIFT; `SHIFT--` is Shift + minus).
  `/ea key shift+g` (or `shift-g`) sets one; recording in the window adds
  the modifiers held when the key is pressed. Shown as "Ctrl+Shift+G".
- Detection requires an exact modifier match, like Key Bindings: Shift+G
  does not fire on G alone or on Ctrl+Shift+G. The binding check looks up
  the full combination, so Ctrl+W is allowed even though W is bound.
- The window's note grew to three lines; the emotes section moved down 16px
  and the record button widened to 140px.
- Local checks pass.
- In game, to test: record Shift+G and Ctrl+Shift+a key; hold the
  combination and right-click a world player and the target frame; confirm
  G alone does nothing; a bound combination (Shift+L, quest log, if still
  default) is refused.

## 2026-11-27: one-box shortcut setting (unreleased)

- User feedback: the shortcut setting was clunky (five checkboxes, a
  separate record button, a three-line note). Replaced with one key box like
  Key Bindings, plus **Default** (Shift) and **Off** buttons and a one-line
  status note.
- Click the box, then press: a modifier pressed and released alone picks
  Shift/Ctrl/Alt (`OnKeyUp`); a key or mouse button pressed while modifiers
  are held makes a combination; Escape or right-click cancels; closing the
  window stops recording. The box lights while recording. The note shows
  "Saved. Hold X and right-click a player." in green, binding refusals in
  red (message shortened to fit two lines), and resets when the window
  reopens.
- Window height 536 -> 484.
- Local checks pass.
- In game, to test: the layout (box, Default, Off on one row; note fits);
  press and release Shift, Ctrl, Alt alone; G; Shift+G; mouse button 4;
  a bound key (W) shows the red note; Default and Off; Escape cancels.
  Unknown: whether the box receives `OnKeyUp` for modifiers on this client
  (if Shift alone never saves, it doesn't).

## 2026-11-28: shortcut choices back; key box records only when clicked

- In-game report: with the settings window open, pressing any key tried to
  set it as the shortcut. Cause: `SetScript("OnKeyDown", ...)` turns a
  frame's keyboard input on, so the key box (given its handler at creation,
  which also didn't check `capturing`) caught every key. Fixed: the box gets
  its `OnKeyDown` handler only in `StartCapture` and loses it in
  `StopCapture`, and the handler checks `capturing`. Regression test: the
  box has no key handler and ignores keys until clicked, and after recording.
- User request: Shift / Ctrl / Alt / Custom / Off choices are back (one row
  of checkboxes, positioned individually to fit), with a **Custom key** box
  below. The box is enabled only while Custom is chosen and records only
  after a left-click on it. Choosing Custom does not start recording.
  Modifiers alone are ignored while recording (they have their own
  choices); held with a key or mouse button they make a combination.
  Default and Off buttons and the release-a-modifier (`OnKeyUp`) path are
  removed.
- Window height 484 -> 516.
- Local checks pass.
- In game, to test: open the window and type; nothing changes. Shift, Ctrl,
  Alt, Off each one click. Custom, then click the box, then G / Shift+G /
  mouse button 4; W is refused in red; Escape cancels; the five choices fit
  on one row without overlapping.

## 2026-11-28: wheel designs (unreleased)

- New `Styles.lua` (data only, first in the TOC; restart the client to load
  it): `addon.WHEEL_STYLES`, ten designs over `STYLE_DEFAULT` (sizes, shape,
  trim/fill/hover gradients, glow, text colors, pointer, optional backdrop).
  All original color and shape choices, drawn from WHITE8x8 masked textures.
- Saved as `wheelStyle` (default and fallback "gold"). `/ea style` lists,
  `/ea style <name|number>` sets. Settings window: "Wheel design" row with
  < name (n of 10) > and Preview. Preview opens the wheel at screen center
  and its emotes only close it.
- `Wheel.lua` restyles on every open: sizes, gradients, round/square by
  adding or removing each texture's mask, glow color, backdrop discs,
  pointer color.
- Found by the new tests: with 13-16 slots the buttons overlapped (gold at
  16 slots had 42 px between centers for 52 px buttons). `RingRadius`
  widens the ring to keep half the hover growth between neighbors; 12-slot
  gold keeps radius 108.
- Window height 516 -> 574.
- Local checks pass.
- In game, to test: step through all ten designs with Preview; the square
  Tiles design draws square (mask removal works); Halo's backdrop; Shadow's
  thin trim is visible; 16 slots (`/ea add` x4) no overlap and fits on
  screen; the design survives `/reload`.

## 2026-11-28: design dropdown (unreleased)

- User request: choose the wheel design from a dropdown list instead of
  < > arrows. `Dropdown()` in `Settings.lua` follows EverXP's approach on
  this client: `WowStyle1DropdownTemplate` with radio entries when
  `MenuUtil` exists, else the classic `UIDropDownMenuTemplate`, else a
  button that cycles (right-click goes back). Preview stays beside it.
- Local checks pass (tests cover the modern dropdown path).
- In game, to test: the dropdown opens and lists all ten designs with the
  current one checked; picking one updates the label; Preview shows it;
  the dropdown lines up with the Preview button.

## 2026-11-28: always-on preview in the settings window (unreleased)

- User request: a smaller preview to the right of the Preview button that
  stays while options change. `Wheel.lua` now draws "rings" (frame,
  buttons, pointer, backdrop discs); the main wheel is one, and
  `addon.CreateMiniWheel(parent, size)` makes another whose buttons ignore
  the mouse. `:Update(emotes)` redraws it in the current design with slot 1
  shown hovered, scaled with `SetScale` so the whole ring fits the box.
  Updating it restores the design an open wheel is drawing with.
- Settings: a 180 x 180 dark box with a thin edge and a "Preview" label,
  anchored 16 px right of the Preview button, redrawn by `RefreshSettings`
  (design changes, emote edits, slot count, slash commands). Window width
  380 -> 580 so the box sits inside it.
- Local checks pass.
- In game, to test: the box sits right of the Preview button inside the
  options area (not clipped or overlapping); it changes as you pick
  designs in the dropdown and edit slots; it never takes clicks; the
  full-size Preview still works.

## 2026-11-28: Preview button removed (unreleased)

- User request: the always-on preview box makes the Preview button
  unnecessary. Removed the button and the wheel's full-size preview mode
  (`ShowWheel` no longer takes options). The box now sits at a fixed spot
  in the right-hand column (x 372), centered on the design row, clear of
  the left-hand controls. Window width 580 -> 568.
- Local checks pass.
- In game, to test: the box's position next to the design dropdown, not
  clipped by the options area.

## 2026-11-28: sixteen more designs (unreleased)

- User request: implement every suggested design and feature. 26 designs
  in `Styles.lua`, grouped (`STYLE_GROUPS`: Originals, Classic WoW, Other
  genres). All original color and shape choices; no game art.
- New style fields and drawing in `Wheel.lua`:
  - `shape = "diamond"`: square textures with `SetRotation(pi/4)`;
    `StyleFootprint` (slot x sqrt 2) spaces the ring and sizes the frame.
  - `hub`: center disc in trim/fill colors (`"inner"` fills a pie's middle).
  - `outlines`: circles of 64 line segments, optionally dashed and spinning
    (`spin` deg/s, moved in OnUpdate on the main wheel; the preview is still).
  - `pulse`: hovered glow alpha oscillates.
  - `pie`: backdrop plate, radial separator lines, label-only buttons, and a
    hovered wedge filled with arcs of short thick lines (an approximation;
    the client has no wedge shape).
  - `classColor`: trim/fill/glow/pointer derived from `UnitClass("player")`
    via `C_ClassColor.GetClassColor` or `RAID_CLASS_COLORS`; falls back to
    the gold defaults if neither works.
  - `font`, `shadow`: label font object and shadow per design.
- Dropdown: group headings (`CreateTitle` / classic `isTitle`) and scroll
  mode for the longer list.
- Local checks pass. Tests cover sizes with outlines and footprints,
  diamond rotation, pie separators and wedge, spinning outlines, pulse,
  class color and its fallback, and dropdown headings.
- In game, to test: every design in the list, especially Diamond (rotation
  with no mask), Pie Menu (wedge looks clean, separators line up), Sci-fi
  HUD and Steampunk (spinning dashes, frame rate), Class Color on two
  classes, Parchment/Comic/Minimal Flat dark text readable, fonts on
  Retro Pixel and Comic fit inside buttons, and the dropdown's headings and
  scrolling.

## 2026-11-28: arrows beside the design list (unreleased)

- User request: < and > buttons to step quickly through the designs.
  Layout `[<] [list] [>]` (26 px arrows at x 16 and 234, list at x 48,
  180 wide). They call `StepStyle`, which follows `WHEEL_STYLES` order (the
  same order as the grouped list) and wraps around.
- Local checks pass.
- In game, to test: the arrows line up with the list, step one design at a
  time with the list label and preview following, and wrap at both ends.

## 2026-11-28: move emote slots (unreleased)

- User request (made while asking for a release, which is on hold until
  this is in): let players reorder the wheel. `MoveSlot(db, from, to)`
  moves an entry and shifts the ones between; labels move with it.
  `/ea move <slot> up|down|<new slot>`.
- Settings: each slot box is 100 px (was 120) with up/down arrows beside
  it (`UIPanelScrollUpButtonTemplate` / `...DownButtonTemplate`, falling
  back to plain "^" / "v" buttons). Up is disabled on slot 1, down on the
  last slot; arrows hide with unused slots. The hint mentions the arrows;
  the grid moved down 16 px and the window grew to 590.
- Local checks pass.
- In game, to test: the arrow buttons draw (scroll-arrow template exists on
  this client) and fit beside the boxes without overlapping the second
  column's numbers; moving updates the boxes and the preview; labels set
  with `/ea set` survive a move.
- No version change yet.

## 2026-11-28: 1.1.0 release preparation

- User asked to release a new version after being told which features are
  not yet confirmed in game. Recorded as release authorization, not in-game
  confirmation. Confirmed in game since 1.0.0: only the settings window's
  key-capture fix path was exercised (the user reported the stray-capture
  bug). Pending in game: everything listed in the unreleased entries above,
  plus the items carried from 1.0.0.
- Version 1.1.0 (minor: new features). Updated the TOC version and notes,
  `EmoteAt/CHANGELOG.md`, root README, `release/changelog-1.1.0.md`,
  `release/curseforge-description.md`, and `release/UPLOAD-GUIDE.md`.
- The package now leaves out `assets/` (from commit 57c9154).
- Local checks pass. Runtime files match commit cf42caa apart from the TOC
  version and notes.
