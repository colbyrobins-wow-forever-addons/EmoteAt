-- Settings window: the shortcut key and the wheel's emotes. Listed under
-- Options > AddOns > Emote At, and opened with /ea config. Changes save as
-- they are made.
local _, addon = ...

local ROWS = addon.MAX_SLOTS / 2   -- two columns of slots
local ROW_HEIGHT = 26

local panel, category
local registered = false
local slotBoxes = {}
local addButton, removeButton, keyBox, keyNote

-- The shortcut is one box, as in Key Bindings: click it, then press what to
-- hold. Shift, Ctrl, or Alt pressed and released alone picks that key;
-- pressed with another key or mouse button, it makes a combination.
local capturing = false
local pendingModifier          -- a modifier pressed while recording, not yet used
local note                     -- {text, r, g, b} shown in place of the usual note
local NOTE_IDLE = "Click the box, then press the key or combination to hold."
local NOTE_RECORDING = "Press a key, a combination, or a mouse button. "
    .. "Escape or right-click cancels."
local MODIFIER_KEYS = {
    LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LALT = true, RALT = true,
}

local function Print(line)
    DEFAULT_CHAT_FRAME:AddMessage("|cffd9a626Emote At|r: " .. line:gsub("^Emote At: ", ""))
end

local function KeyBoxText(db)
    if db.openKey == "OFF" then return "|cff808080Off|r" end
    return addon.OpenKeyName(db) or "|cff808080Not set|r"
end

