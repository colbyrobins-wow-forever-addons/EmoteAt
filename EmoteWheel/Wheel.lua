-- The emote wheel: a ring of round gold-trimmed buttons around the cursor,
-- with a center display, a pointer to the hovered emote, and an open
-- animation. Everything is drawn from masked solid textures, so it needs no
-- art files and no atlases that this client might lack.
local _, addon = ...

local RADIUS = 122          -- ring radius, to the button centers
local SLOT = 62             -- button diameter at rest
local SLOT_GROW = 8         -- extra diameter when hovered
local CENTER = 96           -- center display diameter
local OUTER = RADIUS + SLOT / 2 + 16
local RING = 3              -- gold trim width
local GROW_SPEED = 8        -- hover animation, full grow per 1/8 second

local ROUND_MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
local WHITE = "Interface\\Buttons\\WHITE8x8"

-- Palette: metallic gold over dark bronze, as in the modern game interface.
local GOLD_HI = {1.00, 0.86, 0.45, 1}
local GOLD_LO = {0.55, 0.38, 0.10, 1}
local FILL_HI = {0.20, 0.15, 0.09, 0.96}
local FILL_LO = {0.06, 0.04, 0.03, 0.96}
local HOVER_HI = {0.42, 0.30, 0.10, 0.98}
local HOVER_LO = {0.16, 0.10, 0.03, 0.98}
local BACK_HI = {0.07, 0.06, 0.05, 0.80}
local BACK_LO = {0.00, 0.00, 0.00, 0.55}
local GLOW = {1.00, 0.78, 0.30}

local wheel, catcher, pointer
local buttons = {}

local function Color(c)
    return CreateColor(c[1], c[2], c[3], c[4] or 1)
end

-- Top-to-bottom gradient; a flat color where gradients are unsupported.
local function Paint(tex, top, bottom)
    if CreateColor and tex.SetGradient then
        local ok = pcall(tex.SetGradient, tex, "VERTICAL", Color(bottom), Color(top))
        if ok then return end
    end
    tex:SetVertexColor(top[1], top[2], top[3], top[4] or 1)
end

