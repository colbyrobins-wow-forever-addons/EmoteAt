# Changelog

## Unreleased

- **Settings window.** `/ea config`, or Options > AddOns > Emote At: pick
  the shortcut key, type the emote for each slot, and add, remove, or reset
  slots. Changes save as you make them.
- **Choose the shortcut key.** `/ea key ctrl` or `/ea key alt` opens the wheel
  with Ctrl or Alt + right-click instead of Shift; `/ea key off` turns the
  shortcut off. `/ea shift on|off` still works, and a shortcut turned off in
  1.0.0 stays off.
- **Any key as the shortcut.** Select **Other key** in the settings window,
  click its button, and press a key or extra mouse button (or type
  `/ea key g`). Hold Shift, Ctrl, or Alt while you press it for a
  combination such as Shift+G. Keys and combinations already bound to
  something in Key Bindings are refused.

## 1.0.0 - 2026-11-26

- New addon: **Emote At** entry on player and friend right-click menus opens
  a clickable ring of emotes around the cursor.
- **Shift + right-click** opens the wheel straight away, skipping the menu.
  On by default; `/ea shift off` turns it off.
- Gold-trimmed wheel styled after the modern game interface, with hover glow,
  a pointer to the hovered emote, and an open animation.
- `/ea` opens the wheel for your target; `/ea list`, `set`, `add`, `remove`,
  and `reset` customize its emotes.