function addon.RefreshSettings()
    local db = addon.db
    if not panel or not db then return end
    if capturing then
        keyBox:SetText("Press a key...")
        keyBox:LockHighlight()
        keyNote:SetText(NOTE_RECORDING)
        keyNote:SetTextColor(1, 0.82, 0)
    else
        keyBox:SetText(KeyBoxText(db))
        keyBox:UnlockHighlight()
        keyNote:SetText(note and note[1] or NOTE_IDLE)
        keyNote:SetTextColor(note and note[2] or 0.8, note and note[3] or 0.8, note and note[4] or 0.8)
    end
    for i, box in ipairs(slotBoxes) do
        local entry = db.emotes[i]
        box.number:SetShown(entry ~= nil)
        box:SetShown(entry ~= nil)
        if entry then box:SetText(entry.token:lower()) end
    end
    addButton:SetEnabled(#db.emotes < addon.MAX_SLOTS)
    removeButton:SetEnabled(#db.emotes > addon.MIN_SLOTS)
end

-- Runs a settings edit, reports its message, and redraws the window.
-- Returns the message, if any.
local function Apply(edit, ...)
    if not addon.db then return end
    local _, message = edit(addon.db, ...)
    if message then Print(message) end
    if addon.IsWheelShown() then addon.HideWheel() end
    addon.RefreshSettings()
    return message
end

local function Heading(parent, text, y)
    local heading = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    heading:SetPoint("TOPLEFT", 16, y)
    heading:SetText(text)
    return heading
end

local function Hint(parent, text, y)
    local hint = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    hint:SetPoint("TOPLEFT", 16, y)
    hint:SetWidth(340)
    hint:SetJustifyH("LEFT")
    hint:SetText(text)
    return hint
end

-- Recording: keys go to the box, not the game, until one is chosen.
local function StopCapture()
    if not capturing then return end
    capturing, pendingModifier = false, nil
    keyBox:EnableKeyboard(false)
    addon.RefreshSettings()
end

local function StartCapture()
    capturing, pendingModifier, note = true, nil, nil
    keyBox:EnableKeyboard(true)
    keyBox:SetPropagateKeyboardInput(false)
    addon.RefreshSettings()
end

-- Saves a shortcut (a key word or combination) and says how it went.
local function SetShortcut(text)
    StopCapture()
    local message = Apply(addon.SetOpenKey, text, addon.BindingOf)
    local db = addon.db
    if message then
        note = {message:gsub("^Emote At: ", ""), 1, 0.3, 0.3}
    elseif db.openKey == "OFF" then
        note = {"Shortcut off. Use the menu's Emote At entry instead.", 0.8, 0.8, 0.8}
    else
        note = {("Saved. Hold %s and right-click a player."):format(addon.OpenKeyName(db)),
            0.3, 1, 0.3}
    end
    addon.RefreshSettings()
end

local function OnKeyDown(_, key)
    if MODIFIER_KEYS[key] then
        pendingModifier = key        -- alone, or the start of a combination
    elseif key == "ESCAPE" then
        StopCapture()
    else
        SetShortcut(addon.HeldCombo(key))
    end
end

local function OnKeyUp(_, key)
    -- A modifier released with nothing pressed after it: that key alone.
    if capturing and key == pendingModifier then SetShortcut(key) end
end

-- Mouse buttons as key names: "MiddleButton" -> "BUTTON3", "Button4" -> "BUTTON4".
local function MouseKey(button)
    if button == "MiddleButton" then return "BUTTON3" end
    return button:upper()
end

local function KeyBox(parent, x, y)
    keyBox = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    keyBox:SetSize(150, 24)
    keyBox:SetPoint("TOPLEFT", x, y)
    keyBox:RegisterForClicks("AnyUp")
    keyBox:SetScript("OnClick", function(_, mouseButton)
        if not capturing then
            StartCapture()
        elseif mouseButton == "RightButton" then
            StopCapture()
        elseif mouseButton ~= "LeftButton" then
            SetShortcut(addon.HeldCombo(MouseKey(mouseButton)))
        end
    end)
    keyBox:SetScript("OnKeyDown", OnKeyDown)
    keyBox:SetScript("OnKeyUp", OnKeyUp)
end

local function SlotBox(parent, slot, x, y)
    local number = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    number:SetPoint("TOPRIGHT", parent, "TOPLEFT", x - 12, y - 4)
    number:SetText(slot .. ".")
    local box = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
    box:SetPoint("TOPLEFT", x, y)
    box:SetSize(120, 20)
    box:SetAutoFocus(false)
    box:SetMaxLetters(24)
    box.number = number
    box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    box:SetScript("OnEscapePressed", function(self)
        addon.RefreshSettings()   -- put back what was there
        self:ClearFocus()
    end)
    box:SetScript("OnEditFocusLost", function(self)
        Apply(addon.EditSlot, slot, self:GetText())
    end)
    slotBoxes[slot] = box
end

local function Button(parent, text, x, y, onClick)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetSize(104, 22)
    button:SetPoint("TOPLEFT", x, y)
    button:SetText(text)
    button:SetScript("OnClick", onClick)
    return button
end

-- standalone: a movable window of its own, for clients without an AddOns
-- options list.
local function CreatePanel(standalone)
    panel = CreateFrame("Frame", "EmoteAtSettings", UIParent,
        standalone and "BasicFrameTemplateWithInset" or nil)
    panel.name = "Emote At"
    panel:SetSize(380, 484)
    local top = -16
    if standalone then
        top = -30
        panel:SetPoint("CENTER")
        panel:SetFrameStrata("DIALOG")
        panel:SetMovable(true)
        panel:EnableMouse(true)
        panel:RegisterForDrag("LeftButton")
        panel:SetScript("OnDragStart", panel.StartMoving)
        panel:SetScript("OnDragStop", panel.StopMovingOrSizing)
        if panel.TitleText then panel.TitleText:SetText("Emote At") end
        table.insert(UISpecialFrames, "EmoteAtSettings")
    else
        local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        title:SetPoint("TOPLEFT", 16, top)
        title:SetText("Emote At")
        top = top - 26
    end

    Hint(panel, "Right-click a player or friend and choose Emote At to open the wheel.", top)

    Heading(panel, "Shortcut", top - 30)
    Hint(panel, "Hold this while you right-click a player to skip the menu.", top - 48)
    KeyBox(panel, 16, top - 66)
    Button(panel, "Default", 176, top - 67, function() SetShortcut("SHIFT") end):SetWidth(80)
    Button(panel, "Off", 262, top - 67, function() SetShortcut("OFF") end):SetWidth(60)
    keyNote = Hint(panel, NOTE_IDLE, top - 96)

    Heading(panel, "Wheel emotes", top - 130)
    Hint(panel, "Type an emote name such as wave, hug, or roar, then press Enter. "
        .. "Slot 1 is at the top of the wheel; the rest go clockwise.", top - 148)
    local gridTop = top - 184
    for slot = 1, addon.MAX_SLOTS do
        local column = slot > ROWS and 1 or 0
        local row = (slot - 1) % ROWS
        SlotBox(panel, slot, 44 + column * 170, gridTop - row * ROW_HEIGHT)
    end

    local buttonsY = gridTop - ROWS * ROW_HEIGHT - 8
    addButton = Button(panel, "Add slot", 16, buttonsY, function() Apply(addon.AddSlot) end)
    removeButton = Button(panel, "Remove last", 128, buttonsY,
        function() Apply(addon.RemoveLastSlot) end)
    Button(panel, "Reset emotes", 240, buttonsY, function() Apply(addon.ResetEmotes) end)

    panel:SetScript("OnShow", function()
        note = nil
        addon.RefreshSettings()
    end)
    panel:SetScript("OnHide", StopCapture)
    panel.OnRefresh = addon.RefreshSettings
    panel.refresh = addon.RefreshSettings
    panel:Hide()
end

-- Adds the window to Options > AddOns. Runs once, out of combat.
function addon.RegisterSettings()
    if registered or InCombatLockdown() then return end
    local modern = Settings and type(Settings.RegisterCanvasLayoutCategory) == "function"
        and type(Settings.RegisterAddOnCategory) == "function"
    if not modern and type(InterfaceOptions_AddCategory) ~= "function" then return end
    if not panel then CreatePanel(false) end
    if modern then
        category = Settings.RegisterCanvasLayoutCategory(panel, panel.name)
        Settings.RegisterAddOnCategory(category)
    else
        InterfaceOptions_AddCategory(panel)
    end
    registered = true
end

function addon.OpenSettings()
    if InCombatLockdown() then
        Print("open settings after combat.")
        return
    end
    addon.RegisterSettings()
    if category and type(Settings.OpenToCategory) == "function" then
        Settings.OpenToCategory(category:GetID())
        return
    elseif registered and type(InterfaceOptionsFrame_OpenToCategory) == "function" then
        InterfaceOptionsFrame_OpenToCategory(panel)
        return
    end
    if not panel then CreatePanel(true) end
    panel:Show()
    addon.RefreshSettings()
end
