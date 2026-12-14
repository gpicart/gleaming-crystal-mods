-- Gleaming Celebi, PR 4: the cave under Tohjo Falls and Giovanni.
--
--   * src/Cave.lua: the room's blocks (8 x 5, Crystal's cave tiles, no way
--     out), Giovanni, the radio and Kris at their cells, every line fits
--     Crystal's 18 glyphs, the scene's scripts (the battle can be lost, the
--     outcome read right after startbattle, a loss heals, both go home to
--     the shrine), the radio's sheet from the bedroom radio's four tiles;
--   * src/PastRoute.lua goes on to the cave when told to;
--   * src/Giovanni.lua: the class past Gleaming Rivals' numbers, HeartGold
--     and SoulSilver's levels, the HARD set and abilities lent once;
--   * loaded by gen1recomp's own loader, the cave and the class are
--     registered.
--
-- No ROM: the real cave and battle are the driver's (tests/drivers/cave.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")

local MOD = "mods/gleaming_celebi"
package.path = MOD .. "/?.lua;" .. package.path
local Cave = require("src.Cave")
local Giovanni = require("src.Giovanni")
local PastRoute = require("src.PastRoute")

-- ------------------------------------------------------------ the room
local blocks = Cave.blocks()
T.eq(#blocks, Cave.WIDTH * Cave.HEIGHT, "8 x 5 blocks")
for i = 1, Cave.WIDTH do
  T.eq(blocks[i], Cave.BORDER, "the top row is rock (" .. i .. ")")
  T.eq(blocks[(Cave.HEIGHT - 1) * Cave.WIDTH + i], Cave.BORDER, "the bottom row is rock (" .. i .. ")")
end
local def = Cave.record()
T.check(def.group == 23 and def.map == 121 and def.id == "CELEBI_TOHJO_CAVE", "group 23, map 121")
T.check(def.tileset == "TILESET_CAVE" and #def.warps == 0 and next(def.connections) == nil,
  "Crystal's cave tiles, no warps, no connections")
for who, at in pairs(Cave.AT) do
  T.check(at.x >= 3 and at.x <= 12 and at.y >= 3 and at.y <= 6, who .. " stands on the floor")
end
T.check(Cave.PLAYER.x == Cave.AT.giovanni.x and Cave.PLAYER.y - Cave.AT.giovanni.y == 2,
  "the player lands two steps behind Giovanni")
T.check(Cave.AT.radio.x == Cave.AT.giovanni.x and Cave.AT.radio.y == Cave.AT.giovanni.y - 1,
  "the radio in front of him")

-- ------------------------------------------------------------ the lines
local function fits(label, body)
  for l in (body .. "\f"):gsub("[\n\v]", "\f"):gmatch("(.-)\f") do
    T.check(PastRoute.width(l) <= PastRoute.WIDTH, ("%s fits: %q"):format(label, l))
  end
end
for name, body in pairs(Cave.LINES) do fits(name, body) end
fits("kris", Cave.KRIS_LINE)
for k, body in pairs(Cave.texts({ tab = false, kris = "CHRIS" })) do fits(k, body) end
local texts = Cave.texts({})
T.eq(texts[Cave.key("radio")]:sub(1, 7), "RADIO: ", "the radio speaks")
T.eq(texts[Cave.key("seen")]:sub(1, 10), "GIOVANNI: ", "Giovanni speaks")
T.check(not texts[Cave.key("win")]:find("GIOVANNI"), "the battle's lines carry no name")

-- ------------------------------------------------------------ the scripts
local maps = {
  [Cave.ID] = Cave.record(),
  TOHJO_FALLS = { id = "TOHJO_FALLS", palette = "PALETTE_NITE", environment = "CAVE", environmentId = 4,
    landmark = 93, tilesetId = 24 },
}
local data = { gen2Maps = maps, gen2Scripts = {}, gen2Text = {} }
local specials = { HealParty = 13, FadeOutToWhite = 46, FadeInFromWhite = 49 }
local objs = Cave.apply(data, { special = function(n) return specials[n] end, music = 88, silence = 0, slot = 5,
  kris = { name = "KRIS", sprite = "SPRITE_KRIS" }, radio = Cave.RADIO.name,
  home = { group = 24, map = 7, x = 8, y = 23 } })
T.check(objs and objs.giovanni == 2 and objs.radio == 3 and objs.kris == 4, "Giovanni, the radio, Kris: 2, 3, 4")
local cave = maps[Cave.ID]
T.eq(cave.music, 88, "the map's song is the radio's")
T.eq(cave.landmark, 93, "Tohjo Falls' sign")
T.eq(cave.objects[1].palette, PastRoute.npcPalette(5), "Giovanni on his own palette slot")
T.eq(cave.objects[1].gleamingCelebi, "giovanni", "dressed in his black suit")
T.eq(cave.objects[2].sprite, Cave.RADIO.name, "the radio's own sprite")
T.eq(cave.objects[3].eventFlag, Cave.FLAG.kris, "Kris hides by their flag")
Cave.apply(data, {})
T.eq(#cave.objects, 3, "applied twice, still three objects")
T.eq(cave.objects[2].sprite, Cave.RADIO.base, "without its record, the radio wears the base sprite")
Cave.apply(data, { special = function(n) return specials[n] end, home = { group = 24, map = 7, x = 8, y = 23 } })

local arrive = data.gen2Scripts[Cave.key("arrive")]
local at = {}
for i, row in ipairs(arrive) do at[row.op .. (row.verb or "")] = at[row.op .. (row.verb or "")] or i end
T.check(at.startbattle and at["modcommand" .. Cave.RESULT] == at.startbattle + 1,
  "the outcome is read right after startbattle")
T.check(at.loadvar and at.loadvar < at.startbattle, "the battle can be lost (BATTLETYPE_CANLOSE)")
T.check(at["modcommand" .. Cave.WON] > at.reloadmap and at.iftrue > at["modcommand" .. Cave.WON],
  "after the map is back, a win jumps on")
T.check(at.special and at.special > at.iftrue, "a loss heals the party")
local home
for _, row in ipairs(data.gen2Scripts[Cave.key("back")]) do if row.op == "warpfacing" then home = row end end
T.check(home and home.group == 24 and home.map == 7 and home.x == 8 and home.y == 23, "back to the shrine")

-- The past goes on to the cave.
local s = PastRoute.scripts({ after = Cave.key("arrive"), home = { group = 23, map = 121, x = 7, y = 6 } })
local last = s[PastRoute.key("home")][#s[PastRoute.key("home")]]
T.check(last.op == "sjump" and last.script == Cave.key("arrive"), "Route 22 of the past goes on to the cave")
s = PastRoute.scripts({})
last = s[PastRoute.key("home")][#s[PastRoute.key("home")]]
T.eq(last.op, "end", "without a cave, it ends at home")

-- ------------------------------------------------------------ the radio
local function image(w)
  local px = {}
  return {
    getPixel = function(_, x, y) local v = px[y * w + x] or 1 return v, v, v, 1 end,
    setPixel = function(_, x, y, r) px[y * w + x] = r end,
    px = px,
  }
end
local src = image(128, 128)
-- Tile 66 black, the others white.
for y = 0, 7 do for x = 0, 7 do src:setPixel(16 + x, 32 + y, 0) end end
local sheet = Cave.radioSheet(src, function(w) return image(w) end)
T.eq(sheet:getPixel(0, 0), 0, "tile 66 at the top left")
T.eq(sheet:getPixel(8, 0), Cave.LIGHT, "white made the light shade")
T.eq(sheet:getPixel(8, 15), 1, "the table's edge taken off")
local rec = Cave.radioRecord({ SPRITE_POKEDEX = { id = "SPRITE_POKEDEX", frames = 1, spriteType = "STILL_SPRITE" } })
T.check(rec and rec.id == Cave.RADIO.name and rec.image == Cave.RADIO.image and rec.frames == 1,
  "the radio's record: a still sprite on its own sheet")

-- ------------------------------------------------------------ Giovanni
local r = Giovanni.record()
T.check(r.index > 243, "his class past Gleaming Rivals' 240-243")
local levels = {}
for i, m in ipairs(r.trainers[1].party) do levels[i] = m.species .. " " .. m.level end
T.eq(table.concat(levels, ", "), "NIDOKING 42, MURKROW 43, NIDOQUEEN 46, KANGASKHAN 40", "HeartGold's team, the 251's")
for i, m in ipairs(Giovanni.HARD) do T.eq(m.species, r.trainers[1].party[i].species, "HARD keeps slot " .. i) end
local registered = {}
local fake = {
  gleaming_difficulty = { exports = { Difficulty = { BOSS_CLASSES = {} },
    Teams = { register = function(w) registered[#registered + 1] = w end, ABILITIES = { MURKROW = "PRANKSTER" } } } },
  gleaming_scaling = { exports = { Scaling = { BOSS_CLASSES = {} } } },
}
local classes = { EXECUTIVEM = { attributes = { 1 } } }
local lent = Giovanni.ready({ trainers = { classes = classes } }, function(id) return fake[id] end)
T.check(lent.boss and lent.hard, "a boss for Scaling and Difficulty, the HARD set lent")
T.check(fake.gleaming_scaling.exports.Scaling.BOSS_CLASSES.GIOVANNI == true, "a boss for Gleaming Scaling")
T.eq(registered[1].GIOVANNI1, Giovanni.HARD, "HARD's rows by member id")
T.eq(fake.gleaming_difficulty.exports.Teams.ABILITIES.NIDOKING, "SHEER_FORCE", "Nidoking's ability lent")
Giovanni.ready({ trainers = { classes = classes } }, function(id) return fake[id] end)
T.eq(#registered, 1, "lent once")

-- ------------------------------------------------------------ in the loader
local GameVersion = require("src.core.GameVersion")
local before = GameVersion.get()
GameVersion.set("crystal")
local run = T.sdk.loadMods({ MOD }, { data = T.fixtures.fresh(), generation = 2 })
local entry = run.mods.gleaming_celebi
T.check(entry ~= nil and entry.state == "loaded",
  "the mod loaded (" .. tostring(entry and (entry.error or entry.skipReason)) .. ")")
local exports = run.loader.exports.gleaming_celebi
T.check(exports.cave ~= nil and exports.cave.id == Cave.ID, "the cave is registered")
T.check(type(exports.Giovanni) == "table" and exports.Cave.ID == Cave.ID, "Cave and Giovanni are exported")
run.release()
GameVersion.set(before)

T.finish("gleaming_celebi cave")
