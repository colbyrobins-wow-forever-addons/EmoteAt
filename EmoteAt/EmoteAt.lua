-- Wiring: saved settings, the right-click menu entry, emotes, and /ea.
local addonName, addon = ...

-- Right-click menus that name a player: target, party, raid, focus, friends
-- list, chat names, guild and community rosters, and recent allies.
addon.MENU_TAGS = {
    "MENU_UNIT_TARGET", "MENU_UNIT_PLAYER", "MENU_UNIT_PARTY", "MENU_UNIT_RAID_PLAYER",
    "MENU_UNIT_RAID", "MENU_UNIT_FOCUS", "MENU_UNIT_FRIEND", "MENU_UNIT_FRIEND_OFFLINE",
    "MENU_UNIT_BN_FRIEND", "MENU_UNIT_CHAT_ROSTER", "MENU_UNIT_COMMUNITIES_WOW_MEMBER",
    "MENU_UNIT_COMMUNITIES_GUILD_MEMBER", "MENU_UNIT_GUILD", "MENU_UNIT_GUILD_OFFLINE",
    "MENU_UNIT_RECENT_ALLY", "MENU_UNIT_RECENT_ALLY_OFFLINE",
}

local db

local function Print(line)
    DEFAULT_CHAT_FRAME:AddMessage("|cffd9a626Emote At|r: " .. line:gsub("^Emote At: ", ""))
end

local function IsSecret(value)
    return issecretvalue ~= nil and issecretvalue(value) == true
end

-- What a key is bound to, by its Key Bindings name ("Move Forward"), or nil
-- when nothing is. Includes bindings that addons set as overrides.
function addon.BindingOf(key)
    if not GetBindingAction then return nil end
    local ok, action = pcall(GetBindingAction, key, true)
    if not ok or type(action) ~= "string" or action == "" then return nil end
    local name = _G["BINDING_NAME_" .. action]
    return type(name) == "string" and name ~= "" and name or action
end

local function ClientApi()
    return {
        UnitName = UnitName,
        UnitIsUnit = UnitIsUnit,
        IsSecret = IsSecret,
        PlayerName = UnitName("player"),
    }
end

function addon.PerformEmote(token, target)
    local emoteTarget = addon.EmoteTarget(target, ClientApi())
    local ok, err = pcall(DoEmote, token, emoteTarget)
    if not ok then Print("could not perform /" .. token:lower() .. ": " .. tostring(err)) end
end

-- The game's target frame while it is showing, or nil.
local function ShownTargetFrame()
    local frame = TargetFrame
    if type(frame) == "table" and frame.IsVisible and frame:IsVisible() then return frame end
    return nil
end

-- Opens the wheel for target. For the player you have targeted it opens on
-- the target frame, however it was opened; otherwise around the cursor, or
-- in the middle of the screen when atCenter is true.
local function OpenFor(target, atCenter)
    local at = atCenter and "center" or nil
    local api = ClientApi()
    api.UnitExists = UnitExists
    local ok, isTarget = pcall(addon.IsCurrentTarget, target, api)
    if ok and isTarget then at = ShownTargetFrame() or at end
    addon.ShowWheel(db.emotes, target, at)
end

local function CloseMenus()
    local manager = Menu.GetManager and Menu.GetManager()
    if manager and manager.CloseMenus then manager:CloseMenus() end
end

-- Whether the chosen shortcut key (/ea key) is held.
local function ShortcutKeyDown()
    local key = db and db.openKey
    if key == "SHIFT" then return IsShiftKeyDown() == true end
    if key == "CTRL" then return IsControlKeyDown() == true end
    if key == "ALT" then return IsAltKeyDown() == true end
    if key == "CUSTOM" and IsKeyDown and db.customKey then
        -- Modifiers must match exactly, as with Key Bindings: Shift+G does
        -- not fire on G alone or on Ctrl+Shift+G.
        local base, mods = addon.SplitKeyCombo(db.customKey)
        if (IsShiftKeyDown() == true) ~= (mods.SHIFT == true)
            or (IsControlKeyDown() == true) ~= (mods.CTRL == true)
            or (IsAltKeyDown() == true) ~= (mods.ALT == true) then
            return false
        end
        local ok, down = pcall(IsKeyDown, base)
        return ok and down == true
    end
    return false
end

