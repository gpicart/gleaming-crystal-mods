-- Gleaming Celebi, PR 3: Route 22, three years ago.
--
--   * src/Trip.lua opens the trip only with the option on, the shrine's
--     ball placed (or Crystal's own record of Celebi caught), a Celebi (not
--     an egg) first in the party, and not once Giovanni is beaten;
--   * src/PastRoute.lua copies Route 22 with its door walled up and no way
--     out, places Giovanni, Silver and Kris, writes the scene's scripts,
--     walks and lines (every line fits Crystal's 18 glyphs), finds Giovanni a
--     palette slot no one else wears, and hooks the shrine: its bg event asks
--     the mod first and the ball's placing is heard once;
--   * loaded by gen1recomp's own loader, the map is registered and
--     tripOpen() is exported.
--
-- No ROM: the real shrine and scene are the driver's (tests/drivers/past.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")

local MOD = "mods/gleaming_celebi"
package.path = MOD .. "/?.lua;" .. package.path
local Trip = require("src.Trip")
local PastRoute = require("src.PastRoute")

-- ------------------------------------------------------------ the gate
local celebi = { species = "CELEBI" }
local other = { species = "TYPHLOSION" }
local function env(t)
  local e = { on = true, party = { celebi, other }, placed = true }
  for k, v in pairs(t or {}) do e[k] = v end
  return e
end
T.check(Trip.open(env()) == true, "on, ball placed, Celebi first: the trip opens")
T.check(Trip.open(env({ on = false })) == false, "CELEBI EVENT off: shut")
T.check(Trip.open(env({ placed = false })) == false, "the shrine's ball not placed: shut")
T.check(Trip.open(env({ placed = false, celebiCaught = true })) == true,
  "Crystal's own record of Celebi caught counts as placed")
T.check(Trip.open(env({ party = { other, celebi } })) == false, "Celebi not first: shut")
T.check(Trip.open(env({ party = { { species = "CELEBI", isEgg = true } } })) == false, "a Celebi egg is not Celebi")
T.check(Trip.open(env({ party = {} })) == false, "an empty party: shut")
T.check(Trip.open(env({ trip = "lost" })) == true, "after a loss the trip opens again")
T.check(Trip.open(env({ trip = "won" })) == false, "once Giovanni is beaten, shut for good")

-- ------------------------------------------------------------ the lines
for i, line in ipairs(PastRoute.LINES) do
  for l in (line[2] .. "\f"):gsub("[\n\v]", "\f"):gmatch("(.-)\f") do
    T.check(PastRoute.width(l) <= PastRoute.WIDTH, ("line %d fits: %q"):format(i, l))
  end
end
for name, body in pairs(PastRoute.TEXT) do
  for l in (body .. "\f"):gsub("[\n\v]", "\f"):gmatch("(.-)\f") do
    T.check(PastRoute.width(l) <= PastRoute.WIDTH, ("%s fits: %q"):format(name, l))
  end
end
local texts = PastRoute.texts({ tab = false, kris = "CHRIS" })
for k, body in pairs(texts) do
  for l in (body .. "\f"):gsub("[\n\v]", "\f"):gmatch("(.-)\f") do
    T.check(PastRoute.width(l) <= PastRoute.WIDTH, ("%s fits once spoken: %q"):format(k, l))
  end
end
T.check(texts[PastRoute.key("line:1")]:sub(1, 10) == "GIOVANNI: ", "the speaker in front of the first box")
T.check(texts[PastRoute.key("kris")]:sub(1, 7) == "CHRIS: ", "Kris's own name")
local tabbed = PastRoute.texts({ tab = true })[PastRoute.key("line:5")]
local boxes = 0
for _ in (tabbed .. "\f"):gmatch("{RIVAL}: (.-)\f") do boxes = boxes + 1 end
T.eq(boxes, 3, "with the speaker tab, {RIVAL}: on each of Silver's three boxes")

-- ------------------------------------------------------------ the walks
T.eq(table.concat(PastRoute.bytes({ { "step", "down" }, { "turn", "up" } }), ","), "12,1,71",
  "step down, turn up, step_end")
T.eq(#PastRoute.bytes({ { "run", "right", 6 } }), 7, "a run of six steps and step_end")
-- Giovanni ends below the player; Silver too.
local function walk(from, list)
  local x, y = from.x, from.y
  local d = { down = { 0, 1 }, up = { 0, -1 }, left = { -1, 0 }, right = { 1, 0 } }
  for _, m in ipairs(list) do
    if m[1] ~= "turn" then
      for _ = 1, m[3] or 1 do x, y = x + d[m[2]][1], y + d[m[2]][2] end
    end
  end
  return x, y
end
local gx, gy = walk(PastRoute.AT.giovanni, PastRoute.WALKS.giovanni_in)
T.check(gx == PastRoute.PLAYER.x and gy == PastRoute.PLAYER.y + 1, "Giovanni stops right below the player")
local sx, sy = walk(PastRoute.AT.silver, PastRoute.WALKS.silver_in)
T.check(sx == PastRoute.PLAYER.x and sy == PastRoute.PLAYER.y + 1, "Silver runs into the player from below")

-- ------------------------------------------------------------ the map
local function tileset()
  local ts = { blocks = {}, collision = {} }
  for i = 1, 4 do
    ts.blocks[i] = { i, i, i, i }
    ts.collision[i] = { 0x07, 0x07, 0x07, 0x71 }
  end
  return ts
end
local blocks = {}
for i = 1, 20 * 9 do blocks[i] = 1 end
local doorAt = 2 * 20 + 6 + 1
blocks[doorAt] = 3
local data = {
  gen2Maps = {
    ROUTE_22 = { id = "ROUTE_22", width = 20, height = 9, tileset = "TILESET_KANTO", tilesetId = 3, blocks = blocks,
      music = 3, palette = "PALETTE_AUTO", landmark = 87, warps = { { x = 13, y = 5, destMap = "VICTORY_ROAD_GATE" } },
      connections = { east = { map = "VIRIDIAN_CITY" } },
      bgEvents = { { x = 15, y = 7, kind = 0, scriptKey = "sign" } },
      objects = {} },
    CHERRYGROVE_CITY = { id = "CHERRYGROVE_CITY", objects = {
      { sprite = "SPRITE_COOLTRAINER_M", palette = 8 + 7 },
      { sprite = "SPRITE_COOLTRAINER_M", palette = 8 + 6 },
      { sprite = "SPRITE_FISHER", palette = 8 + 5 } } },
    ILEX_FOREST = { id = "ILEX_FOREST", group = 24, map = 7, bgEvents = {
      { x = 3, y = 17, kind = 0, scriptKey = "other" },
      { x = 8, y = 22, kind = 1, scriptKey = "shrine" } } },
  },
  gen2Tilesets = { TILESET_KANTO = tileset() },
  gen2Scripts = {
    other = { { op = "jumptext", text = "t" } },
    shrine = { { op = "checkevent", event = 192 }, { op = "iftrue", script = "ask" }, { op = "jumptext", text = "t" } },
    ask = { { op = "yesorno" }, { op = "iftrue", script = "place" } },
    place = { { op = "takeitem", args = { 115, 1 } }, { op = "clearevent", event = 192 } },
  },
  gen2Text = {},
}
data.gen2Maps[PastRoute.ID] = PastRoute.record()
T.eq(PastRoute.slotFor(data.gen2Maps, "SPRITE_COOLTRAINER_M", 0), 5,
  "Giovanni's slot: the highest no Cooltrainer wears (7 and 6 are taken)")
T.eq(PastRoute.npcPalette(5), 13, "as PAL_NPC_*: the slot with bit 3")

local bg, original = PastRoute.hookShrine(data, { restless = 192, gsBall = 115 })
T.check(bg ~= nil and bg.x == 8 and original == "shrine", "the shrine is the bg event asking EVENT_FOREST_IS_RESTLESS")
T.eq(bg.scriptKey, PastRoute.key("shrine"), "the shrine asks the mod first")
T.eq(data.gen2Scripts.place[2].verb, PastRoute.PLACED, "the ball's placing is heard after takeitem GS_BALL")
PastRoute.hookShrine(data, { restless = 192, gsBall = 115 })
T.eq(#data.gen2Scripts.place, 3, "hooked twice, the row is there once")
T.eq(data.gen2Maps.ILEX_FOREST.bgEvents[1].scriptKey, "other", "the forest's other bg events are left alone")

local objs = PastRoute.apply(data, { original = original, slot = 5, kris = { name = "CHRIS", sprite = "SPRITE_CHRIS" },
  special = function(name) return ({ FadeOutToWhite = 46, FadeInFromWhite = 49 })[name] end,
  home = { group = 24, map = 7, x = 8, y = 23 } })
local past = data.gen2Maps[PastRoute.ID]
T.check(objs ~= nil and objs.giovanni == 2 and objs.silver == 3 and objs.kris == 4,
  "three objects: Giovanni, Silver, Kris (script numbers 2, 3, 4)")
T.eq(#past.warps + #past.coordEvents, 0, "no warps, no coord events")
T.check(next(past.connections) == nil, "no connection: no way out by foot")
T.eq(#past.bgEvents, 1, "Route 22's sign is read as in Crystal")
local differ = {}
for i = 1, #blocks do if past.blocks[i] ~= blocks[i] then differ[#differ + 1] = i end end
T.check(#differ == 1 and differ[1] == doorAt, "only the door's block differs")
local ts = data.gen2Tilesets.TILESET_KANTO
local walled = ts.collision[past.blocks[doorAt] + 1]
T.eq(walled[4], 0x07, "the door's cell is a wall like the one beside it")
T.eq(past.objects[1].sprite, PastRoute.LOOK.giovanni.sprite, "Giovanni's sprite")
T.eq(past.objects[1].palette, 13, "Giovanni on his own palette slot")
T.eq(past.objects[3].sprite, "SPRITE_CHRIS", "Kris as Gleaming Rivals names them")
T.eq(past.objects[2].eventFlag, PastRoute.FLAG.silver, "each object has its own flag")

local trip = data.gen2Scripts[PastRoute.key("trip")]
local warps = {}
for _, row in ipairs(trip) do if row.op == "warpfacing" then warps[#warps + 1] = row end end
T.check(#warps == 1 and warps[1].group == PastRoute.GROUP and warps[1].map == PastRoute.MAP
  and warps[1].x == PastRoute.PLAYER.x and warps[1].y == PastRoute.PLAYER.y, "the trip warps to the past's cell")
local home
for _, row in ipairs(data.gen2Scripts[PastRoute.key("home")]) do if row.op == "warpfacing" then home = row end end
T.check(home and home.group == 24 and home.map == 7 and home.x == 8 and home.y == 23,
  "back to the cell before the shrine (the home given)")
T.eq(data.gen2Scripts[PastRoute.key("shrine")][3].script, "shrine", "otherwise, Crystal's own shrine")
for _, name in ipairs({ "giovanni_in", "giovanni_out", "silver_in", "silver_out" }) do
  T.check(data.gen2Scripts.movements[PastRoute.key(name)] ~= nil, "movement " .. name)
end

PastRoute.apply(data, { original = original })
T.eq(#past.objects, 3, "applied twice, still three objects")
T.eq(past.objects[3].sprite, "SPRITE_KRIS", "without Gleaming Rivals, Kris's object waits (hidden by its flag)")

-- Giovanni's colours: skin and suit his, the white and black kept.
local pal = { { 255, 255, 255 }, { 1, 1, 1 }, { 2, 2, 2 }, { 0, 0, 0 } }
local g = PastRoute.colors("giovanni", pal)
T.check(g[3][1] == PastRoute.LOOK.giovanni.dark[1] and g[2][1] == PastRoute.LOOK.giovanni.light[1]
  and g[1] == pal[1] and g[4] == pal[4], "Giovanni's black suit")
T.check(PastRoute.colors("silver", pal) == pal, "Silver keeps his own colours")

-- ------------------------------------------------------------ in the loader
local GameVersion = require("src.core.GameVersion")
local before = GameVersion.get()
GameVersion.set("crystal")
local run = T.sdk.loadMods({ MOD }, { data = T.fixtures.fresh(), generation = 2 })
local entry = run.mods.gleaming_celebi
T.check(entry ~= nil and entry.state == "loaded",
  "the mod loaded (" .. tostring(entry and (entry.error or entry.skipReason)) .. ")")
local exports = run.loader.exports.gleaming_celebi
T.check(type(exports.tripOpen) == "function", "tripOpen() is exported")
T.check(exports.past ~= nil and exports.past.id == PastRoute.ID, "the past's Route 22 is registered")
T.check(exports.tripOpen({ party = { celebi } }) == false, "no ball placed yet: the trip is shut")
run.release()
GameVersion.set(before)

T.finish("gleaming_celebi past")
