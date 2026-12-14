-- Gleaming UI: the map's name sign as a card (src/Sign.lua).  The kinds,
-- the name in mixed case, the slide, the card's layout, and the wrap of
-- MapNameSign.draw with a stood-in engine.  The real game is the driver's
-- (tests/drivers/sign.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local G = { rects = 0 }
function G.setColor() end
function G.push() end
function G.pop() end
function G.translate() end
function G.scale() end
function G.rectangle() G.rects = G.rects + 1 end
function G.getScissor() return nil end
function G.setScissor() end
function G.intersectScissor() end
function G.transformPoint(x, y) return x, y end
love.graphics = G
package.loaded["src.render.Playfield"] = { snap = function(v) return v end }

local Patch = require("mods.gleaming_ui.src.Patch")
local Sign = require("mods.gleaming_ui.src.Sign")
local Draw = require("mods.gleaming_ui.src.Draw")

-- ---------------------------------------------------------------- kinds

T.eq(Sign.kind("TOWN", "LANDMARK_NEW_BARK_TOWN"), "town", "a town")
T.eq(Sign.kind("ROUTE", "LANDMARK_ROUTE_29"), "route", "a route")
T.eq(Sign.kind("CAVE", "LANDMARK_UNION_CAVE"), "cave", "a cave")
T.eq(Sign.kind("DUNGEON", "LANDMARK_SPROUT_TOWER"), "building", "a tower is a building")
T.eq(Sign.kind("INDOOR", "LANDMARK_GOLDENROD_CITY"), "building", "indoors is a building")
T.eq(Sign.kind("ROUTE", "LANDMARK_ROUTE_41"), "water", "the sea's routes are water")
T.eq(Sign.kind("CAVE", "LANDMARK_ILEX_FOREST"), "route", "Ilex Forest is green")
T.eq(Sign.kind(nil, nil), "town", "nothing known: a town's")
for kind in pairs(Sign.BY_ENVIRONMENT) do
  local k = Sign.BY_ENVIRONMENT[kind]
  T.check(Sign.COLOURS[k] and Sign.ICONS[k], "kind " .. k .. " has a colour and a drawing")
end
for kind, icon in pairs(Sign.ICONS) do
  T.eq(#icon, 9, kind .. ": nine rows")
  for _, row in ipairs(icon) do T.eq(#row, 9, kind .. ": nine columns") end
end

-- ---------------------------------------------------------------- names

T.eq(Sign.name("ROUTE 29"), "Route 29", "a route")
T.eq(Sign.name("NEW BARK TOWN"), "New Bark Town", "a town")
T.eq(Sign.name("LAKE OF RAGE"), "Lake of Rage", "'of' in lower case")
T.eq(Sign.name("RUINS\nOF ALPH"), "Ruins of Alph", "a line break is a space")
T.eq(Sign.name("MT.MOON"), "Mt.Moon", "the dot")
T.eq(Sign.name("OF X"), "Of X", "the first word keeps its capital")

-- ---------------------------------------------------------------- the slide

local travel = Sign.H + Sign.BOTTOM
T.eq(Sign.drop(0, 120), travel, "starts below the screen")
T.eq(Sign.drop(Sign.SLIDE, 120), 0, "in its place after the slide")
T.eq(Sign.drop(60, 120), 0, "stays")
T.eq(Sign.drop(120, 120), travel, "gone at the end")
T.check(Sign.drop(4, 120) > 0 and Sign.drop(4, 120) < travel, "half way up")
T.eq(Sign.drop(116, 120), Sign.drop(4, 120), "down as it came up")

-- ---------------------------------------------------------------- layout

local list, x, y, w = Sign.layout("route", 64, 0)
T.eq(x, math.floor((Draw.W - w) / 2), "centred")
T.eq(y + Sign.H + Sign.BOTTOM, Draw.H, "at the bottom")
T.check(list[1].card, "a card first")
T.eq(list[2].rect, Sign.COLOURS.route, "the chip in the kind's colour")
T.eq(list[3].glyph, Sign.ICONS.route, "the kind's drawing")
T.eq(list[4].call, "name", "then the name")
T.check(list[4].x + 64 <= x + w - 2, "the name fits in the card")
local _, _, y2 = Sign.layout("route", 64, 10)
T.eq(y2, y + 10, "dropped")
local _, _, _, small = Sign.layout("town", 8, 0)
T.eq(small, 48, "a short name: a card of at least 48")

-- ---------------------------------------------------------------- the wrap

local crystal = 0
local MapNameSign = { DURATION = 60, FRAMES_PER_TICK = 2, draw = function() crystal = crystal + 1 end }
local printed = {}
local Font = {
  width = function(s) return #s * 8 end,
  draw = function(s) printed[#printed + 1] = s end,
}
local version = "crystal"
local GameVersion = { engine = function() return version end }
local on = true
T.eq(Sign.install(Patch, { MapNameSign = MapNameSign, Font = Font, GameVersion = GameVersion },
  function() return on end), true, "wrapped")

local world = {
  map = { def = { environment = "TOWN" } },
  currentLandmarkId = function() return "LANDMARK_LAKE_OF_RAGE" end,
  fitScale = function() return 1 end,
}
MapNameSign.draw(world, 160, 144, 0)
T.eq(crystal, 1, "no sign up: the engine's draw (it draws nothing)")
world.mapSign = { timer = 50, frames = 0, shown = true, name = "LAKE OF RAGE" }
MapNameSign.draw(world, 160, 144, 0)
T.eq(crystal, 1, "SIGN GLEAMING: not the board")
T.eq(printed[#printed], "Lake of Rage", "the card's name")
T.eq(Sign.state.drawn, 1, "counted")
world.mapSign.shown = false
MapNameSign.draw(world, 160, 144, 0)
T.eq(Sign.state.drawn, 1, "not shown yet: nothing")
world.mapSign.shown = true
world.textbox = {}
MapNameSign.draw(world, 160, 144, 0)
T.eq(Sign.state.drawn, 1, "a text box up: nothing")
world.textbox = nil
on = false
MapNameSign.draw(world, 160, 144, 0)
T.eq(crystal, 2, "SIGN CRYSTAL: the board")
on = true
version = "gold"
MapNameSign.draw(world, 160, 144, 0)
T.eq(crystal, 3, "not Crystal: the engine's")
version = "crystal"
Font.width = function() error("boom") end
MapNameSign.draw(world, 160, 144, 0)
T.eq(crystal, 4, "a failure: the board this frame")
T.check(Sign.state.error and Sign.state.error:find("boom"), "and the error kept")
MapNameSign.draw(world, 160, 144, 0)
T.eq(crystal, 5, "and from then on")

-- ---------------------------------------------------------------- debug row

do
  local Debug = require("mods.gleaming_ui.src.Debug")
  local page
  Debug.register({ addPage = function(p) page = p return p end },
    { TextBox = {}, Speaker = {}, KIT = 2, MapNameSign = MapNameSign })
  local row
  for _, r in ipairs(page.rows()) do if r.label == "Map sign" then row = r end end
  T.check(row ~= nil, "the debug tab has Map sign")
  local closed, said = false, nil
  local place = { landmarkName = function() return "RUINS\nOF ALPH" end }
  row.action({ game = { world = place }, close = function() closed = true end, say = function(t) said = t end })
  T.check(closed and place.mapSign and place.mapSign.timer == 60 and place.mapSign.name == "RUINS OF ALPH",
    "it closes the menu and puts the sign up")
  Debug.register({ addPage = function(p) page = p return p end }, { TextBox = {}, Speaker = {}, KIT = 2 })
  for _, r in ipairs(page.rows()) do if r.label == "Map sign" then row = r end end
  row.action({ game = { world = place }, close = function() end, say = function(t) said = t end })
  T.eq(said, "Crystal only", "Gold and Silver: no sign")
end

T.finish("gleaming_ui sign")
