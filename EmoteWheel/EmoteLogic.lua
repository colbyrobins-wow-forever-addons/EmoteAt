-- Client-independent logic: emote lists, saved settings, wheel geometry,
-- menu targets, and slash commands. No frames here, so tests can load it.
local _, addon = ...

addon.MIN_SLOTS = 4
addon.MAX_SLOTS = 16

-- Default wheel, clockwise from the top. Tokens are DoEmote tokens.
addon.DEFAULT_EMOTES = {
    {token = "WAVE", label = "Wave"},
    {token = "HELLO", label = "Hello"},
    {token = "HUG", label = "Hug"},
    {token = "CHEER", label = "Cheer"},
    {token = "DANCE", label = "Dance"},
    {token = "LAUGH", label = "Laugh"},
    {token = "THANK", label = "Thank"},
    {token = "BOW", label = "Bow"},
    {token = "SALUTE", label = "Salute"},
    {token = "APPLAUD", label = "Applaud"},
    {token = "FLEX", label = "Flex"},
    {token = "BYE", label = "Bye"},
}

local function CopyEmotes(list)
    local copy = {}
    for i, entry in ipairs(list) do
        copy[i] = {token = entry.token, label = entry.label}
    end
    return copy
end

-- Uppercase emote token, or nil when the text cannot be one.
function addon.NormalizeToken(text)
    if type(text) ~= "string" then return nil end
    local token = text:gsub("^%s*/?", ""):gsub("%s+$", ""):upper()
    if token == "" or not token:match("^[%u%d_]+$") then return nil end
    return token
end

-- "WAVE" -> "Wave", "SHY_SMILE" -> "Shy smile".
function addon.DefaultLabel(token)
    local words = token:lower():gsub("_", " ")
    return words:sub(1, 1):upper() .. words:sub(2)
end

