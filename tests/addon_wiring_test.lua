-- Loads the whole addon against a stubbed client: menu hooks, the wheel,
-- clicking an emote, and /ea.

local fontStrings = {}

local function NewObject()
    local obj = {scripts = {}, shown = false, points = {}}
    setmetatable(obj, {__index = function(_, key)
        return function() end
    end})
    obj.SetScript = function(self, event, fn) self.scripts[event] = fn end
    obj.GetScript = function(self, event) return self.scripts[event] end
    obj.Show = function(self) self.shown = true end
    obj.Hide = function(self)
        local was = self.shown
        self.shown = false
        if was and self.scripts.OnHide then self.scripts.OnHide(self) end
    end
    obj.IsShown = function(self) return self.shown end
    obj.SetText = function(self, text) self.text_ = text end
    obj.GetText = function(self) return rawget(self, "text_") end
    obj.SetShown = function(self, shown) self.shown = shown and true or false end
    obj.SetChecked = function(self, checked) self.checked = checked end
    obj.SetEnabled = function(self, enabled) self.enabled = enabled end
    obj.GetFrameLevel = function() return 1 end
    obj.SetPoint = function(self, ...) self.points[#self.points + 1] = {...} end
    obj.ClearAllPoints = function(self) self.points = {} end
    obj.CreateTexture = function() return NewObject() end
    obj.CreateMaskTexture = function() return NewObject() end
    obj.CreateAnimationGroup = function()
        local group = NewObject()
        group.CreateAnimation = function() return NewObject() end
        group.Play = function(self) self.played = (rawget(self, "played") or 0) + 1 end
        return group
    end
    obj.CreateLine = function() return NewObject() end
    obj.SetTextColor = function(self, r, g, b) self.color = {r, g, b} end
    obj.SetSize = function(self, w, h) self.w, self.h = w, h end
    obj.CreateFontString = function()
        local text = NewObject()
        fontStrings[#fontStrings + 1] = text
        return text
    end
    obj.RegisterEvent = function(self, event) self.events = rawget(self, "events") or {}; self.events[event] = true end
    return obj
end

local frames = {}
CreateFrame = function(kind, name)
    local f = NewObject()
    f.kind, f.name = kind, name
    frames[#frames + 1] = f
    return f
end
UIParent = NewObject()
UIParent.GetEffectiveScale = function() return 2 end
UIParent.GetWidth = function() return 1000 end
UIParent.GetHeight = function() return 800 end
UISpecialFrames = {}
GameTooltip = NewObject()
GetCursorPosition = function() return 1000, 800 end
local chat = {}
DEFAULT_CHAT_FRAME = {AddMessage = function(_, msg) chat[#chat + 1] = msg end}
local units = {player = "Me", target = "Bob"}
local sounds = {}
SOUNDKIT = {IG_MAINMENU_OPEN = 1, IG_MAINMENU_CLOSE = 2, IG_MAINMENU_OPTION_CHECKBOX_ON = 3}
PlaySound = function(kit) sounds[#sounds + 1] = kit end
UnitName = function(unit) return units[unit] end
UnitIsUnit = function(a, b) return a == b end
UnitExists = function(unit) return units[unit] ~= nil end
local emotes = {}
DoEmote = function(token, target) emotes[#emotes + 1] = {token, target} end
SlashCmdList = {}

local shiftDown, ctrlDown, altDown = false, false, false
IsShiftKeyDown = function() return shiftDown end
IsControlKeyDown = function() return ctrlDown end
IsAltKeyDown = function() return altDown end
local keysDown = {}
IsKeyDown = function(key) return keysDown[key] == true end
local bindings = {W = "MOVEFORWARD", BUTTON5 = "CUSTOM_ACTION"}
GetBindingAction = function(key) return bindings[key] or "" end
BINDING_NAME_MOVEFORWARD = "Move Forward"
local timers = {}
C_Timer = {After = function(_, fn) timers[#timers + 1] = fn end}
local function RunTimers()
    local due = timers
    timers = {}
    for _, fn in ipairs(due) do fn() end
end

local hooks = {}
local menusClosed = 0
Menu = {
    ModifyMenu = function(tag, fn) hooks[tag] = fn end,
    GetManager = function()
        return {CloseMenus = function() menusClosed = menusClosed + 1 end}
    end,
}

local inCombat = false
InCombatLockdown = function() return inCombat end
local settingsCategory = {GetID = function() return 42 end}
local openedCategory
Settings = {
    RegisterCanvasLayoutCategory = function(frame, name)
        settingsCategory.frame, settingsCategory.name = frame, name
        return settingsCategory
    end,
    RegisterAddOnCategory = function(cat) settingsCategory.registered = cat == settingsCategory end,
    OpenToCategory = function(id) openedCategory = id end,
}

local addon = {}
for _, file in ipairs({"EmoteLogic.lua", "Wheel.lua", "Settings.lua", "EmoteAt.lua"}) do
    assert(loadfile("EmoteAt/" .. file))("EmoteAt", addon)
end

local events = frames[#frames]
assert(events.events.ADDON_LOADED)
events.scripts.OnEvent(events, "ADDON_LOADED", "SomethingElse")
assert(EmoteAtDB == nil, "Other addons' load events are ignored")
events.scripts.OnEvent(events, "ADDON_LOADED", "EmoteAt")
assert(type(EmoteAtDB) == "table" and #EmoteAtDB.emotes == 12)
assert(hooks.MENU_UNIT_FRIEND and hooks.MENU_UNIT_TARGET and hooks.MENU_UNIT_PLAYER,
    "Friend, target, and player menus are hooked")

-- A fake menu description that records what the addon adds.
local function NewRoot()
    local root = {buttons = {}, dividers = 0}
    function root:CreateDivider() self.dividers = self.dividers + 1 end
    function root:CreateButton(text, fn) self.buttons[#self.buttons + 1] = {text = text, fn = fn} end
    return root
end

local root = NewRoot()
hooks.MENU_UNIT_FRIEND(nil, root, {isSelf = true, name = "Me"})
assert(#root.buttons == 0, "No entry on your own menu")

root = NewRoot()
hooks.MENU_UNIT_FRIEND(nil, root, {name = "Pal"})
assert(#root.buttons == 1 and root.buttons[1].text == "Emote At")
root.buttons[1].fn()
assert(addon.IsWheelShown(), "Choosing the entry opens the wheel")
local wheel
for _, f in ipairs(frames) do if f.name == "EmoteAtFrame" then wheel = f end end
assert(wheel and rawget(wheel, "target").name == "Pal")
assert(rawget(wheel, "caption") == nil and rawget(wheel, "label") == nil, "No center text")
assert(wheel.openAnimation.played == 1, "Opening plays the open animation")
assert(sounds[#sounds] == 1, "Opening plays the open sound")
assert(UISpecialFrames[1] == "EmoteAtFrame", "Escape closes the wheel")
-- Cursor at (500, 400) in UI units: the center of the screen, unclamped.
local p = wheel.points[1]
assert(p[4] == 500 and p[5] == 400, "Wheel opens at the cursor")

-- Find the wheel's emote buttons and click "Hug" (slot 3).
local slotButtons = {}
for _, f in ipairs(frames) do if rawget(f, "entry") then slotButtons[#slotButtons + 1] = f end end
assert(#slotButtons == 12)

-- Hovering shows the emote in the center, points at it, and grows it.
local hug = slotButtons[3]
local restSize = hug.trim.w
hug.scripts.OnEnter(hug)
assert(wheel.hovered == hug)
wheel.scripts.OnUpdate(wheel, 0.05)
assert(hug.grow > 0 and hug.grow < 1 and hug.trim.w > restSize, "Hover eases the button larger")
wheel.scripts.OnUpdate(wheel, 1)
assert(hug.grow == 1)
hug.scripts.OnLeave(hug)
assert(rawget(wheel, "hovered") == nil, "Leaving clears the hover")
wheel.scripts.OnUpdate(wheel, 1)
assert(hug.grow == 0 and hug.trim.w == restSize)
slotButtons[3].scripts.OnClick(slotButtons[3], "LeftButton")
assert(emotes[1][1] == "HUG" and emotes[1][2] == "Pal", "Emote goes to the friend by name")
assert(not addon.IsWheelShown(), "Clicking an emote closes the wheel")

-- Right-clicking a slot closes without emoting.
root.buttons[1].fn()
slotButtons[1].scripts.OnClick(slotButtons[1], "RightButton")
assert(#emotes == 1 and not addon.IsWheelShown())

-- Target menu: emote uses the unit while it is still the same player.
root = NewRoot()
hooks.MENU_UNIT_TARGET(nil, root, {unit = "target"})
root.buttons[1].fn()
slotButtons[1].scripts.OnClick(slotButtons[1], "LeftButton")
assert(emotes[2][1] == "WAVE" and emotes[2][2] == "target")

-- /ea opens for the current target; /ea list prints and does not open.
SlashCmdList.EMOTEAT("")
assert(addon.IsWheelShown() and rawget(wheel, "target").unit == "target")
SlashCmdList.EMOTEAT("list")
assert(not addon.IsWheelShown() and chat[#chat]:find("Bye"))
units.target = nil
SlashCmdList.EMOTEAT("")
assert(addon.IsWheelShown() and rawget(wheel, "target") == nil, "No target emotes at no one")

-- A wheel with fewer slots hides the extra buttons.
addon.HideWheel()
SlashCmdList.EMOTEAT("remove 1")
addon.ShowWheel(EmoteAtDB.emotes, nil)
assert(slotButtons[12].shown == false and slotButtons[11].shown == true)

-- Shift + right-click swaps the menu for the wheel (on by default).
addon.HideWheel()
assert(EmoteAtDB.openKey == "SHIFT", "Shift shortcut is on by default")
root = NewRoot()
hooks.MENU_UNIT_FRIEND(nil, root, {name = "Pal"})
RunTimers()
assert(menusClosed == 0 and not addon.IsWheelShown(), "Plain right-click keeps the menu")
assert(#root.buttons == 1, "Plain right-click still offers the entry")
shiftDown = true
root = NewRoot()
hooks.MENU_UNIT_FRIEND(nil, root, {name = "Pal"})
assert(not addon.IsWheelShown(), "The swap waits until the menu has opened")
RunTimers()
assert(menusClosed == 1 and addon.IsWheelShown(), "Shift closes the menu and opens the wheel")
assert(rawget(wheel, "target").name == "Pal")
addon.HideWheel()
root = NewRoot()
hooks.MENU_UNIT_FRIEND(nil, root, {isSelf = true, name = "Me"})
RunTimers()
assert(menusClosed == 1 and not addon.IsWheelShown(), "Shift on your own menu does nothing")
SlashCmdList.EMOTEAT("key off")
assert(EmoteAtDB.openKey == "OFF" and chat[#chat]:find("off"))
root = NewRoot()
hooks.MENU_UNIT_FRIEND(nil, root, {name = "Pal"})
RunTimers()
assert(menusClosed == 1 and not addon.IsWheelShown(), "Shortcut off keeps the menu")
-- Another key: Shift no longer opens the wheel, Ctrl does.
SlashCmdList.EMOTEAT("key ctrl")
hooks.MENU_UNIT_FRIEND(nil, NewRoot(), {name = "Pal"})
RunTimers()
assert(menusClosed == 1 and not addon.IsWheelShown(), "Shift does nothing once the key is Ctrl")
shiftDown, ctrlDown = false, true
hooks.MENU_UNIT_FRIEND(nil, NewRoot(), {name = "Pal"})
RunTimers()
assert(menusClosed == 2 and addon.IsWheelShown(), "Ctrl + right-click opens the wheel")
addon.HideWheel()
SlashCmdList.EMOTEAT("key alt")
ctrlDown, altDown = false, true
hooks.MENU_UNIT_FRIEND(nil, NewRoot(), {name = "Pal"})
RunTimers()
assert(menusClosed == 3 and addon.IsWheelShown(), "Alt + right-click opens the wheel")
addon.HideWheel()
altDown, shiftDown = false, true
SlashCmdList.EMOTEAT("shift on")
assert(EmoteAtDB.openKey == "SHIFT")
-- A client without Menu.GetManager still opens the wheel.
Menu.GetManager = nil
hooks.MENU_UNIT_FRIEND(nil, NewRoot(), {name = "Pal"})
RunTimers()
assert(addon.IsWheelShown())
addon.HideWheel()

-- Shift + right-click with no menu: the target frame and the game world.
assert(events.events.GLOBAL_MOUSE_UP, "Mouse releases are watched after load")
UnitIsPlayer = function(unit) return unit ~= "npc" end
local focus
GetMouseFoci = function() return {focus} end
WorldFrame = {}
local targetFrame = {GetAttribute = function(_, key) if key == "unit" then return "target" end end}
units.target = "Bob"
focus = targetFrame
events.scripts.OnEvent(events, "GLOBAL_MOUSE_UP", "RightButton")
assert(not addon.IsWheelShown(), "Opens after the click finishes")
RunTimers()
assert(addon.IsWheelShown() and rawget(wheel, "target").name == "Bob", "Target frame opens the wheel")
addon.HideWheel()
units.mouseover = "Stranger"
focus = WorldFrame
events.scripts.OnEvent(events, "GLOBAL_MOUSE_UP", "RightButton")
RunTimers()
assert(addon.IsWheelShown() and rawget(wheel, "target").name == "Stranger", "World player opens the wheel")
addon.HideWheel()
events.scripts.OnEvent(events, "GLOBAL_MOUSE_UP", "LeftButton")
RunTimers()
assert(not addon.IsWheelShown(), "Shift + left-click does nothing")
shiftDown = false
events.scripts.OnEvent(events, "GLOBAL_MOUSE_UP", "RightButton")
RunTimers()
assert(not addon.IsWheelShown(), "Right-click without Shift does nothing")
shiftDown = true
SlashCmdList.EMOTEAT("shift off")
events.scripts.OnEvent(events, "GLOBAL_MOUSE_UP", "RightButton")
RunTimers()
assert(not addon.IsWheelShown(), "Shortcut off ignores world clicks")
SlashCmdList.EMOTEAT("shift on")
-- A click that both opens a menu and lands on a unit frame opens one wheel.
local showCount = 0
local RealShowWheel = addon.ShowWheel
addon.ShowWheel = function(...) showCount = showCount + 1 return RealShowWheel(...) end
focus = targetFrame
events.scripts.OnEvent(events, "GLOBAL_MOUSE_UP", "RightButton")
hooks.MENU_UNIT_TARGET(nil, NewRoot(), {unit = "target"})
RunTimers()
assert(showCount == 1 and addon.IsWheelShown(), "One click opens the wheel once")
addon.ShowWheel = RealShowWheel
addon.HideWheel()
-- The world path follows the chosen key too.
SlashCmdList.EMOTEAT("key ctrl")
events.scripts.OnEvent(events, "GLOBAL_MOUSE_UP", "RightButton")
RunTimers()
assert(not addon.IsWheelShown(), "Shift + right-click on a frame does nothing once the key is Ctrl")
shiftDown, ctrlDown = false, true
events.scripts.OnEvent(events, "GLOBAL_MOUSE_UP", "RightButton")
RunTimers()
assert(addon.IsWheelShown(), "Ctrl + right-click on a frame opens the wheel")
addon.HideWheel()
-- Any other key, through both paths.
SlashCmdList.EMOTEAT("key g")
shiftDown, ctrlDown = true, false
events.scripts.OnEvent(events, "GLOBAL_MOUSE_UP", "RightButton")
hooks.MENU_UNIT_FRIEND(nil, NewRoot(), {name = "Pal"})
RunTimers()
assert(not addon.IsWheelShown(), "Shift does nothing once the key is G")
shiftDown = false
keysDown.G = true
events.scripts.OnEvent(events, "GLOBAL_MOUSE_UP", "RightButton")
RunTimers()
assert(addon.IsWheelShown() and rawget(wheel, "target").name == "Bob", "G + right-click on a frame")
addon.HideWheel()
hooks.MENU_UNIT_FRIEND(nil, NewRoot(), {name = "Pal"})
RunTimers()
assert(addon.IsWheelShown() and rawget(wheel, "target").name == "Pal", "G + right-click on a menu")
addon.HideWheel()
-- Shift+G needs exactly Shift held with G.
SlashCmdList.EMOTEAT("key shift+g")
assert(EmoteAtDB.customKey == "SHIFT-G")
hooks.MENU_UNIT_FRIEND(nil, NewRoot(), {name = "Pal"})
RunTimers()
assert(not addon.IsWheelShown(), "G alone does nothing once the key is Shift+G")
shiftDown = true
events.scripts.OnEvent(events, "GLOBAL_MOUSE_UP", "RightButton")
RunTimers()
assert(addon.IsWheelShown(), "Shift+G + right-click opens the wheel")
addon.HideWheel()
ctrlDown = true
hooks.MENU_UNIT_FRIEND(nil, NewRoot(), {name = "Pal"})
RunTimers()
assert(not addon.IsWheelShown(), "Ctrl+Shift+G is not Shift+G")
ctrlDown = false
keysDown.G = nil
hooks.MENU_UNIT_FRIEND(nil, NewRoot(), {name = "Pal"})
RunTimers()
assert(not addon.IsWheelShown(), "Shift alone is not Shift+G")
shiftDown = false
keysDown.G = true
SlashCmdList.EMOTEAT("key g")
local RealIsKeyDown = IsKeyDown
IsKeyDown = function() error("no such key") end
hooks.MENU_UNIT_FRIEND(nil, NewRoot(), {name = "Pal"})
RunTimers()
assert(not addon.IsWheelShown(), "An IsKeyDown error counts as not held")
IsKeyDown = nil
hooks.MENU_UNIT_FRIEND(nil, NewRoot(), {name = "Pal"})
RunTimers()
assert(not addon.IsWheelShown(), "A client without IsKeyDown never opens on a custom key")
IsKeyDown = RealIsKeyDown
keysDown.G = nil
shiftDown = true
SlashCmdList.EMOTEAT("key shift")
units.mouseover = "npc"
UnitIsPlayer = function() error("restricted") end
events.scripts.OnEvent(events, "GLOBAL_MOUSE_UP", "RightButton")
RunTimers()
assert(not addon.IsWheelShown(), "Errors from unit checks are contained")
shiftDown = false

-- Settings window: listed under Options > AddOns, opened with /ea config.
assert(settingsCategory.registered and settingsCategory.name == "Emote At",
    "The settings window is added to the AddOns options on load")
local panel = settingsCategory.frame
SlashCmdList.EMOTEAT("config")
assert(openedCategory == 42, "/ea config opens the settings window")
inCombat = true
openedCategory = nil
SlashCmdList.EMOTEAT("options")
assert(openedCategory == nil and chat[#chat]:find("after combat"), "Settings wait for combat to end")
inCombat = false

-- Find the window's controls.
local checks, boxes, buttons = {}, {}, {}
for _, f in ipairs(frames) do
    if f.kind == "CheckButton" then checks[#checks + 1] = f end
    if f.kind == "EditBox" then boxes[#boxes + 1] = f end
    if f.kind == "Button" and rawget(f, "text_") then buttons[f.text_] = f end
end
assert(#checks == 5 and #boxes == addon.MAX_SLOTS, "Five key choices and a box per slot")
local capture = buttons.G
assert(capture, "The record button shows the remembered key")
SlashCmdList.EMOTEAT("reset")
panel.scripts.OnShow(panel)
assert(checks[1].checked == true and checks[2].checked == false, "Shift is shown as chosen")
assert(boxes[1].text_ == "wave" and boxes[12].shown and not boxes[13].shown,
    "Boxes show the emotes, and only for slots in use")
assert(buttons["Remove last"].enabled == true and buttons["Add slot"].enabled == true)

-- Choosing a key saves it and moves the check.
checks[3].scripts.OnClick(checks[3])
assert(EmoteAtDB.openKey == "ALT" and checks[3].checked and not checks[1].checked)
checks[4].scripts.OnClick(checks[4])
assert(EmoteAtDB.openKey == "OFF")
checks[1].scripts.OnClick(checks[1])
assert(EmoteAtDB.openKey == "SHIFT")

local keyNote
for _, text in ipairs(fontStrings) do
    if (rawget(text, "text_") or ""):find("^Select Other key") then keyNote = text end
end
assert(keyNote, "The window explains how to set a key")
local function keyNoteText() return keyNote.text_ end
-- The record button works only once Other key is selected.
capture.EnableKeyboard = function(self, on) self.keyboard = on end
assert(capture.enabled == false, "The record button is off while Shift is chosen")
capture.scripts.OnClick(capture, "LeftButton")
assert(capture.text_ == "G" and not rawget(capture, "keyboard"), "Clicking it then records nothing")
-- Other key: choose the remembered key, or record a new one.
checks[5].scripts.OnClick(checks[5])
assert(EmoteAtDB.openKey == "CUSTOM" and checks[5].checked and capture.text_ == "G"
    and capture.enabled == true, "Selecting Other key turns the record button on")
assert(not rawget(capture, "keyboard"), "Selecting Other key does not start recording by itself")
capture.scripts.OnClick(capture, "LeftButton")
assert(capture.text_ == "Press a key..." and capture.keyboard == true, "Recording takes the keyboard")
capture.scripts.OnClick(capture, "LeftButton")
assert(capture.text_ == "Press a key...", "A left-click keeps waiting for a key")
capture.scripts.OnKeyDown(capture, "H")
assert(EmoteAtDB.customKey == "H" and EmoteAtDB.openKey == "CUSTOM" and capture.text_ == "H"
    and capture.keyboard == false, "The pressed key becomes the shortcut")
capture.scripts.OnClick(capture, "LeftButton")
capture.scripts.OnKeyDown(capture, "ESCAPE")
assert(EmoteAtDB.customKey == "H" and capture.text_ == "H", "Escape cancels recording")
capture.scripts.OnClick(capture, "LeftButton")
capture.scripts.OnClick(capture, "RightButton")
assert(EmoteAtDB.customKey == "H" and capture.keyboard == false, "Right-click cancels recording")
capture.scripts.OnClick(capture, "LeftButton")
capture.scripts.OnClick(capture, "Button4")
assert(EmoteAtDB.customKey == "BUTTON4", "An extra mouse button can be the shortcut")
capture.scripts.OnClick(capture, "LeftButton")
capture.scripts.OnClick(capture, "MiddleButton")
assert(EmoteAtDB.customKey == "BUTTON3", "The middle button is BUTTON3")
capture.scripts.OnClick(capture, "LeftButton")
capture.scripts.OnKeyDown(capture, "LCTRL")
assert(capture.text_ == "Press a key..." and EmoteAtDB.openKey == "CUSTOM",
    "Modifier keys are ignored while recording")
-- Bound keys are refused, with the reason under the button.
capture.scripts.OnKeyDown(capture, "W")
assert(EmoteAtDB.customKey == "BUTTON3" and capture.text_ == "BUTTON3" and capture.keyboard == false)
assert(keyNoteText():find("W is already bound to Move Forward"), "The window says why")
assert(chat[#chat]:find("W is already bound to Move Forward"))
capture.scripts.OnClick(capture, "LeftButton")
assert(keyNoteText():find("^Select Other key"), "The note resets on the next try")
capture.scripts.OnClick(capture, "Button5")
assert(EmoteAtDB.customKey == "BUTTON3" and keyNoteText():find("BUTTON5 is already bound to CUSTOM_ACTION"),
    "Bound mouse buttons are refused, named by action when they have no display name")
capture.scripts.OnClick(capture, "LeftButton")
panel:Show()
panel:Hide()
assert(capture.keyboard == false and capture.text_ == "BUTTON3", "Closing the window stops recording")
-- Choosing another key stops recording.
capture.scripts.OnClick(capture, "LeftButton")
checks[2].scripts.OnClick(checks[2])
assert(EmoteAtDB.openKey == "CTRL" and capture.keyboard == false and capture.enabled == false)
-- Other key with no key set yet: selected, then set with the button.
EmoteAtDB.customKey = nil
checks[5].scripts.OnClick(checks[5])
assert(EmoteAtDB.openKey == "CUSTOM" and capture.text_ == "Set key" and not capture.keyboard)
capture.scripts.OnClick(capture, "LeftButton")
capture.scripts.OnKeyDown(capture, "J")
assert(EmoteAtDB.openKey == "CUSTOM" and EmoteAtDB.customKey == "J")
-- Modifiers held while recording make a combination.
capture.scripts.OnClick(capture, "LeftButton")
shiftDown, ctrlDown = true, true
capture.scripts.OnKeyDown(capture, "LSHIFT")
assert(capture.text_ == "Press a key...", "Still waiting while only modifiers are down")
capture.scripts.OnKeyDown(capture, "K")
assert(EmoteAtDB.customKey == "CTRL-SHIFT-K" and capture.text_ == "Ctrl+Shift+K")
ctrlDown = false
capture.scripts.OnClick(capture, "LeftButton")
capture.scripts.OnClick(capture, "Button4")
assert(EmoteAtDB.customKey == "SHIFT-BUTTON4", "Shift with a mouse button")
bindings["SHIFT-L"] = "TOGGLEQUESTLOG"
capture.scripts.OnClick(capture, "LeftButton")
capture.scripts.OnKeyDown(capture, "L")
assert(EmoteAtDB.customKey == "SHIFT-BUTTON4" and keyNoteText():find("Shift%+L is already bound"),
    "Bound combinations are refused")
shiftDown = false
-- The slash command checks bindings too.
SlashCmdList.EMOTEAT("key w")
assert(EmoteAtDB.customKey == "SHIFT-BUTTON4" and chat[#chat]:find("already bound"))
checks[1].scripts.OnClick(checks[1])

-- Typing an emote and leaving the box saves it; bad text is put back.
boxes[2]:SetText("Roar")
boxes[2].scripts.OnEditFocusLost(boxes[2])
assert(EmoteAtDB.emotes[2].token == "ROAR" and boxes[2].text_ == "roar")
boxes[2]:SetText("not an emote")
boxes[2].scripts.OnEditFocusLost(boxes[2])
assert(EmoteAtDB.emotes[2].token == "ROAR" and boxes[2].text_ == "roar" and chat[#chat]:find("emote name"))
boxes[2]:SetText("cry")
boxes[2].scripts.OnEscapePressed(boxes[2])
assert(boxes[2].text_ == "roar", "Escape puts the old emote back")
boxes[2].scripts.OnEditFocusLost(boxes[2])
assert(EmoteAtDB.emotes[2].token == "ROAR", "Escape does not save")

-- Add, remove, and reset.
buttons["Add slot"].scripts.OnClick(buttons["Add slot"])
assert(#EmoteAtDB.emotes == 13 and boxes[13].shown and boxes[13].text_ == "hello")
for _ = 1, 3 do buttons["Add slot"].scripts.OnClick(buttons["Add slot"]) end
assert(#EmoteAtDB.emotes == addon.MAX_SLOTS and buttons["Add slot"].enabled == false,
    "Add is off when the wheel is full")
for _ = 1, addon.MAX_SLOTS do buttons["Remove last"].scripts.OnClick(buttons["Remove last"]) end
assert(#EmoteAtDB.emotes == addon.MIN_SLOTS and buttons["Remove last"].enabled == false
    and not boxes[5].shown, "Remove stops at the minimum")
addon.ShowWheel(EmoteAtDB.emotes, nil)
buttons["Reset emotes"].scripts.OnClick(buttons["Reset emotes"])
assert(#EmoteAtDB.emotes == 12 and boxes[2].text_ == "hello" and boxes[12].shown)
assert(not addon.IsWheelShown(), "Editing closes an open wheel so it never shows old emotes")
-- Slash commands update an open window.
SlashCmdList.EMOTEAT("set 1 kiss")
assert(boxes[1].text_ == "kiss")
SlashCmdList.EMOTEAT("reset")

-- A DoEmote error is reported instead of breaking the click.
DoEmote = function() error("blocked") end
addon.PerformEmote("WAVE", nil)
assert(chat[#chat]:find("could not perform /wave"))

io.write("Addon wiring tests passed.\n")