-- The key just pressed, with the modifiers held: "G" -> "SHIFT-G".
function addon.HeldCombo(key)
    local parts = {}
    if IsAltKeyDown() == true then parts[#parts + 1] = "ALT" end
    if IsControlKeyDown() == true then parts[#parts + 1] = "CTRL" end
    if IsShiftKeyDown() == true then parts[#parts + 1] = "SHIFT" end
    parts[#parts + 1] = key
    return table.concat(parts, "-")
end

-- Key + right-click opens the wheel, after this click finishes so its release
-- cannot close it, and after any menu has finished opening so it can be
-- closed. One click opens at most one wheel, even when it both opens a menu
-- and lands on a unit frame.
local shortcutPending = false
local function OpenFromShortcut(target)
    if shortcutPending then return end
    shortcutPending = true
    C_Timer.After(0, function()
        shortcutPending = false
        pcall(CloseMenus)
        OpenFor(target)
    end)
end

local function OnUnitMenu(_, root, contextData)
    if not db then return end
    local ok, target = pcall(addon.TargetFromMenu, contextData, ClientApi())
    if not ok or not target then return end
    root:CreateDivider()
    root:CreateButton("Emote At", function() OpenFor(target) end)
    if ShortcutKeyDown() then OpenFromShortcut(target) end
end

local function HookMenus()
    if not (Menu and Menu.ModifyMenu) then
        Print("this client has no right-click menu hooks; use /ea with a target instead.")
        return
    end
    for _, tag in ipairs(addon.MENU_TAGS) do
        pcall(Menu.ModifyMenu, tag, OnUnitMenu)
    end
end

-- /ea with no arguments: wheel for your current target (or no one).
-- atCenter: open in the middle of the screen, for the action bar button and
-- the key binding, where the cursor may be hidden or anywhere.
local function OpenForTarget(atCenter)
    local target
    if UnitExists("target") then
        target = addon.TargetFromMenu({unit = "target"}, ClientApi())
    end
    OpenFor(target, atCenter)
end

-- /ea button and the settings window's button icon.
function addon.GiveButton()
    local _, message = addon.PickupButton({
        InCombatLockdown = InCombatLockdown,
        GetMacroIndexByName = GetMacroIndexByName,
        GetNumMacros = GetNumMacros,
        CreateMacro = CreateMacro,
        PickupMacro = PickupMacro,
        maxMacros = MAX_ACCOUNT_MACROS,
    })
    if message then Print(message) end
end

-- What setting the wheel key needs from the client.
local function BindingApi()
    return {
        InCombatLockdown = InCombatLockdown,
        GetBindingKey = GetBindingKey,
        SetBinding = SetBinding,
        SaveBindings = SaveBindings,
        GetCurrentBindingSet = GetCurrentBindingSet,
        BindingOf = addon.BindingOf,
    }
end

-- The wheel key, for the settings window: addon.WheelKey() and
-- addon.ApplyWheelKey(text) -> ok, message.
function addon.CurrentWheelKey()
    return addon.WheelKey(BindingApi())
end

function addon.ApplyWheelKey(text)
    local api = BindingApi()
    api.shortcutKey = db and db.openKey == "CUSTOM" and db.customKey or nil
    return addon.SetWheelKey(text, api)
end

-- Key Bindings > Emote At. Bindings.xml runs /ea open.
BINDING_HEADER_EMOTEAT = "Emote At"
BINDING_NAME_EMOTEAT_OPEN = "Open or close the wheel for your target"

SLASH_EMOTEAT1 = "/emoteat"
SLASH_EMOTEAT2 = "/ea"
SlashCmdList.EMOTEAT = function(msg)
    if not db then return end
    local lines, action = addon.RunCommand(db, msg, BindingApi())
    for _, line in ipairs(lines) do Print(line) end
    if action == "wheel" then
        OpenForTarget()
        return
    end
    if action == "open" then
        -- Pressing the button again closes the wheel: a controller has no
        -- easy "click outside".
        if addon.IsWheelShown() then addon.HideWheel() else OpenForTarget(true) end
        return
    end
    if addon.IsWheelShown() then addon.HideWheel() end
    if action == "button" then
        addon.GiveButton()
    elseif action == "settings" then
        addon.OpenSettings()
    else
        addon.RefreshSettings()   -- show slash-command changes in an open window
    end
end

local function MouseFocus()
    if GetMouseFoci then
        local foci = GetMouseFoci()
        return type(foci) == "table" and foci[1] or nil
    end
    return GetMouseFocus and GetMouseFocus() or nil
end

-- Key + right-click on a player in the world or on a unit frame. The game
-- opens no menu for these with Shift held, so the menu hook never sees them.
-- If Ctrl or Alt does open a menu, OpenFromShortcut closes it.
local function OnGlobalMouseUp(button)
    if button ~= "RightButton" or not ShortcutKeyDown() then return end
    local unit = addon.ShiftClickUnit(MouseFocus(), {
        WorldFrame = WorldFrame,
        UnitExists = UnitExists,
        UnitIsPlayer = UnitIsPlayer,
    })
    if not unit then return end
    local target = addon.TargetFromMenu({unit = unit}, ClientApi())
    if target then OpenFromShortcut(target) end
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(self, event, arg1)
    if event == "GLOBAL_MOUSE_UP" then
        -- Guarded: unit checks can meet restricted values in some instances.
        pcall(OnGlobalMouseUp, arg1)
        return
    end
    if arg1 ~= addonName then return end
    self:UnregisterEvent("ADDON_LOADED")
    EmoteAtDB = addon.LoadDB(EmoteAtDB)
    db = EmoteAtDB
    addon.db = db
    HookMenus()
    local ok, err = pcall(addon.RegisterSettings)
    if not ok then Print("could not add the settings window: " .. tostring(err)) end
    pcall(self.RegisterEvent, self, "GLOBAL_MOUSE_UP")
end)
