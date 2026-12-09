-- Gleaming UI PR 1 (docs/dev/ui-plan.md): the card's shape and colours,
-- FRAME on the engine's real Font.drawBox and Chrome.paletteBox with the mod
-- loaded by gen1recomp's own loader as if Crystal were running, and the
-- kit's pieces as draw lists.  love.graphics is stood in for and records
-- what is drawn.  The real game is the driver's (tests/drivers/frame.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

-- love.graphics, recording filled rectangles and their colours.
local G = { rects = {}, color = { 1, 1, 1, 1 }, shader = nil }
function G.getColor() return G.color[1], G.color[2], G.color[3], G.color[4] end
function G.setColor(r, g, b, a) G.color = { r, g, b, a or 1 } end
function G.rectangle(mode, x, y, w, h, rx)
  G.rects[#G.rects + 1] = { mode = mode, x = x, y = y, w = w, h = h, r = rx,
    c = { math.floor(G.color[1] * 255 + 0.5), math.floor(G.color[2] * 255 + 0.5), math.floor(G.color[3] * 255 + 0.5) } }
end
function G.getShader() return G.shader end
function G.setShader(s) G.shader = s end
function G.draw() end
_G.love = rawget(_G, "love") or {}
love.graphics = G

local T = require("tests.modkit")
local MOD = "mods/gleaming_ui"
local Card = require("mods.gleaming_ui.src.Card")
local Draw = require("mods.gleaming_ui.src.Draw")
local Palette = require("mods.gleaming_ui.src.Palette")
local SmallFont = require("mods.gleaming_ui.src.SmallFont")

local function same(a, b) return a[1] == b[1] and a[2] == b[2] and a[3] == b[3] end
local function reset() G.rects = {} end
local function has(colour)
  for _, r in ipairs(G.rects) do if same(r.c, colour) then return true end end
  return false
end

-- ---------------------------------------------------------- the card's shape

