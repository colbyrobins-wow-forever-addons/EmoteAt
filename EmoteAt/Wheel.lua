-- The emote wheel: a ring of trimmed buttons around the cursor, with a
-- pointer to the hovered emote and an open animation. Its look comes from
-- the chosen design in Styles.lua. Everything is drawn from masked solid
-- textures and lines, so it needs no art files and no atlases that this
-- client might lack.
--
-- The same drawing code also makes the small, always-on preview in the
-- settings window (addon.CreateMiniWheel). Each drawing is a "ring": its
-- frame, buttons, pointer, backdrop discs, hub, and line pools.
local _, addon = ...

local SLOT_GROW = addon.HOVER_GROW   -- extra size when hovered
local POINTER_GAP = 24      -- the pointer starts this far from the middle
local GROW_SPEED = 8        -- hover animation, full grow per 1/8 second
local BACKDROP_EDGE = 2     -- edge width of a design's backdrop disc
local OUTLINE_SEGMENTS = 64 -- line segments in an outline circle
local WEDGE_STEP = 6        -- radial thickness of each arc in a pie wedge
local WEDGE_SEGMENT = 8     -- length of each line along a pie wedge's arcs

local ROUND_MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
local WHITE = "Interface\\Buttons\\WHITE8x8"

local wheel, catcher
local main                  -- the wheel's ring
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

-- Round, square, or diamond (a square turned 45 degrees).
local function Shape(tex, shape)
    local round = shape == "round"
    if tex.mask and tex.round ~= round then
        if round then tex:AddMaskTexture(tex.mask) else tex:RemoveMaskTexture(tex.mask) end
        tex.round = round
    end
    if tex.SetRotation then tex:SetRotation(shape == "diamond" and math.pi / 4 or 0) end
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

-- The player's class color, or nil when the client can't say.
local function ClassColor()
    if not UnitClass then return nil end
    local ok, _, class = pcall(UnitClass, "player")
    if not ok or type(class) ~= "string" then return nil end
    local color
    if C_ClassColor and C_ClassColor.GetClassColor then
        local found, value = pcall(C_ClassColor.GetClassColor, class)
        if found then color = value end
    end
    color = color or (RAID_CLASS_COLORS and RAID_CLASS_COLORS[class])
    if type(color) ~= "table" or type(color.r) ~= "number" then return nil end
    return color.r, color.g, color.b
end

-- Class Color: the design's colors from the player's class. Other designs,
-- and Class Color on a client that can't say, are returned as they are.
local function Resolve(design)
    if not design.classColor then return design end
    local r, g, b = ClassColor()
    if not r then return design end
    local function Mix(t) return {r + (1 - r) * t, g + (1 - g) * t, b + (1 - b) * t, 1} end
    local function Dim(t) return {r * t, g * t, b * t, 0.97} end
    return setmetatable({
        trim = {Mix(0.35), Dim(0.55)},
        fill = {Dim(0.22), Dim(0.07)},
        hover = {Dim(0.42), Dim(0.16)},
        glow = {r, g, b},
        hoverText = Mix(0.45),
        pointer = {r, g, b, 0.75},
    }, {__index = design})
end

-- The design to draw: the saved choice, or the default.
local function CurrentStyle()
    local id = addon.db and addon.db.wheelStyle
    local design = addon.STYLE_BY_ID and addon.STYLE_BY_ID[id] or addon.STYLE_DEFAULT
    return Resolve(design)
end

-- Half a ring's size for the given radius, outlines included.
local function Outer(radius)
    local extra = 16
    for _, outline in ipairs(style.outlines or {}) do
        extra = math.max(extra, outline.offset + 6)
    end
    return radius + addon.StyleFootprint(style) / 2 + extra
end

-- A pool of lines on a frame, reused from draw to draw.
local function NewPool(frame, layer, sublevel)
    return {frame = frame, layer = layer, sublevel = sublevel, lines = {}, used = 0}
end

