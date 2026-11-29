# 1.2.0

- **Action bar button.** Open `/ea config` and drag the icon under
  **Action bar button** onto any action bar (or type `/ea button`). Press it
  to open the wheel for your target, and again to close it. It is an
  ordinary macro, so controller addons such as Controller Forever and
  action bar paging treat it like any other button. It uses one general
  macro slot.
- **Wheel key.** Click the box under **Wheel key** in `/ea config` and press
  a key such as R (or type `/ea bind r`) to open the wheel with one press.
  It replaces whatever the key did before, as Key Bindings does, and tells
  you what that was. Right-click the box or `/ea bind off` to clear it. Also
  in Key Bindings > Emote At.
- **Opens on the target frame.** When the wheel is for the player you have
  targeted, it opens on the target frame, however you opened it. For anyone
  else it opens at your cursor. The button and wheel key with no target open
  it in the middle of the screen.

The wheel still needs the cursor to pick an emote. Target frame placement
uses the game's own target frame; with a unit frame addon that hides it, the
wheel opens at the cursor or the middle of the screen instead.

Targets Forever beta 1.60.1, interface 16001. 2 Lua test suites pass locally.
