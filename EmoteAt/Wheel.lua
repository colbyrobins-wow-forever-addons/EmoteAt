-- The emote wheel: a ring of trimmed buttons around the cursor, with a
-- pointer to the hovered emote and an open animation. Its look comes from
-- the chosen design in Styles.lua. Everything is drawn from masked solid
-- textures, so it needs no art files and no atlases that this client might
-- lack.
local _, addon = ...

local SLOT_GROW = addon.HOVER_GROW   -- extra diameter when hovered
local POINTER_GAP = 24      -- the pointer starts this far from the middle
local GROW_SPEED = 8        -- hover animation, full grow per 1/8 second
local BACKDROP_EDGE = 2     -- edge width of a design's backdrop disc

local ROUND_MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
local WHITE = "Interface\\Buttons\\WHITE8x8"

local wheel, catcher, pointer, backdropEdge, backdropFill
local buttons = {}
local style = addon.STYLE_DEFAULT   -- the design being drawn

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

local function Flat(tex, c)
    if tex.SetGradient and CreateColor then
        pcall(tex.SetGradient, tex, "VERTICAL", Color(c), Color(c))
    end
    tex:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
end

-- A solid texture centered on its frame, round while its mask is on.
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
        tex.mask, tex.round = mask, true
    end
    return tex
end

-- Round or square, for the design's shape.
local function Shape(tex, round)
    if not tex.mask or tex.round == round then return end
    if round then tex:AddMaskTexture(tex.mask) else tex:RemoveMaskTexture(tex.mask) end
    tex.round = round
end

-- Soft glow from stacked additive discs, faded in by alpha.
local function Glow(frame, size)
    local layers = {}
    for i, spec in ipairs({{18, 0.10}, {12, 0.16}, {6, 0.24}}) do
        local tex = Disc(frame, "BACKGROUND", i, size + spec[1])
        tex:SetBlendMode("ADD")
        tex.extra, tex.strength = spec[1], spec[2]
        layers[i] = tex
    end
    return layers
end

local function Play(kit)
    if PlaySound and SOUNDKIT and SOUNDKIT[kit] then pcall(PlaySound, SOUNDKIT[kit]) end
end

-- Sizes a button for its hover amount (0 at rest, 1 fully hovered).
local function Layout(button)
    local t = button.grow
    local size = style.slot + SLOT_GROW * t
    button.trim:SetSize(size, size)
    button.fill:SetSize(size - style.ring * 2, size - style.ring * 2)
    for _, tex in ipairs(button.glow) do
        tex:SetSize(size + tex.extra, size + tex.extra)
        tex:SetAlpha(tex.strength * style.glowStrength * t)
    end
end

local function PointAt(button)
    if not pointer then return end
    if not button or not style.pointer then
        pointer:Hide()
        return
    end
    local x, y = button.x, button.y
    local length = math.sqrt(x * x + y * y)
    local ux, uy = x / length, y / length
    local from, to = POINTER_GAP, length - (style.slot + SLOT_GROW) / 2 - 4
    pointer:SetStartPoint("CENTER", wheel, ux * from, uy * from)
    pointer:SetEndPoint("CENTER", wheel, ux * to, uy * to)
    pointer:Show()
end

local function OnButtonEnter(button)
    wheel.hovered = button
    local c = style.hoverText
    button.text:SetTextColor(c[1], c[2], c[3])
    Paint(button.fill, style.hover[1], style.hover[2])
    PointAt(button)
end

local function OnButtonLeave(button)
    if wheel.hovered == button then
        wheel.hovered = nil
        PointAt(nil)
    end
    local c = style.text
    button.text:SetTextColor(c[1], c[2], c[3])
    Paint(button.fill, style.fill[1], style.fill[2])
end

local function OnButtonClick(button, mouseButton)
    if mouseButton == "RightButton" then
        addon.HideWheel()
        return
    end
    local entry, target = button.entry, wheel.target
    Play("IG_MAINMENU_OPTION_CHECKBOX_ON")
    addon.HideWheel()
    if entry and not wheel.preview then addon.PerformEmote(entry.token, target) end
end

-- Draws a button in the current design.
local function StyleButton(button)
    local round = style.shape ~= "square"
    button:SetSize(style.slot + SLOT_GROW, style.slot + SLOT_GROW)
    Shape(button.trim, round)
    Shape(button.fill, round)
    Paint(button.trim, style.trim[1], style.trim[2])
    for _, tex in ipairs(button.glow) do
        Shape(tex, round)
        tex:SetVertexColor(style.glow[1], style.glow[2], style.glow[3], 1)
    end
    button.text:SetWidth(style.slot - 4)
end