local function TakeLine(pool)
    pool.used = pool.used + 1
    local line = pool.lines[pool.used]
    if not line then
        line = pool.frame:CreateLine(nil, pool.layer, nil, pool.sublevel)
        pool.lines[pool.used] = line
    end
    line:Show()
    return line
end

local function EndPool(pool)
    for i = pool.used + 1, #pool.lines do pool.lines[i]:Hide() end
end

local function PlaceLine(line, frame, x1, y1, x2, y2)
    line:SetStartPoint("CENTER", frame, x1, y1)
    line:SetEndPoint("CENTER", frame, x2, y2)
end

local function NewRing(frame)
    local ring = {frame = frame, buttons = {}, spinners = {}}
    -- Backdrop disc, for designs that have one: an edge under a fill.
    ring.backdropEdge = Disc(frame, "BACKGROUND", 0, 10)
    ring.backdropFill = Disc(frame, "BACKGROUND", 1, 10)
    -- Hub in the middle: trim under fill, above the backdrop and lines.
    ring.hubTrim = Disc(frame, "BORDER", 5, 10)
    ring.hubFill = Disc(frame, "BORDER", 6, 10)
    if frame.CreateLine then
        ring.wedges = NewPool(frame, "BACKGROUND", 4)    -- pie highlight
        ring.lines = NewPool(frame, "BORDER", 1)         -- outlines, pie separators
        ring.pointer = frame:CreateLine(nil, "BORDER", nil, 2)
        if ring.pointer then
            ring.pointer:SetThickness(2)
            ring.pointer:Hide()
        end
    end
    return ring
end

-- Sizes a button for its hover amount (0 at rest, 1 fully hovered). pulse
-- scales the glow (1 when steady).
local function Layout(button, pulse)
    local t = button.grow
    local size = style.slot + SLOT_GROW * t
    button.trim:SetSize(size, size)
    button.fill:SetSize(size - style.ring * 2, size - style.ring * 2)
    for _, tex in ipairs(button.glow) do
        tex:SetSize(size + tex.extra, size + tex.extra)
        tex:SetAlpha(tex.strength * style.glowStrength * t * (pulse or 1))
    end
end

-- A pie's band: the inner and outer radius its wedges fill.
local function PieBounds(radius)
    local half = style.slot / 2
    return math.max(radius - half - 6, 20), radius + half + (style.backdrop and style.backdrop.pad or 6)
end

-- Fills the wedge of slot index (of count) with arcs of short lines, or
-- clears it when index is nil.
local function DrawWedge(ring, index, count, radius)
    local pool = ring.wedges
    if not pool then return end
    pool.used = 0
    if index and style.pie then
        local inner, outer = PieBounds(radius)
        local step = 2 * math.pi / count
        local center = math.pi / 2 - (index - 1) * step
        local from, to = center - step / 2 + 0.02, center + step / 2 - 0.02
        local c = style.pie.highlight
        for r = inner + WEDGE_STEP / 2, outer, WEDGE_STEP do
            local pieces = math.max(1, math.ceil((to - from) * r / WEDGE_SEGMENT))
            for k = 0, pieces - 1 do
                local a1 = from + (to - from) * k / pieces
                local a2 = from + (to - from) * (k + 1) / pieces
                local line = TakeLine(pool)
                line:SetColorTexture(c[1], c[2], c[3], c[4] or 0.3)
                line:SetThickness(WEDGE_STEP)
                PlaceLine(line, ring.frame, r * math.cos(a1), r * math.sin(a1),
                    r * math.cos(a2), r * math.sin(a2))
            end
        end
    end
    EndPool(pool)
end

local function PointAt(ring, button)
    DrawWedge(ring, button and button.index, ring.count, ring.radius)
    local pointer = ring.pointer
    if not pointer then return end
    if not button or not style.pointer then
        pointer:Hide()
        return
    end
    local x, y = button.x, button.y
    local length = math.sqrt(x * x + y * y)
    local ux, uy = x / length, y / length
    local from, to = POINTER_GAP, length - (addon.StyleFootprint(style) + SLOT_GROW) / 2 - 4
    PlaceLine(pointer, ring.frame, ux * from, uy * from, ux * to, uy * to)
    pointer:Show()
