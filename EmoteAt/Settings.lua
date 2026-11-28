-- Settings window: the shortcut key and the wheel's emotes. Listed under
-- Options > AddOns > Emote At, and opened with /ea config. Changes save as
-- they are made.
local _, addon = ...

local ROWS = addon.MAX_SLOTS / 2   -- two columns of slots
local ROW_HEIGHT = 26

local panel, category
local registered = false
local slotBoxes = {}
local keyButtons = {}
local addButton, removeButton, keyBox, keyNote, styleName

-- Shortcut choices in one row, with each one's x position. Custom uses the
-- key box below them.
local KEY_CHOICES = {
    {"SHIFT", "Shift", 12}, {"CTRL", "Ctrl", 80}, {"ALT", "Alt", 144},
    {"CUSTOM", "Custom", 204}, {"OFF", "Off", 290},
}

-- The key box records only after it is clicked, and only while Custom is
-- chosen. Its keyboard handlers exist only while recording: setting an
-- OnKeyDown script turns a frame's keyboard input on, which would make the
-- box catch every key from the moment the window opens.
local capturing = false
local note                     -- {text, r, g, b} shown in place of the usual note
local NOTE_RECORDING = "Press a key, a combination such as Shift+G, or a mouse button. "
    .. "Escape or right-click cancels."
-- Shift, Ctrl, and Alt alone have their own choices; while recording they
-- only count as part of a combination.
local MODIFIER_KEYS = {
    LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LALT = true, RALT = true,
}

local function Print(line)
    DEFAULT_CHAT_FRAME:AddMessage("|cffd9a626Emote At|r: " .. line:gsub("^Emote At: ", ""))
end

local function IdleNote(db)
    if db.openKey ~= "CUSTOM" then
        return "Choose Custom to hold any unbound key or combination instead, such as G or Shift+G."
    end
    if not db.customKey then
        return "Click the box, then press a key or combination that has nothing bound to it."
    end
    return "Click the box to change the custom key."
end

function addon.RefreshSettings()
    local db = addon.db
    if not panel or not db then return end
    for key, button in pairs(keyButtons) do button:SetChecked(db.openKey == key) end
    keyBox:SetEnabled(db.openKey == "CUSTOM")
    if capturing then
        keyBox:SetText("Press a key...")
        keyBox:LockHighlight()
        keyNote:SetText(NOTE_RECORDING)
        keyNote:SetTextColor(1, 0.82, 0)
    else
        keyBox:SetText(db.customKey and addon.KeyComboText(db.customKey) or "Set key")
        keyBox:UnlockHighlight()
        keyNote:SetText(note and note[1] or IdleNote(db))
        keyNote:SetTextColor(note and note[2] or 0.8, note and note[3] or 0.8, note and note[4] or 0.8)
    end
    styleName:SetText(("%s  |cff808080(%d of %d)|r"):format(addon.StyleName(db),
        addon.StyleIndex(db), #addon.WHEEL_STYLES))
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

local OnKeyDown   -- defined below; set as the box's handler only while recording

local function StopCapture()
    if not capturing then return end
    capturing = false
    keyBox:SetScript("OnKeyDown", nil)
    keyBox:EnableKeyboard(false)
    addon.RefreshSettings()
end

local function StartCapture()
    if not (addon.db and addon.db.openKey == "CUSTOM") then return end
    capturing, note = true, nil
    keyBox:SetScript("OnKeyDown", OnKeyDown)
    keyBox:EnableKeyboard(true)
    keyBox:SetPropagateKeyboardInput(false)   -- keep the key from the game
    addon.RefreshSettings()
end

-- Saves a recorded key or combination and says how it went.
local function SetCustomKey(combo)
    StopCapture()
    local message = Apply(addon.SetOpenKey, combo, addon.BindingOf)
    if message then
        note = {message:gsub("^Emote At: ", ""), 1, 0.3, 0.3}
    else
        note = {("Saved. Hold %s and right-click a player."):format(addon.OpenKeyName(addon.db)),
            0.3, 1, 0.3}
    end
    addon.RefreshSettings()
end

function OnKeyDown(_, key)
    if not capturing or MODIFIER_KEYS[key] then return end   -- wait for the key itself
    if key == "ESCAPE" then
        StopCapture()
    else
        SetCustomKey(addon.HeldCombo(key))
    end
end

-- Mouse buttons as key names: "MiddleButton" -> "BUTTON3", "Button4" -> "BUTTON4".
local function MouseKey(button)
    if button == "MiddleButton" then return "BUTTON3" end
    return button:upper()
end

local function KeyChoice(parent, key, text, x, y)
    local button = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    button:SetPoint("TOPLEFT", x, y)
    local label = button:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    label:SetPoint("LEFT", button, "RIGHT", 0, 1)
    label:SetText(text)
    button:SetScript("OnClick", function()
        StopCapture()
        note = nil
        Apply(function(db) db.openKey = key end)   -- Custom waits for a click on the box
    end)
    keyButtons[key] = button
end

local function KeyBox(parent, x, y)
    keyBox = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    keyBox:SetSize(150, 24)
    keyBox:SetPoint("TOPLEFT", x, y)
    keyBox:RegisterForClicks("AnyUp")
    keyBox:SetScript("OnClick", function(_, mouseButton)
        if not capturing then
            if mouseButton == "LeftButton" then StartCapture() end
        elseif mouseButton == "RightButton" then
            StopCapture()
        elseif mouseButton ~= "LeftButton" then
            SetCustomKey(addon.HeldCombo(MouseKey(mouseButton)))
        end
    end)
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
    panel:SetSize(380, 574)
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
    for _, choice in ipairs(KEY_CHOICES) do
        KeyChoice(panel, choice[1], choice[2], choice[3], top - 62)
    end
    local customLabel = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    customLabel:SetPoint("TOPLEFT", 18, top - 100)
    customLabel:SetText("Custom key:")
    KeyBox(panel, 104, top - 94)
    keyNote = Hint(panel, "", top - 126)

    Heading(panel, "Wheel design", top - 162)
    local previous = Button(panel, "<", 16, top - 182, function() Apply(addon.StepStyle, -1) end)
    previous:SetWidth(28)
    styleName = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    styleName:SetPoint("LEFT", previous, "RIGHT", 8, 0)
    styleName:SetWidth(150)
    styleName:SetJustifyH("CENTER")
    local nextButton = Button(panel, ">", 210, top - 182, function() Apply(addon.StepStyle, 1) end)
    nextButton:SetWidth(28)
    Button(panel, "Preview", 252, top - 182, function()
        if addon.db then addon.ShowWheel(addon.db.emotes, nil, {preview = true}) end
    end)

    Heading(panel, "Wheel emotes", top - 220)
    Hint(panel, "Type an emote name such as wave, hug, or roar, then press Enter. "
        .. "Slot 1 is at the top of the wheel; the rest go clockwise.", top - 238)
    local gridTop = top - 274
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
