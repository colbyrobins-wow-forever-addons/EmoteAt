-- Client-independent logic: emote lists, saved settings, wheel geometry,
-- menu targets, and slash commands. No frames here, so tests can load it.
local _, addon = ...

addon.MIN_SLOTS = 4
addon.MAX_SLOTS = 16

-- Keys that can be held with right-click to open the wheel straight away,
-- with the name shown in messages. "OFF" turns the shortcut off, and
-- "CUSTOM" uses db.customKey, any other key (checked with IsKeyDown).
addon.OPEN_KEYS = {SHIFT = "Shift", CTRL = "Ctrl", ALT = "Alt", OFF = "off", CUSTOM = "custom"}
local KEY_WORDS = {
    SHIFT = "SHIFT", LSHIFT = "SHIFT", RSHIFT = "SHIFT",
    CTRL = "CTRL", LCTRL = "CTRL", RCTRL = "CTRL", CONTROL = "CTRL",
    ALT = "ALT", LALT = "ALT", RALT = "ALT",
    OFF = "OFF", NONE = "OFF",
}
-- Named keys as the game calls them. Escape is left out (it closes things),
-- and so are mouse buttons 1 and 2 (the click itself).
local NAMED_KEYS = {}
for _, name in ipairs({
    "SPACE", "TAB", "CAPSLOCK", "BACKSPACE", "ENTER", "INSERT", "DELETE", "HOME", "END",
    "PAGEUP", "PAGEDOWN", "UP", "DOWN", "LEFT", "RIGHT", "NUMLOCK", "PRINTSCREEN",
    "SCROLLLOCK", "PAUSE", "NUMPADPLUS", "NUMPADMINUS", "NUMPADMULTIPLY",
    "NUMPADDIVIDE", "NUMPADDECIMAL",
}) do NAMED_KEYS[name] = true end

-- A single key as IsKeyDown takes it ("G", "F5", "NUMPAD3", "BUTTON4", "`"),
-- or nil.
local function BaseKey(key)
    if key:match("^[%u%d]$") or key:match("^%p$") or NAMED_KEYS[key] then return key end
    local f = tonumber(key:match("^F(%d%d?)$"))
    if f and f >= 1 and f <= 24 then return key end
    if key:match("^NUMPAD%d$") then return key end
    local button = tonumber(key:match("^BUTTON(%d%d?)$"))
    if button and button >= 3 and button <= 31 then return key end
    return nil
end

-- Modifiers in the order the game writes them in bindings: "ALT-CTRL-SHIFT-G".
local MODIFIER_ORDER = {"ALT", "CTRL", "SHIFT"}
local MODIFIER_NAMES = {ALT = "ALT", CTRL = "CTRL", CONTROL = "CTRL", SHIFT = "SHIFT"}

