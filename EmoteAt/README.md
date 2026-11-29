# Emote At

Right-click a player or a friend and choose **Emote At**. A ring of emotes
opens around your cursor (on the target frame for your target); click one to
perform it at that player.

**Shortcut:** hold **Shift** while you right-click to skip the menu and open
the wheel straight away. This works on players in the world, unit frames
(target, focus, party, raid), the friends list, and chat names.

To change it, open `/ea config` and choose **Shift**, **Ctrl**, **Alt**,
**Custom**, or **Off**. For Custom, click the **Custom key** box, then press
any key, a combination such as Shift+G, or an extra mouse button.
Combinations must match exactly, as in Key Bindings, and a key or
combination that is already bound to something is refused, so holding it
never does something else as well. `/ea key` does the
same from chat (`/ea key ctrl`, `/ea key shift+g`, `/ea key off`).

## Action bar button and key binding

For controller players, or anyone who would rather press a bar button: open
`/ea config` and drag the icon under **Action bar button** onto an action
bar (or type `/ea button` and drop it). It opens the wheel for your current
target in the middle of the screen; press it again to close. It is an
ordinary macro named Emote At, so controller addons and action bar paging
treat it like any other button. It takes one general macro slot, and can't
be created in combat.

**Wheel key:** to open the wheel with one key press, open `/ea config`, click
the box under **Wheel key**, and press a key such as R (or type
`/ea bind r`). This is a normal key binding (also in Key Bindings > Emote At),
so unlike the right-click shortcut it replaces whatever the key did before;
the message says what that was. Right-click the box, or `/ea bind off`, to
clear it.

**Where the wheel opens:** for the player you have targeted, on the target
frame, however you opened it. For anyone else, at the cursor. The button and
wheel key with no target open it in the middle of the screen.

## Where the menu entry appears

Right-click menus for your target, focus, party and raid members, players in
the world, names in chat, your friends list (online and offline, including
Battle.net friends), guild and community rosters, and recent allies. It never
appears on your own menu.

## Using the wheel

- **Left-click** an emote to perform it at the player. The wheel closes.
- **Right-click**, press **Escape**, or click outside the wheel to close it.
- Hover an emote to highlight it.

**Wheel designs:** 26 in three groups.

- Originals: Gold (the default), Silver, Arcane, Fel, Frost, Ember, Shadow,
  Tiles, Compact Gold, Halo.
- Classic WoW: Parchment, Stone & Iron, Alliance, Horde, Class Color (your
  character's class color), Epic, Legendary.
- Other genres: Sci-fi HUD, Neon, Retro Pixel, Diamond, Minimal Flat,
  Comic, Steampunk, Runic, Pie Menu.
 Pick one from the dropdown list in
`/ea config`, or step through them with the **<** and **>** buttons beside it; a small preview beside it shows the wheel as you change
settings, or use `/ea style` to list them and
`/ea style frost` to choose one. With many slots the ring widens so the
buttons never overlap.

Emotes go to the player by name when they are not your current target, so a
friend has to be nearby for the emote to name them, as with typing `/wave Name`.

## Commands

| Command | What it does |
| --- | --- |
| `/ea` or `/emoteat` | Open the wheel for your current target (or no one) |
| `/ea open` | Open or close the wheel for your target, in the middle of the screen (what the action bar button runs) |
| `/ea bind <key>` / `off` | Press this key to open the wheel for your target, e.g. `/ea bind r`; `/ea bind` shows the current key |
| `/ea button` | Put the Emote At action bar button on your cursor, to drop on a bar |
| `/ea config` | Open the settings window (also under Options > AddOns > Emote At) |
| `/ea key shift` / `ctrl` / `alt` / `off` | Choose the key you hold while you right-click, or turn the shortcut off |
| `/ea key <key>` | Use any other unbound key or combination, e.g. `/ea key g`, `/ea key shift+g`, `/ea key ctrl+f5`, `/ea key button4` |
| `/ea style [design]` | List the wheel designs, or choose one by name or number |
| `/ea list` | Show the wheel's emotes |
| `/ea set <slot> <emote> [label]` | Change a slot, e.g. `/ea set 3 kiss Smooch` |
| `/ea add <emote> [label]` | Add a slot (up to 16) |
| `/ea remove <slot>` | Remove a slot (at least 4 remain) |
| `/ea move <slot> up` / `down` / `<new slot>` | Move an emote, e.g. `/ea move 5 1` (also the arrows in `/ea config`) |
| `/ea reset` | Restore the default emotes |

Emotes are the names you would type after `/`, such as `wave`, `hug`, `bow`,
or `roar`. The default wheel: Wave, Hello, Hug, Cheer, Dance, Laugh, Thank,
Bow, Salute, Applaud, Flex, Bye.

## Install

Copy the `EmoteAt` folder to
`World of Warcraft/_forever_/Interface/AddOns/`.

## Compatibility

WoW Forever beta 1.60.1 (interface 16001). Settings are saved per account in
`EmoteAtDB`.
