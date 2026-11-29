# Development history

Log entries from shipped releases, newest first.

# 1.0.0 (published 2026-11-26)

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

## 2026-11-28: arrows beside the design list (unreleased)

- User request: < and > buttons to step quickly through the designs.
  Layout `[<] [list] [>]` (26 px arrows at x 16 and 234, list at x 48,
  180 wide). They call `StepStyle`, which follows `WHEEL_STYLES` order (the
  same order as the grouped list) and wraps around.
- Local checks pass.
- In game, to test: the arrows line up with the list, step one design at a
  time with the list label and preview following, and wrap at both ends.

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

## 2026-11-28: Preview button removed (unreleased)

- User request: the always-on preview box makes the Preview button
  unnecessary. Removed the button and the wheel's full-size preview mode
  (`ShowWheel` no longer takes options). The box now sits at a fixed spot
  in the right-hand column (x 372), centered on the design row, clear of
  the left-hand controls. Window width 580 -> 568.
- Local checks pass.
- In game, to test: the box's position next to the design dropdown, not
  clipped by the options area.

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