-- A key, with any Shift, Ctrl, and Alt modifiers, as the game names it in
-- bindings ("G", "SHIFT-G", "CTRL-SHIFT-F5", "SHIFT--" for Shift + minus).
-- Accepts "-" or "+" between parts, in any order. nil when it is not a key
-- that can be the shortcut.
function addon.NormalizeKeyName(text)
    if type(text) ~= "string" then return nil end
    local rest = text:match("^%s*(.-)%s*$"):upper()
    local mods = {}
    while true do
        local word, after = rest:match("^(%u+)[%-%+](.+)$")
        local mod = word and MODIFIER_NAMES[word]
        if not mod or mods[mod] then break end
        mods[mod] = true
        rest = after
    end
    local key = BaseKey(rest)
    if not key then return nil end
    local parts = {}
    for _, mod in ipairs(MODIFIER_ORDER) do
        if mods[mod] then parts[#parts + 1] = mod end
    end
    parts[#parts + 1] = key
    return table.concat(parts, "-")
end

-- Splits a NormalizeKeyName result into its key and a set of modifiers:
-- "CTRL-SHIFT-G" -> "G", {CTRL = true, SHIFT = true}.
function addon.SplitKeyCombo(combo)
    local mods = {}
    while true do
        local mod, after = combo:match("^(%u+)%-(.+)$")
        if not (mod and MODIFIER_NAMES[mod]) then break end
        mods[mod] = true
        combo = after
    end
    return combo, mods
end

-- "CTRL-SHIFT-G" -> "Ctrl+Shift+G", for messages and the settings window.
function addon.KeyComboText(combo)
    local key, mods = addon.SplitKeyCombo(combo)
    local parts = {}
    for _, mod in ipairs(MODIFIER_ORDER) do
        if mods[mod] then parts[#parts + 1] = addon.OPEN_KEYS[mod] end
    end
    parts[#parts + 1] = key
    return table.concat(parts, "+")
end

-- Sets the shortcut from a word or key name: shift, ctrl, alt, off, or any
-- other key. bindingOf(key), when given, names what the key is already bound
-- to (or returns nil), and a bound key is refused so the shortcut never
-- fights a binding. Returns true, or false, a message, and why: "invalid"
-- or "bound".
function addon.SetOpenKey(db, text, bindingOf)
    local word = type(text) == "string" and text:match("^%s*(.-)%s*$"):upper() or ""
    if KEY_WORDS[word] then
        db.openKey = KEY_WORDS[word]
        return true
    end
    local key = addon.NormalizeKeyName(text)
    if not key then
        return false, "Emote At: that key can't be the shortcut. Try shift, ctrl, alt, or a key such as g.",
            "invalid"
    end
    local bound = bindingOf and bindingOf(key)
    if bound then
        return false, ("Emote At: %s is already bound to %s. Choose another, "
            .. "or clear it in Key Bindings."):format(addon.KeyComboText(key), bound), "bound"
    end
    db.openKey, db.customKey = "CUSTOM", key
    return true
end

-- How the current shortcut key is named in messages, or nil when Other key
-- is chosen but no key is set yet.
function addon.OpenKeyName(db)
    if db.openKey == "CUSTOM" then return db.customKey and addon.KeyComboText(db.customKey) end
    return addon.OPEN_KEYS[db.openKey]
end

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
    -- Key + right-click opens the wheel in place of the menu. Shift by default;
    -- 1.0.0 saved only an on/off switch, shiftOpen.
    -- "CUSTOM" with no key is kept: Other key is chosen, waiting for a key.
    db.customKey = addon.NormalizeKeyName(db.customKey)
    if not addon.OPEN_KEYS[db.openKey] then
        db.openKey = db.shiftOpen == false and "OFF" or "SHIFT"
    end
    db.shiftOpen = nil
    if not (addon.STYLE_BY_ID and addon.STYLE_BY_ID[db.wheelStyle]) then db.wheelStyle = "gold" end
    return db
end

-- Wheel designs (Styles.lua). A design is named by its id, its name in any
-- case and spacing, or its number in the list.
local function FindStyle(text)
    local styles = addon.WHEEL_STYLES or {}
    local n = tonumber(text)
    if n then return styles[n] end
    local wanted = tostring(text or ""):lower():gsub("%s+", "")
    for _, style in ipairs(styles) do
        if style.id == wanted or style.name:lower():gsub("%s+", "") == wanted then return style end
    end
    return nil
end

function addon.SetStyle(db, text)
    local style = FindStyle(text)
    if not style then return false, "Emote At: no wheel design called " .. tostring(text) .. "." end
    db.wheelStyle = style.id
    return true
end

-- The design delta places after the current one, wrapping around.
function addon.StepStyle(db, delta)
    local styles = addon.WHEEL_STYLES
    local index = addon.StyleIndex(db)
    db.wheelStyle = styles[(index - 1 + delta) % #styles + 1].id
    return true
end

function addon.StyleIndex(db)
    for i, style in ipairs(addon.WHEEL_STYLES) do
        if style.id == db.wheelStyle then return i end
    end
    return 1
end

function addon.StyleName(db)
    local style = addon.STYLE_BY_ID[db.wheelStyle]
    return style and style.name or db.wheelStyle
end

-- Ring radius for n buttons of the given diameter: the design's radius, or
-- wider when that would crowd them. Neighbors keep a gap of at least half the
-- hover growth, so a hovered button never touches the next one.
addon.HOVER_GROW = 6
function addon.RingRadius(radius, slot, n)
    local needed = (slot + addon.HOVER_GROW / 2) / (2 * math.sin(math.pi / math.max(n, 2)))
    return math.max(radius, needed)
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

-- Whether target ({name =, unit =}) is the player you have targeted, so the
-- wheel can open on the target frame. api: UnitExists, UnitIsUnit, UnitName,
-- IsSecret.
function addon.IsCurrentTarget(target, api)
    if type(target) ~= "table" or api.UnitExists("target") ~= true then return false end
    if target.unit and api.UnitIsUnit(target.unit, "target") == true then return true end
    if target.name then
        local name, realm = api.UnitName("target")
        name = Text(name, api.IsSecret)
        return name ~= nil and FullName(name, realm, api.IsSecret) == target.name
    end
    return false
end

-- The wheel key: a key binding (Key Bindings > Emote At) that opens the
-- wheel for your target. Unlike the right-click shortcut it replaces what
-- the key did, as Key Bindings does.
addon.BINDING = "EMOTEAT_OPEN"

-- The key bound to the wheel, or nil. api: GetBindingKey.
function addon.WheelKey(api)
    if not api.GetBindingKey then return nil end
    local key = api.GetBindingKey(addon.BINDING)
    return type(key) == "string" and key ~= "" and key or nil
end

-- Binds text (a key such as "r" or "shift+g", or "off") to the wheel,
-- replacing any key it had. api: InCombatLockdown, GetBindingKey,
-- SetBinding, SaveBindings, GetCurrentBindingSet, BindingOf, and
-- shortcutKey (the custom right-click key, which can't also be the wheel
-- key). Returns true or false, and a message.
function addon.SetWheelKey(text, api)
    if api.InCombatLockdown() then
        return false, "Emote At: change the wheel key after combat."
    end
    local word = type(text) == "string" and text:match("^%s*(.-)%s*$"):upper() or ""
    local key
    if word ~= "OFF" and word ~= "NONE" then
        key = addon.NormalizeKeyName(text)
        if not key then
            return false, "Emote At: that key can't open the wheel. Try a key such as r, or shift+g."
        end
        if key == api.shortcutKey then
            return false, ("Emote At: %s is your right-click shortcut. Choose another key."):format(
                addon.KeyComboText(key))
        end
    end
    local old = {}
    while true do
        local bound = addon.WheelKey(api)
        if not bound or #old >= 8 then break end
        old[#old + 1] = bound
        api.SetBinding(bound, nil)
    end
    if not key then
        api.SaveBindings(api.GetCurrentBindingSet())
        if #old == 0 then return true, "Emote At: no wheel key is set." end
        return true, "Emote At: the wheel key is off."
    end
    local replaced = api.BindingOf and api.BindingOf(key)
    api.SetBinding(key, addon.BINDING)
    if addon.WheelKey(api) ~= key then
        for _, bound in ipairs(old) do api.SetBinding(bound, addon.BINDING) end
        return false, "Emote At: the game would not bind " .. addon.KeyComboText(key) .. "."
    end
    api.SaveBindings(api.GetCurrentBindingSet())
    local message = ("Emote At: %s opens the wheel for your target."):format(addon.KeyComboText(key))
    if replaced then message = message .. (" It was %s."):format(replaced) end
    return true, message
end

-- The unit a shortcut right-click landed on, or nil. focus is the frame under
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

-- Moves current toward goal at speed per second, without overshooting.
function addon.Approach(current, goal, elapsed, speed)
    local step = elapsed * speed
    if current < goal then return math.min(current + step, goal) end
    return math.max(current - step, goal)
end

-- Settings window edits. Each returns true when it changed something, or
-- false and a message to show.

-- Puts the emote typed in a slot's box into that slot. A slot keeps its
-- custom label while its emote stays the same.
function addon.EditSlot(db, slot, text)
    local entry = db.emotes[slot]
    if not entry then return false end
    local token = addon.NormalizeToken(text)
    if not token then
        return false, "Emote At: type an emote name such as wave or hug."
    end
    if token == entry.token then return false end
    db.emotes[slot] = {token = token, label = addon.DefaultLabel(token)}
    return true
end

-- Adds a slot holding the first default emote not already on the wheel.
function addon.AddSlot(db)
    local emotes = db.emotes
    if #emotes >= addon.MAX_SLOTS then
        return false, "Emote At: the wheel is full (" .. addon.MAX_SLOTS .. " slots)."
    end
    local used = {}
    for _, entry in ipairs(emotes) do used[entry.token] = true end
    local pick = addon.DEFAULT_EMOTES[1]
    for _, entry in ipairs(addon.DEFAULT_EMOTES) do
        if not used[entry.token] then
            pick = entry
            break
        end
    end
    emotes[#emotes + 1] = {token = pick.token, label = pick.label}
    return true
end

-- Moves slot from to position to, shifting the slots between. An emote keeps
-- its label when it moves.
function addon.MoveSlot(db, from, to)
    local emotes = db.emotes
    if not emotes[from] or not emotes[to] or from == to then return false end
    table.insert(emotes, to, table.remove(emotes, from))
    return true
end

function addon.RemoveLastSlot(db)
    if #db.emotes <= addon.MIN_SLOTS then
        return false, "Emote At: the wheel needs at least " .. addon.MIN_SLOTS .. " slots."
    end
    table.remove(db.emotes)
    return true
end

function addon.ResetEmotes(db)
    db.emotes = CopyEmotes(addon.DEFAULT_EMOTES)
    return true
end

-- The action bar button is an ordinary general macro, so controller addons
-- and bar paging treat it like any other action.
addon.MACRO_NAME = "Emote At"
addon.MACRO_ICON = "Spell_Shadow_SoothingKiss"
addon.MACRO_BODY = "/ea open"

-- Puts the Emote At macro on the cursor, creating it first if needed.
-- api: InCombatLockdown, GetMacroIndexByName, GetNumMacros, CreateMacro,
-- PickupMacro, and maxMacros (the general macro limit). Returns true and a
-- message on success, or false and the reason.
function addon.PickupButton(api)
    if api.InCombatLockdown() then
        return false, "Emote At: get the action bar button after combat."
    end
    local index = api.GetMacroIndexByName(addon.MACRO_NAME) or 0
    if index == 0 then
        local general = api.GetNumMacros() or 0
        if general >= (api.maxMacros or 120) then
            return false, "Emote At: your general macros are full. Delete one, then try again."
        end
        local ok, created = pcall(api.CreateMacro, addon.MACRO_NAME, addon.MACRO_ICON,
            addon.MACRO_BODY, nil)
        if not ok or type(created) ~= "number" or created == 0 then
            return false, "Emote At: could not create the button macro."
        end
        index = created
    end
    api.PickupMacro(index)
    return true, "Emote At: drop the button on an action bar. "
        .. "It opens the wheel for your target; press it again to close."
end

local HELP = {
    "Emote At: right-click a player or friend and choose Emote At,",
    "or hold a key (Shift by default) while you right-click to skip the menu.",
    "/ea - open the wheel for your target",
    "/ea open - open or close the wheel for your target, in the middle of the screen",
    "/ea button - put an Emote At button on your cursor to drop on an action bar",
    "/ea bind <key>|off - press a key, e.g. /ea bind r, to open the wheel for your target",
    "/ea config - open the settings window",
    "/ea key shift|ctrl|alt|off|<key> - choose the shortcut key, e.g. /ea key g",
    "/ea style [design] - list the wheel designs, or choose one",
    "/ea list - show the wheel's emotes",
    "/ea set <slot> <emote> [label] - change a slot, e.g. /ea set 3 kiss",
    "/ea add <emote> [label] - add a slot (up to " .. addon.MAX_SLOTS .. ")",
    "/ea remove <slot> - remove a slot (at least " .. addon.MIN_SLOTS .. " remain)",
    "/ea move <slot> up|down|<new slot> - move an emote, e.g. /ea move 5 1",
    "/ea reset - restore the default emotes",
}

local SETTINGS_WORDS = {config = true, options = true, settings = true}

-- Runs a settings command. Returns the lines to print, and "wheel" (no
-- arguments), "open" (toggle a centered wheel), "button" (pick up the action
-- bar button), or "settings" when the caller has more to do.
-- api.BindingOf, when given, refuses keys already bound.
function addon.RunCommand(db, msg, api)
    local words = {}
    for word in tostring(msg or ""):gmatch("%S+") do words[#words + 1] = word end
    local cmd = (words[1] or ""):lower()
    local emotes = db.emotes

    if cmd == "" then return {}, "wheel" end
    if SETTINGS_WORDS[cmd] then return {}, "settings" end
    if cmd == "open" then return {}, "open" end
    if cmd == "button" then return {}, "button" end
    if cmd == "bind" then
        if not (api and api.SetBinding) then return {"Emote At: key bindings aren't available."} end
        local value = table.concat(words, " ", 2)
        if value == "" then
            local key = addon.WheelKey(api)
            if not key then
                return {"Emote At: no wheel key is set. Choose one with /ea bind <key>, e.g. /ea bind r."}
            end
            return {("Emote At: %s opens the wheel for your target."):format(addon.KeyComboText(key))}
        end
        local keyApi = setmetatable({shortcutKey = db.openKey == "CUSTOM" and db.customKey or nil},
            {__index = api})
        local _, message = addon.SetWheelKey(value, keyApi)
        return {message}
    end
    if cmd == "help" then return HELP end
    if cmd == "list" then
        local lines = {"Emote At slots:"}
        for i, entry in ipairs(emotes) do
            lines[#lines + 1] = ("%d. %s (/%s)"):format(i, entry.label, entry.token:lower())
        end
        return lines
    end
    if cmd == "key" or cmd == "shift" then
        local value = (words[2] or ""):lower()
        if cmd == "shift" then
            -- "/ea shift on|off" is the 1.0.0 form and still works.
            if value == "on" or value == "off" then
                db.openKey = value == "on" and "SHIFT" or "OFF"
            elseif value ~= "" then
                return {"Usage: /ea key shift|ctrl|alt|off|<key>"}
            end
        elseif value ~= "" then
            local ok, message, why = addon.SetOpenKey(db, value, api and api.BindingOf)
            if why == "bound" then return {message} end
            if not ok then return {"Usage: /ea key shift|ctrl|alt|off|<key>, e.g. /ea key g"} end
        end
        if db.openKey == "OFF" then
            return {"Emote At: the right-click shortcut is off."}
        end
        if not addon.OpenKeyName(db) then
            return {"Emote At: no shortcut key is set yet. Choose one with /ea key <key> or /ea config."}
        end
        return {("Emote At: %s + right-click opens the wheel."):format(addon.OpenKeyName(db))}
    end
    if cmd == "style" or cmd == "design" then
        local wanted = table.concat(words, " ", 2)
        if wanted == "" then
            local lines = {"Emote At wheel designs (/ea style <name or number>):"}
            for i, style in ipairs(addon.WHEEL_STYLES) do
                local mark = style.id == db.wheelStyle and " (current)" or ""
                lines[#lines + 1] = ("%d. %s%s"):format(i, style.name, mark)
            end
            return lines
        end
        local ok, message = addon.SetStyle(db, wanted)
        if not ok then return {message} end
        return {"Emote At: wheel design is now " .. addon.StyleName(db) .. "."}
    end
    if cmd == "reset" then
        addon.ResetEmotes(db)
        return {"Emote At: default emotes restored."}
    end

    local labelFrom = cmd == "set" and 4 or 3
    local label = table.concat(words, " ", labelFrom)
    if label == "" then label = nil end

    if cmd == "set" then
        local slot = tonumber(words[2])
        local token = addon.NormalizeToken(words[3])
        if not slot or slot ~= math.floor(slot) or slot < 1 or slot > #emotes or not token then
            return {"Usage: /ea set <slot 1-" .. #emotes .. "> <emote> [label]"}
        end
        emotes[slot] = {token = token, label = label or addon.DefaultLabel(token)}
        return {("Emote At: slot %d is now %s."):format(slot, emotes[slot].label)}
    end
    if cmd == "add" then
        local token = addon.NormalizeToken(words[2])
        if not token then return {"Usage: /ea add <emote> [label]"} end
        if #emotes >= addon.MAX_SLOTS then
            return {"Emote At: the wheel is full (" .. addon.MAX_SLOTS .. " slots)."}
        end
        emotes[#emotes + 1] = {token = token, label = label or addon.DefaultLabel(token)}
        return {("Emote At: added %s as slot %d."):format(emotes[#emotes].label, #emotes)}
    end
    if cmd == "move" then
        local slot = tonumber(words[2])
        local where = (words[3] or ""):lower()
        local to = where == "up" and slot and slot - 1 or where == "down" and slot and slot + 1
            or tonumber(where)
        local usage = {"Usage: /ea move <slot 1-" .. #emotes .. "> up|down|<new slot>"}
        if not slot or slot ~= math.floor(slot) or not to or to ~= math.floor(to) then return usage end
        if not emotes[slot] then return usage end
        if not emotes[to] then
            return {("Emote At: slot %d can't move %s."):format(slot, where == "up" and "up" or "down")}
        end
        local moved = emotes[slot].label
        if not addon.MoveSlot(db, slot, to) then
            return {("Emote At: %s is already slot %d."):format(moved, slot)}
        end
        return {("Emote At: %s is now slot %d."):format(moved, to)}
    end
    if cmd == "remove" then
        local slot = tonumber(words[2])
        if not slot or slot ~= math.floor(slot) or slot < 1 or slot > #emotes then
            return {"Usage: /ea remove <slot 1-" .. #emotes .. ">"}
        end
        if #emotes <= addon.MIN_SLOTS then
            return {"Emote At: the wheel needs at least " .. addon.MIN_SLOTS .. " slots."}
        end
        local removed = table.remove(emotes, slot)
        return {("Emote At: removed %s."):format(removed.label)}
    end
    return HELP
end