do
  local x, y, w, h = Card.rect(0, 12, 20, 6)
  T.eq(x .. "," .. y .. "," .. w .. "," .. h, "2,98,155,43", "the dialogue box's card: inset 2, 155x43")
  local rows = Card.rows(0, 0, 20, 10, Card.OUTER)
  T.eq(#rows, 7, "a rounded card is 3 corner rows top and bottom and a body")
  T.eq(rows[1][1] .. "," .. rows[1][3], "3,14", "the top row starts 3 in")
  T.eq(rows[3][1] .. "," .. rows[3][3], "1,18", "the second row 1 in")
  T.eq(rows[7][2] .. "," .. rows[7][4], "3,4", "the body between the corners")
  T.eq(#Card.rows(0, 0, 5, 5, Card.OUTER), 1, "too small to round: one rectangle")
  local arrow = Card.arrowRows(144, 136)
  T.eq(#arrow, 4, "the arrow is four rows")
  T.eq(arrow[1][3] .. "," .. arrow[4][3], "7,1", "from 7 pixels wide to 1")
end

-- ---------------------------------------------------------- colours

do
  local C = Palette.COL
  local white = { { 255, 255, 255 }, { 255, 255, 255 }, { 255, 255, 255 }, { 0, 0, 0 } }
  local c = Card.colours(white, nil, "gbc")
  T.check(same(c.fill, C.paper) and same(c.outline, C.outline), "Crystal's white box: the card's white and navy")
  local cream = { 224, 248, 160 }
  c = Card.colours({ cream, cream, cream, { 0, 0, 0 } }, nil, "gbc")
  T.check(same(c.fill, cream) and same(c.outline, C.outline), "the Pokegear's cream paper stays cream")
  c = Card.colours(nil, cream, "gbc")
  T.check(same(c.fill, cream), "Font.drawBox's own fill is kept too")
  local grey = { { 200, 200, 200 }, { 150, 150, 150 }, { 90, 90, 90 }, { 20, 20, 20 } }
  c = Card.colours(white, nil, "classic", grey)
  T.check(same(c.fill, grey[1]) and same(c.outline, grey[4]) and same(c.shadow, grey[2]),
    "a grey COLOR mode: the screen's own four shades")
end

-- ---------------------------------------------------------- the mod

local run = T.sdk.loadMods({ MOD }, { generation = 2 })
local entry = run.mods.gleaming_ui
T.check(entry ~= nil and entry.state == "loaded", "the mod loaded (" .. tostring(entry and entry.error) .. ")")
local kit = run.loader.exports.gleaming_ui
T.check(kit ~= nil and kit.KIT == 1, "the kit is exported, version 1")
T.check(kit and kit.Draw and kit.SmallFont and kit.Palette and kit.Card and true or false,
  "with the draw list, the small font, the palette and the card")
T.eq(kit.frameOn(), true, "FRAME is GLEAMING by default")

local function setFrame(value)
  run.loader.modOptions = run.loader.modOptions or {}
  run.loader.modOptions.gleaming_ui = run.loader.modOptions.gleaming_ui or {}
  run.loader.modOptions.gleaming_ui.frame = value
end

local Font = require("src.render.Font")
local Chrome = require("src.ui.gen2.Chrome")
local GbcPalette = require("src.render.GbcPalette")
local codes = 0
Font.drawCode = function() codes = codes + 1 end
GbcPalette.available = function() return false end
GbcPalette.mode = "gbc"

do
  reset(); codes = 0
  Font.drawBox(0, 12, 20, 6)
  T.eq(codes, 0, "GLEAMING: no frame tiles")
  T.check(has(Palette.COL.outline) and has(Palette.COL.shadow) and has(Palette.COL.paper),
    "GLEAMING: the card's outline, shadow and white")
  local inside = true
  for _, r in ipairs(G.rects) do
    if r.x < 0 or r.y < 96 or r.x + r.w > 160 or r.y + r.h > 144 then inside = false end
  end
  T.check(inside, "the card stays inside the box's tiles")

  G.color = { 0, 0, 0, 1 }
  G.shader = "box palette"
  Font.drawBox(1, 1, 5, 4)
  T.check(G.color[1] == 0 and G.color[4] == 1, "the caller's colour comes back after the card")
  T.eq(G.shader, "box palette", "and its shader")
  G.shader = nil

  reset(); codes = 0
  local cream = { 224, 248, 160 }
  Chrome.paletteBox(0, 0, 20, 4, { cream, cream, cream, { 0, 0, 0 } })
  T.check(has(cream), "Chrome.paletteBox with the Pokegear's paper: a cream card")

  setFrame("crystal")
  T.eq(kit.frameOn(), false, "FRAME CRYSTAL")
  reset(); codes = 0
  Font.drawBox(0, 12, 20, 6)
  T.eq(codes, 2 * 18 + 2 * 4 + 4, "CRYSTAL: Crystal's frame tiles, corners and edges")
  T.check(not has(Palette.COL.outline), "CRYSTAL: no card")
  setFrame("gleaming")
end

-- The arrow: Crystal's is not drawn, the card's blue one is, blinking.
-- Card.install on stand-ins for the engine's modules, whose TextBox.draw
-- records whether it was told the arrow shows.
do
  local Patch = require("mods.gleaming_ui.src.Patch")
  local saw
  local engine = {
    Font = { drawBox = function() end },
    Chrome = { paletteBox = function() end, DEFAULT_BOX_PALETTE = {} },
    TextBox = { draw = function(self) saw = self:arrowVisible() end },
    UIVisibility = { bottomVisible = function() return true end },
  }
  Card.install(Patch, engine, function() return kit.frameOn() end)
  local box = { blink = 0 }
  function box.arrowVisible() return true end
  function box.arrowPos() return 144, 136 end
  local own = box.arrowVisible
  reset()
  engine.TextBox.draw(box)
  T.eq(saw, false, "Crystal's draw is told the arrow is hidden")
  T.check(has(Palette.COL.arrow), "the blue arrow is drawn")
  T.check(box.arrowVisible == own, "the box's own arrowVisible is put back")
  box.blink = 20
  reset()
  engine.TextBox.draw(box)
  T.check(not has(Palette.COL.arrow), "and blinks off as Crystal's does")
  setFrame("crystal")
  box.blink = 0
  reset()
  engine.TextBox.draw(box)
  T.eq(saw, true, "CRYSTAL: Crystal's own arrow")
  T.check(not has(Palette.COL.arrow), "CRYSTAL: no blue arrow")
  setFrame("gleaming")
end

-- ---------------------------------------------------------- the kit

do
  for c, g in pairs(SmallFont.GLYPHS) do
    T.check(#g == SmallFont.HEIGHT, ("glyph %q is %d rows"):format(c, SmallFont.HEIGHT))
    for i = 2, #g do T.check(#g[i] == #g[1], ("glyph %q's rows are one width"):format(c)) end
  end
  T.eq(SmallFont.width("Fire"), 15, "the small font's width: F 4, i 1, r 3, e 4 and three gaps")
  T.eq(Draw.fit("Thunderbolt", 30):sub(-2), "..", "a cut text ends in ..")
  T.check(SmallFont.width(Draw.fit("Thunderbolt", 30)) <= 30, "and fits")
  T.eq(Draw.typeName("PSYCHIC_TYPE"), "Psychic", "PSYCHIC_TYPE reads Psychic")
  T.eq(Draw.typeName("CURSE_TYPE"), "???", "the ??? type")
  T.check(same(Palette.type("PSYCHIC"), Palette.TYPES.PSYCHIC_TYPE), "PSYCHIC finds PSYCHIC_TYPE's colour")
  T.check(same(Palette.type("SOUND"), Palette.COL.grey), "an unknown type is grey")
  T.check(same(Palette.hp(30 / 52), Palette.COL.green), "HP 30/52: green")
  T.check(same(Palette.hp(10 / 48), Palette.COL.yellow), "HP 10/48: yellow")
  T.check(same(Palette.hp(9 / 48), Palette.COL.red), "HP 9/48: red")
  T.eq(Draw.statusKey("par", 10), "PAR", "a status's badge")
  T.eq(Draw.statusKey("par", 0), "FNT", "fainted wins")
  T.eq(Draw.statusKey(nil, 10), nil, "no status, no badge")

  local list = {}
  local w = Draw.pill(list, "Fire", 10, 20, Palette.type("FIRE"))
  T.eq(w, SmallFont.width("Fire") + 8, "a pill is its label and 4 each side")
  T.eq(#list, 2, "a pill is a rounded rectangle and its label")
  T.check(list[1].r == 4 and list[1].h == Draw.PILL_H, "rounded, 11 high")
  list = {}
  local left = Draw.badge(list, "PSN", 100, 4)
  T.eq(left, 100 - Draw.badgeWidth("PSN"), "a badge ends at its right edge")
  T.check(same(list[1].rect, Palette.STATUS.PSN), "in the status's colour")
  list = {}
  Draw.hpBar(list, 0, 0, 48, 5, 52)
  T.check(same(list[1].colour, Palette.COL.red), "a low HP bar is red")
  list = {}
  Draw.bar(list, "Pack", Palette.COL.blue, { "###", "#.#", "###" }, "B Back")
  T.eq(list[1].h, Draw.BAR_H, "the top bar is 20 high")
  T.eq(list[#list].small, "B Back", "the note at the right")
  T.eq(list[#list].x + SmallFont.width("B Back"), 155, "ending 5 from the edge")
  list = {}
  Draw.bar(list, "A long screen title", nil, nil, "a note far too long for what is left of the bar")
  T.check(list[#list].x >= list[3].x + list[3].w, "a long note is cut, not over the chip")

  -- Every entry draws.
  list = {}
  Draw.card(list, 4, 4, 60, 30)
  Draw.pill(list, "Water", 8, 8, Palette.type("WATER"))
  Draw.hpBar(list, 8, 22, 48, 40, 52)
  list[#list + 1] = { glyph = { "#a" }, x = 0, y = 0, colour = Palette.COL.ink, inks = { a = Palette.COL.red } }
  list[#list + 1] = { outline = Palette.COL.moving, x = 0, y = 0, w = 10, h = 10 }
  local called = false
  list[#list + 1] = { call = "pic", x = 0, y = 0 }
  SmallFont.print = function() end
  reset()
  Draw.list(list, { pic = function() called = true end })
  T.check(has(Palette.COL.outline) and has(Palette.type("WATER")) and has(Palette.COL.green)
    and has(Palette.COL.red) and has(Palette.COL.moving), "a list draws its card, pill, bar, glyph and outline")
  T.check(called, "and hands { call } entries to the screen")
  list = {}
  Draw.card(list, 0, 0, 30, 20, nil, nil, false)
  reset()
  Draw.list(list)
  T.check(not has(Palette.COL.shadow), "a card with shadow false has none")
end

run.release()
T.finish("gleaming_ui")
