# Emote Wheel

Right-click a player or a friend and choose **Emote Wheel**. A ring of emotes
opens around your cursor; click one to perform it at that player.

**Shortcut:** hold **Shift** while you right-click to skip the menu and open
the wheel straight away. This works on players in the world, unit frames
(target, focus, party, raid), the friends list, and chat names. It is on by default; turn it off with `/ew shift off`
if it clashes with a click-casting addon.

## Where the menu entry appears

Right-click menus for your target, focus, party and raid members, players in
the world, names in chat, your friends list (online and offline, including
Battle.net friends), guild and community rosters, and recent allies. It never
appears on your own menu.

## Using the wheel

- **Left-click** an emote to perform it at the player. The wheel closes.
- **Right-click**, press **Escape**, or click outside the wheel to close it.
- Hover an emote to see its name and chat command in the wheel's center.
  The center otherwise shows who you are emoting at, in their class color.

Emotes go to the player by name when they are not your current target, so a
friend has to be nearby for the emote to name them, as with typing `/wave Name`.

## Commands

| Command | What it does |
| --- | --- |
| `/ew` or `/emotewheel` | Open the wheel for your current target (or no one) |
| `/ew shift on` / `off` | Turn the Shift + right-click shortcut on or off |
| `/ew list` | Show the wheel's emotes |
| `/ew set <slot> <emote> [label]` | Change a slot, e.g. `/ew set 3 kiss Smooch` |
| `/ew add <emote> [label]` | Add a slot (up to 16) |
| `/ew remove <slot>` | Remove a slot (at least 4 remain) |
| `/ew reset` | Restore the default emotes |

Emotes are the names you would type after `/`, such as `wave`, `hug`, `bow`,
or `roar`. The default wheel: Wave, Hello, Hug, Cheer, Dance, Laugh, Thank,
Bow, Salute, Applaud, Flex, Bye.

## Install

Copy the `EmoteWheel` folder to
`World of Warcraft/_forever_/Interface/AddOns/`.

## Compatibility

WoW Forever beta 1.60.1 (interface 16001). Settings are saved per account in
`EmoteWheelDB`.
