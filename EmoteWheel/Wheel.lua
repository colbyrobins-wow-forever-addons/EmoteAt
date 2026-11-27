-- The emote wheel: a ring of round buttons around the cursor.
local _, addon = ...

local RADIUS = 110        -- ring radius, to the button centers
local BUTTON_SIZE = 58
local CENTER_SIZE = 84
local OUTER = RADIUS + BUTTON_SIZE / 2 + 6
local ROUND_MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
local WHITE = "Interface\\Buttons\\WHITE8x8"

local COLOR_IDLE = {0.12, 0.10, 0.08, 0.92}
local COLOR_HOVER = {0.85, 0.65, 0.15, 0.95}
local COLOR_RING = {0, 0, 0, 0.45}

local wheel, catcher
local buttons = {}

-- A filled circle; plain squares if the client lacks mask textures.
local function Disc(frame, layer, size, color)
    local tex = frame:CreateTexture(nil, layer)
    tex:SetTexture(WHITE)
    tex:SetSize(size, size)
    tex:SetVertexColor(color[1], color[2], color[3], color[4])
    if frame.CreateMaskTexture then
        local mask = frame:CreateMaskTexture()
        mask:SetTexture(ROUND_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        mask:SetAllPoints(tex)
        tex:AddMaskTexture(mask)
    end
    return tex
end

local function SetColor(tex, color)
    tex:SetVertexColor(color[1], color[2], color[3], color[4])
end

local function OnButtonEnter(button)
    SetColor(button.disc, COLOR_HOVER)
    button.text:SetTextColor(0.1, 0.05, 0)
    GameTooltip:SetOwner(button, "ANCHOR_TOP")
    GameTooltip:SetText(button.entry.label)
    GameTooltip:AddLine("/" .. button.entry.token:lower(), 1, 1, 1)
    GameTooltip:Show()
end

local function OnButtonLeave(button)
    SetColor(button.disc, COLOR_IDLE)
    button.text:SetTextColor(1, 0.85, 0.4)
    GameTooltip:Hide()
end

local function OnButtonClick(button, mouseButton)
    if mouseButton == "RightButton" then
        addon.HideWheel()
        return
    end
    local entry, target = button.entry, wheel.target
    addon.HideWheel()
    addon.PerformEmote(entry.token, target)
end

local function GetButton(i)
    local button = buttons[i]
    if button then return button end
    button = CreateFrame("Button", nil, wheel)
    button:SetSize(BUTTON_SIZE, BUTTON_SIZE)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button.disc = Disc(button, "BACKGROUND", BUTTON_SIZE, COLOR_IDLE)
    button.disc:SetPoint("CENTER")
    button.text = button:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    button.text:SetPoint("CENTER")
    button.text:SetWidth(BUTTON_SIZE - 6)
    button.text:SetTextColor(1, 0.85, 0.4)
    button:SetScript("OnEnter", OnButtonEnter)
    button:SetScript("OnLeave", OnButtonLeave)
    button:SetScript("OnClick", OnButtonClick)
    buttons[i] = button
    return button
end

local function Build()
    -- Clicking anywhere outside the wheel closes it.
    catcher = CreateFrame("Button", nil, UIParent)
    catcher:SetAllPoints(UIParent)
    catcher:SetFrameStrata("FULLSCREEN_DIALOG")
    catcher:RegisterForClicks("AnyUp")
    catcher:SetScript("OnClick", function() addon.HideWheel() end)
    catcher:Hide()

    wheel = CreateFrame("Frame", "EmoteWheelFrame", UIParent)
    wheel:SetSize(OUTER * 2, OUTER * 2)
    wheel:SetFrameStrata("FULLSCREEN_DIALOG")
    wheel:SetFrameLevel(catcher:GetFrameLevel() + 10)
    wheel:EnableMouse(true)
    wheel:SetClampedToScreen(true)
    wheel:SetScript("OnHide", function()
        catcher:Hide()
        GameTooltip:Hide()
    end)
    wheel:SetScript("OnMouseUp", function(_, mouseButton)
        if mouseButton == "RightButton" then addon.HideWheel() end
    end)
    wheel:Hide()
    -- Escape closes the wheel.
    table.insert(UISpecialFrames, "EmoteWheelFrame")

    local ring = Disc(wheel, "BACKGROUND", OUTER * 2, COLOR_RING)
    ring:SetPoint("CENTER")

    local center = Disc(wheel, "BORDER", CENTER_SIZE, COLOR_IDLE)
    center:SetPoint("CENTER")
    wheel.label = wheel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    wheel.label:SetPoint("CENTER")
    wheel.label:SetWidth(CENTER_SIZE - 8)
end

function addon.HideWheel()
    if wheel then wheel:Hide() end
end

function addon.IsWheelShown()
    return wheel ~= nil and wheel:IsShown()
end

-- Opens the wheel around the cursor for target ({name =, unit =} or nil).
function addon.ShowWheel(emotes, target)
    if not wheel then Build() end
    wheel.target = target
    wheel.label:SetText(addon.TargetLabel(target))

    local count = #emotes
    for i, entry in ipairs(emotes) do
        local button = GetButton(i)
        button.entry = entry
        button.text:SetText(entry.label)
        OnButtonLeave(button)
        local x, y = addon.SlotOffset(i, count, RADIUS)
        button:ClearAllPoints()
        button:SetPoint("CENTER", wheel, "CENTER", x, y)
        button:Show()
    end
    for i = count + 1, #buttons do buttons[i]:Hide() end

    local scale = UIParent:GetEffectiveScale()
    local cx, cy = GetCursorPosition()
    cx, cy = addon.ClampCenter(cx / scale, cy / scale, OUTER,
        UIParent:GetWidth(), UIParent:GetHeight())
    wheel:ClearAllPoints()
    wheel:SetPoint("CENTER", UIParent, "BOTTOMLEFT", cx, cy)
    catcher:Show()
    wheel:Show()
    wheel:Raise()
end
