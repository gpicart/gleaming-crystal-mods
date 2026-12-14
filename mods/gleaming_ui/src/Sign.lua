-- The map's name sign as a Gleaming card (docs/dev/screens-rest-plan.md,
-- decision 6: SIGN).
--
-- Crystal shows the place's name on a wooden board at the bottom of the
-- screen when the player walks into a new place (MapNameSign, the engine's
-- engine/events/map_name_sign.asm).  With SIGN GLEAMING the board is a
-- small white card instead: a chip in the colour of the kind of place
-- (town, route, cave, building, water) with its little drawing, and the
-- name in mixed case.  The card slides up from the bottom when the sign
-- comes and down when it goes.
--
-- The engine keeps every decision: which places show a sign, when it starts
-- and how long it stays (Crystal's 60 ticks of two frames), and what takes
-- it down at once (a text box, a warp).  Only MapNameSign.draw is wrapped;
-- in 3D, Voxel3d.lua calls the same MapNameSign.draw over the voxel frame,
-- so the card shows there too.  SIGN CRYSTAL draws the board.
--
-- Gold and Silver have no sign (the engine draws one on Crystal only).
--
-- Ported from Gleaming Crystal's own idea (gpicart/gleaming-crystal,
-- cart/runtime/ui/MapSignBanner.lua: the slide, the colour by the map's
-- sign); its frames were Polished Crystal's, so the card is drawn here.
-- Pure but for the LOVE section.
local here = tostring(...):gsub("Sign$", "")
local Palette = require(here .. "Palette")
local Draw = require(here .. "Draw")
local Menus = require(here .. "Menus")

local Sign = {}
local C = Palette.COL

-- The kinds and their chip's colour.
Sign.COLOURS = {
  town = { 240, 128, 48 },
  route = { 48, 168, 72 },
  cave = { 152, 104, 64 },
  building = { 128, 88, 200 },
  water = { 56, 128, 232 },
}

-- The chip's drawing for each kind, 9 x 9, '#' in white.
Sign.ICONS = {
  town = {
    "....#....",
    "...###...",
    "..#####..",
    ".#######.",
    "#########",
    ".#######.",
    ".##...##.",
    ".##.#.##.",
    ".##.#.##.",
  },
  route = {
    "...###...",
    "..#####..",
    ".#######.",
    "#########",
    ".#######.",
    "..#####..",
    "....#....",
    "....#....",
    "..#####..",
  },
  cave = {
    "....#....",
    "...###...",
    "..#####..",
    ".#######.",
    ".###.###.",
    "###...###",
    "##.....##",
    "##.....##",
    "#########",
  },
  building = {
    "..#####..",
    "..#.#.#..",
    "..#####..",
    "..#.#.#..",
    "#########",
    "#.#.#.#.#",
    "#########",
    "###...###",
    "###...###",
  },
  water = {
    ".........",
    ".##......",
    "#..#...#.",
    "....###..",
    ".........",
    ".##......",
    "#..#...#.",
    "....###..",
    ".........",
  },
}

-- The kind of place by the map's environment (Crystal's map headers):
-- TOWN, ROUTE, CAVE, INDOOR, DUNGEON (towers, ruins, the Rocket base) and
-- GATE (no sign).  Water is the sea's routes, typed by hand; Ilex Forest
-- (a CAVE map) is green.
Sign.BY_ENVIRONMENT = {
  TOWN = "town", ROUTE = "route", CAVE = "cave", INDOOR = "building", DUNGEON = "building",
  GATE = "building",
}
Sign.BY_LANDMARK = {
  LANDMARK_ROUTE_19 = "water", LANDMARK_ROUTE_20 = "water", LANDMARK_ROUTE_21 = "water",
  LANDMARK_ROUTE_40 = "water", LANDMARK_ROUTE_41 = "water",
  LANDMARK_ILEX_FOREST = "route",
}

function Sign.kind(environment, landmark)
  return Sign.BY_LANDMARK[landmark or ""] or Sign.BY_ENVIRONMENT[environment or ""] or "town"
end

-- Small words in a name stay in lower case after the first ("Lake of Rage").
Sign.SMALL = { Of = "of", The = "the", And = "and" }

-- The name in mixed case, as the menus write theirs.
function Sign.name(text)
  local out = Menus.label(tostring(text or ""):gsub("\n", " "))
  local first = true
  out = out:gsub("%S+", function(word)
    local small = not first and Sign.SMALL[word]
    first = false
    return small or word
  end)
  return out
end

-- The slide: how many pixels below its place the card is, `elapsed` frames
-- into a sign that lasts `total` frames.  SLIDE frames up, SLIDE down.
Sign.SLIDE = 8
Sign.H = 20
Sign.BOTTOM = 4

