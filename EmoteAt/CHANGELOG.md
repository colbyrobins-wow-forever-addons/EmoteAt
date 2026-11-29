# Changelog

## Unreleased

- **Action bar button.** Drag the icon under **Action bar button** in
  `/ea config` (or type `/ea button`) onto any action bar. It opens the wheel
  for your target; press it again to close. It is an ordinary macro named
  Emote At, so controller addons and bar paging treat it like any other
  button. It uses one general macro slot.
- **Key binding.** Key Bindings > Emote At > "Open or close the wheel for
  your target", for keyboards or controller addons that bind actions directly.
- The button, the binding, and `/ea open` open the wheel in the middle of the
  screen rather than at the cursor.

## 1.1.0 - 2026-11-28

- **Settings window.** `/ea config`, or Options > AddOns > Emote At: pick
  the shortcut key, type the emote for each slot, and add, remove, or reset
  slots. Changes save as you make them.
- **Choose the shortcut key.** `/ea key ctrl` or `/ea key alt` opens the wheel
  with Ctrl or Alt + right-click instead of Shift; `/ea key off` turns the
  shortcut off. `/ea shift on|off` still works, and a shortcut turned off in
  1.0.0 stays off.
- **Any key as the shortcut.** In the settings window, choose Custom, click
  the Custom key box, and press any key, a combination such as Shift+G, or
  an extra mouse button (or type `/ea key shift+g`). Keys and combinations already bound to something in
  Key Bindings are refused.
- **Rearrange the wheel.** Arrows beside each emote in the settings window
  move it earlier or later, or use `/ea move 5 up` or `/ea move 5 1`. Custom
  labels move with their emotes.
- **Nine new wheel designs.** Silver, Arcane, Fel, Frost, Ember, Shadow,
  Tiles (square buttons), Compact Gold, and Halo (a backdrop disc behind
  the ring), plus the original Gold. Choose one from a dropdown list in the
  settings window, where a small live preview shows the wheel as you change
  settings, or with `/ea style`.
- **Sixteen more designs**, grouped in the dropdown: Classic WoW
  (Parchment, Stone & Iron, Alliance, Horde, Class Color, Epic, Legendary)
  and Other genres (Sci-fi HUD, Neon, Retro Pixel, Diamond, Minimal Flat,
  Comic, Steampunk, Runic, Pie Menu). New touches some designs use: a
  center hub, outline rings (some spinning), a pulsing hover glow, diamond
  buttons, and a pie layout with a highlighted wedge.
- **Fixed:** with 13 to 16 slots the wheel's buttons overlapped. The ring
  now widens as needed; the default 12-slot wheel is unchanged.
- **Fixed:** the download no longer includes the unused `assets` folder.

## 1.0.0 - 2026-11-26

- New addon: **Emote At** entry on player and friend right-click menus opens
  a clickable ring of emotes around the cursor.
- **Shift + right-click** opens the wheel straight away, skipping the menu.
  On by default; `/ea shift off` turns it off.
- Gold-trimmed wheel styled after the modern game interface, with hover glow,
  a pointer to the hovered emote, and an open animation.
- `/ea` opens the wheel for your target; `/ea list`, `set`, `add`, `remove`,
  and `reset` customize its emotes.