end

-- Colors a button for hovered or at rest.
local function Highlight(button, hovered)
    local c = hovered and style.hoverText or style.text
    button.text:SetTextColor(c[1], c[2], c[3])
    local fill = hovered and style.hover or style.fill
    Paint(button.fill, fill[1], fill[2])
end

local function OnButtonEnter(button)
    wheel.hovered = button
    Highlight(button, true)
    PointAt(main, button)
end

local function OnButtonLeave(button)
    if wheel.hovered == button then
        wheel.hovered = nil
        PointAt(main, nil)
    end
    Highlight(button, false)
end

local function OnButtonClick(button, mouseButton)
    if mouseButton == "RightButton" then
        addon.HideWheel()
        return
    end
    local entry, target = button.entry, wheel.target
    Play("IG_MAINMENU_OPTION_CHECKBOX_ON")
    addon.HideWheel()
    if entry then addon.PerformEmote(entry.token, target) end
end

-- Draws a button in the current design. Pie designs show the label alone.
local function StyleButton(button)
    local footprint = addon.StyleFootprint(style)
    button:SetSize(footprint + SLOT_GROW, footprint + SLOT_GROW)
    local plain = style.pie ~= nil
    button.trim:SetShown(not plain)
    button.fill:SetShown(not plain)
    Shape(button.trim, style.shape)
    Shape(button.fill, style.shape)
    Paint(button.trim, style.trim[1], style.trim[2])
    for _, tex in ipairs(button.glow) do
        Shape(tex, style.shape)
        tex:SetVertexColor(style.glow[1], style.glow[2], style.glow[3], 1)
    end
    local font = _G[style.font]
    if font then button.text:SetFontObject(font) end
    if style.shadow then button.text:SetShadowOffset(1, -1) else button.text:SetShadowOffset(0, 0) end
    button.text:SetWidth(footprint - 4)
end

-- Button i of a ring. Buttons of the main wheel are clickable; the
-- preview's are pictures only.
local function GetButton(ring, i)
    local button = ring.buttons[i]
    if button then return button end
    button = CreateFrame("Button", nil, ring.frame)
    button.glow = Glow(button, style.slot)
    button.trim = Disc(button, "BORDER", 0, style.slot)
    button.fill = Disc(button, "ARTWORK", 0, style.slot - style.ring * 2)
    button.text = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    button.text:SetPoint("CENTER")
    button.grow = 0
    button.index = i
    if ring == main then
        button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        button:SetScript("OnEnter", OnButtonEnter)
        button:SetScript("OnLeave", OnButtonLeave)
        button:SetScript("OnClick", OnButtonClick)
    else
        button:EnableMouse(false)
    end
    ring.buttons[i] = button
    return button
end

-- Places an outline circle of radius r on the ring's lines, starting at
-- line first and turned by phase radians.
local function PlaceOutline(ring, spec, r, first, phase)
    local step = 2 * math.pi / OUTLINE_SEGMENTS
    local index = first
    for k = 0, OUTLINE_SEGMENTS - 1 do
        if not spec.dashed or k % 2 == 0 then
            local a1, a2 = phase + k * step, phase + (k + 1) * step
            PlaceLine(ring.lines.lines[index], ring.frame,
                r * math.cos(a1), r * math.sin(a1), r * math.cos(a2), r * math.sin(a2))
            index = index + 1
        end
    end
end