local function GetButton(i)
    local button = buttons[i]
    if button then return button end
    button = CreateFrame("Button", nil, wheel)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button.glow = Glow(button, style.slot)
    button.trim = Disc(button, "BORDER", 0, style.slot)
    button.fill = Disc(button, "ARTWORK", 0, style.slot - style.ring * 2)
    button.text = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    button.text:SetPoint("CENTER")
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

-- Half the wheel's size for a ring of the given radius.
local function Outer(radius)
    return radius + style.slot / 2 + 16
end

local function Build()
    -- Clicking anywhere outside the wheel closes it.
    catcher = CreateFrame("Button", nil, UIParent)
    catcher:SetAllPoints(UIParent)
    catcher:SetFrameStrata("FULLSCREEN_DIALOG")
    catcher:RegisterForClicks("AnyUp")
    catcher:SetScript("OnClick", function() addon.HideWheel() end)
    catcher:Hide()

    wheel = CreateFrame("Frame", "EmoteAtFrame", UIParent)
    wheel:SetFrameStrata("FULLSCREEN_DIALOG")
    wheel:SetFrameLevel(catcher:GetFrameLevel() + 10)
    -- Clicks between the buttons fall through to the catcher and close it.
    wheel:EnableMouse(false)
    wheel:SetClampedToScreen(true)
    wheel:SetScript("OnHide", function()
        catcher:Hide()
        Play("IG_MAINMENU_CLOSE")
    end)
    wheel:SetScript("OnUpdate", OnUpdate)
    wheel:Hide()
    -- Escape closes the wheel.
    table.insert(UISpecialFrames, "EmoteAtFrame")

    -- Backdrop disc, for designs that have one: an edge under a fill.
    backdropEdge = Disc(wheel, "BACKGROUND", 0, 10)
    backdropFill = Disc(wheel, "BACKGROUND", 1, 10)

    -- Pointer from the center to the hovered emote.
    if wheel.CreateLine then
        pointer = wheel:CreateLine(nil, "BORDER")
        if pointer then
            pointer:SetThickness(2)
            pointer:Hide()
        end
    end

    wheel.openAnimation = BuildOpenAnimation()
end

-- Applies the current design to the wheel itself.
local function StyleWheel(radius)
    local outer = Outer(radius)
    wheel:SetSize(outer * 2, outer * 2)
    local backdrop = style.backdrop
    if backdrop then
        local size = (radius + style.slot / 2 + 10) * 2
        backdropEdge:SetSize(size, size)
        backdropFill:SetSize(size - BACKDROP_EDGE * 2, size - BACKDROP_EDGE * 2)
        Flat(backdropEdge, backdrop.edge)
        Flat(backdropFill, backdrop.fill)
        backdropEdge:Show()
        backdropFill:Show()
    else
        backdropEdge:Hide()
        backdropFill:Hide()
    end
    if pointer and style.pointer then
        local c = style.pointer
        pointer:SetColorTexture(c[1], c[2], c[3], c[4] or 0.7)
    end
end

function addon.HideWheel()
    if wheel then wheel:Hide() end
end

function addon.IsWheelShown()
    return wheel ~= nil and wheel:IsShown()
end

-- The design the wheel draws: the saved choice, or the default.
local function CurrentStyle()
    local id = addon.db and addon.db.wheelStyle
    return addon.STYLE_BY_ID and addon.STYLE_BY_ID[id] or addon.STYLE_DEFAULT
end

-- Opens the wheel around the cursor for target ({name =, unit =} or nil).
-- options.preview opens it in the middle of the screen, where clicking an
-- emote only closes it.
function addon.ShowWheel(emotes, target, options)
    if not wheel then Build() end
    style = CurrentStyle()
    local count = #emotes
    local radius = addon.RingRadius(style.radius, style.slot, count)
    StyleWheel(radius)
    wheel.target = target
    wheel.preview = (options and options.preview) == true
    wheel.hovered = nil
    PointAt(nil)

    for i, entry in ipairs(emotes) do
        local button = GetButton(i)
        StyleButton(button)
        button.entry = entry
        button.text:SetText(entry.label)
        OnButtonLeave(button)
        button.grow = 0
        Layout(button)
        button.x, button.y = addon.SlotOffset(i, count, radius)
        button:ClearAllPoints()
        button:SetPoint("CENTER", wheel, "CENTER", button.x, button.y)
        button:Show()
    end
    for i = count + 1, #buttons do buttons[i]:Hide() end

    local width, height = UIParent:GetWidth(), UIParent:GetHeight()
    local cx, cy
    if wheel.preview then
        cx, cy = width / 2, height / 2
    else
        local scale = UIParent:GetEffectiveScale()
        cx, cy = GetCursorPosition()
        cx, cy = addon.ClampCenter(cx / scale, cy / scale, Outer(radius), width, height)
    end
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
