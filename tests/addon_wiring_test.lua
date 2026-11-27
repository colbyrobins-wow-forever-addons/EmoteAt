-- Loads the whole addon against a stubbed client: menu hooks, the wheel,
-- clicking an emote, and /ew.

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
    obj.CreateFontString = function() return NewObject() end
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
UnitClass = function(unit) if unit == "target" then return "Mage", "MAGE" end end
C_ClassColor = {GetClassColor = function(class)
    if class == "MAGE" then return {r = 0.25, g = 0.78, b = 0.92} end
end}
local sounds = {}
SOUNDKIT = {IG_MAINMENU_OPEN = 1, IG_MAINMENU_CLOSE = 2, IG_MAINMENU_OPTION_CHECKBOX_ON = 3}
PlaySound = function(kit) sounds[#sounds + 1] = kit end
UnitName = function(unit) return units[unit] end
UnitIsUnit = function(a, b) return a == b end
UnitExists = function(unit) return units[unit] ~= nil end
local emotes = {}
DoEmote = function(token, target) emotes[#emotes + 1] = {token, target} end
SlashCmdList = {}

local shiftDown = false
IsShiftKeyDown = function() return shiftDown end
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

local addon = {}
for _, file in ipairs({"EmoteLogic.lua", "Wheel.lua", "EmoteWheel.lua"}) do
    assert(loadfile("EmoteWheel/" .. file))("EmoteWheel", addon)
end

local events = frames[#frames]
assert(events.events.ADDON_LOADED)
events.scripts.OnEvent(events, "ADDON_LOADED", "SomethingElse")
assert(EmoteWheelDB == nil, "Other addons' load events are ignored")
events.scripts.OnEvent(events, "ADDON_LOADED", "EmoteWheel")
assert(type(EmoteWheelDB) == "table" and #EmoteWheelDB.emotes == 12)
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
assert(#root.buttons == 1 and root.buttons[1].text == "Emote Wheel")
root.buttons[1].fn()
assert(addon.IsWheelShown(), "Choosing the entry opens the wheel")
local wheel
for _, f in ipairs(frames) do if f.name == "EmoteWheelFrame" then wheel = f end end
assert(wheel and wheel.caption.text_ == "Emote at" and wheel.label.text_ == "Pal")
assert(wheel.label.color[1] == 1, "A friend with no unit shows in white")
assert(wheel.openAnimation.played == 1, "Opening plays the open animation")
assert(sounds[#sounds] == 1, "Opening plays the open sound")
assert(UISpecialFrames[1] == "EmoteWheelFrame", "Escape closes the wheel")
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
assert(wheel.caption.text_ == "/hug" and wheel.label.text_ == "Hug")
wheel.scripts.OnUpdate(wheel, 0.05)
assert(hug.grow > 0 and hug.grow < 1 and hug.trim.w > restSize, "Hover eases the button larger")
wheel.scripts.OnUpdate(wheel, 1)
assert(hug.grow == 1)
hug.scripts.OnLeave(hug)
assert(wheel.label.text_ == "Pal", "Leaving restores the name")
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
root.buttons[1].fn()
assert(wheel.label.text_ == "Bob" and wheel.label.color[1] == 0.25, "Target name is class colored")
addon.HideWheel()

-- /ew opens for the current target; /ew list prints and does not open.
SlashCmdList.EMOTEWHEEL("")
assert(addon.IsWheelShown() and rawget(wheel, "target").unit == "target")
SlashCmdList.EMOTEWHEEL("list")
assert(not addon.IsWheelShown() and chat[#chat]:find("Bye"))
units.target = nil
SlashCmdList.EMOTEWHEEL("")
assert(addon.IsWheelShown() and rawget(wheel, "target") == nil, "No target emotes at no one")
assert(wheel.label.text_ == "Emote" and wheel.caption.text_ == "Emote Wheel")

-- A wheel with fewer slots hides the extra buttons.
addon.HideWheel()
SlashCmdList.EMOTEWHEEL("remove 1")
addon.ShowWheel(EmoteWheelDB.emotes, nil)
assert(slotButtons[12].shown == false and slotButtons[11].shown == true)

-- Shift + right-click swaps the menu for the wheel (on by default).
addon.HideWheel()
assert(EmoteWheelDB.shiftOpen == true, "Shift shortcut is on by default")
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
SlashCmdList.EMOTEWHEEL("shift off")
assert(EmoteWheelDB.shiftOpen == false and chat[#chat]:find("off"))
root = NewRoot()
hooks.MENU_UNIT_FRIEND(nil, root, {name = "Pal"})
RunTimers()
assert(menusClosed == 1 and not addon.IsWheelShown(), "Shortcut off keeps the menu")
SlashCmdList.EMOTEWHEEL("shift on")
assert(EmoteWheelDB.shiftOpen == true)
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
SlashCmdList.EMOTEWHEEL("shift off")
events.scripts.OnEvent(events, "GLOBAL_MOUSE_UP", "RightButton")
RunTimers()
assert(not addon.IsWheelShown(), "Shortcut off ignores world clicks")
SlashCmdList.EMOTEWHEEL("shift on")
units.mouseover = "npc"
UnitIsPlayer = function() error("restricted") end
events.scripts.OnEvent(events, "GLOBAL_MOUSE_UP", "RightButton")
RunTimers()
assert(not addon.IsWheelShown(), "Errors from unit checks are contained")
shiftDown = false

-- A DoEmote error is reported instead of breaking the click.
DoEmote = function() error("blocked") end
addon.PerformEmote("WAVE", nil)
assert(chat[#chat]:find("could not perform /wave"))

io.write("Addon wiring tests passed.\n")
