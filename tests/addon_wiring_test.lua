-- Loads the whole addon against a stubbed client: menu hooks, the wheel,
-- clicking an emote, and /ea.

local fontStrings = {}
local wheelLines = {}   -- lines drawn on the wheel: outlines, separators, wedges, pointer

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
    obj.CreateLine = function(self)
        local line = NewObject()
        if rawget(self, "name") == "EmoteAtFrame" then wheelLines[#wheelLines + 1] = line end
        line.SetStartPoint = function(self, _, _, x, y) self.from = {x, y} end
        line.SetEndPoint = function(self, _, _, x, y) self.to = {x, y} end
        line.SetColorTexture = function(self, r, g, b, a) self.rgba = {r, g, b, a} end
        line.SetThickness = function(self, t) self.thickness = t end
        return line
    end
    obj.SetRotation = function(self, angle) self.rotation = angle end
    obj.SetVertexColor = function(self, r, g, b, a) self.vertex = {r, g, b, a} end
    obj.SetAlpha = function(self, alpha) self.alpha = alpha end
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
CreateFrame = function(kind, name, _, template)
    local f = NewObject()
    f.kind, f.name, f.template = kind, name, template
    if kind == "DropdownButton" then
        f.SetupMenu = function(self, generator) self.generator = generator end
        f.GenerateMenu = function(self)
            local root = {radios = {}, titles = {}, order = {}}
            function root:SetScrollMode(height) self.scroll = height end
            function root:CreateTitle(text)
                self.titles[#self.titles + 1] = text
                self.order[#self.order + 1] = "# " .. text
            end
            function root:CreateRadio(text, isSelected, onSelect)
                self.order[#self.order + 1] = text
                self.radios[#self.radios + 1] = {text = text, isSelected = isSelected, onSelect = onSelect}
            end
            self.generator(self, root)
            self.menu = root
            self.text_ = nil
            for _, radio in ipairs(root.radios) do
                if radio.isSelected() then self.text_ = radio.text end
            end
        end
    end
    frames[#frames + 1] = f
    return f
end
MenuUtil = {}
UIParent = NewObject()
UIParent.GetEffectiveScale = function() return 2 end
UIParent.GetWidth = function() return 1000 end
UIParent.GetHeight = function() return 800 end
UISpecialFrames = {}
GameTooltip = NewObject()
local cursorX, cursorY = 1000, 800
GetCursorPosition = function() return cursorX, cursorY end
local macros, pickedMacro = {}, nil
GetMacroIndexByName = function(name)
    for i, m in ipairs(macros) do if m.name == name then return i end end
    return 0
end
GetNumMacros = function() return #macros, 0 end
CreateMacro = function(name, icon, body)
    macros[#macros + 1] = {name = name, icon = icon, body = body}
    return #macros
end
PickupMacro = function(index) pickedMacro = index end
MAX_ACCOUNT_MACROS = 120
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
local bindingSaves = 0
GetBindingKey = function(action)
    local found
    for key, bound in pairs(bindings) do
        if bound == action and (not found or key < found) then found = key end
    end
    return found
end
SetBinding = function(key, action) bindings[key] = action; return true end
SaveBindings = function() bindingSaves = bindingSaves + 1 end
GetCurrentBindingSet = function() return 1 end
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
for _, file in ipairs({"Styles.lua", "EmoteLogic.lua", "Wheel.lua", "Settings.lua", "EmoteAt.lua"}) do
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

-- /ea open (the action bar button and key binding) opens in the middle of
-- the screen wherever the cursor is, and closes again on a second press.
units.target = "Bob"
addon.HideWheel()
cursorX, cursorY = 40, 1500
SlashCmdList.EMOTEAT("open")
assert(addon.IsWheelShown() and rawget(wheel, "target").unit == "target")
p = wheel.points[1]
assert(p[4] == 500 and p[5] == 400, "The button opens the wheel centered")
SlashCmdList.EMOTEAT("open")
assert(not addon.IsWheelShown(), "A second press closes it")
assert(BINDING_HEADER_EMOTEAT == "Emote At" and BINDING_NAME_EMOTEAT_OPEN:find("wheel"),
    "The key binding has a name")
local bindingsXml = assert(io.open("EmoteAt/Bindings.xml")):read("*a")
assert(bindingsXml:find('name="EMOTEAT_OPEN"') and bindingsXml:find('SlashCmdList.EMOTEAT%("open"%)'),
    "The binding runs /ea open")

-- For the player you have targeted the wheel opens on the target frame,
-- however it is opened; for anyone else, at the cursor as before.
TargetFrame = NewObject()
TargetFrame.shown = true
TargetFrame.IsVisible = function(self) return self.shown end
TargetFrame.GetCenter = function() return 150, 700 end   -- UIParent units here
TargetFrame.GetEffectiveScale = function() return 2 end
cursorX, cursorY = 1800, 200
local function WheelAt() local q = wheel.points[1]; return q[4], q[5] end
-- Gold: the ring's outer edge, which keeps it on screen.
local outerR = addon.RingRadius(108, 52, #EmoteAtDB.emotes) + 52 / 2 + 16
local frameX, frameY = addon.ClampCenter(150, 700, outerR, 1000, 800)
assert(frameX ~= 500 and frameY ~= 400)
SlashCmdList.EMOTEAT("open")
local wx, wy = WheelAt()
assert(wx == frameX and wy == frameY, "The button opens on the target frame, kept on screen")
addon.HideWheel()
SlashCmdList.EMOTEAT("")
assert(select(2, WheelAt()) == frameY and WheelAt() == frameX, "/ea opens on the target frame too")
addon.HideWheel()
root = NewRoot()
hooks.MENU_UNIT_TARGET(nil, root, {unit = "target"})
root.buttons[1].fn()
assert(select(2, WheelAt()) == frameY and WheelAt() == frameX, "So does the target's menu")
addon.HideWheel()
root = NewRoot()
hooks.MENU_UNIT_FRIEND(nil, root, {name = "Bob"})
root.buttons[1].fn()
assert(select(2, WheelAt()) == frameY and WheelAt() == frameX, "And a menu naming the targeted player")
addon.HideWheel()
root = NewRoot()
hooks.MENU_UNIT_FRIEND(nil, root, {name = "Pal"})
root.buttons[1].fn()
wx, wy = WheelAt()
local cx, cy = addon.ClampCenter(900, 100, outerR, 1000, 800)
assert(wx == cx and wy == cy and cx ~= frameX, "Someone else: at the cursor")
addon.HideWheel()
TargetFrame.shown = false
SlashCmdList.EMOTEAT("open")
wx, wy = WheelAt()
assert(wx == 500 and wy == 400, "A hidden target frame falls back to the middle")
addon.HideWheel()
TargetFrame = nil
cursorX, cursorY = 40, 1500

-- The click-outside catcher ignores a release whose press came before the
-- wheel opened (an action button that fires on mouse down).
local catcher
for _, f in ipairs(frames) do
    if f.kind == "Button" and f.scripts.OnMouseDown and f.scripts.OnClick and not rawget(f, "entry") then
        catcher = f
    end
end
SlashCmdList.EMOTEAT("open")
catcher.scripts.OnClick(catcher, "LeftButton")
assert(addon.IsWheelShown(), "The opening press's release leaves the wheel open")
catcher.scripts.OnMouseDown(catcher, "LeftButton")
catcher.scripts.OnClick(catcher, "LeftButton")
assert(not addon.IsWheelShown(), "A later click outside closes it")
-- The cursor path still clamps as before.
cursorX, cursorY = 1000, 800
units.target = nil

-- /ea button creates the macro once and puts it on the cursor.
SlashCmdList.EMOTEAT("button")
assert(#macros == 1 and macros[1].body == "/ea open" and pickedMacro == 1)
assert(chat[#chat]:find("drop the button"))
pickedMacro = nil
SlashCmdList.EMOTEAT("button")
assert(#macros == 1 and pickedMacro == 1, "The macro is reused")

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
local checks, boxes, buttons, keyBox, wheelKeyBox = {}, {}, {}, nil, nil
for _, f in ipairs(frames) do
    if f.kind == "CheckButton" then checks[#checks + 1] = f end
    if f.kind == "EditBox" then boxes[#boxes + 1] = f end
    if f.kind == "Button" and rawget(f, "text_") then buttons[f.text_] = f end
    if f.kind == "Button" and rawget(f, "w") == 150 and rawget(f, "h") == 24 then
        if keyBox then wheelKeyBox = wheelKeyBox or f else keyBox = f end
    end
end
assert(#checks == 5 and #boxes == addon.MAX_SLOTS, "Five shortcut choices and a box per slot")
local shiftChoice, ctrlChoice, altChoice, customChoice, offChoice = unpack(checks)
keyBox.EnableKeyboard = function(self, on) self.keyboard = on end
keyBox.LockHighlight = function(self) self.lit = true end
keyBox.UnlockHighlight = function(self) self.lit = false end
SlashCmdList.EMOTEAT("reset")
SlashCmdList.EMOTEAT("key shift")
EmoteAtDB.customKey = nil
panel:Show()
assert(keyBox, "A custom key box")
assert(shiftChoice.checked and not customChoice.checked, "Shift is shown as chosen")
assert(boxes[1].text_ == "wave" and boxes[12].shown and not boxes[13].shown,
    "Boxes show the emotes, and only for slots in use")
assert(buttons["Remove last"].enabled == true and buttons["Add slot"].enabled == true)
local keyNote
for _, text in ipairs(fontStrings) do
    if (rawget(text, "text_") or ""):find("^Choose Custom") then keyNote = text end
end
assert(keyNote, "The window explains Custom")
local function keyNoteText() return keyNote.text_ end
local function Record() keyBox.scripts.OnClick(keyBox, "LeftButton") end
local function Press(key) if keyBox.scripts.OnKeyDown then keyBox.scripts.OnKeyDown(keyBox, key) end end

-- Opening the window never catches keys: the box has no key handler until
-- it is clicked, so keys typed in the window go to the game as usual.
assert(keyBox.scripts.OnKeyDown == nil and not rawget(keyBox, "keyboard"),
    "The key box ignores the keyboard until clicked")
Press("G")
assert(EmoteAtDB.openKey == "SHIFT" and EmoteAtDB.customKey == nil, "Typing in the window sets nothing")

-- Shift, Ctrl, Alt, and Off are one click each.
ctrlChoice.scripts.OnClick(ctrlChoice)
assert(EmoteAtDB.openKey == "CTRL" and ctrlChoice.checked and not shiftChoice.checked)
altChoice.scripts.OnClick(altChoice)
assert(EmoteAtDB.openKey == "ALT")
offChoice.scripts.OnClick(offChoice)
assert(EmoteAtDB.openKey == "OFF")
-- The key box works only once Custom is chosen.
assert(keyBox.enabled == false and keyBox.text_ == "Set key")
Record()
assert(keyBox.scripts.OnKeyDown == nil, "Clicking the box while Off records nothing")
customChoice.scripts.OnClick(customChoice)
assert(EmoteAtDB.openKey == "CUSTOM" and customChoice.checked and keyBox.enabled == true)
assert(keyBox.scripts.OnKeyDown == nil, "Choosing Custom does not start recording by itself")
assert(keyNoteText():find("^Click the box, then press"))

-- Clicking the box records the next key.
Record()
assert(keyBox.text_ == "Press a key..." and keyBox.keyboard == true and keyBox.lit
    and keyBox.scripts.OnKeyDown, "Recording takes the keyboard and lights the box")
assert(keyNoteText():find("^Press a key"))
Record()
assert(keyBox.text_ == "Press a key...", "A left-click keeps waiting")
Press("H")
assert(EmoteAtDB.openKey == "CUSTOM" and EmoteAtDB.customKey == "H" and keyBox.text_ == "H"
    and keyBox.keyboard == false and not keyBox.lit, "A pressed key becomes the custom key")
assert(keyBox.scripts.OnKeyDown == nil, "Recording ends: the box lets go of the keyboard")
assert(keyNoteText() == "Saved. Hold H and right-click a player.")
Press("J")
assert(EmoteAtDB.customKey == "H", "Keys after recording are ignored")
-- Modifiers alone keep waiting; with a key they make a combination.
Record()
shiftDown, ctrlDown = true, true
Press("LSHIFT")
Press("LCTRL")
assert(keyBox.text_ == "Press a key...", "Modifiers alone keep waiting")
Press("K")
assert(EmoteAtDB.customKey == "CTRL-SHIFT-K" and keyBox.text_ == "Ctrl+Shift+K")
ctrlDown = false
Record()
keyBox.scripts.OnClick(keyBox, "Button4")
assert(EmoteAtDB.customKey == "SHIFT-BUTTON4", "Shift with a mouse button")
shiftDown = false
Record()
keyBox.scripts.OnClick(keyBox, "MiddleButton")
assert(EmoteAtDB.customKey == "BUTTON3", "The middle button is BUTTON3")
-- Cancelling.
Record()
Press("ESCAPE")
assert(EmoteAtDB.customKey == "BUTTON3" and keyBox.text_ == "BUTTON3" and keyBox.keyboard == false,
    "Escape cancels")
Record()
keyBox.scripts.OnClick(keyBox, "RightButton")
assert(keyBox.keyboard == false and keyBox.scripts.OnKeyDown == nil, "Right-click cancels")
Record()
panel:Hide()
assert(keyBox.keyboard == false and keyBox.scripts.OnKeyDown == nil, "Closing the window stops recording")
panel:Show()
assert(keyNoteText() == "Click the box to change the custom key.", "Reopening shows the usual note")
Record()
shiftChoice.scripts.OnClick(shiftChoice)
assert(EmoteAtDB.openKey == "SHIFT" and keyBox.scripts.OnKeyDown == nil and keyBox.enabled == false,
    "Choosing another option stops recording")
assert(keyBox.text_ == "BUTTON3", "The custom key is remembered")
customChoice.scripts.OnClick(customChoice)
assert(EmoteAtDB.openKey == "CUSTOM" and EmoteAtDB.customKey == "BUTTON3")

-- Bound keys are refused, with the reason under the box.
Record()
Press("W")
assert(EmoteAtDB.customKey == "BUTTON3" and keyBox.text_ == "BUTTON3" and keyBox.keyboard == false)
assert(keyNoteText() == "W is already bound to Move Forward. Choose another, or clear it in Key Bindings.",
    "The window says why")
assert(keyNote.color[1] == 1 and keyNote.color[2] < 0.5, "In red")
Record()
assert(keyNoteText():find("^Press a key"), "The note resets on the next try")
keyBox.scripts.OnClick(keyBox, "Button5")
assert(EmoteAtDB.customKey == "BUTTON3" and keyNoteText():find("BUTTON5 is already bound to CUSTOM_ACTION"),
    "Bound mouse buttons are refused, named by action when they have no display name")
bindings["SHIFT-L"] = "TOGGLEQUESTLOG"
Record()
shiftDown = true
Press("L")
shiftDown = false
assert(EmoteAtDB.customKey == "BUTTON3" and keyNoteText():find("Shift%+L is already bound"),
    "Bound combinations are refused")
-- The slash command checks bindings too.
SlashCmdList.EMOTEAT("key w")
assert(EmoteAtDB.customKey == "BUTTON3" and chat[#chat]:find("already bound"))
shiftChoice.scripts.OnClick(shiftChoice)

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

-- The arrows beside each box move its emote, and are off at the ends.
SlashCmdList.EMOTEAT("reset")
assert(boxes[1].up.enabled == false and boxes[1].down.enabled == true, "Slot 1 can only move down")
assert(boxes[12].down.enabled == false and boxes[12].up.enabled == true, "The last slot can only move up")
assert(not boxes[13].up.shown and not boxes[13].down.shown, "No arrows for unused slots")
boxes[3].up.scripts.OnClick(boxes[3].up)
assert(EmoteAtDB.emotes[2].token == "HUG" and boxes[2].text_ == "hug" and boxes[3].text_ == "hello",
    "Up moves an emote one slot earlier")
boxes[2].down.scripts.OnClick(boxes[2].down)
assert(EmoteAtDB.emotes[3].token == "HUG" and boxes[3].text_ == "hug", "Down moves it back")
boxes[1].up.scripts.OnClick(boxes[1].up)
assert(EmoteAtDB.emotes[1].token == "WAVE", "Slot 1 doesn't move up")
SlashCmdList.EMOTEAT("move 12 1")
assert(boxes[1].text_ == "bye", "/ea move updates the window")
SlashCmdList.EMOTEAT("reset")
SlashCmdList.EMOTEAT("set 2 roar")   -- as the earlier typing test left it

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

-- Wheel designs: every design draws, sized and shaped as described.
local designButtons = {}
for _, f in ipairs(frames) do
    if f.kind == "Button" and rawget(f, "text_") then designButtons[f.text_] = f end
end
local designList
for _, f in ipairs(frames) do
    if f.kind == "DropdownButton" then designList = f end
end
assert(designList and designList.template == "WowStyle1DropdownTemplate", "Designs are a dropdown list")
assert(designList.text_ == "Gold", "The dropdown shows the current design")
assert(#designList.menu.radios == #addon.WHEEL_STYLES, "Every design is in the list")
assert(#designList.menu.titles == 3 and designList.menu.titles[2] == "Classic WoW",
    "Designs are grouped under headings")
assert(designList.menu.order[1] == "# Originals" and designList.menu.order[12] == "# Classic WoW",
    "Each heading comes before its designs")
assert(designList.menu.scroll, "The long list scrolls")
for i, style in ipairs(addon.WHEEL_STYLES) do
    assert(designList.menu.radios[i].text == style.name, "Listed in order: " .. style.name)
end
for _, style in ipairs(addon.WHEEL_STYLES) do
    EmoteAtDB.wheelStyle = style.id
    addon.ShowWheel(EmoteAtDB.emotes, {name = "Pal"})
    assert(addon.IsWheelShown(), style.id .. " opens")
    local footprint = addon.StyleFootprint(style)
    local radius = addon.RingRadius(style.radius, footprint, #EmoteAtDB.emotes)
    local extra = 16
    for _, outline in ipairs(style.outlines or {}) do extra = math.max(extra, outline.offset + 6) end
    assert(wheel.w == 2 * (radius + footprint / 2 + extra), style.id .. " wheel size, outlines included")
    local first = slotButtons[1]
    assert(first.w == footprint + 6, style.id .. " button size")
    local x, y = addon.SlotOffset(1, #EmoteAtDB.emotes, radius)
    assert(first.x == x and first.y == y, style.id .. " ring radius")
    assert(rawget(first.trim, "round") == (style.shape == "round"), style.id .. " shape")
    assert(first.trim.rotation == (style.shape == "diamond" and math.pi / 4 or 0), style.id .. " rotation")
    assert(first.trim.shown == (style.pie == nil), style.id .. " pie buttons are labels only")
    first.scripts.OnEnter(first)
    assert(first.text.color[1] == style.hoverText[1], style.id .. " hover text color")
    first.scripts.OnLeave(first)
    addon.HideWheel()
end
-- The wheel's lines that are showing.
local function WheelLines()
    local list = {}
    for _, line in ipairs(wheelLines) do if line.shown then list[#list + 1] = line end end
    return list
end
-- Pie: separators between slots, and a wedge filled on hover.
EmoteAtDB.wheelStyle = "pie"
addon.ShowWheel(EmoteAtDB.emotes, {name = "Pal"})
assert(#WheelLines() == #EmoteAtDB.emotes, "A separator between each pair of slots")
slotButtons[1].scripts.OnEnter(slotButtons[1])
local withWedge = #WheelLines()
assert(withWedge > #EmoteAtDB.emotes + 10, "Hovering fills that slot's wedge")
slotButtons[1].scripts.OnLeave(slotButtons[1])
assert(#WheelLines() == #EmoteAtDB.emotes, "Leaving clears the wedge")
addon.HideWheel()
-- Spinning outlines turn as time passes.
EmoteAtDB.wheelStyle = "scifi"
addon.ShowWheel(EmoteAtDB.emotes, {name = "Pal"})
local spinning = WheelLines()
assert(#spinning == 64 + 32, "A solid outline and a dashed one")
local before = {}
for i, line in ipairs(spinning) do before[i] = line.from[1] .. "," .. line.from[2] end
wheel.scripts.OnUpdate(wheel, 1)
local moved = 0
for i, line in ipairs(spinning) do
    if line.from[1] .. "," .. line.from[2] ~= before[i] then moved = moved + 1 end
end
assert(moved == 32, "The dashed outline spins; the solid one stays put")
-- Pulse: the hovered glow brightens and dims.
slotButtons[1].scripts.OnEnter(slotButtons[1])
wheel.scripts.OnUpdate(wheel, 1)
local glow = slotButtons[1].glow[3]
local samples = {}
for _ = 1, 6 do
    wheel.scripts.OnUpdate(wheel, 0.09)
    samples[#samples + 1] = glow.alpha
end
local low, high = math.min(unpack(samples)), math.max(unpack(samples))
assert(high - low > 0.02, "The hovered glow pulses")
addon.HideWheel()
-- Class Color takes the player's class color, and falls back without one.
EmoteAtDB.wheelStyle = "classcolor"
UnitClass = function() return "Mage", "MAGE" end
RAID_CLASS_COLORS = {MAGE = {r = 0.25, g = 0.78, b = 0.92}}
addon.ShowWheel(EmoteAtDB.emotes, {name = "Pal"})
slotButtons[1].scripts.OnEnter(slotButtons[1])
local c = slotButtons[1].glow[1].vertex
assert(c and c[1] == 0.25 and c[3] == 0.92, "Class Color glows in the class color")
addon.HideWheel()
UnitClass = function() error("no class") end
addon.ShowWheel(EmoteAtDB.emotes, {name = "Pal"})
assert(addon.IsWheelShown(), "Class Color still draws when the class can't be read")
addon.HideWheel()
UnitClass, RAID_CLASS_COLORS = nil, nil
EmoteAtDB.wheelStyle = "gold"
EmoteAtDB.wheelStyle = "gold"
-- Arrows step through designs; the name follows.
-- Picking from the list saves the design and shows it.
addon.ShowWheel(EmoteAtDB.emotes, {name = "Pal"})
designList.menu.radios[5].onSelect()
assert(EmoteAtDB.wheelStyle == addon.WHEEL_STYLES[5].id and designList.text_ == addon.WHEEL_STYLES[5].name)
assert(designList.menu.radios[5].isSelected() and not designList.menu.radios[1].isSelected(),
    "The chosen design is the checked one")
assert(not addon.IsWheelShown(), "Choosing a design closes an open wheel")
designList.menu.radios[#addon.WHEEL_STYLES].onSelect()
assert(EmoteAtDB.wheelStyle == addon.WHEEL_STYLES[#addon.WHEEL_STYLES].id)
assert(designButtons.Preview == nil, "No Preview button: the preview box is always there")
SlashCmdList.EMOTEAT("style gold")
assert(EmoteAtDB.wheelStyle == "gold" and designList.text_ == "Gold", "/ea style updates the dropdown")
-- The arrows beside the list step through designs in its order.
local previousDesign, nextDesign = designButtons["<"], designButtons[">"]
assert(previousDesign and nextDesign, "Arrows on each side of the list")
nextDesign.scripts.OnClick(nextDesign)
assert(EmoteAtDB.wheelStyle == addon.WHEEL_STYLES[2].id and designList.text_ == addon.WHEEL_STYLES[2].name,
    "Next picks the following design and the list shows it")
do
    local preview
    for _, f in ipairs(frames) do if rawget(f, "ring") then preview = f end end
    assert(preview.ring.buttons[1].text.color[1] == addon.WHEEL_STYLES[2].hoverText[1], "The preview follows the arrows")
end
previousDesign.scripts.OnClick(previousDesign)
previousDesign.scripts.OnClick(previousDesign)
assert(EmoteAtDB.wheelStyle == addon.WHEEL_STYLES[#addon.WHEEL_STYLES].id, "Previous wraps to the last design")
nextDesign.scripts.OnClick(nextDesign)
assert(EmoteAtDB.wheelStyle == "gold", "Next wraps to the first design")
addon.ShowWheel(EmoteAtDB.emotes, {name = "Pal"})
nextDesign.scripts.OnClick(nextDesign)
assert(not addon.IsWheelShown(), "Stepping closes an open wheel")
SlashCmdList.EMOTEAT("style gold")

-- The small preview box: always there, redrawn as
-- settings change, shows slot 1 hovered, and ignores the mouse.
local mini
for _, f in ipairs(frames) do
    if rawget(f, "ring") then mini = f end
end
assert(mini, "The settings window has a small preview")
local ring = mini.ring
local function MiniShown()
    local n = 0
    for _, b in ipairs(ring.buttons) do if b.shown then n = n + 1 end end
    return n
end
SlashCmdList.EMOTEAT("reset")
SlashCmdList.EMOTEAT("style gold")
assert(MiniShown() == 12 and ring.buttons[1].text.text_ == "Wave", "The preview shows the wheel's emotes")
assert(ring.buttons[1].grow == 1 and ring.buttons[2].grow == 0, "Slot 1 is shown hovered")
assert(ring.buttons[1].text.color[1] == addon.STYLE_BY_ID.gold.hoverText[1])
for _, b in ipairs(ring.buttons) do
    assert(b.scripts.OnClick == nil and b.scripts.OnEnter == nil, "Preview buttons ignore the mouse")
    assert(rawget(b, "entry") == nil, "Preview buttons are not emote buttons")
end
local goldScale = mini.scale
local outer = addon.RingRadius(108, 52, 12) + 52 / 2 + 16
assert(math.abs(goldScale * 2 * (outer + 8) - (180 - 8)) < 1e-9, "The whole ring fits the box")
-- Choosing a design redraws it, without opening or closing anything.
designList.menu.radios[8].onSelect()   -- Tiles: square buttons
assert(EmoteAtDB.wheelStyle == "tiles" and rawget(ring.buttons[1].trim, "round") == false,
    "The preview follows the chosen design")
assert(not addon.IsWheelShown(), "Choosing a design opens no full-size wheel")
designList.menu.radios[9].onSelect()   -- Compact Gold: a smaller ring, scaled up to fill the box
assert(rawget(ring.buttons[1].trim, "round") == true and mini.scale > goldScale)
-- Editing emotes redraws it too.
boxes[1]:SetText("roar")
boxes[1].scripts.OnEditFocusLost(boxes[1])
assert(ring.buttons[1].text.text_ == "Roar", "The preview shows edited emotes")
buttons["Remove last"].scripts.OnClick(buttons["Remove last"])
assert(MiniShown() == 11, "The preview follows the slot count")
-- Redrawing the preview leaves an open wheel's design alone.
SlashCmdList.EMOTEAT("style gold")
addon.ShowWheel(EmoteAtDB.emotes, {name = "Pal"})
local openSize = slotButtons[1].w
EmoteAtDB.wheelStyle = "tiles"
mini:Update(EmoteAtDB.emotes)
slotButtons[1].scripts.OnEnter(slotButtons[1])
wheel.scripts.OnUpdate(wheel, 1)
assert(slotButtons[1].w == openSize and slotButtons[1].trim.w == 52 + 6,
    "The open wheel keeps drawing in its own design")
addon.HideWheel()
SlashCmdList.EMOTEAT("style gold")
SlashCmdList.EMOTEAT("reset")

-- The wheel key box binds a key to the wheel; right-click clears it.
assert(wheelKeyBox and wheelKeyBox ~= keyBox, "The settings window has a wheel key box")
addon.RefreshSettings()
assert(wheelKeyBox.text_ == "Set key")
wheelKeyBox.EnableKeyboard = function(self, on) self.keyboard = on end
wheelKeyBox.LockHighlight = function(self) self.lit = true end
wheelKeyBox.UnlockHighlight = function(self) self.lit = false end
wheelKeyBox.scripts.OnClick(wheelKeyBox, "LeftButton")
assert(wheelKeyBox.text_ == "Press a key..." and wheelKeyBox.keyboard == true and keyBox.scripts.OnKeyDown == nil,
    "Only the clicked box records")
wheelKeyBox.scripts.OnKeyDown(wheelKeyBox, "LSHIFT")
assert(wheelKeyBox.scripts.OnKeyDown, "Modifiers alone keep waiting")
wheelKeyBox.scripts.OnKeyDown(wheelKeyBox, "R")
assert(bindings.R == "EMOTEAT_OPEN" and bindingSaves == 1, "The pressed key opens the wheel")
assert(wheelKeyBox.text_ == "R" and wheelKeyBox.keyboard == false and wheelKeyBox.scripts.OnKeyDown == nil)
SlashCmdList.EMOTEAT("bind")
assert(chat[#chat]:find("R opens the wheel"))
-- The custom shortcut can't take the wheel key, which is now bound.
SlashCmdList.EMOTEAT("key r")
assert(chat[#chat]:find("already bound to Open or close the wheel"))
wheelKeyBox.scripts.OnClick(wheelKeyBox, "RightButton")
assert(bindings.R == nil and wheelKeyBox.text_ == "Set key", "Right-click clears the wheel key")
inCombat = true
wheelKeyBox.scripts.OnClick(wheelKeyBox, "LeftButton")
wheelKeyBox.scripts.OnKeyDown(wheelKeyBox, "R")
assert(bindings.R == nil and chat[#chat]:find("after combat"), "Not in combat")
inCombat = false
SlashCmdList.EMOTEAT("key shift")

-- The settings window's icon hands out the same button, by drag or click.
local barIcon
for _, f in ipairs(frames) do
    if f.kind == "Button" and f.scripts.OnDragStart and rawget(f, "w") == 36 then barIcon = f end
end
assert(barIcon, "The settings window has the action bar button")
pickedMacro = nil
barIcon.scripts.OnDragStart(barIcon)
assert(pickedMacro == 1 and #macros == 1)
pickedMacro = nil
barIcon.scripts.OnClick(barIcon)
assert(pickedMacro == 1)
inCombat = true
pickedMacro = nil
barIcon.scripts.OnDragStart(barIcon)
assert(pickedMacro == nil and chat[#chat]:find("after combat"))
inCombat = false

-- A DoEmote error is reported instead of breaking the click.
DoEmote = function() error("blocked") end
addon.PerformEmote("WAVE", nil)
assert(chat[#chat]:find("could not perform /wave"))

io.write("Addon wiring tests passed.\n")
