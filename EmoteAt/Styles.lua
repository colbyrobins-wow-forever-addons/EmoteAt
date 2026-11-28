-- Wheel designs. Data only: Wheel.lua draws them and EmoteLogic.lua checks
-- the saved choice. Each is drawn from solid masked textures, so none needs
-- art files.
--
-- Fields (all optional except id and name; missing ones use DEFAULT):
--   radius, slot     ring radius to button centers, button diameter
--   ring             trim width
--   shape            "round" or "square"
--   trim, fill, hover  {top color, bottom color} gradients, colors {r, g, b, a}
--   glow, glowStrength  hover glow color and multiplier (0 for none)
--   text, hoverText  label colors
--   pointer          color of the line to the hovered emote, or false
--   backdrop         {fill = color, edge = color} disc behind the ring, or nil
local _, addon = ...

addon.STYLE_DEFAULT = {
    radius = 108, slot = 52, ring = 3, shape = "round",
    trim = {{1.00, 0.86, 0.45, 1}, {0.55, 0.38, 0.10, 1}},
    fill = {{0.20, 0.15, 0.09, 0.96}, {0.06, 0.04, 0.03, 0.96}},
    hover = {{0.42, 0.30, 0.10, 0.98}, {0.16, 0.10, 0.03, 0.98}},
    glow = {1.00, 0.78, 0.30}, glowStrength = 1,
    text = {1, 1, 1}, hoverText = {1.00, 0.86, 0.45},
    pointer = {1.00, 0.86, 0.45, 0.7},
}

addon.WHEEL_STYLES = {
    {id = "gold", name = "Gold"},
    {id = "silver", name = "Silver",
        trim = {{0.92, 0.94, 0.98, 1}, {0.40, 0.44, 0.50, 1}},
        fill = {{0.17, 0.19, 0.23, 0.96}, {0.05, 0.06, 0.08, 0.96}},
        hover = {{0.32, 0.36, 0.44, 0.98}, {0.12, 0.14, 0.18, 0.98}},
        glow = {0.70, 0.85, 1.00}, hoverText = {0.85, 0.93, 1.00},
        pointer = {0.85, 0.92, 1.00, 0.7}},
    {id = "arcane", name = "Arcane",
        trim = {{0.90, 0.62, 1.00, 1}, {0.38, 0.14, 0.58, 1}},
        fill = {{0.20, 0.09, 0.28, 0.96}, {0.06, 0.02, 0.10, 0.96}},
        hover = {{0.40, 0.18, 0.55, 0.98}, {0.14, 0.05, 0.22, 0.98}},
        glow = {0.85, 0.45, 1.00}, hoverText = {0.95, 0.80, 1.00},
        pointer = {0.90, 0.62, 1.00, 0.7}},
    {id = "fel", name = "Fel",
        trim = {{0.70, 1.00, 0.35, 1}, {0.18, 0.45, 0.06, 1}},
        fill = {{0.08, 0.18, 0.06, 0.96}, {0.02, 0.06, 0.02, 0.96}},
        hover = {{0.20, 0.40, 0.10, 0.98}, {0.06, 0.15, 0.03, 0.98}},
        glow = {0.45, 1.00, 0.25}, hoverText = {0.80, 1.00, 0.60},
        pointer = {0.70, 1.00, 0.35, 0.7}},
    {id = "frost", name = "Frost",
        trim = {{0.80, 0.97, 1.00, 1}, {0.22, 0.55, 0.75, 1}},
        fill = {{0.08, 0.16, 0.26, 0.94}, {0.02, 0.05, 0.10, 0.94}},
        hover = {{0.18, 0.36, 0.52, 0.98}, {0.06, 0.14, 0.24, 0.98}},
        glow = {0.55, 0.90, 1.00}, hoverText = {0.85, 0.97, 1.00},
        pointer = {0.80, 0.97, 1.00, 0.7}},
    {id = "ember", name = "Ember",
        trim = {{1.00, 0.55, 0.25, 1}, {0.55, 0.08, 0.04, 1}},
        fill = {{0.24, 0.06, 0.04, 0.96}, {0.08, 0.01, 0.01, 0.96}},
        hover = {{0.48, 0.14, 0.06, 0.98}, {0.18, 0.04, 0.02, 0.98}},
        glow = {1.00, 0.40, 0.15}, hoverText = {1.00, 0.75, 0.50},
        pointer = {1.00, 0.55, 0.25, 0.7}},
    {id = "shadow", name = "Shadow", ring = 1,
        trim = {{0.45, 0.45, 0.48, 0.9}, {0.20, 0.20, 0.22, 0.9}},
        fill = {{0.08, 0.08, 0.09, 0.85}, {0.02, 0.02, 0.02, 0.85}},
        hover = {{0.22, 0.22, 0.24, 0.92}, {0.08, 0.08, 0.09, 0.92}},
        glow = {1, 1, 1}, glowStrength = 0.6, hoverText = {1, 1, 1},
        pointer = {1, 1, 1, 0.45}},
    {id = "tiles", name = "Tiles", shape = "square", radius = 100, slot = 48, ring = 2,
        trim = {{0.80, 0.62, 0.34, 1}, {0.40, 0.27, 0.12, 1}},
        fill = {{0.16, 0.12, 0.08, 0.96}, {0.07, 0.05, 0.03, 0.96}},
        hover = {{0.34, 0.25, 0.12, 0.98}, {0.14, 0.10, 0.05, 0.98}},
        glow = {1.00, 0.75, 0.35}, glowStrength = 0.8, pointer = false},
    {id = "compact", name = "Compact Gold", radius = 84, slot = 44, ring = 2},
    {id = "halo", name = "Halo",
        backdrop = {fill = {0.03, 0.02, 0.02, 0.72}, edge = {1.00, 0.82, 0.40, 0.85}}},
}

addon.STYLE_BY_ID = {}
for _, style in ipairs(addon.WHEEL_STYLES) do
    setmetatable(style, {__index = addon.STYLE_DEFAULT})
    addon.STYLE_BY_ID[style.id] = style
end