function Sign.drop(elapsed, total)
  local travel = Sign.H + Sign.BOTTOM
  local s = Sign.SLIDE
  local inFrom = math.max(0, s - elapsed)
  local outFrom = math.max(0, s - (total - elapsed))
  local frac = math.max(inFrom, outFrom) / s
  return math.floor(travel * math.min(1, frac) + 0.5)
end

-- The card's draw list, for a name `width` pixels wide (the engine's font)
-- of kind `kind`, `drop` pixels below its place.  The name is a
-- { call = "name" } entry at its x, y.
function Sign.layout(kind, width, drop)
  local colour = Sign.COLOURS[kind] or Sign.COLOURS.town
  local icon = Sign.ICONS[kind] or Sign.ICONS.town
  local chipW, chipH = 15, 13
  local w = 3 + chipW + 5 + width + 5
  w = math.max(w, 48)
  local x = math.floor((Draw.W - w) / 2)
  local y = Draw.H - Sign.BOTTOM - Sign.H + (drop or 0)
  local out = {}
  Draw.card(out, x, y, w, Sign.H)
  out[#out + 1] = { rect = colour, x = x + 3, y = y + 3, w = chipW, h = chipH, r = 3 }
  out[#out + 1] = { glyph = icon, x = x + 3 + math.floor((chipW - 9) / 2), y = y + 3 + math.floor((chipH - 9) / 2),
    colour = C.white }
  local tx = x + 3 + chipW + 5
  out[#out + 1] = { call = "name", x = tx, y = y + 6 }
  return out, x, y, w
end

-- ------------------------------------------------------------ the patch

-- `engine`: MapNameSign, Font, GameVersion; `on()` says whether SIGN is
-- GLEAMING.  The engine's sign state is world.mapSign: { timer, frames,
-- shown, name }.
function Sign.install(Patch, engine, on, log)
  local MapNameSign, Font = engine.MapNameSign, engine.Font
  if type(MapNameSign) ~= "table" or type(MapNameSign.draw) ~= "function" then return false end
  Sign.state = Sign.state or { drawn = 0, error = nil }
  local names = setmetatable({}, { __mode = "k" })
  local pushed = false

  local function card(world, w, h, posLift)
    local s = world.mapSign
    if not s or not s.shown or world.textbox then return end
    local def = world.map and world.map.def
    local landmark = world.currentLandmarkId and world:currentLandmarkId() or nil
    local kind = Sign.kind(def and def.environment, landmark)
    if names[s] == nil then names[s] = Sign.name(s.name) end
    local text = names[s]
    local total = (MapNameSign.DURATION or 60) * (MapNameSign.FRAMES_PER_TICK or 2)
    local elapsed = ((MapNameSign.DURATION or 60) - (s.timer or 0)) * (MapNameSign.FRAMES_PER_TICK or 2)
      + (s.frames or 0)
    local list = Sign.layout(kind, Font.width(text), Sign.drop(elapsed, total))
    local G = love.graphics
    local Playfield = require("src.render.Playfield")
    local scale = world:fitScale()
    G.push()
    pushed = true
    G.translate(Playfield.snap((w - 160 * scale) / 2), Playfield.snap((h - 144 * scale) / 2) - (posLift or 0))
    G.scale(scale, scale)
    local sx, sy, sw, sh = G.getScissor()
    local ox, oy = G.transformPoint(0, 0)
    local ex, ey = G.transformPoint(160, 144)
    G.intersectScissor(ox, oy, ex - ox, ey - oy)
    Draw.list(list, {
      name = function(d)
        G.setColor(C.ink[1] / 255, C.ink[2] / 255, C.ink[3] / 255, 1)
        Font.draw(text, d.x, d.y)
      end,
    })
    if sx then G.setScissor(sx, sy, sw, sh) else G.setScissor() end
    G.pop()
    pushed = false
    G.setColor(1, 1, 1, 1)
    Sign.state.drawn = Sign.state.drawn + 1
  end

  return Patch.wrap(MapNameSign, "draw", "gleaming_ui.sign", function(original, world, w, h, posLift, ...)
    if not on() or Sign.state.error or not (world and world.mapSign) then
      return original(world, w, h, posLift, ...)
    end
    if engine.GameVersion and engine.GameVersion.engine and engine.GameVersion.engine() ~= "crystal" then
      return original(world, w, h, posLift, ...)
    end
    local ok, err = pcall(card, world, w, h, posLift)
    if not ok then
      if pushed then
        love.graphics.pop()
        love.graphics.setScissor()
        pushed = false
      end
      Sign.state.error = tostring(err)
      if log then log("map sign: %s; Crystal's board from now on", Sign.state.error) end
      return original(world, w, h, posLift, ...)
    end
  end)
end

return Sign
