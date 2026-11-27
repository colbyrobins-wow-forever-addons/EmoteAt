-- Lints the addon only. Tests stub the WoW API with globals on purpose.
std = "lua51"
max_line_length = false

ignore = {
    "212/self", -- Frame methods keep self for a consistent signature.
}

-- Globals the addon writes.
globals = {
    "EmoteWheelDB",
    "SLASH_EMOTEWHEEL1",
    "SLASH_EMOTEWHEEL2",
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
    "GetCursorPosition",
    "GetMouseFoci",
    "GetMouseFocus",
    "IsShiftKeyDown",
    "issecretvalue",
    "Menu",
    "PlaySound",
    "RAID_CLASS_COLORS",
    "SOUNDKIT",
    "UIParent",
    "UISpecialFrames",
    "UnitClass",
    "UnitExists",
    "UnitIsPlayer",
    "UnitIsUnit",
    "UnitName",
    "WorldFrame",
}
