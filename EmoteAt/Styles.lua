-- Wheel designs. Data only: Wheel.lua draws them and EmoteLogic.lua checks
-- the saved choice. Each is drawn from solid masked textures and lines, so
-- none needs art files. All are original color and shape choices.
--
-- Fields (all optional except id, name, and group; missing ones use DEFAULT):
--   group            heading the design is listed under
--   radius, slot     ring radius to button centers, button size
--   ring             trim width
--   shape            "round", "square", or "diamond" (a square turned 45 degrees)
--   trim, fill, hover  {top color, bottom color} gradients, colors {r, g, b, a}
--   glow, glowStrength  hover glow color and multiplier (0 for none)
--   pulse            hover glow pulses this many times a second
--   text, hoverText  label colors
--   font, shadow     label font object name; false for no text shadow
--   pointer          color of the line to the hovered emote, or false
--   backdrop         {fill =, edge =, pad =} disc behind the ring, or nil
--   hub              {size =} disc in the middle in the trim and fill colors;
--                    size "inner" fills the inside of a pie
--   outlines         list of {offset =, color =, thickness =, dashed =, spin =}
--                    circles of line segments outside the buttons; spin is
--                    degrees a second
--   pie              {separator =, highlight =} draws the ring as a pie:
--                    lines between slots and a highlighted wedge on hover,
--                    with label-only buttons
--   classColor       trim, glow, and pointer in the player's class color
local _, addon = ...

addon.STYLE_DEFAULT = {
    radius = 108, slot = 52, ring = 3, shape = "round",
    trim = {{1.00, 0.86, 0.45, 1}, {0.55, 0.38, 0.10, 1}},
    fill = {{0.20, 0.15, 0.09, 0.96}, {0.06, 0.04, 0.03, 0.96}},
    hover = {{0.42, 0.30, 0.10, 0.98}, {0.16, 0.10, 0.03, 0.98}},
    glow = {1.00, 0.78, 0.30}, glowStrength = 1,
    text = {1, 1, 1}, hoverText = {1.00, 0.86, 0.45},
    font = "GameFontHighlightSmall", shadow = true,
    pointer = {1.00, 0.86, 0.45, 0.7},
}

local ORIGINALS, CLASSIC, GENRES = "Originals", "Classic WoW", "Other genres"
addon.STYLE_GROUPS = {ORIGINALS, CLASSIC, GENRES}

