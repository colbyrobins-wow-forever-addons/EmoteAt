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
local addButton, removeButton, keyBox, keyNote, styleDropdown, miniWheel
local wheelKeyBox, wheelKeyNote
local PREVIEW_SIZE = 180     -- the always-on preview box, in the right-hand column

-- Shortcut choices in one row, with each one's x position. Custom uses the
-- key box below them.
local KEY_CHOICES = {
    {"SHIFT", "Shift", 12}, {"CTRL", "Ctrl", 80}, {"ALT", "Alt", 144},
    {"CUSTOM", "Custom", 204}, {"OFF", "Off", 290},
}

-- A key box records only after it is clicked (the custom key box only
-- while Custom is chosen). Its keyboard handlers exist only while recording:
-- setting an OnKeyDown script turns a frame's keyboard input on, which would
-- make the box catch every key from the moment the window opens.
local capturing                -- the key box recording, or nil
local note                     -- {text, r, g, b} shown in place of the usual note
local wheelNote                -- the same, under the wheel key box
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
    if capturing == keyBox then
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
    if capturing == wheelKeyBox then
        wheelKeyBox:SetText("Press a key...")
        wheelKeyBox:LockHighlight()
        wheelKeyNote:SetText(NOTE_RECORDING)
        wheelKeyNote:SetTextColor(1, 0.82, 0)
    else
        local key = addon.CurrentWheelKey()
        wheelKeyBox:SetText(key and addon.KeyComboText(key) or "Set key")
        wheelKeyBox:UnlockHighlight()
        wheelKeyNote:SetText(wheelNote and wheelNote[1]
            or "Press this key to open the wheel for your target. Right-click the box to clear it.")
        wheelKeyNote:SetTextColor(wheelNote and wheelNote[2] or 0.8, wheelNote and wheelNote[3] or 0.8,
            wheelNote and wheelNote[4] or 0.8)
    end
    styleDropdown.update()
    if miniWheel then miniWheel:Update(db.emotes) end
    for i, box in ipairs(slotBoxes) do
        local entry = db.emotes[i]
        box.number:SetShown(entry ~= nil)
        box:SetShown(entry ~= nil)
        box.up:SetShown(entry ~= nil)
        box.down:SetShown(entry ~= nil)
        box.up:SetEnabled(i > 1)
        box.down:SetEnabled(i < #db.emotes)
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
    local box = capturing
    capturing = nil
    box:SetScript("OnKeyDown", nil)
    box:EnableKeyboard(false)
    addon.RefreshSettings()
end

local function StartCapture(box)
    if not addon.db or (box == keyBox and addon.db.openKey ~= "CUSTOM") then return end
    StopCapture()
    capturing = box
    if box == keyBox then note = nil else wheelNote = nil end
    box:SetScript("OnKeyDown", OnKeyDown)
    box:EnableKeyboard(true)
    box:SetPropagateKeyboardInput(false)   -- keep the key from the game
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

-- Binds a recorded key to the wheel and says how it went. "off" clears it.
local function SetWheelKey(combo)
    StopCapture()
    local ok, message = addon.ApplyWheelKey(combo)
    wheelNote = {(message or ""):gsub("^Emote At: ", ""), ok and 0.3 or 1, ok and 1 or 0.3, 0.3}
    if not ok and message then Print(message) end
    addon.RefreshSettings()
end

function OnKeyDown(self, key)
    if capturing ~= self or MODIFIER_KEYS[key] then return end   -- wait for the key itself
    if key == "ESCAPE" then
        StopCapture()
    elseif self == keyBox then
        SetCustomKey(addon.HeldCombo(key))
    else
        SetWheelKey(addon.HeldCombo(key))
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

-- A box that records a key after a click. onCombo(combo) saves it, and
-- onClear, when given, runs on a right-click while not recording.
local function KeyBox(parent, x, y, onCombo, onClear)
    local box = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    box:SetSize(150, 24)
    box:SetPoint("TOPLEFT", x, y)
    box:RegisterForClicks("AnyUp")
    box:SetScript("OnClick", function(self, mouseButton)
        if capturing ~= self then
            if mouseButton == "LeftButton" then
                StartCapture(self)
            elseif mouseButton == "RightButton" and onClear then
                onClear()
            end
        elseif mouseButton == "RightButton" then
            StopCapture()
        elseif mouseButton ~= "LeftButton" then
            onCombo(addon.HeldCombo(MouseKey(mouseButton)))
        end
    end)
    return box
end

-- A small up or down arrow button: the game's scroll arrow when it has one,
-- else a plain button with a caret.
local function ArrowButton(parent, up, x, y, onClick)
    local template = up and "UIPanelScrollUpButtonTemplate" or "UIPanelScrollDownButtonTemplate"
    local ok, button = pcall(CreateFrame, "Button", nil, parent, template)
    if not ok or not button then
        button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
        button:SetText(up and "^" or "v")
    end
    button:SetSize(18, 16)
    button:SetPoint("TOPLEFT", x, y)
    button:SetScript("OnClick", onClick)
    return button
end

local function SlotBox(parent, slot, x, y)
    local number = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    number:SetPoint("TOPRIGHT", parent, "TOPLEFT", x - 12, y - 4)
    number:SetText(slot .. ".")
    local box = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
    box:SetPoint("TOPLEFT", x, y)
    box:SetSize(100, 20)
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
    -- Up moves the emote toward slot 1 (earlier on the wheel), down later.
    box.up = ArrowButton(parent, true, x + 104, y - 2, function()
        box:ClearFocus()
        Apply(addon.MoveSlot, slot, slot - 1)
    end)
    box.down = ArrowButton(parent, false, x + 122, y - 2, function()
        box:ClearFocus()
        Apply(addon.MoveSlot, slot, slot + 1)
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

-- A dropdown list of choices, each {key =, name =} or a heading {title =}.
-- Uses the modern menu
-- dropdown when the client has it, then the classic UIDropDownMenu, and
-- finally a button that cycles through the choices (right-click goes back).
-- The same approach EverXP uses on this client. selected() returns the
-- chosen key; select(key) saves a choice.
local function Dropdown(parent, x, y, width, choices, selected, select)
    local function NameOf(key)
        for _, choice in ipairs(choices) do
            if choice.key == key then return choice.name end
        end
        return ""
    end
    if type(MenuUtil) == "table" then
        local ok, control = pcall(CreateFrame, "DropdownButton", nil, parent, "WowStyle1DropdownTemplate")
        if ok and control and control.SetupMenu then
            control:SetPoint("TOPLEFT", x, y)
            control:SetWidth(width)
            control:SetupMenu(function(_, root)
                if root.SetScrollMode then root:SetScrollMode(360) end
                for _, choice in ipairs(choices) do
                    if choice.title then
                        if root.CreateTitle then root:CreateTitle(choice.title) end
                    else
                        root:CreateRadio(choice.name, function() return selected() == choice.key end,
                            function() select(choice.key) end)
                    end
                end
            end)
            control.update = function() control:GenerateMenu() end
            return control
        end
    end
    if type(UIDropDownMenu_Initialize) == "function" and type(UIDropDownMenu_AddButton) == "function" then
        -- Classic dropdowns look up their parts by global name.
        local control = CreateFrame("Frame", "EmoteAtStyleDropdown", parent, "UIDropDownMenuTemplate")
        control:SetPoint("TOPLEFT", x - 16, y + 2)
        if UIDropDownMenu_SetWidth then UIDropDownMenu_SetWidth(control, width - 20) end
        UIDropDownMenu_Initialize(control, function(_, level)
            for _, choice in ipairs(choices) do
                local info = UIDropDownMenu_CreateInfo and UIDropDownMenu_CreateInfo() or {}
                if choice.title then
                    info.text, info.isTitle, info.notCheckable = choice.title, true, true
                else
                    info.text, info.value = choice.name, choice.key
                    info.checked = selected() == choice.key
                    info.func = function() select(choice.key) end
                end
                UIDropDownMenu_AddButton(info, level)
            end
        end)
        control.update = function()
            if UIDropDownMenu_SetText then UIDropDownMenu_SetText(control, NameOf(selected())) end
        end
        return control
    end
    local control = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    control:SetPoint("TOPLEFT", x, y)
    control:SetSize(width, 24)
    control:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    local picks = {}
    for _, choice in ipairs(choices) do
        if choice.key then picks[#picks + 1] = choice end
    end
    control:SetScript("OnClick", function(_, button)
        local index = 1
        for i, choice in ipairs(picks) do
            if choice.key == selected() then index = i end
        end
        index = (index - 1 + (button == "RightButton" and -1 or 1)) % #picks + 1
        select(picks[index].key)
    end)
    control.update = function() control:SetText(NameOf(selected())) end
    return control
end

-- A dark box with a thin edge, holding a small picture of the wheel that
-- redraws whenever a setting changes.
local function PreviewBox(parent, x, y)
    local box = CreateFrame("Frame", nil, parent)
    box:SetSize(PREVIEW_SIZE, PREVIEW_SIZE)
    box:SetPoint("TOPLEFT", x, y)
    local back = box:CreateTexture(nil, "BACKGROUND")
    back:SetAllPoints()
    back:SetColorTexture(0, 0, 0, 0.45)
    for _, edge in ipairs({{"TOPLEFT", "TOPRIGHT"}, {"BOTTOMLEFT", "BOTTOMRIGHT"},
            {"TOPLEFT", "BOTTOMLEFT"}, {"TOPRIGHT", "BOTTOMRIGHT"}}) do
        local line = box:CreateTexture(nil, "BORDER")
        line:SetColorTexture(0.45, 0.45, 0.45, 0.8)
        line:SetPoint(edge[1])
        line:SetPoint(edge[2])
        if edge[1] == "TOPLEFT" and edge[2] == "BOTTOMLEFT" or edge[1] == "TOPRIGHT" then
            line:SetWidth(1)
        else
            line:SetHeight(1)
        end
    end
    local title = box:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    title:SetPoint("BOTTOMLEFT", box, "TOPLEFT", 2, 3)
    title:SetText("Preview")
    miniWheel = addon.CreateMiniWheel(box, PREVIEW_SIZE - 8)
    miniWheel:SetPoint("CENTER")
    return box
end

-- An icon to drag (or click) onto an action bar: it puts the Emote At macro
-- on the cursor, for controller players who map bar buttons.
local function ActionBarButton(parent, x, y)
    local heading = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    heading:SetPoint("TOPLEFT", x, y)
    heading:SetText("Action bar button")
    local icon = CreateFrame("Button", nil, parent)
    icon:SetSize(36, 36)
    icon:SetPoint("TOPLEFT", x, y - 20)
    local art = icon:CreateTexture(nil, "ARTWORK")
    art:SetAllPoints()
    art:SetTexture("Interface\\Icons\\" .. addon.MACRO_ICON)
    icon:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    icon:RegisterForDrag("LeftButton")
    icon:SetScript("OnDragStart", function() addon.GiveButton() end)
    icon:SetScript("OnClick", function() addon.GiveButton() end)
    local hint = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    hint:SetPoint("TOPLEFT", x + 44, y - 20)
    hint:SetWidth(150)
    hint:SetJustifyH("LEFT")
    hint:SetText("Drag this to an action bar. It opens the wheel for your target. "
        .. "Also in Key Bindings, and /ea button.")
    return icon
end

-- The designs, under a heading for each group.
local function StyleChoices()
    local choices = {}
    for _, group in ipairs(addon.STYLE_GROUPS) do
        choices[#choices + 1] = {title = group}
        for _, style in ipairs(addon.WHEEL_STYLES) do
            if style.group == group then
                choices[#choices + 1] = {key = style.id, name = style.name}
            end
        end
    end
    return choices
end

-- standalone: a movable window of its own, for clients without an AddOns
-- options list.
local function CreatePanel(standalone)
    panel = CreateFrame("Frame", "EmoteAtSettings", UIParent,
        standalone and "BasicFrameTemplateWithInset" or nil)
    panel.name = "Emote At"
    panel:SetSize(568, 590)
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
    keyBox = KeyBox(panel, 104, top - 94, function(combo) SetCustomKey(combo) end)
    keyNote = Hint(panel, "", top - 126)

    Heading(panel, "Wheel design", top - 162)
    -- [<] list [>]: the arrows step to the previous or next design, in the
    -- list's order, wrapping around.
    Button(panel, "<", 16, top - 183, function() Apply(addon.StepStyle, -1) end):SetWidth(26)
    styleDropdown = Dropdown(panel, 48, top - 182, 180, StyleChoices(),
        function() return addon.db and addon.db.wheelStyle end,
        function(id) Apply(addon.SetStyle, id) end)
    Button(panel, ">", 234, top - 183, function() Apply(addon.StepStyle, 1) end):SetWidth(26)
    -- Right of everything else, centered on the design row.
    PreviewBox(panel, 372, top - 194 + PREVIEW_SIZE / 2)
    ActionBarButton(panel, 372, top - 300)

    local wheelKeyHeading = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    wheelKeyHeading:SetPoint("TOPLEFT", 372, top - 390)
    wheelKeyHeading:SetText("Wheel key")
    wheelKeyBox = KeyBox(panel, 372, top - 408, SetWheelKey, function() SetWheelKey("off") end)
    wheelKeyNote = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    wheelKeyNote:SetPoint("TOPLEFT", 372, top - 438)
    wheelKeyNote:SetWidth(190)
    wheelKeyNote:SetJustifyH("LEFT")

    Heading(panel, "Wheel emotes", top - 220)
    Hint(panel, "Type an emote name such as wave, hug, or roar, then press Enter. "
        .. "Slot 1 is at the top of the wheel; the rest go clockwise. "
        .. "The arrows move an emote earlier or later.", top - 238)
    local gridTop = top - 290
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
        note, wheelNote = nil, nil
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