-- Outline circles and pie separators.
local function DrawLines(ring, radius, count)
    local pool = ring.lines
    ring.spinners = {}
    if not pool then return end
    pool.used = 0
    local edge = radius + addon.StyleFootprint(style) / 2
    for _, spec in ipairs(style.outlines or {}) do
        local first = pool.used + 1
        local c = spec.color
        for k = 0, OUTLINE_SEGMENTS - 1 do
            if not spec.dashed or k % 2 == 0 then
                local line = TakeLine(pool)
                line:SetColorTexture(c[1], c[2], c[3], c[4] or 1)
                line:SetThickness(spec.thickness or 1)
            end
        end
        local r = edge + spec.offset
        PlaceOutline(ring, spec, r, first, 0)
        if spec.spin then
            ring.spinners[#ring.spinners + 1] = {spec = spec, r = r, first = first, phase = 0}
        end
    end
    if style.pie then
        local inner, outer = PieBounds(radius)
        local step = 2 * math.pi / count
        local c = style.pie.separator
        for i = 1, count do
            local a = math.pi / 2 - (i - 1) * step + step / 2
            local line = TakeLine(pool)
            line:SetColorTexture(c[1], c[2], c[3], c[4] or 0.5)
            line:SetThickness(1)
            PlaceLine(line, ring.frame, inner * math.cos(a), inner * math.sin(a),
                outer * math.cos(a), outer * math.sin(a))
        end
    end
    EndPool(pool)
end

-- Draws a ring for the emote list in the current design. Returns its
-- radius. hoverFirst shows slot 1 hovered (for the preview).
local function DrawRing(ring, emotes, hoverFirst)
    local count = #emotes
    local radius = addon.RingRadius(style.radius, addon.StyleFootprint(style), count)
    ring.count, ring.radius = count, radius
    local outer = Outer(radius)
    ring.frame:SetSize(outer * 2, outer * 2)

    local backdrop = style.backdrop
    if backdrop then
        local size = (radius + addon.StyleFootprint(style) / 2 + (backdrop.pad or 10)) * 2
        ring.backdropEdge:SetSize(size, size)
        ring.backdropFill:SetSize(size - BACKDROP_EDGE * 2, size - BACKDROP_EDGE * 2)
        Flat(ring.backdropEdge, backdrop.edge)
        Flat(ring.backdropFill, backdrop.fill)
    end
    ring.backdropEdge:SetShown(backdrop ~= nil)
    ring.backdropFill:SetShown(backdrop ~= nil)

    local hub = style.hub
    if hub then
        local size = hub.size == "inner" and 2 * PieBounds(radius) or hub.size
        ring.hubTrim:SetSize(size, size)
        ring.hubFill:SetSize(size - style.ring * 2, size - style.ring * 2)
        if style.pie then
            Flat(ring.hubTrim, backdrop and backdrop.edge or style.trim[1])
            Flat(ring.hubFill, {0.02, 0.02, 0.02, 0.92})
        else
            Paint(ring.hubTrim, style.trim[1], style.trim[2])
            Paint(ring.hubFill, style.fill[1], style.fill[2])
        end
    end
    ring.hubTrim:SetShown(hub ~= nil)
    ring.hubFill:SetShown(hub ~= nil)

    if ring.pointer and style.pointer then
        local c = style.pointer
        ring.pointer:SetColorTexture(c[1], c[2], c[3], c[4] or 0.7)
    end
    DrawLines(ring, radius, count)

    for i, entry in ipairs(emotes) do
        local button = GetButton(ring, i)
        StyleButton(button)
        button.text:SetText(entry.label)
        local hovered = hoverFirst and i == 1
        Highlight(button, hovered)
        button.grow = hovered and 1 or 0
        Layout(button)
        button.x, button.y = addon.SlotOffset(i, count, radius)
        button:ClearAllPoints()
        button:SetPoint("CENTER", ring.frame, "CENTER", button.x, button.y)
        button:Show()
    end
    for i = count + 1, #ring.buttons do ring.buttons[i]:Hide() end
    PointAt(ring, hoverFirst and ring.buttons[1] or nil)
    return radius
end

-- Eases each button's hover glow and size toward its goal, pulses the
-- hovered glow, and turns spinning outlines.
local function OnUpdate(_, elapsed)
    wheel.clock = (wheel.clock or 0) + elapsed
    local pulse = 1
    if style.pulse then
        pulse = 0.7 + 0.3 * math.sin(wheel.clock * style.pulse * 2 * math.pi)
    end
    for _, button in ipairs(main.buttons) do
        local hovered = wheel.hovered == button
        local goal = hovered and 1 or 0
        if button.grow ~= goal then
            button.grow = addon.Approach(button.grow, goal, elapsed, GROW_SPEED)
            Layout(button, hovered and pulse or 1)
        elseif hovered and style.pulse then
            Layout(button, pulse)
        end
    end
    for _, spinner in ipairs(main.spinners) do
        spinner.phase = spinner.phase + math.rad(spinner.spec.spin) * elapsed
        PlaceOutline(main, spinner.spec, spinner.r, spinner.first, spinner.phase)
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
    -- Only a click that starts after the wheel opens closes it: an action
    -- button that fires on mouse down opens the wheel, and its release must
    -- not close it again.
    catcher:SetScript("OnMouseDown", function(self) self.pressed = true end)
    catcher:SetScript("OnClick", function(self)
        if not self.pressed then return end
        self.pressed = false
        addon.HideWheel()
    end)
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

    main = NewRing(wheel)
    wheel.openAnimation = BuildOpenAnimation()
end

function addon.HideWheel()
    if wheel then wheel:Hide() end
end

function addon.IsWheelShown()
    return wheel ~= nil and wheel:IsShown()
end

-- Where the wheel's center goes, in UIParent units: on frame (at a frame),
-- the middle of the screen ("center"), or the cursor (nil). Always kept on
-- screen.
local function WheelCenter(at, radius)
    local width, height = UIParent:GetWidth(), UIParent:GetHeight()
    local scale = UIParent:GetEffectiveScale()
    local x, y
    if type(at) == "table" and at.GetCenter then
        local fx, fy = at:GetCenter()
        if fx and fy then
            local frameScale = at.GetEffectiveScale and at:GetEffectiveScale() or scale
            x, y = fx * frameScale / scale, fy * frameScale / scale
        end
    end
    if not x and at ~= "center" then
        x, y = GetCursorPosition()
        x, y = x / scale, y / scale
    end
    if not x then return width / 2, height / 2 end
    return addon.ClampCenter(x, y, Outer(radius), width, height)
end

-- Opens the wheel for target ({name =, unit =} or nil) at at: a frame to
-- open on, "center", or nil for the cursor.
function addon.ShowWheel(emotes, target, at)
    if not wheel then Build() end
    style = CurrentStyle()
    wheel.target = target
    wheel.hovered = nil
    wheel.clock = 0
    local radius = DrawRing(main, emotes, false)
    for i, entry in ipairs(emotes) do main.buttons[i].entry = entry end

    local cx, cy = WheelCenter(at, radius)
    wheel:ClearAllPoints()
    wheel:SetPoint("CENTER", UIParent, "BOTTOMLEFT", cx, cy)
    catcher.pressed = false
    catcher:Show()
    wheel:Show()
    wheel:Raise()
    if wheel.openAnimation then
        wheel.openAnimation:Stop()
        wheel.openAnimation:Play()
    end
    Play("IG_MAINMENU_OPEN")
end

-- A small picture of the wheel in the current design, size x size, inside
-- parent. Call :Update(emotes) to redraw it. It ignores the mouse.
function addon.CreateMiniWheel(parent, size)
    local holder = CreateFrame("Frame", nil, parent)
    holder:SetSize(size, size)
    holder:EnableMouse(false)
    local frame = CreateFrame("Frame", nil, holder)
    frame:SetPoint("CENTER")
    frame:EnableMouse(false)
    local ring = NewRing(frame)
    holder.ring = ring
    function holder.Update(_, emotes)
        local drawing = style
        style = CurrentStyle()
        local radius = DrawRing(ring, emotes, true)
        -- Fit the whole ring, hover glow included, in the box.
        local scale = size / (2 * (Outer(radius) + 8))
        frame:SetScale(scale)
        holder.scale = scale
        style = drawing   -- leave an open wheel's design as it was
    end
    return holder
end
