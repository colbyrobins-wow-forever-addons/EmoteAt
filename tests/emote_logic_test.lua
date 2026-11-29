local addon = {}
assert(loadfile("EmoteAt/Styles.lua"))("EmoteAt", addon)
assert(loadfile("EmoteAt/EmoteLogic.lua"))("EmoteAt", addon)

local function near(a, b) return math.abs(a - b) < 1e-9 end

-- Tokens
assert(addon.NormalizeToken("wave") == "WAVE")
assert(addon.NormalizeToken(" /hug ") == "HUG")
assert(addon.NormalizeToken("") == nil)
assert(addon.NormalizeToken("two words") == nil)
assert(addon.NormalizeToken("bad;token") == nil)
assert(addon.NormalizeToken(nil) == nil)
assert(addon.DefaultLabel("SHY_SMILE") == "Shy smile")

-- Saved settings
local db = addon.LoadDB(nil)
assert(#db.emotes == #addon.DEFAULT_EMOTES, "New settings get the default wheel")
db.emotes[1].label = "Changed"
assert(addon.DEFAULT_EMOTES[1].label == "Wave", "Settings must not share the default table")
db = addon.LoadDB({emotes = {{token = "wave"}, {token = "hug", label = "Squeeze"},
    {token = "bow"}, {token = "cheer"}, "junk", {token = "no good"}}})
assert(#db.emotes == 4, "Invalid entries are dropped")
assert(db.emotes[1].token == "WAVE" and db.emotes[1].label == "Wave")
assert(db.emotes[2].label == "Squeeze")
db = addon.LoadDB({emotes = {{token = "WAVE"}}})
assert(#db.emotes == #addon.DEFAULT_EMOTES, "Too few slots fall back to defaults")
db = addon.LoadDB({emotes = "broken"})
assert(#db.emotes == #addon.DEFAULT_EMOTES)

-- Geometry: slot 1 at the top, then clockwise.
local x, y = addon.SlotOffset(1, 4, 100)
assert(near(x, 0) and near(y, 100))
x, y = addon.SlotOffset(2, 4, 100)
assert(near(x, 100) and near(y, 0), "Second of four slots is to the right")
x, y = addon.SlotOffset(3, 4, 100)
assert(near(x, 0) and near(y, -100))
x, y = addon.ClampCenter(10, 790, 150, 1000, 800)
assert(x == 150 and y == 650, "Wheel is pushed fully on screen")
x, y = addon.ClampCenter(500, 400, 150, 1000, 800)
assert(x == 500 and y == 400)
x, y = addon.ClampCenter(10, 10, 600, 1000, 800)
assert(x == 500 and y == 400, "Oversized wheel centers on screen")

-- Menu targets
local names = {target = {"Bob", nil}, party1 = {"Ann", "OtherRealm"}, player = {"Me", nil}}
local api = {
    UnitName = function(unit) local n = names[unit] or {} return n[1], n[2] end,
    UnitIsUnit = function(a, b) return a == b end,
    IsSecret = function(v) return v == "SECRET" end,
    PlayerName = "Me",
}
assert(addon.TargetFromMenu(nil, api) == nil)
assert(addon.TargetFromMenu({isSelf = true, name = "Me"}, api) == nil, "Never yourself")
assert(addon.TargetFromMenu({unit = "player"}, api) == nil, "Never yourself by unit")
assert(addon.TargetFromMenu({name = "Me"}, api) == nil, "Never yourself by name")
local t = addon.TargetFromMenu({unit = "target", name = "Bob"}, api)
assert(t.name == "Bob" and t.unit == "target")
t = addon.TargetFromMenu({unit = "party1"}, api)
assert(t.name == "Ann-OtherRealm", "Cross-realm units keep their realm")
t = addon.TargetFromMenu({name = "Friend"}, api)
assert(t.name == "Friend" and t.unit == nil, "Friends list entries have only a name")
t = addon.TargetFromMenu({name = "Pal", server = "Faraway"}, api)
assert(t.name == "Pal-Faraway")
t = addon.TargetFromMenu({name = "Pal-Faraway", server = "Faraway"}, api)
assert(t.name == "Pal-Faraway", "Realm is not added twice")
names.raid3 = {"SECRET", nil}
t = addon.TargetFromMenu({unit = "raid3"}, api)
assert(t.name == nil and t.unit == "raid3", "Secret names fall back to the unit")
assert(addon.TargetFromMenu({}, api) == nil)

-- Emote targets
assert(addon.EmoteTarget({name = "Bob", unit = "target"}, api) == "target")
names.target = {"Someone", nil}
assert(addon.EmoteTarget({name = "Bob", unit = "target"}, api) == "Bob",
    "A changed target falls back to the saved name")
assert(addon.EmoteTarget({name = "Friend"}, api) == "Friend")
assert(addon.EmoteTarget({unit = "raid3"}, api) == "raid3")
assert(addon.EmoteTarget(nil, api) == nil, "No target emotes at no one")
-- Hover easing
assert(addon.Approach(0, 1, 0.05, 8) == 0.4)
assert(addon.Approach(0.9, 1, 0.05, 8) == 1, "Easing stops at the goal")
assert(addon.Approach(0.3, 0, 0.05, 8) == 0, "Easing back stops at zero")

-- Shift + right-click targets
local world = {}
local present = {mouseover = true, target = true, party1 = true, npc = true}
local clickApi = {
    WorldFrame = world,
    UnitExists = function(u) return present[u] == true end,
    UnitIsPlayer = function(u) return u ~= "npc" end,
}
local function Frame(unitAttr, unitField, parent)
    return {
        unit = unitField,
        GetAttribute = function(_, key) if key == "unit" then return unitAttr end end,
        GetParent = function() return parent end,
    }
end
assert(addon.ShiftClickUnit(world, clickApi) == "mouseover", "World click uses the mouseover player")
assert(addon.ShiftClickUnit(Frame("target"), clickApi) == "target", "Secure unit frame attribute")
assert(addon.ShiftClickUnit(Frame(nil, "party1"), clickApi) == "party1", "Frame unit field")
assert(addon.ShiftClickUnit(Frame(nil, nil, Frame(nil, nil, Frame("target"))), clickApi) == "target",
    "A child of a unit frame uses the frame's unit")
assert(addon.ShiftClickUnit(Frame("npc"), clickApi) == nil, "NPCs are ignored")
assert(addon.ShiftClickUnit(Frame("raid9"), clickApi) == nil, "Missing units are ignored")
assert(addon.ShiftClickUnit(Frame(nil), clickApi) == nil, "Frames without a unit are ignored")
assert(addon.ShiftClickUnit(nil, clickApi) == nil)
present.mouseover = nil
assert(addon.ShiftClickUnit(world, clickApi) == nil, "Empty ground is ignored")

-- Commands
db = addon.LoadDB(nil)
local lines, open = addon.RunCommand(db, "")
assert(open == "wheel" and #lines == 0, "No arguments opens the wheel")
for _, word in ipairs({"config", "options", "SETTINGS"}) do
    lines, open = addon.RunCommand(db, word)
    assert(open == "settings" and #lines == 0, word .. " opens the settings window")
end
lines, open = addon.RunCommand(db, "open")
assert(open == "open" and #lines == 0, "/ea open asks for a centered wheel")
lines, open = addon.RunCommand(db, "Button")
assert(open == "button" and #lines == 0, "/ea button asks for the action bar button")
lines, open = addon.RunCommand(db, "list")
assert(not open and lines[2] == "1. Wave (/wave)")
addon.RunCommand(db, "set 3 kiss Smooch")
assert(db.emotes[3].token == "KISS" and db.emotes[3].label == "Smooch")
addon.RunCommand(db, "set 4 roar")
assert(db.emotes[4].token == "ROAR" and db.emotes[4].label == "Roar")
lines = addon.RunCommand(db, "set 99 wave")
assert(lines[1]:find("^Usage"), "Out-of-range slot is rejected")
lines = addon.RunCommand(db, "set 1.5 wave")
assert(lines[1]:find("^Usage"))
local count = #db.emotes
addon.RunCommand(db, "add shy")
assert(#db.emotes == count + 1 and db.emotes[count + 1].token == "SHY")
addon.RunCommand(db, "remove 1")
assert(#db.emotes == count and db.emotes[1].token == "HELLO")
while #db.emotes < addon.MAX_SLOTS do addon.RunCommand(db, "add wave") end
lines = addon.RunCommand(db, "add wave")
assert(#db.emotes == addon.MAX_SLOTS and lines[1]:find("full"))
while #db.emotes > addon.MIN_SLOTS do addon.RunCommand(db, "remove 1") end
lines = addon.RunCommand(db, "remove 1")
assert(#db.emotes == addon.MIN_SLOTS and lines[1]:find("at least"))
addon.RunCommand(db, "reset")
assert(#db.emotes == #addon.DEFAULT_EMOTES and db.emotes[1].token == "WAVE")
-- Settings window edits
db = addon.LoadDB(nil)
db.emotes[3] = {token = "KISS", label = "Smooch"}
local changed, message = addon.EditSlot(db, 3, " Kiss ")
assert(changed == false and message == nil and db.emotes[3].label == "Smooch",
    "The same emote keeps its custom label")
changed = addon.EditSlot(db, 3, "/roar")
assert(changed and db.emotes[3].token == "ROAR" and db.emotes[3].label == "Roar")
changed, message = addon.EditSlot(db, 3, "")
assert(not changed and message:find("emote name") and db.emotes[3].token == "ROAR")
changed, message = addon.EditSlot(db, 3, "two words")
assert(not changed and message and db.emotes[3].token == "ROAR", "Bad text changes nothing")
assert(addon.EditSlot(db, 99, "wave") == false, "Missing slots change nothing")
-- Slot 3's HUG was replaced by ROAR, so HUG is the first default not on the wheel.
assert(addon.AddSlot(db) and #db.emotes == 13 and db.emotes[13].token == "HUG")
while #db.emotes < addon.MAX_SLOTS do addon.AddSlot(db) end
assert(db.emotes[14].token == "WAVE", "With every default used, Wave is added")
changed, message = addon.AddSlot(db)
assert(not changed and message:find("full") and #db.emotes == addon.MAX_SLOTS)
assert(addon.RemoveLastSlot(db) and #db.emotes == addon.MAX_SLOTS - 1)
while #db.emotes > addon.MIN_SLOTS do addon.RemoveLastSlot(db) end
changed, message = addon.RemoveLastSlot(db)
assert(not changed and message:find("at least") and #db.emotes == addon.MIN_SLOTS)
assert(db.emotes[3].token == "ROAR", "Remove last keeps the first slots")
assert(addon.ResetEmotes(db) and #db.emotes == #addon.DEFAULT_EMOTES and db.emotes[3].token == "HUG")
db.emotes[1].label = "Changed"
assert(addon.DEFAULT_EMOTES[1].label == "Wave", "Reset copies the defaults")

-- Shortcut key
assert(db.openKey == "SHIFT", "Shortcut defaults to Shift")
local old = addon.LoadDB({shiftOpen = false})
assert(old.openKey == "OFF" and old.shiftOpen == nil, "A 1.0.0 saved off is kept")
old = addon.LoadDB({shiftOpen = true})
assert(old.openKey == "SHIFT" and old.shiftOpen == nil, "A 1.0.0 saved on is kept")
assert(addon.LoadDB({openKey = "ALT"}).openKey == "ALT", "A saved key is kept")
assert(addon.LoadDB({openKey = "META"}).openKey == "SHIFT", "Damaged key falls back to Shift")
lines = addon.RunCommand(db, "key ctrl")
assert(db.openKey == "CTRL" and lines[1] == "Emote At: Ctrl + right-click opens the wheel.")
lines = addon.RunCommand(db, "key")
assert(db.openKey == "CTRL" and lines[1]:find("Ctrl"), "Bare key reports the setting")
addon.RunCommand(db, "key ALT")
assert(db.openKey == "ALT")
addon.RunCommand(db, "key control")
assert(db.openKey == "CTRL", "Control is accepted for Ctrl")
lines = addon.RunCommand(db, "key off")
assert(db.openKey == "OFF" and lines[1]:find("off%.$"))
lines = addon.RunCommand(db, "key meta")
assert(lines[1]:find("^Usage") and db.openKey == "OFF", "Unknown keys change nothing")
addon.RunCommand(db, "key shift")
assert(db.openKey == "SHIFT")
-- Any other key.
for text, want in pairs({g = "G", [" 5 "] = "5", f12 = "F12", numpad3 = "NUMPAD3",
        button4 = "BUTTON4", ["`"] = "`", space = "SPACE", Tab = "TAB"}) do
    assert(addon.NormalizeKeyName(text) == want, "Key name " .. text)
end
for _, text in ipairs({"", "maybe", "escape", "button1", "button2", "f25", "ab", "on", "g h"}) do
    assert(addon.NormalizeKeyName(text) == nil, "Not a usable key: " .. text)
end
assert(addon.NormalizeKeyName(nil) == nil)
-- Combinations with Shift, Ctrl, and Alt, written the way bindings are.
for text, want in pairs({["shift-g"] = "SHIFT-G", ["Shift+G"] = "SHIFT-G",
        ["shift+ctrl+f5"] = "CTRL-SHIFT-F5", ["control-alt-button4"] = "ALT-CTRL-BUTTON4",
        ["shift--"] = "SHIFT--", ["ctrl++"] = "CTRL-+"}) do
    assert(addon.NormalizeKeyName(text) == want, "Combination " .. text)
end
for _, text in ipairs({"shift-", "shift-shift-g", "shift-ctrl", "meta-g", "shift-maybe"}) do
    assert(addon.NormalizeKeyName(text) == nil, "Not a usable combination: " .. text)
end
local base, mods = addon.SplitKeyCombo("ALT-SHIFT-G")
assert(base == "G" and mods.ALT and mods.SHIFT and not mods.CTRL)
base, mods = addon.SplitKeyCombo("SHIFT--")
assert(base == "-" and mods.SHIFT)
base, mods = addon.SplitKeyCombo("F5")
assert(base == "F5" and next(mods) == nil)
assert(addon.KeyComboText("CTRL-SHIFT-G") == "Ctrl+Shift+G" and addon.KeyComboText("G") == "G")
lines = addon.RunCommand(db, "key g")
assert(db.openKey == "CUSTOM" and db.customKey == "G"
    and lines[1] == "Emote At: G + right-click opens the wheel.")
addon.RunCommand(db, "key shift")
assert(db.openKey == "SHIFT" and db.customKey == "G", "The chosen key is remembered")
lines = addon.RunCommand(db, "key maybe")
assert(lines[1]:find("^Usage") and db.openKey == "SHIFT")
changed, message = addon.SetOpenKey(db, "LSHIFT")
assert(changed and db.openKey == "SHIFT", "Pressing a Shift key picks Shift")
assert(addon.SetOpenKey(db, "RCTRL") and db.openKey == "CTRL")
assert(addon.SetOpenKey(db, "LALT") and db.openKey == "ALT")
changed, message = addon.SetOpenKey(db, "ESCAPE")
assert(not changed and message:find("can't") and db.openKey == "ALT")
assert(addon.SetOpenKey(db, "BUTTON4") and db.openKey == "CUSTOM" and addon.OpenKeyName(db) == "BUTTON4")
local saved = addon.LoadDB({openKey = "CUSTOM", customKey = "h"})
assert(saved.openKey == "CUSTOM" and saved.customKey == "H", "A saved key is kept")
saved = addon.LoadDB({openKey = "CUSTOM", customKey = "nonsense"})
assert(saved.openKey == "CUSTOM" and saved.customKey == nil, "A damaged key is dropped")
saved = addon.LoadDB({openKey = "CUSTOM"})
assert(saved.openKey == "CUSTOM" and addon.OpenKeyName(saved) == nil,
    "Other key with no key set yet is kept")
lines = addon.RunCommand(saved, "key")
assert(lines[1]:find("no shortcut key is set"), "Reports a missing key")

-- Keys that are already bound are refused.
local bindings = {W = "Move Forward", ["1"] = "Action Button 1"}
local function bindingOf(key) return bindings[key] end
local why
changed, message, why = addon.SetOpenKey(db, "w", bindingOf)
assert(not changed and why == "bound" and db.openKey == "CUSTOM" and db.customKey == "BUTTON4")
assert(message == "Emote At: W is already bound to Move Forward. Choose another, "
    .. "or clear it in Key Bindings.")
changed, message, why = addon.SetOpenKey(db, "nonsense", bindingOf)
assert(not changed and why == "invalid")
assert(addon.SetOpenKey(db, "g", bindingOf) and db.customKey == "G", "Unbound keys are accepted")
assert(addon.SetOpenKey(db, "ctrl", bindingOf) and db.openKey == "CTRL", "Modifiers skip the check")
lines = addon.RunCommand(db, "key 1", {BindingOf = bindingOf})
assert(lines[1]:find("1 is already bound to Action Button 1") and db.openKey == "CTRL",
    "The slash command refuses bound keys too")
bindings["SHIFT-W"] = "Toggle Autorun"
changed, message = addon.SetOpenKey(db, "shift+w", bindingOf)
assert(not changed and message:find("Shift%+W is already bound to Toggle Autorun"),
    "Combinations are checked as combinations")
lines = addon.RunCommand(db, "key ctrl+w", {BindingOf = bindingOf})
assert(db.customKey == "CTRL-W" and lines[1] == "Emote At: Ctrl+W + right-click opens the wheel.",
    "Ctrl+W is free even though W is bound")
lines = addon.RunCommand(db, "key h", {BindingOf = bindingOf})
assert(db.openKey == "CUSTOM" and db.customKey == "H" and lines[1]:find("^Emote At: H %+"))
addon.RunCommand(db, "key shift")

-- The 1.0.0 commands still work.
addon.RunCommand(db, "shift off")
assert(db.openKey == "OFF")
addon.RunCommand(db, "shift ON")
assert(db.openKey == "SHIFT")
lines = addon.RunCommand(db, "shift maybe")
assert(lines[1]:find("^Usage") and db.openKey == "SHIFT")
lines = addon.RunCommand(db, "key on")
assert(lines[1]:find("^Usage") and db.openKey == "SHIFT", "On is only for /ea shift")
lines = addon.RunCommand(db, "nonsense")
assert(lines[1]:find("right%-click"), "Unknown commands show help")

-- Moving slots
db = addon.LoadDB(nil)
db.emotes[3].label = "Big hug"
assert(addon.MoveSlot(db, 3, 2) and db.emotes[2].token == "HUG" and db.emotes[3].token == "HELLO",
    "Moving up swaps with the slot before")
assert(db.emotes[2].label == "Big hug", "A moved emote keeps its label")
assert(addon.MoveSlot(db, 2, 3) and db.emotes[3].token == "HUG", "Moving down swaps with the slot after")
assert(addon.MoveSlot(db, 12, 1) and db.emotes[1].token == "BYE" and db.emotes[2].token == "WAVE"
    and #db.emotes == 12, "Moving far shifts the slots between")
assert(not addon.MoveSlot(db, 1, 0) and not addon.MoveSlot(db, 12, 13), "Nothing moves past the ends")
assert(not addon.MoveSlot(db, 4, 4) and not addon.MoveSlot(db, 99, 1))
addon.ResetEmotes(db)
lines = addon.RunCommand(db, "move 5 up")
assert(db.emotes[4].token == "DANCE" and lines[1] == "Emote At: Dance is now slot 4.")
lines = addon.RunCommand(db, "move 4 down")
assert(db.emotes[5].token == "DANCE" and lines[1] == "Emote At: Dance is now slot 5.")
lines = addon.RunCommand(db, "move 5 1")
assert(db.emotes[1].token == "DANCE" and db.emotes[2].token == "WAVE")
lines = addon.RunCommand(db, "move 1 up")
assert(lines[1]:find("can't move up") and db.emotes[1].token == "DANCE")
lines = addon.RunCommand(db, "move 12 down")
assert(lines[1]:find("can't move down"))
lines = addon.RunCommand(db, "move 3 3")
assert(lines[1]:find("already slot 3"))
for _, bad in ipairs({"move", "move x up", "move 3 sideways", "move 20 up", "move 2.5 up"}) do
    assert(addon.RunCommand(db, bad)[1]:find("^Usage"), bad .. " shows usage")
end
addon.ResetEmotes(db)

-- Wheel designs
assert(#addon.WHEEL_STYLES == 26, "26 designs")
local seen = {}
for _, style in ipairs(addon.WHEEL_STYLES) do
    assert(not seen[style.id], "Design ids are unique: " .. style.id)
    seen[style.id] = true
    assert(type(style.name) == "string" and style.name ~= "")
    assert(style.radius > 0 and style.slot > 0 and style.ring >= 1, style.id .. " has sizes")
    assert(#style.trim == 2 and #style.fill == 2 and #style.hover == 2, style.id .. " has gradients")
    assert(style.shape == "round" or style.shape == "square" or style.shape == "diamond")
    local inGroup = false
    for _, group in ipairs(addon.STYLE_GROUPS) do inGroup = inGroup or style.group == group end
    assert(inGroup, style.id .. " is listed under a heading")
    for _, outline in ipairs(style.outlines or {}) do
        assert(outline.offset > 0 and #outline.color >= 3, style.id .. " outline")
    end
    if style.pie then assert(style.pie.separator and style.pie.highlight, style.id .. " pie colors") end
    -- Neighboring buttons never overlap, even hovered, for any slot count.
    for n = addon.MIN_SLOTS, addon.MAX_SLOTS do
        local footprint = addon.StyleFootprint(style)
        local radius = addon.RingRadius(style.radius, footprint, n)
        local gap = 2 * radius * math.sin(math.pi / n)
        assert(gap >= footprint + addon.HOVER_GROW / 2 - 1e-9, style.id .. " fits " .. n .. " slots")
        assert(radius >= style.radius, "The ring only ever widens")
    end
end
assert(addon.StyleFootprint(addon.STYLE_BY_ID.diamond) > addon.STYLE_BY_ID.diamond.slot,
    "A diamond's corners take more room than its side")
-- The accepted 12-slot gold wheel keeps its size.
assert(addon.RingRadius(108, 52, 12) == 108, "Gold with 12 slots is unchanged")
assert(addon.RingRadius(108, 52, 16) > 108, "Gold with 16 slots widens")
db = addon.LoadDB(nil)
assert(db.wheelStyle == "gold", "Gold is the default design")
assert(addon.LoadDB({wheelStyle = "frost"}).wheelStyle == "frost", "A saved design is kept")
assert(addon.LoadDB({wheelStyle = "gone"}).wheelStyle == "gold", "An unknown design falls back to Gold")
assert(addon.SetStyle(db, "Compact Gold") and db.wheelStyle == "compact", "By name, any case and spacing")
assert(addon.SetStyle(db, "ARCANE") and db.wheelStyle == "arcane")
assert(addon.SetStyle(db, "2") and db.wheelStyle == addon.WHEEL_STYLES[2].id, "By number")
local ok
ok, message = addon.SetStyle(db, "plaid")
assert(not ok and message:find("no wheel design called plaid") and db.wheelStyle == addon.WHEEL_STYLES[2].id)
addon.SetStyle(db, "gold")
addon.StepStyle(db, -1)
assert(db.wheelStyle == addon.WHEEL_STYLES[#addon.WHEEL_STYLES].id, "Previous wraps to the last")
addon.StepStyle(db, 1)
assert(db.wheelStyle == "gold" and addon.StyleIndex(db) == 1, "Next wraps to the first")
addon.StepStyle(db, 1)
assert(addon.StyleIndex(db) == 2)
lines = addon.RunCommand(db, "style")
assert(lines[1]:find("designs") and #lines == #addon.WHEEL_STYLES + 1 and lines[3]:find("%(current%)$"),
    "/ea style lists the designs and marks the current one")
lines = addon.RunCommand(db, "style frost")
assert(db.wheelStyle == "frost" and lines[1] == "Emote At: wheel design is now Frost.")
addon.RunCommand(db, "style compact gold")
assert(db.wheelStyle == "compact", "Names with spaces work")
lines = addon.RunCommand(db, "style plaid")
assert(lines[1]:find("no wheel design") and db.wheelStyle == "compact")

-- The action bar button: a general macro running /ea open, made once.
local macros, picked = {}, {}
local combat = false
local macroApi = {
    InCombatLockdown = function() return combat end,
    GetMacroIndexByName = function(name)
        for i, m in ipairs(macros) do if m.name == name then return i end end
        return 0
    end,
    GetNumMacros = function() return #macros, 0 end,
    CreateMacro = function(name, icon, body, perCharacter)
        macros[#macros + 1] = {name = name, icon = icon, body = body, perCharacter = perCharacter}
        return #macros
    end,
    PickupMacro = function(index) picked[#picked + 1] = index end,
    maxMacros = 3,
}
ok, message = addon.PickupButton(macroApi)
assert(ok and message:find("drop the button"), "The button goes on the cursor")
assert(#macros == 1 and macros[1].name == "Emote At" and macros[1].body == "/ea open"
    and macros[1].perCharacter == nil, "It is a general macro running /ea open")
assert(picked[1] == 1)
ok = addon.PickupButton(macroApi)
assert(ok and #macros == 1 and picked[2] == 1, "The same macro is reused")
combat = true
ok, message = addon.PickupButton(macroApi)
assert(not ok and message:find("after combat") and #picked == 2, "Not in combat")
combat = false
macros = {{name = "A"}, {name = "B"}, {name = "C"}}
ok, message = addon.PickupButton(macroApi)
assert(not ok and message:find("full") and #macros == 3, "A full macro list is reported")
macros = {}
macroApi.CreateMacro = function() error("blocked") end
ok, message = addon.PickupButton(macroApi)
assert(not ok and message:find("could not create"), "A failed CreateMacro is reported")
assert(#picked == 2)

-- Whether the wheel is for the player you have targeted.
local targetApi = {
    UnitExists = function(unit) return unit == "target" end,
    UnitIsUnit = function(a, b) return a == b or (a == "mouseover" and b == "target") end,
    UnitName = function(unit) if unit == "target" then return "Bob", "Far" end end,
}
assert(addon.IsCurrentTarget({unit = "target", name = "Bob-Far"}, targetApi))
assert(addon.IsCurrentTarget({unit = "mouseover"}, targetApi), "A unit that is the target counts")
assert(addon.IsCurrentTarget({name = "Bob-Far"}, targetApi), "So does the target's name")
assert(not addon.IsCurrentTarget({name = "Bob"}, targetApi), "Realms must match")
assert(not addon.IsCurrentTarget({unit = "party1", name = "Pal"}, targetApi))
assert(not addon.IsCurrentTarget(nil, targetApi))
targetApi.UnitExists = function() return false end
assert(not addon.IsCurrentTarget({unit = "target"}, targetApi), "No target, no target frame")

-- The wheel key: one key binding, replacing what the key did.
local binds, saves = {G = "SOMETHING"}, 0
local keyApi = {
    InCombatLockdown = function() return combat end,
    GetBindingKey = function(action)
        local found
        for key, bound in pairs(binds) do
            if bound == action and (not found or key < found) then found = key end
        end
        return found
    end,
    SetBinding = function(key, action) binds[key] = action; return true end,
    SaveBindings = function(set) assert(set == 1); saves = saves + 1 end,
    GetCurrentBindingSet = function() return 1 end,
    BindingOf = function(key) return binds[key] and ("Bound " .. binds[key]) or nil end,
}
assert(addon.WheelKey(keyApi) == nil)
ok, message = addon.SetWheelKey("r", keyApi)
assert(ok and binds.R == "EMOTEAT_OPEN" and saves == 1 and message == "Emote At: R opens the wheel for your target.")
assert(addon.WheelKey(keyApi) == "R")
ok, message = addon.SetWheelKey("g", keyApi)
assert(ok and binds.G == "EMOTEAT_OPEN" and binds.R == nil, "The old key is cleared")
assert(message:find("It was Bound SOMETHING%."), "What the key did is reported")
ok, message = addon.SetWheelKey("shift+g", keyApi)
assert(ok and binds["SHIFT-G"] == "EMOTEAT_OPEN" and binds.G == nil)
ok, message = addon.SetWheelKey("escape", keyApi)
assert(not ok and message:find("can't open") and binds["SHIFT-G"] == "EMOTEAT_OPEN")
keyApi.shortcutKey = "H"
ok, message = addon.SetWheelKey("h", keyApi)
assert(not ok and message:find("right%-click shortcut") and binds.H == nil, "Not the shortcut key")
keyApi.shortcutKey = nil
combat = true
ok, message = addon.SetWheelKey("r", keyApi)
assert(not ok and message:find("after combat") and binds.R == nil)
combat = false
local realSet = keyApi.SetBinding
keyApi.SetBinding = function(key, action)
    if key == "R" then return false end
    return realSet(key, action)
end
ok, message = addon.SetWheelKey("r", keyApi)
assert(not ok and message:find("would not bind") and binds["SHIFT-G"] == "EMOTEAT_OPEN",
    "A refused binding puts the old key back")
keyApi.SetBinding = realSet
ok, message = addon.SetWheelKey("off", keyApi)
assert(ok and message:find("off") and addon.WheelKey(keyApi) == nil)

-- /ea bind
db = addon.LoadDB(nil)
lines = addon.RunCommand(db, "bind", keyApi)
assert(lines[1]:find("no wheel key"))
lines = addon.RunCommand(db, "bind r", keyApi)
assert(binds.R == "EMOTEAT_OPEN" and lines[1]:find("R opens"))
lines = addon.RunCommand(db, "bind", keyApi)
assert(lines[1] == "Emote At: R opens the wheel for your target.")
db.openKey, db.customKey = "CUSTOM", "T"
lines = addon.RunCommand(db, "bind t", keyApi)
assert(lines[1]:find("right%-click shortcut") and binds.T == nil)
lines = addon.RunCommand(db, "bind r")
assert(lines[1]:find("aren't available"))

io.write("Emote logic tests passed.\n")
