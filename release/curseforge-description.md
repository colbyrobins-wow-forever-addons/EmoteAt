# Emote At

Wave at a friend, cheer for your party, or bow to a rival without typing a
single command. Right-click any player, choose **Emote At**, and a ring of
emotes opens right at your cursor. Click one and you perform it at that player.
Hold **Shift** while you right-click to skip the menu entirely, or put the
wheel on an action bar button or a single key: handy for controller players.

## Features

- **Emote from any right-click menu.** Works on your target, focus, party and
  raid frames, players in the world, names in chat, your friends list
  (including offline and Battle.net friends), guild and community rosters, and
  recent allies.
- **Shortcut key.** Hold Shift (or Ctrl, Alt, or any unbound key or
  combination you choose) while you right-click to open the wheel straight
  away.
- **Action bar button.** Drag it from the settings window onto any bar. It is
  an ordinary macro, so controller addons and bar paging treat it like any
  other button.
- **Wheel key.** Press one key, such as R, to open the wheel for your target.
- **Opens on the target frame** when the wheel is for your target, however
  you open it.
- **26 wheel designs.** From classic gold to Parchment, Alliance, Horde, Class
  Color, Epic, Legendary, Sci-fi HUD, Neon, Retro Pixel, Diamond, Steampunk,
  Runic, a Pie Menu, and more. Pick one in the settings window and watch the
  live preview change.
- **Your emotes, your way.** Twelve emotes to start: Wave, Hello, Hug, Cheer,
  Dance, Laugh, Thank, Bow, Salute, Applaud, Flex, and Bye. Swap any of them,
  rearrange them, and use anywhere from 4 to 16 slots.
- **Settings window.** `/ea config`, or Options > AddOns > Emote At. Every
  change saves as you make it.
- **Out of the way.** Press Escape, right-click, or click anywhere outside the
  wheel to close it. It never appears on your own menu, or on NPCs when you
  use the shortcut.

## Commands

| Command | What it does |
| --- | --- |
| `/ea` or `/emoteat` | Open the wheel for your current target |
| `/ea open` | Open or close the wheel for your target (what the action bar button runs) |
| `/ea button` | Put the action bar button on your cursor |
| `/ea bind <key>` / `off` | Press this key to open the wheel, e.g. `/ea bind r` |
| `/ea config` | Open the settings window |
| `/ea key shift` / `ctrl` / `alt` / `off` | Choose the shortcut key, or turn it off |
| `/ea key <key>` | Use another unbound key or combination, e.g. `/ea key shift+g` |
| `/ea style [design]` | List the wheel designs, or choose one |
| `/ea list` | Show the wheel's emotes |
| `/ea set <slot> <emote> [label]` | Change a slot, e.g. `/ea set 3 kiss Smooch` |
| `/ea add <emote> [label]` | Add a slot (up to 16) |
| `/ea remove <slot>` | Remove a slot (at least 4 remain) |
| `/ea move <slot> up` / `down` / `<new slot>` | Move an emote, e.g. `/ea move 5 1` |
| `/ea reset` | Restore the default emotes |

Emotes are the names you would type after `/`, such as `wave`, `hug`, `roar`,
or `kiss`. Settings are saved per account.

## Good to know

- An emote names the player only when they are near you, just like typing
  `/wave Name`. Otherwise you emote at no one.
- Picking an emote on the wheel still uses the cursor.
- The action bar button takes one general macro slot, and the wheel key
  replaces what that key did before.
- Players of the other faction see your emotes as vague gestures. That is how
  the game works and not something an addon can change.

## Compatibility

- WoW Forever beta 1.60.1 (interface 16001).
- No libraries or other addons required.
