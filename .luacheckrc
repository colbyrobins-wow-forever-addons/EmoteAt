-- Lints the addon only. Tests stub the WoW API with globals on purpose.
std = "lua51"
max_line_length = false

ignore = {
    "212/self", -- Frame methods keep self for a consistent signature.
}

-- Globals the addon writes.
globals = {
    "BINDING_HEADER_EMOTEAT",
    "BINDING_NAME_EMOTEAT_OPEN",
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
    "CreateMacro",
    "DEFAULT_CHAT_FRAME",
    "DoEmote",
    "GetBindingAction",
    "GetBindingKey",
    "GetCursorPosition",
    "GetCurrentBindingSet",
    "GetMacroIndexByName",
    "GetMouseFoci",
    "GetMouseFocus",
    "GetNumMacros",
    "InCombatLockdown",
    "InterfaceOptions_AddCategory",
    "InterfaceOptionsFrame_OpenToCategory",
    "IsAltKeyDown",
    "IsControlKeyDown",
    "IsKeyDown",
    "IsShiftKeyDown",
    "issecretvalue",
    "MAX_ACCOUNT_MACROS",
    "Menu",
    "MenuUtil",
    "PickupMacro",
    "PlaySound",
    "RAID_CLASS_COLORS",
    "SaveBindings",
    "SetBinding",
    "Settings",
    "SOUNDKIT",
    "TargetFrame",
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
