-- Settings window: the shortcut key and the wheel's emotes. Listed under
-- Options > AddOns > Emote At, and opened with /ea config. Changes save as
-- they are made.
local _, addon = ...

local ROWS = addon.MAX_SLOTS / 2   -- two columns of slots
local ROW_HEIGHT = 26
local KEY_ORDER = {"SHIFT", "CTRL", "ALT", "OFF"}

local panel, category
local registered = false
local keyButtons = {}
local slotBoxes = {}
local addButton, removeButton, captureButton, keyNote
local capturing = false
local KEY_NOTE = "Select Other key, click the button, then press a key or an extra "
    .. "mouse button that has nothing bound to it. Hold Shift, Ctrl, or Alt as "
    .. "you press it for a combination such as Shift+G."
-- Shift, Ctrl, and Alt alone have their own choices; while recording they
-- only count as part of a combination.
local MODIFIER_KEYS = {
    LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LALT = true, RALT = true,
}

local function Print(line)
    DEFAULT_CHAT_FRAME:AddMessage("|cffd9a626Emote At|r: " .. line:gsub("^Emote At: ", ""))
end

function addon.RefreshSettings()
    local db = addon.db
    if not panel or not db then return end
    for key, button in pairs(keyButtons) do button:SetChecked(db.openKey == key) end
    -- The record button works only while Other key is the chosen shortcut.
    captureButton:SetEnabled(db.openKey == "CUSTOM")
    if capturing then
        captureButton:SetText("Press a key...")
    else
        captureButton:SetText(db.customKey and addon.KeyComboText(db.customKey) or "Set key")
    end
    keyNote:SetText(KEY_NOTE)
    keyNote:SetTextColor(1, 1, 1)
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

-- Records the next key (or extra mouse button) pressed as the shortcut.
-- The key is kept from the game while recording; Escape cancels. A key that
-- is already bound is refused, and the note under the button says why.
local function StopCapture()
    if not capturing then return end
    capturing = false
    captureButton:EnableKeyboard(false)
    addon.RefreshSettings()
end

local function StartCapture()
    if not (addon.db and addon.db.openKey == "CUSTOM") then return end
    capturing = true
    captureButton:EnableKeyboard(true)
    captureButton:SetPropagateKeyboardInput(false)
    addon.RefreshSettings()
end

local function Captured(key)
    if MODIFIER_KEYS[key] then return end   -- keep waiting
    StopCapture()
    if key == "ESCAPE" then return end
    local message = Apply(addon.SetOpenKey, addon.HeldCombo(key), addon.BindingOf)
    if message then
        keyNote:SetText(message:gsub("^Emote At: ", ""))
        keyNote:SetTextColor(1, 0.3, 0.3)
    end
end

-- Mouse buttons as key names: "MiddleButton" -> "BUTTON3", "Button4" -> "BUTTON4".
local function MouseKey(button)
    if button == "MiddleButton" then return "BUTTON3" end
    return button:upper()
end

local function KeyButton(parent, key, x, y, text)
    local button = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    button:SetPoint("TOPLEFT", x, y)
    local label = button:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    label:SetPoint("LEFT", button, "RIGHT", 0, 1)
    label:SetText(text or addon.OPEN_KEYS[key])
    button:SetScript("OnClick", function()
        StopCapture()
        Apply(function(db) db.openKey = key end)
    end)
    keyButtons[key] = button
end

local function CaptureButton(parent, x, y)
    captureButton = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    captureButton:SetSize(140, 22)
    captureButton:SetPoint("TOPLEFT", x, y)
    captureButton:RegisterForClicks("AnyUp")
    captureButton:SetScript("OnClick", function(_, mouseButton)
        if not capturing then
            StartCapture()
        elseif mouseButton == "RightButton" then
            StopCapture()
        elseif mouseButton ~= "LeftButton" then
            Captured(MouseKey(mouseButton))
        end
    end)
    captureButton:SetScript("OnKeyDown", function(_, key) Captured(key) end)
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
    panel:SetSize(380, 536)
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

    Heading(panel, "Shortcut key", top - 30)
    Hint(panel, "Hold this key while you right-click to skip the menu.", top - 48)
    for i, key in ipairs(KEY_ORDER) do
        KeyButton(panel, key, 12 + (i - 1) * 84, top - 64, key == "OFF" and "Off" or nil)
    end
    KeyButton(panel, "CUSTOM", 12, top - 94, "Other key:")
    CaptureButton(panel, 120, top - 98)
    keyNote = Hint(panel, KEY_NOTE, top - 126)

    Heading(panel, "Wheel emotes", top - 182)
    Hint(panel, "Type an emote name such as wave, hug, or roar, then press Enter. "
        .. "Slot 1 is at the top of the wheel; the rest go clockwise.", top - 200)
    local gridTop = top - 236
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

    panel:SetScript("OnShow", addon.RefreshSettings)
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
