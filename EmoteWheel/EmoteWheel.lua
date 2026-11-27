-- Wiring: saved settings, the right-click menu entry, emotes, and /ew.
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
    DEFAULT_CHAT_FRAME:AddMessage("|cffd9a626Emote Wheel|r: " .. line:gsub("^Emote Wheel: ", ""))
end

local function IsSecret(value)
    return issecretvalue ~= nil and issecretvalue(value) == true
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

-- The target's class color as {r, g, b}, when the client will say.
local function ClassColor(target)
    local unit = addon.EmoteTarget(target, ClientApi())
    if not unit or unit ~= (target and target.unit) then return nil end
    local _, classFile = UnitClass(unit)
    if type(classFile) ~= "string" or IsSecret(classFile) then return nil end
    local color = C_ClassColor and C_ClassColor.GetClassColor(classFile)
        or (RAID_CLASS_COLORS and RAID_CLASS_COLORS[classFile])
    if not color then return nil end
    return {color.r, color.g, color.b}
end

local function OpenFor(target)
    local ok, color = pcall(ClassColor, target)
    addon.ShowWheel(db.emotes, target, ok and color or nil)
end

local function CloseMenus()
    local manager = Menu.GetManager and Menu.GetManager()
    if manager and manager.CloseMenus then manager:CloseMenus() end
end

-- Shift + right-click: swap the menu for the wheel. Waits a frame so the menu
-- finishes opening before it is closed.
local function SwapMenuForWheel(target)
    C_Timer.After(0, function()
        pcall(CloseMenus)
        OpenFor(target)
    end)
end

local function OnUnitMenu(_, root, contextData)
    if not db then return end
    local ok, target = pcall(addon.TargetFromMenu, contextData, ClientApi())
    if not ok or not target then return end
    root:CreateDivider()
    root:CreateButton("Emote Wheel", function() OpenFor(target) end)
    if db.shiftOpen and IsShiftKeyDown() then SwapMenuForWheel(target) end
end

local function HookMenus()
    if not (Menu and Menu.ModifyMenu) then
        Print("this client has no right-click menu hooks; use /ew with a target instead.")
        return
    end
    for _, tag in ipairs(addon.MENU_TAGS) do
        pcall(Menu.ModifyMenu, tag, OnUnitMenu)
    end
end

-- /ew with no arguments: wheel for your current target (or no one).
local function OpenForTarget()
    local target
    if UnitExists("target") then
        target = addon.TargetFromMenu({unit = "target"}, ClientApi())
    end
    OpenFor(target)
end

SLASH_EMOTEWHEEL1 = "/emotewheel"
SLASH_EMOTEWHEEL2 = "/ew"
SlashCmdList.EMOTEWHEEL = function(msg)
    if not db then return end
    local lines, open = addon.RunCommand(db, msg)
    for _, line in ipairs(lines) do Print(line) end
    if open then
        OpenForTarget()
    elseif addon.IsWheelShown() then
        addon.HideWheel()
    end
end

local function MouseFocus()
    if GetMouseFoci then
        local foci = GetMouseFoci()
        return type(foci) == "table" and foci[1] or nil
    end
    return GetMouseFocus and GetMouseFocus() or nil
end

-- Shift + right-click on a player in the world or on a unit frame. The game
-- opens no menu for these with Shift held, so the menu hook never sees them.
local function OnGlobalMouseUp(button)
    if button ~= "RightButton" or not db.shiftOpen or not IsShiftKeyDown() then return end
    local unit = addon.ShiftClickUnit(MouseFocus(), {
        WorldFrame = WorldFrame,
        UnitExists = UnitExists,
        UnitIsPlayer = UnitIsPlayer,
    })
    if not unit then return end
    local target = addon.TargetFromMenu({unit = unit}, ClientApi())
    -- Open after this click finishes, so its release cannot close the wheel.
    if target then C_Timer.After(0, function() OpenFor(target) end) end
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
    EmoteWheelDB = addon.LoadDB(EmoteWheelDB)
    db = EmoteWheelDB
    HookMenus()
    pcall(self.RegisterEvent, self, "GLOBAL_MOUSE_UP")
end)