-- A filled circle, centered on its frame. Square where masks are unsupported.
local function Disc(frame, layer, sublevel, size)
    local tex = frame:CreateTexture(nil, layer, nil, sublevel)
    tex:SetTexture(WHITE)
    tex:SetSize(size, size)
    tex:SetPoint("CENTER")
    if frame.CreateMaskTexture then
        local mask = frame:CreateMaskTexture()
        mask:SetTexture(ROUND_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        mask:SetAllPoints(tex)
        tex:AddMaskTexture(mask)
    end
    return tex
end

-- Gold-trimmed disc: a gold gradient disc under a slightly smaller fill.
local function TrimmedDisc(frame, size, fillTop, fillBottom)
    local trim = Disc(frame, "BORDER", 0, size)
    Paint(trim, GOLD_HI, GOLD_LO)
    local fill = Disc(frame, "ARTWORK", 0, size - RING * 2)
    Paint(fill, fillTop, fillBottom)
    return trim, fill
end

-- Soft glow from stacked additive discs, faded in by alpha.
local function Glow(frame, size)
    local layers = {}
    for i, spec in ipairs({{18, 0.10}, {12, 0.16}, {6, 0.24}}) do
        local tex = Disc(frame, "BACKGROUND", i, size + spec[1])
        tex:SetBlendMode("ADD")
        tex:SetVertexColor(GLOW[1], GLOW[2], GLOW[3], 1)
        tex.extra, tex.strength = spec[1], spec[2]
        layers[i] = tex
    end
    return layers
end

local function Play(kit)
    if PlaySound and SOUNDKIT and SOUNDKIT[kit] then pcall(PlaySound, SOUNDKIT[kit]) end
end

local function SetCenter(entry)
    local caption, title = addon.CenterText(wheel.target, entry)
    wheel.caption:SetText(caption)
    wheel.label:SetText(title)
    local c = entry and GOLD_HI or wheel.nameColor
    wheel.label:SetTextColor(c[1], c[2], c[3])
end

-- Sizes a button for its hover amount (0 at rest, 1 fully hovered).
local function Layout(button)
    local t = button.grow
    local size = SLOT + SLOT_GROW * t
    button.trim:SetSize(size, size)
    button.fill:SetSize(size - RING * 2, size - RING * 2)
    for _, tex in ipairs(button.glow) do
        tex:SetSize(size + tex.extra, size + tex.extra)
        tex:SetAlpha(tex.strength * t)
    end
end

local function PointAt(button)
    if not pointer then return end
    if not button then
        pointer:Hide()
        return
    end
    local x, y = button.x, button.y
    local length = math.sqrt(x * x + y * y)
    local ux, uy = x / length, y / length
    local from, to = CENTER / 2 + 4, length - (SLOT + SLOT_GROW) / 2 - 4
    pointer:SetStartPoint("CENTER", wheel, ux * from, uy * from)
    pointer:SetEndPoint("CENTER", wheel, ux * to, uy * to)
    pointer:Show()
end

local function OnButtonEnter(button)
    wheel.hovered = button
    button.text:SetTextColor(GOLD_HI[1], GOLD_HI[2], GOLD_HI[3])
    Paint(button.fill, HOVER_HI, HOVER_LO)
    SetCenter(button.entry)
    PointAt(button)
end

local function OnButtonLeave(button)
    if wheel.hovered == button then
        wheel.hovered = nil
        SetCenter(nil)
        PointAt(nil)
    end
    button.text:SetTextColor(1, 1, 1)
    Paint(button.fill, FILL_HI, FILL_LO)
end

local function OnButtonClick(button, mouseButton)
    if mouseButton == "RightButton" then
        addon.HideWheel()
        return
    end
    local entry, target = button.entry, wheel.target
    Play("IG_MAINMENU_OPTION_CHECKBOX_ON")
    addon.HideWheel()
    addon.PerformEmote(entry.token, target)
end

local function GetButton(i)
    local button = buttons[i]
    if button then return button end
    button = CreateFrame("Button", nil, wheel)
    button:SetSize(SLOT + SLOT_GROW, SLOT + SLOT_GROW)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button.glow = Glow(button, SLOT)
    button.trim, button.fill = TrimmedDisc(button, SLOT, FILL_HI, FILL_LO)
    button.text = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    button.text:SetPoint("CENTER")
    button.text:SetWidth(SLOT - 8)
    button.text:SetShadowOffset(1, -1)
    button.grow = 0
    button:SetScript("OnEnter", OnButtonEnter)
    button:SetScript("OnLeave", OnButtonLeave)
    button:SetScript("OnClick", OnButtonClick)
    buttons[i] = button
    return button
end

-- Eases each button's hover glow and size toward its goal.
local function OnUpdate(_, elapsed)
    for _, button in ipairs(buttons) do
        local goal = (wheel.hovered == button) and 1 or 0
        if button.grow ~= goal then
            button.grow = addon.Approach(button.grow, goal, elapsed, GROW_SPEED)
            Layout(button)
        end
    end
end

-- Fade in while growing from 85% to full size.
local function BuildOpenAnimation()
    local group = wheel.CreateAnimationGroup and wheel:CreateAnimationGroup()
    if not group then return nil end
    local fade = group:CreateAnimation("Alpha")
    if fade then
        fade:SetFromAlpha(0)
        fade:SetToAlpha(1)
        fade:SetDuration(0.14)
    end
    local zoom = group:CreateAnimation("Scale")
    if zoom then
        if zoom.SetScaleFrom then
            zoom:SetScaleFrom(0.85, 0.85)
            zoom:SetScaleTo(1, 1)
        elseif zoom.SetFromScale then
            zoom:SetFromScale(0.85, 0.85)
            zoom:SetToScale(1, 1)
        end
        zoom:SetDuration(0.14)
        if zoom.SetSmoothing then zoom:SetSmoothing("OUT") end
    end
    return group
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
        Play("IG_MAINMENU_CLOSE")
    end)
    wheel:SetScript("OnMouseUp", function(_, mouseButton)
        if mouseButton == "RightButton" then addon.HideWheel() end
    end)
    wheel:SetScript("OnUpdate", OnUpdate)
    wheel:Hide()
    -- Escape closes the wheel.
    table.insert(UISpecialFrames, "EmoteWheelFrame")

    -- Backdrop: a dark smoked disc with a thin gold rim and a faint inner rim.
    local rim = Disc(wheel, "BACKGROUND", -8, OUTER * 2)
    Paint(rim, GOLD_HI, GOLD_LO)
    rim:SetAlpha(0.85)
    local back = Disc(wheel, "BACKGROUND", -7, OUTER * 2 - 4)
    Paint(back, BACK_HI, BACK_LO)
    local inner = Disc(wheel, "BACKGROUND", -6, (RADIUS - SLOT / 2 - 10) * 2)
    Paint(inner, GOLD_HI, GOLD_LO)
    inner:SetAlpha(0.25)
    local innerBack = Disc(wheel, "BACKGROUND", -5, (RADIUS - SLOT / 2 - 10) * 2 - 2)
    Paint(innerBack, BACK_HI, BACK_LO)

    -- Pointer from the center to the hovered emote.
    if wheel.CreateLine then
        pointer = wheel:CreateLine(nil, "BORDER")
        if pointer then
            pointer:SetColorTexture(GOLD_HI[1], GOLD_HI[2], GOLD_HI[3], 0.7)
            pointer:SetThickness(2)
            pointer:Hide()
        end
    end

    -- Center display.
    wheel.center = CreateFrame("Frame", nil, wheel)
    wheel.center:SetSize(CENTER, CENTER)
    wheel.center:SetPoint("CENTER")
    TrimmedDisc(wheel.center, CENTER, FILL_HI, FILL_LO)
    wheel.caption = wheel.center:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    wheel.caption:SetPoint("BOTTOM", wheel.center, "CENTER", 0, 4)
    wheel.caption:SetTextColor(0.75, 0.68, 0.55)
    wheel.label = wheel.center:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    wheel.label:SetPoint("TOP", wheel.center, "CENTER", 0, -2)
    wheel.label:SetWidth(CENTER - 12)
    wheel.label:SetShadowOffset(1, -1)

    wheel.openAnimation = BuildOpenAnimation()
end

function addon.HideWheel()
    if wheel then wheel:Hide() end
end

function addon.IsWheelShown()
    return wheel ~= nil and wheel:IsShown()
end

-- Opens the wheel around the cursor for target ({name =, unit =} or nil).
-- nameColor is the target's class color as {r, g, b}, or nil for white.
function addon.ShowWheel(emotes, target, nameColor)
    if not wheel then Build() end
    wheel.target = target
    wheel.nameColor = nameColor or {1, 1, 1}
    wheel.hovered = nil
    PointAt(nil)
    SetCenter(nil)

    local count = #emotes
    for i, entry in ipairs(emotes) do
        local button = GetButton(i)
        button.entry = entry
        button.text:SetText(entry.label)
        OnButtonLeave(button)
        button.grow = 0
        Layout(button)
        button.x, button.y = addon.SlotOffset(i, count, RADIUS)
        button:ClearAllPoints()
        button:SetPoint("CENTER", wheel, "CENTER", button.x, button.y)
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
    if wheel.openAnimation then
        wheel.openAnimation:Stop()
        wheel.openAnimation:Play()
    end
    Play("IG_MAINMENU_OPEN")
end
