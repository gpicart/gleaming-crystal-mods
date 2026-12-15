-- Gleaming Wild PRs 3 and 4 (docs/dev/wild-plan.md): Articuno, Zapdos and
-- Moltres after the sixteen badges, Mewtwo and Mew after RED.
--
--   * the five legends, their maps and levels, and when each opens;
--   * the map objects: put in on their own map only while open, last on the
--     list, taken out of every other map, their script (cry, battle, and the
--     object goes only on a catch), their text and their icon sprite;
--   * loaded by gen1recomp's loader: the badges read through the world's
--     engine flags, RED beaten kept by the mod (or read from another mod
--     that keeps it), the battle's end keeps a catch and nothing else.
--
-- No ROM: the real maps, the walk to each spot and the battles are the
-- driver's (tests/drivers/legends.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local EngineFlags = require("src.core.gen2.EngineFlags")
local Legends = require("mods.gleaming_wild.src.Legends")

local MOD = "mods/gleaming_wild"

-- ---------------------------------------------------------- the list

local want = {
  zapdos = { "ZAPDOS", 50, "ROUTE_10_NORTH", "badges" },
  articuno = { "ARTICUNO", 50, "ROUTE_20", "badges" },
  moltres = { "MOLTRES", 50, "VICTORY_ROAD", "badges" },
  mewtwo = { "MEWTWO", 70, "ROUTE_24", "red" },
  mew = { "MEW", 65, "ROUTE_21", "red" },
}
T.eq(#Legends.LIST, 5, "five legends")
for key, w in pairs(want) do
  local e = Legends.byKey(key)
  T.check(e ~= nil and e.species == w[1] and e.level == w[2] and e.map == w[3] and e.gate == w[4],
    key .. ": " .. w[1] .. " Lv " .. w[2] .. " on " .. w[3] .. " (" .. w[4] .. ")")
end

-- ---------------------------------------------------------- when they open

local zapdos, mew = Legends.byKey("zapdos"), Legends.byKey("mew")
T.check(not Legends.open(zapdos, { badges = 15 }), "fifteen badges: no bird")
T.check(Legends.open(zapdos, { badges = 16 }), "sixteen badges: the birds")
T.check(not Legends.open(zapdos, { badges = 16, caught = { zapdos = "caught" } }), "caught: gone for good")
T.check(not Legends.open(mew, { badges = 16 }), "sixteen badges, RED not beaten: no Mew")
T.check(Legends.open(mew, { redBeaten = true }), "RED beaten: Mew")
T.check(not Legends.open(mew, { redBeaten = true, caught = { mew = "caught" } }), "Mew caught: gone")
T.check(not Legends.open(zapdos, nil), "no env: closed")
T.eq(#Legends.onMap("ROUTE_10_NORTH", { badges = 16 }), 1, "Route 10's Zapdos")
T.eq(#Legends.onMap("ROUTE_10_NORTH", { badges = 2 }), 0, "two badges: Route 10 has none")
T.eq(#Legends.onMap("ROUTE_29", { badges = 16, redBeaten = true }), 0, "Route 29 has none")

-- ---------------------------------------------------------- the objects

local function fixture()
  local icon = { image = "icon.png" }
  return {
    pokemon = {
      ZAPDOS = { index = 145, name = "ZAPDOS" }, ARTICUNO = { index = 144, name = "ARTICUNO" },
      MOLTRES = { index = 146, name = "MOLTRES" }, MEWTWO = { index = 150, name = "MEWTWO" },
      MEW = { index = 151, name = "MEW" },
    },
    gen2Icons = {
      species = { ZAPDOS = 7, ARTICUNO = 7, MOLTRES = 7, MEWTWO = 8, MEW = 8 },
      icons = { [7] = icon, [8] = icon },
    },
    gen2Sprites = {},
    gen2Palettes = { objects = { DAY = { { { 255, 255, 255 }, { 1, 1, 1 }, { 2, 2, 2 }, { 0, 0, 0 } } } } },
    gen2Maps = {
      ROUTE_10_NORTH = { objects = { { index = 1, x = 1, y = 1 }, { index = 2, x = 2, y = 2 } } },
      ROUTE_20 = { objects = {} },
      ROUTE_21 = { objects = {} },
    },
  }
end

local data = fixture()
local placed = Legends.place(data, "ROUTE_10_NORTH", { badges = 16 })
local objs = data.gen2Maps.ROUTE_10_NORTH.objects
T.eq(#placed, 1, "one legend placed on Route 10")
T.eq(#objs, 3, "after the map's own two objects")
local z = objs[3]
T.check(z[Legends.TAG] == "zapdos" and z.index == 3 and z.x == 6 and z.y == 11, "Zapdos last, index 3, at (6, 11)")
T.check(z.eventFlag == 0xFFFF and z.scriptKey == Legends.scriptKey(zapdos),
  "no event flag; its own script")
local sprite = data.gen2Sprites[Legends.spriteId(zapdos)]
T.check(z.palette == 0 and sprite.paletteId == 14 and data.gen2Palettes.objects.DAY[15][3][1] == 248,
  "Zapdos in the mod's own yellow, object palette 14")
T.check(sprite ~= nil and sprite.image == "icon.png" and sprite.species == "ZAPDOS",
  "Crystal's party icon as its sprite")
T.check(data.gen2Text[Legends.textKey(zapdos)]:find("ZAPDOS", 1, true) ~= nil, "its line names it")

local script = data.gen2Scripts[Legends.scriptKey(zapdos)]
local ops = {}
for i, row in ipairs(script) do ops[i] = row.op end
T.eq(table.concat(ops, " "), "faceplayer opentext cry writetext waitbutton closetext modcommand loadwildmon "
  .. "startbattle reloadmapafterbattle modcommand disappear end", "the script")
T.check(script[3].id == 145 and script[8].species == 145 and script[8].level == 50, "cry and battle: ZAPDOS Lv 50")
T.check(script[11].verb == Legends.DONE and script[12].object == 254, "DONE, then the talked-to object goes")

-- Placing twice never stacks; another map takes them out of this one.
Legends.place(data, "ROUTE_10_NORTH", { badges = 16 })
T.eq(#data.gen2Maps.ROUTE_10_NORTH.objects, 3, "placed again: still one Zapdos")
Legends.place(data, "ROUTE_20", { badges = 16 })
T.eq(#data.gen2Maps.ROUTE_10_NORTH.objects, 2, "on Route 20: Route 10's Zapdos taken out")
T.eq(#data.gen2Maps.ROUTE_20.objects, 1, "Route 20's Articuno in")
Legends.place(data, "ROUTE_20", { badges = 16, caught = { articuno = "caught" } })
T.eq(#data.gen2Maps.ROUTE_20.objects, 0, "Articuno caught: not put in again")
Legends.place(data, "ROUTE_21", { badges = 16 })
T.eq(#data.gen2Maps.ROUTE_21.objects, 0, "Mew waits for RED")
Legends.place(data, "ROUTE_21", { redBeaten = true })
T.eq(#data.gen2Maps.ROUTE_21.objects, 1, "RED beaten: Mew in")
T.check(Legends.line(mew, "MEW"):find("Mew!", 1, true) ~= nil, "Mew's own cry line")

-- ---------------------------------------------------------- the mod

local run = T.sdk.loadMods({ MOD }, { generation = 2 })
local entry = run.mods.gleaming_wild
T.check(entry ~= nil and entry.state == "loaded", "the mod loaded (" .. tostring(entry and entry.error) .. ")")
local loader = run.loader
local exports = loader.exports.gleaming_wild
T.check(exports.Legends == Legends and type(exports.legends) == "table", "exports Legends and legends")

local flags = {}
local world = {
  engineFlag = function(_, id) return flags[id] == true end,
  rebuildPeople = function() end,
}
local gdata = fixture()
local game = { save = { party = {} }, data = gdata, world = world }
loader.events:emit("game.ready", { game = game })

local order = {}
local all = { "ZEPHYR", "HIVE", "PLAIN", "FOG", "STORM", "MINERAL", "GLACIER", "RISING",
  "BOULDER", "CASCADE", "THUNDER", "RAINBOW", "SOUL", "MARSH", "VOLCANO", "EARTH" }
for _, b in ipairs(all) do order[#order + 1] = "ENGINE_" .. b .. "BADGE" end
EngineFlags.bind(order)

local api = exports.legends
T.eq(api.env().badges, 0, "a new game: no badges")
for i, b in ipairs(all) do
  if i <= 15 then flags[EngineFlags.id("ENGINE_" .. b .. "BADGE")] = true end
end
T.eq(api.env().badges, 15, "fifteen badges read through the world")
T.check(not api.open("zapdos"), "fifteen: Zapdos not there")
flags[EngineFlags.id("ENGINE_EARTHBADGE")] = true
T.check(api.open("zapdos") and api.open("moltres"), "sixteen: the birds")
T.check(not api.open("mewtwo"), "Mewtwo waits for RED")

-- RED beaten: the battle's end against class RED.
loader.events:emit("battle.ended", { battle = { trainer = { class = "BLUE" } }, result = "win" })
T.check(not api.redBeaten(), "BLUE beaten is not RED")
loader.events:emit("battle.ended", { battle = { trainer = { class = "RED" } }, result = "lose" })
T.check(not api.redBeaten(), "lost to RED")
loader.events:emit("battle.ended", { battle = { trainer = { class = "RED" } }, result = "win" })
T.check(api.redBeaten() and api.open("mewtwo") and api.open("mew"), "RED beaten: Mewtwo and Mew")
api.setRedBeaten(false)
T.check(not api.redBeaten(), "debug: RED not beaten again")
loader.mods.gleaming_rivals = { enabled = true, state = "loaded", manifest = { version = "1.0.0" } }
loader.exports.gleaming_rivals = { redBeaten = function() return true end }
T.check(api.redBeaten(), "a save that beat RED before: Gleaming Rivals says so")
loader.exports.gleaming_rivals = nil
loader.mods.gleaming_rivals = nil
api.setRedBeaten(true)

-- The battle's end: only a catch is kept.
local commands = loader.content.commands
local start, done = commands:get(Legends.START), commands:get(Legends.DONE)
T.check(type(start) == "function" and type(done) == "function", "START and DONE registered")
start({}, "zapdos")
T.eq(done({ vm = { battleOutcome = "win" } }, "zapdos"), "end", "fainted: the script ends, Zapdos stays")
T.check(not api.caught("zapdos") and api.open("zapdos"), "fainted: back next time")
T.eq(done({ vm = { battleOutcome = "run" } }, "zapdos"), "end", "fled: it stays")
T.eq(done({ vm = { battleOutcome = "caught" } }, "zapdos"), nil, "caught: on to `disappear`")
T.check(api.caught("zapdos") and not api.open("zapdos"), "caught: gone for good")
T.check(api.open("articuno"), "the others still there")
api.setCaught("zapdos", false)
T.check(api.open("zapdos"), "debug: Zapdos back")

-- The map the player stands on: put in now (a save loaded there).
local rebuilt = 0
world.rebuildPeople = function() rebuilt = rebuilt + 1 end
world.map = { id = "ROUTE_20", def = gdata.gen2Maps.ROUTE_20 }
api.refresh()
local r20 = gdata.gen2Maps.ROUTE_20.objects
T.check(r20[#r20] and r20[#r20][Legends.TAG] == "articuno" and rebuilt == 1, "standing on Route 20: Articuno put in")
local World = require("src.world.gen2.World")
T.check(World.gleamingWildLegends == true, "World.setMap wrapped once")

T.finish("gleaming_wild legends")