local function ValidEmotes(list)
    if type(list) ~= "table" then return nil end
    local clean = {}
    for _, entry in ipairs(list) do
        local token = type(entry) == "table" and addon.NormalizeToken(entry.token)
        if token then
            local label = type(entry.label) == "string" and entry.label ~= "" and entry.label
            clean[#clean + 1] = {token = token, label = label or addon.DefaultLabel(token)}
        end
    end
    if #clean < addon.MIN_SLOTS or #clean > addon.MAX_SLOTS then return nil end
    return clean
end

-- Saved settings with defaults filled in. Damaged lists fall back to defaults.
function addon.LoadDB(saved)
    local db = type(saved) == "table" and saved or {}
    db.emotes = ValidEmotes(db.emotes) or CopyEmotes(addon.DEFAULT_EMOTES)
    -- Shift + right-click opens the wheel in place of the menu. On by default.
    if type(db.shiftOpen) ~= "boolean" then db.shiftOpen = true end
    return db
end

-- Offset of slot i of n from the wheel center: slot 1 at the top, clockwise.
function addon.SlotOffset(i, n, radius)
    local angle = math.pi / 2 - (i - 1) * 2 * math.pi / n
    return radius * math.cos(angle), radius * math.sin(angle)
end

-- Keeps a wheel of the given radius fully on screen.
function addon.ClampCenter(x, y, radius, width, height)
    local function clamp(v, size)
        if size <= 2 * radius then return size / 2 end
        return math.min(math.max(v, radius), size - radius)
    end
    return clamp(x, width), clamp(y, height)
end

local function Text(value, isSecret)
    if type(value) ~= "string" or (isSecret and isSecret(value)) or value == "" then
        return nil
    end
    return value
end

local function FullName(name, realm, isSecret)
    realm = Text(realm, isSecret)
    if realm and not name:find("-", 1, true) then return name .. "-" .. realm end
    return name
end

-- Who a right-click menu is for, as {name =, unit =}, or nil for no one or
-- yourself. api supplies UnitName, UnitIsUnit, and IsSecret from the client.
function addon.TargetFromMenu(contextData, api)
    if type(contextData) ~= "table" or contextData.isSelf == true then return nil end
    local unit = Text(contextData.unit)
    if unit and api.UnitIsUnit and api.UnitIsUnit(unit, "player") == true then return nil end

    local name
    if unit and api.UnitName then
        local unitName, realm = api.UnitName(unit)
        unitName = Text(unitName, api.IsSecret)
        if unitName then name = FullName(unitName, realm, api.IsSecret) end
    end
    if not name then
        local menuName = Text(contextData.name, api.IsSecret)
        if menuName then name = FullName(menuName, contextData.server, api.IsSecret) end
    end
    if not name and not unit then return nil end
    if name and api.PlayerName and name == api.PlayerName then return nil end
    return {name = name, unit = unit}
end

-- What to pass to DoEmote: the unit while it is still the same player,
-- otherwise the name (for a friend who is not your target, for example).
function addon.EmoteTarget(target, api)
    if type(target) ~= "table" then return nil end
    if target.unit and target.name and api.UnitName then
        local unitName, realm = api.UnitName(target.unit)
        unitName = Text(unitName, api.IsSecret)
        if unitName and FullName(unitName, realm, api.IsSecret) == target.name then
            return target.unit
        end
    end
    return target.name or target.unit
end

-- The unit a Shift + right-click landed on, or nil. focus is the frame under
-- the cursor: the game world (WorldFrame) means the player under the cursor,
-- and a unit frame (or a child of one) means its unit. Players only.
function addon.ShiftClickUnit(focus, api)
    if type(focus) ~= "table" then return nil end
    local unit
    if focus == api.WorldFrame then
        unit = "mouseover"
    else
        local frame = focus
        for _ = 1, 4 do
            if type(frame) ~= "table" then break end
            local value = frame.GetAttribute and frame:GetAttribute("unit")
            if type(value) ~= "string" then value = rawget(frame, "unit") end
            if type(value) == "string" and value ~= "" then
                unit = value
                break
            end
            frame = frame.GetParent and frame:GetParent()
        end
    end
    if not unit or api.UnitExists(unit) ~= true or api.UnitIsPlayer(unit) ~= true then
        return nil
    end
    return unit
end

-- The wheel's center: a small caption over a large title. Shows the hovered
-- emote, or who the wheel is for when nothing is hovered.
function addon.CenterText(target, entry)
    if type(entry) == "table" then
        return "/" .. entry.token:lower(), entry.label
    end
    if type(target) ~= "table" then return "Emote Wheel", "Emote" end
    local name = target.name
    if not name then return "Emote at", target.unit or "target" end
    return "Emote at", name:match("^[^-]+") or name
end

-- Moves current toward goal at speed per second, without overshooting.
function addon.Approach(current, goal, elapsed, speed)
    local step = elapsed * speed
    if current < goal then return math.min(current + step, goal) end
    return math.max(current - step, goal)
end

local HELP = {
    "Emote Wheel: right-click a player or friend and choose Emote Wheel,",
    "or Shift + right-click to open the wheel straight away.",
    "/ew - open the wheel for your target",
    "/ew shift on|off - turn the Shift + right-click shortcut on or off",
    "/ew list - show the wheel's emotes",
    "/ew set <slot> <emote> [label] - change a slot, e.g. /ew set 3 kiss",
    "/ew add <emote> [label] - add a slot (up to " .. addon.MAX_SLOTS .. ")",
    "/ew remove <slot> - remove a slot (at least " .. addon.MIN_SLOTS .. " remain)",
    "/ew reset - restore the default emotes",
}

-- Runs a settings command. Returns the lines to print, and true when the
-- command was "open" (no arguments) so the caller can show the wheel.
function addon.RunCommand(db, msg)
    local words = {}
    for word in tostring(msg or ""):gmatch("%S+") do words[#words + 1] = word end
    local cmd = (words[1] or ""):lower()
    local emotes = db.emotes

    if cmd == "" then return {}, true end
    if cmd == "help" then return HELP end
    if cmd == "list" then
        local lines = {"Emote Wheel slots:"}
        for i, entry in ipairs(emotes) do
            lines[#lines + 1] = ("%d. %s (/%s)"):format(i, entry.label, entry.token:lower())
        end
        return lines
    end
    if cmd == "shift" then
        local value = (words[2] or ""):lower()
        if value == "on" then
            db.shiftOpen = true
        elseif value == "off" then
            db.shiftOpen = false
        elseif value ~= "" then
            return {"Usage: /ew shift on|off"}
        end
        return {"Emote Wheel: Shift + right-click opens the wheel: "
            .. (db.shiftOpen and "on" or "off") .. "."}
    end
    if cmd == "reset" then
        db.emotes = CopyEmotes(addon.DEFAULT_EMOTES)
        return {"Emote Wheel: default emotes restored."}
    end

    local labelFrom = cmd == "set" and 4 or 3
    local label = table.concat(words, " ", labelFrom)
    if label == "" then label = nil end

    if cmd == "set" then
        local slot = tonumber(words[2])
        local token = addon.NormalizeToken(words[3])
        if not slot or slot ~= math.floor(slot) or slot < 1 or slot > #emotes or not token then
            return {"Usage: /ew set <slot 1-" .. #emotes .. "> <emote> [label]"}
        end
        emotes[slot] = {token = token, label = label or addon.DefaultLabel(token)}
        return {("Emote Wheel: slot %d is now %s."):format(slot, emotes[slot].label)}
    end
    if cmd == "add" then
        local token = addon.NormalizeToken(words[2])
        if not token then return {"Usage: /ew add <emote> [label]"} end
        if #emotes >= addon.MAX_SLOTS then
            return {"Emote Wheel: the wheel is full (" .. addon.MAX_SLOTS .. " slots)."}
        end
        emotes[#emotes + 1] = {token = token, label = label or addon.DefaultLabel(token)}
        return {("Emote Wheel: added %s as slot %d."):format(emotes[#emotes].label, #emotes)}
    end
    if cmd == "remove" then
        local slot = tonumber(words[2])
        if not slot or slot ~= math.floor(slot) or slot < 1 or slot > #emotes then
            return {"Usage: /ew remove <slot 1-" .. #emotes .. ">"}
        end
        if #emotes <= addon.MIN_SLOTS then
            return {"Emote Wheel: the wheel needs at least " .. addon.MIN_SLOTS .. " slots."}
        end
        local removed = table.remove(emotes, slot)
        return {("Emote Wheel: removed %s."):format(removed.label)}
    end
    return HELP
end
