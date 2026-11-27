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
UnitName = function(unit) return units[unit] end
UnitIsUnit = function(a, b) return a == b end
UnitExists = function(unit) return units[unit] ~= nil end
local emotes = {}
DoEmote = function(token, target) emotes[#emotes + 1] = {token, target} end
SlashCmdList = {}

local hooks = {}
Menu = {ModifyMenu = function(tag, fn) hooks[tag] = fn end}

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
assert(wheel and wheel.label.text_ == "Emote at\nPal")
assert(UISpecialFrames[1] == "EmoteWheelFrame", "Escape closes the wheel")
-- Cursor at (500, 400) in UI units: the center of the screen, unclamped.
local p = wheel.points[1]
assert(p[4] == 500 and p[5] == 400, "Wheel opens at the cursor")

-- Find the wheel's emote buttons and click "Hug" (slot 3).
local slotButtons = {}
for _, f in ipairs(frames) do if rawget(f, "entry") then slotButtons[#slotButtons + 1] = f end end
assert(#slotButtons == 12)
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

-- /ew opens for the current target; /ew list prints and does not open.
SlashCmdList.EMOTEWHEEL("")
assert(addon.IsWheelShown() and rawget(wheel, "target").unit == "target")
SlashCmdList.EMOTEWHEEL("list")
assert(not addon.IsWheelShown() and chat[#chat]:find("Bye"))
units.target = nil
SlashCmdList.EMOTEWHEEL("")
assert(addon.IsWheelShown() and rawget(wheel, "target") == nil, "No target emotes at no one")
assert(wheel.label.text_ == "Emote")

-- A wheel with fewer slots hides the extra buttons.
addon.HideWheel()
SlashCmdList.EMOTEWHEEL("remove 1")
addon.ShowWheel(EmoteWheelDB.emotes, nil)
assert(slotButtons[12].shown == false and slotButtons[11].shown == true)

-- A DoEmote error is reported instead of breaking the click.
DoEmote = function() error("blocked") end
addon.PerformEmote("WAVE", nil)
assert(chat[#chat]:find("could not perform /wave"))

io.write("Addon wiring tests passed.\n")
