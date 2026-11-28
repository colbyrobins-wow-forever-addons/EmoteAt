-- Lints the addon only. Tests stub the WoW API with globals on purpose.
std = "lua51"
max_line_length = false

ignore = {
    "212/self", -- Frame methods keep self for a consistent signature.
}

-- Globals the addon writes.
globals = {
    "EmoteAtDB",
    "SLASH_EMOTEAT1",
    "SLASH_EMOTEAT2",
    "SlashCmdList",
}

-- WoW API. Add new names here so typos still fail the lint.
read_globals = {
    "C_ClassColor",
    "C_Timer",
    "CreateColor",
    "CreateFrame",
    "DEFAULT_CHAT_FRAME",
    "DoEmote",
    "GetBindingAction",
    "GetCursorPosition",
    "GetMouseFoci",
    "GetMouseFocus",
    "InCombatLockdown",
    "InterfaceOptions_AddCategory",
    "InterfaceOptionsFrame_OpenToCategory",
    "IsAltKeyDown",
    "IsControlKeyDown",
    "IsKeyDown",
    "IsShiftKeyDown",
    "issecretvalue",
    "Menu",
    "MenuUtil",
    "PlaySound",
    "RAID_CLASS_COLORS",
    "Settings",
    "SOUNDKIT",
    "UIParent",
    "UIDropDownMenu_AddButton",
    "UIDropDownMenu_CreateInfo",
    "UIDropDownMenu_Initialize",
    "UIDropDownMenu_SetText",
    "UIDropDownMenu_SetWidth",
    "UISpecialFrames",
    "UnitClass",
    "UnitExists",
    "UnitIsPlayer",
    "UnitIsUnit",
    "UnitName",
    "WorldFrame",
}