addon.WHEEL_STYLES = {
    -- Originals
    {id = "gold", name = "Gold", group = ORIGINALS},
    {id = "silver", name = "Silver", group = ORIGINALS,
        trim = {{0.92, 0.94, 0.98, 1}, {0.40, 0.44, 0.50, 1}},
        fill = {{0.17, 0.19, 0.23, 0.96}, {0.05, 0.06, 0.08, 0.96}},
        hover = {{0.32, 0.36, 0.44, 0.98}, {0.12, 0.14, 0.18, 0.98}},
        glow = {0.70, 0.85, 1.00}, hoverText = {0.85, 0.93, 1.00},
        pointer = {0.85, 0.92, 1.00, 0.7}},
    {id = "arcane", name = "Arcane", group = ORIGINALS,
        trim = {{0.90, 0.62, 1.00, 1}, {0.38, 0.14, 0.58, 1}},
        fill = {{0.20, 0.09, 0.28, 0.96}, {0.06, 0.02, 0.10, 0.96}},
        hover = {{0.40, 0.18, 0.55, 0.98}, {0.14, 0.05, 0.22, 0.98}},
        glow = {0.85, 0.45, 1.00}, hoverText = {0.95, 0.80, 1.00},
        pointer = {0.90, 0.62, 1.00, 0.7}},
    {id = "fel", name = "Fel", group = ORIGINALS,
        trim = {{0.70, 1.00, 0.35, 1}, {0.18, 0.45, 0.06, 1}},
        fill = {{0.08, 0.18, 0.06, 0.96}, {0.02, 0.06, 0.02, 0.96}},
        hover = {{0.20, 0.40, 0.10, 0.98}, {0.06, 0.15, 0.03, 0.98}},
        glow = {0.45, 1.00, 0.25}, hoverText = {0.80, 1.00, 0.60},
        pointer = {0.70, 1.00, 0.35, 0.7}},
    {id = "frost", name = "Frost", group = ORIGINALS,
        trim = {{0.80, 0.97, 1.00, 1}, {0.22, 0.55, 0.75, 1}},
        fill = {{0.08, 0.16, 0.26, 0.94}, {0.02, 0.05, 0.10, 0.94}},
        hover = {{0.18, 0.36, 0.52, 0.98}, {0.06, 0.14, 0.24, 0.98}},
        glow = {0.55, 0.90, 1.00}, hoverText = {0.85, 0.97, 1.00},
        pointer = {0.80, 0.97, 1.00, 0.7}},
    {id = "ember", name = "Ember", group = ORIGINALS,
        trim = {{1.00, 0.55, 0.25, 1}, {0.55, 0.08, 0.04, 1}},
        fill = {{0.24, 0.06, 0.04, 0.96}, {0.08, 0.01, 0.01, 0.96}},
        hover = {{0.48, 0.14, 0.06, 0.98}, {0.18, 0.04, 0.02, 0.98}},
        glow = {1.00, 0.40, 0.15}, hoverText = {1.00, 0.75, 0.50},
        pointer = {1.00, 0.55, 0.25, 0.7}},
    {id = "shadow", name = "Shadow", group = ORIGINALS, ring = 1,
        trim = {{0.45, 0.45, 0.48, 0.9}, {0.20, 0.20, 0.22, 0.9}},
        fill = {{0.08, 0.08, 0.09, 0.85}, {0.02, 0.02, 0.02, 0.85}},
        hover = {{0.22, 0.22, 0.24, 0.92}, {0.08, 0.08, 0.09, 0.92}},
        glow = {1, 1, 1}, glowStrength = 0.6, hoverText = {1, 1, 1},
        pointer = {1, 1, 1, 0.45}},
    {id = "tiles", name = "Tiles", group = ORIGINALS, shape = "square", radius = 100, slot = 48, ring = 2,
        trim = {{0.80, 0.62, 0.34, 1}, {0.40, 0.27, 0.12, 1}},
        fill = {{0.16, 0.12, 0.08, 0.96}, {0.07, 0.05, 0.03, 0.96}},
        hover = {{0.34, 0.25, 0.12, 0.98}, {0.14, 0.10, 0.05, 0.98}},
        glow = {1.00, 0.75, 0.35}, glowStrength = 0.8, pointer = false},
    {id = "compact", name = "Compact Gold", group = ORIGINALS, radius = 84, slot = 44, ring = 2},
    {id = "halo", name = "Halo", group = ORIGINALS,
        backdrop = {fill = {0.03, 0.02, 0.02, 0.72}, edge = {1.00, 0.82, 0.40, 0.85}}},

    -- Classic WoW feel
    {id = "parchment", name = "Parchment", group = CLASSIC, ring = 3,
        trim = {{0.45, 0.30, 0.16, 1}, {0.22, 0.13, 0.06, 1}},
        fill = {{0.93, 0.85, 0.66, 0.98}, {0.80, 0.68, 0.46, 0.98}},
        hover = {{1.00, 0.93, 0.74, 1}, {0.88, 0.76, 0.52, 1}},
        glow = {1.00, 0.85, 0.55}, glowStrength = 0.8,
        text = {0.24, 0.14, 0.05}, hoverText = {0.45, 0.08, 0.02}, shadow = false,
        pointer = {0.35, 0.22, 0.10, 0.8}},
    {id = "stone", name = "Stone & Iron", group = CLASSIC, ring = 4,
        trim = {{0.38, 0.38, 0.40, 1}, {0.14, 0.14, 0.15, 1}},
        fill = {{0.36, 0.35, 0.33, 0.97}, {0.17, 0.16, 0.15, 0.97}},
        hover = {{0.48, 0.45, 0.40, 0.99}, {0.24, 0.21, 0.18, 0.99}},
        glow = {1.00, 0.62, 0.25}, glowStrength = 0.7,
        text = {0.95, 0.90, 0.78}, hoverText = {1.00, 0.80, 0.40},
        pointer = {0.75, 0.72, 0.68, 0.7}, hub = {size = 24}},
    {id = "alliance", name = "Alliance", group = CLASSIC,
        trim = {{1.00, 0.88, 0.48, 1}, {0.60, 0.42, 0.12, 1}},
        fill = {{0.12, 0.22, 0.48, 0.97}, {0.03, 0.07, 0.20, 0.97}},
        hover = {{0.22, 0.36, 0.70, 0.99}, {0.07, 0.14, 0.36, 0.99}},
        glow = {0.55, 0.70, 1.00}, hoverText = {1.00, 0.90, 0.55}, hub = {size = 22}},
    {id = "horde", name = "Horde", group = CLASSIC, ring = 4,
        trim = {{0.30, 0.28, 0.27, 1}, {0.07, 0.06, 0.06, 1}},
        fill = {{0.45, 0.07, 0.05, 0.97}, {0.16, 0.02, 0.02, 0.97}},
        hover = {{0.65, 0.14, 0.07, 0.99}, {0.28, 0.04, 0.02, 0.99}},
        glow = {1.00, 0.45, 0.10}, hoverText = {1.00, 0.70, 0.35},
        pointer = {0.85, 0.25, 0.10, 0.8}, hub = {size = 22}},
    {id = "classcolor", name = "Class Color", group = CLASSIC, classColor = true},
    {id = "epic", name = "Epic", group = CLASSIC,
        trim = {{0.80, 0.45, 1.00, 1}, {0.40, 0.12, 0.62, 1}},
        fill = {{0.10, 0.06, 0.14, 0.96}, {0.03, 0.01, 0.05, 0.96}},
        hover = {{0.24, 0.12, 0.34, 0.98}, {0.08, 0.03, 0.13, 0.98}},
        glow = {0.64, 0.21, 0.93}, glowStrength = 1.3, pulse = 1,
        text = {0.90, 0.82, 1.00}, hoverText = {0.80, 0.50, 1.00},
        pointer = {0.64, 0.21, 0.93, 0.8}},
    {id = "legendary", name = "Legendary", group = CLASSIC,
        trim = {{1.00, 0.70, 0.30, 1}, {0.70, 0.30, 0.00, 1}},
        fill = {{0.14, 0.08, 0.03, 0.96}, {0.05, 0.02, 0.00, 0.96}},
        hover = {{0.36, 0.18, 0.04, 0.98}, {0.14, 0.06, 0.01, 0.98}},
        glow = {1.00, 0.50, 0.00}, glowStrength = 1.4, pulse = 1.2,
        text = {1.00, 0.92, 0.80}, hoverText = {1.00, 0.62, 0.20},
        pointer = {1.00, 0.50, 0.00, 0.8},
        outlines = {{offset = 14, color = {1.00, 0.60, 0.15, 0.45}, thickness = 1}}},

    -- Other genres
    {id = "scifi", name = "Sci-fi HUD", group = GENRES, ring = 1,
        trim = {{0.40, 0.95, 1.00, 0.95}, {0.10, 0.60, 0.80, 0.95}},
        fill = {{0.02, 0.18, 0.24, 0.35}, {0.00, 0.08, 0.12, 0.35}},
        hover = {{0.05, 0.38, 0.48, 0.55}, {0.02, 0.18, 0.24, 0.55}},
        glow = {0.30, 0.90, 1.00}, glowStrength = 0.9, pulse = 2,
        text = {0.75, 0.97, 1.00}, hoverText = {1, 1, 1},
        pointer = {0.40, 0.95, 1.00, 0.8}, hub = {size = 14},
        outlines = {
            {offset = 10, color = {0.40, 0.95, 1.00, 0.55}, thickness = 1},
            {offset = 18, color = {0.40, 0.95, 1.00, 0.35}, thickness = 2, dashed = true, spin = 18},
        }},
    {id = "neon", name = "Neon", group = GENRES, ring = 2,
        trim = {{1.00, 0.30, 0.80, 1}, {0.75, 0.10, 0.60, 1}},
        fill = {{0.10, 0.02, 0.14, 0.82}, {0.03, 0.00, 0.06, 0.82}},
        hover = {{0.22, 0.04, 0.30, 0.9}, {0.08, 0.01, 0.14, 0.9}},
        glow = {0.20, 0.95, 1.00}, glowStrength = 1.7, pulse = 1.5,
        text = {1.00, 0.85, 0.98}, hoverText = {0.40, 1.00, 1.00},
        pointer = {0.20, 0.95, 1.00, 0.9},
        outlines = {{offset = 12, color = {1.00, 0.30, 0.80, 0.5}, thickness = 2}}},
    {id = "pixel", name = "Retro Pixel", group = GENRES, shape = "square", radius = 100, slot = 48, ring = 4,
        trim = {{0.10, 0.10, 0.18, 1}, {0.10, 0.10, 0.18, 1}},
        fill = {{0.25, 0.45, 0.95, 1}, {0.25, 0.45, 0.95, 1}},
        hover = {{1.00, 0.80, 0.15, 1}, {1.00, 0.80, 0.15, 1}},
        glowStrength = 0, text = {1, 1, 1}, hoverText = {0.10, 0.10, 0.18}, shadow = false,
        font = "GameFontHighlight", pointer = false},
    {id = "diamond", name = "Diamond", group = GENRES, shape = "diamond", radius = 112, slot = 44, ring = 3,
        trim = {{0.85, 0.95, 1.00, 1}, {0.35, 0.55, 0.80, 1}},
        fill = {{0.10, 0.14, 0.24, 0.96}, {0.03, 0.05, 0.10, 0.96}},
        hover = {{0.22, 0.32, 0.52, 0.98}, {0.08, 0.12, 0.24, 0.98}},
        glow = {0.60, 0.85, 1.00}, hoverText = {0.85, 0.95, 1.00},
        pointer = {0.70, 0.88, 1.00, 0.7}},
    {id = "flat", name = "Minimal Flat", group = GENRES, ring = 1,
        trim = {{0.82, 0.84, 0.88, 1}, {0.82, 0.84, 0.88, 1}},
        fill = {{0.98, 0.98, 0.99, 0.96}, {0.98, 0.98, 0.99, 0.96}},
        hover = {{0.86, 0.92, 1.00, 1}, {0.86, 0.92, 1.00, 1}},
        glowStrength = 0, text = {0.15, 0.16, 0.20}, hoverText = {0.10, 0.35, 0.80}, shadow = false,
        pointer = {0.10, 0.35, 0.80, 0.7}},
    {id = "comic", name = "Comic", group = GENRES, ring = 5,
        trim = {{0.05, 0.05, 0.05, 1}, {0.05, 0.05, 0.05, 1}},
        fill = {{1.00, 0.88, 0.20, 1}, {1.00, 0.72, 0.10, 1}},
        hover = {{1.00, 0.45, 0.25, 1}, {0.95, 0.25, 0.15, 1}},
        glow = {1, 1, 1}, glowStrength = 0.7,
        text = {0.05, 0.05, 0.05}, hoverText = {1, 1, 1}, shadow = false,
        font = "GameFontHighlight", pointer = {0.05, 0.05, 0.05, 0.9}},
    {id = "steampunk", name = "Steampunk", group = GENRES, ring = 4,
        trim = {{0.92, 0.70, 0.38, 1}, {0.50, 0.28, 0.12, 1}},
        fill = {{0.28, 0.17, 0.10, 0.97}, {0.12, 0.07, 0.04, 0.97}},
        hover = {{0.42, 0.26, 0.14, 0.99}, {0.20, 0.11, 0.05, 0.99}},
        glow = {1.00, 0.70, 0.35}, glowStrength = 0.8,
        text = {1.00, 0.90, 0.72}, hoverText = {1.00, 0.78, 0.45},
        pointer = {0.85, 0.55, 0.25, 0.8}, hub = {size = 26},
        outlines = {{offset = 12, color = {0.75, 0.45, 0.20, 0.6}, thickness = 3, dashed = true, spin = 8}}},
    {id = "runic", name = "Runic", group = GENRES, ring = 3,
        trim = {{0.30, 0.32, 0.34, 1}, {0.12, 0.13, 0.14, 1}},
        fill = {{0.22, 0.23, 0.25, 0.97}, {0.09, 0.10, 0.11, 0.97}},
        hover = {{0.12, 0.30, 0.32, 0.99}, {0.04, 0.12, 0.14, 0.99}},
        glow = {0.30, 1.00, 0.90}, glowStrength = 1.5, pulse = 0.8,
        text = {0.65, 0.85, 0.88}, hoverText = {0.50, 1.00, 0.92},
        pointer = {0.30, 1.00, 0.90, 0.7}},
    {id = "pie", name = "Pie Menu", group = GENRES, radius = 112,
        glowStrength = 0, text = {1, 1, 1}, hoverText = {1.00, 0.86, 0.45},
        pointer = false,
        backdrop = {fill = {0.04, 0.03, 0.02, 0.78}, edge = {1.00, 0.82, 0.40, 0.75}, pad = 6},
        hub = {size = "inner"},
        pie = {separator = {1.00, 0.82, 0.40, 0.45}, highlight = {1.00, 0.78, 0.30, 0.28}}},
}

addon.STYLE_BY_ID = {}
for _, style in ipairs(addon.WHEEL_STYLES) do
    setmetatable(style, {__index = addon.STYLE_DEFAULT})
    addon.STYLE_BY_ID[style.id] = style
end

-- How much room one button takes along the ring: a diamond's corners
-- reach out by the square's diagonal.
function addon.StyleFootprint(style)
    if style.shape == "diamond" then return style.slot * math.sqrt(2) end
    return style.slot
end
