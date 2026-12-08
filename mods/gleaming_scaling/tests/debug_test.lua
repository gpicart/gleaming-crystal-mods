-- Gleaming Scaling's rows in the debug menu (src/Debug.lua), against a small
-- fake of gleaming_debug's API (a mod's tests never use another mod's
-- folder): the reference, the classes split in bosses and trainers, a
-- team's preview with its bag, and the wild slots of the map.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Scaling = require("mods.gleaming_scaling.src.Scaling")
local Debug = require("mods.gleaming_scaling.src.Debug")

-- ------------------------------------------------------------ pure

T.eq(Debug.pretty("ROUTE_29"), "Route 29", "a map id")
T.eq(Debug.pretty("LT_SURGE"), "Lt Surge", "a class id")

local function L(level, into) return { method = "EVOLVE_LEVEL", level = level, into = into } end
local data = {
  pokemon = {
    PIDGEY = { name = "PIDGEY", evolutions = { L(18, "PIDGEOTTO") } },
    PIDGEOTTO = { name = "PIDGEOTTO", evolutions = { L(36, "PIDGEOT") } },
    PIDGEOT = { name = "PIDGEOT" },
    SEEL = { name = "SEEL", evolutions = { L(34, "DEWGONG") } }, DEWGONG = { name = "DEWGONG" },
    TENTACOOL = { name = "TENTACOOL", evolutions = { L(30, "TENTACRUEL") } }, TENTACRUEL = { name = "TENTACRUEL" },
  },
  trainers = { classes = {
    YOUNGSTER = { index = 22, name = "YOUNGSTER", trainers = {
      { id = "JOEY1", name = "JOEY", party = { { species = "PIDGEY", level = 4 } } },
      { id = "MIKEY", name = "MIKEY", party = { { species = "PIDGEY", level = 2 } } } } },
    PRYCE = { index = 5, name = "PRYCE", trainers = {
      { id = "PRYCE1", name = "PRYCE", party = { { species = "SEEL", level = 27 } } } } },
    FALKNER = { index = 1, name = "LEADER", trainers = {
      { id = "FALKNER1", name = "FALKNER", party = { { species = "PIDGEY", level = 7 } } } } },
    RIVAL1 = { index = 9, name = "RIVAL", trainers = {
      { id = "RIVAL1_1_CHIKORITA", name = "?", party = { { species = "PIDGEY", level = 5 } } } } },
    EMPTY = { index = 30, name = "EMPTY", trainers = { { id = "NOBODY", name = "NOBODY", party = {} } } },
  } },
}

local all = Debug.classes(data, Scaling)
T.eq(#all.bosses, 3, "Falkner, Pryce and the rival are bosses")
T.eq(all.bosses[1].id, "FALKNER", "in the game's class order")
T.eq(all.bosses[1].label, "Leader Falkner", "class and name")
T.eq(all.bosses[2].label, "Pryce", "a class named as its trainer reads once")
T.eq(all.bosses[3].label, "Rival 1", "the rival")
T.eq(#all.trainers, 1, "the Youngsters; a class with no team is left out")
T.eq(#all.trainers[1].members, 2, "with two battles")
T.eq(all.trainers[1].label, "Youngster", "battles of different people: the class alone")
do
  local twins = { bosses = { { id = "EXECUTIVEM", label = "Rocket Executive" },
    { id = "EXECUTIVEF", label = "Rocket Executive" } },
    trainers = { { id = "GRUNTM", label = "Grunt" } } }
  Debug.tellApart(twins)
  T.eq(twins.bosses[1].label .. "/" .. twins.bosses[2].label, "Rocket Executive M/Rocket Executive F",
    "two classes that read the same")
  T.eq(twins.trainers[1].label, "Grunt", "a single one stays")
end

local falkner = all.bosses[1].members[1]
T.eq(Debug.raiseText(Scaling, "FALKNER", falkner, Scaling.BOSSES, 30), "+25", "Falkner to reference + 2")
T.eq(Debug.raiseText(Scaling, "FALKNER", falkner, Scaling.OFF, 30), "-", "OFF: no raise")
T.eq(Debug.raiseText(Scaling, "RIVAL1", all.bosses[3].members[1], Scaling.BOSSES, 30), "-",
  "the rival's first battle never goes up")

do
  local rows = Debug.teamRows(data, { { species = "SEEL", level = 27 } }, { { species = "DEWGONG", level = 58 } },
    { "HYPER_POTION" }, { "FULL_RESTORE" })
  T.eq(rows[1].label, "Seel  27", "Crystal's Pokemon")
  T.eq(rows[1].value, "Dewgong  58", "the battle's")
  T.eq(rows[2].label, "Bag: Hyper Potion", "the bag")
  T.eq(rows[2].value, "Full Restore", "as the battle has it")
end

local encounters = {
  grass = { ROUTE_29 = { slots = {
    DAY = { { species = "PIDGEY", level = 2 }, { species = "PIDGEY", level = 3 }, { species = "PIDGEY", level = 3 },
      { species = "PIDGEY", level = 3 } },
    NITE = { { species = "PIDGEY", level = 5 } },
  } } },
  water = { ROUTE_29 = { slots = { { species = "TENTACOOL", level = 20 }, { species = "TENTACOOL", level = 20 },
    { species = "TENTACOOL", level = 20 } } } },
}
do
  local env = { reference = 58, pokemon = data.pokemon, mapId = "ROUTE_29" }
  local day = Debug.wildSlots(Scaling, encounters, "ROUTE_29", "DAY", env)
  T.eq(#day, 4, "the day's four slots")
  T.eq(day[1].before.level, 2, "Crystal's level")
  T.eq(day[1].after.level, 47, "raised with the table (top 3 -> 48)")
  T.eq(day[1].after.species, "PIDGEOT", "a common slot evolves ten levels later (Pidgeot from 46)")
  T.eq(day[4].after.species, "PIDGEOT", "a rare slot too")
  T.eq(#Debug.wildSlots(Scaling, encounters, "ROUTE_29", "MORN", env), 0, "no morning table: no rows")
  T.eq(Debug.wildSlots(Scaling, encounters, "ROUTE_29", "NITE", env)[1].after.level, 48, "the night's")
  local water = Debug.wildSlots(Scaling, encounters, "ROUTE_29", "water", env)
  T.eq(#water, 3, "the water's slots")
  T.eq(water[3].after.species, "TENTACRUEL", "the rare water slot evolves")
  T.eq(#Debug.wildSlots(Scaling, encounters, "ROUTE_30", "DAY", env), 0, "a map with no table")
end

-- ------------------------------------------------------------ the page

local api = { pages = {}, lists = {}, battles = {} }
function api.addPage(page) api.pages[page.id] = page return page end
function api.list(opts) api.lists[#api.lists + 1] = opts return opts end
function api.battle(opts) api.battles[#api.battles + 1] = opts return true end

local save = { party = { { species = "PIDGEOT", level = 58 } }, boxes = { { { species = "PIDGEOT", level = 70 } } } }
local mode = Scaling.BOSSES
-- Trainers.party: a fresh copy of the roster; the hook chain: the mod's own
-- pass at reference 58.
local Trainers = { party = function(_, record)
  local out = {}
  for i, row in ipairs(record.roster) do out[i] = { species = row.species, level = row.level } end
  return out
end }
local Runtime = { call = function(name, _, classId, memberId, party)
  T.eq(name, "trainer.party", "the preview goes through the battle's hook")
  Scaling.trainerParty(classId, memberId, party, { mode = mode, save = save, scaleFrom = Scaling.PARTY,
    pokemon = data.pokemon, rows = {}, rebuild = function(mon, species, level)
      mon.species, mon.level = species, level end })
  return party
end }
local world = { map = { id = "ROUTE_29" }, encounters = encounters }
function world.trainerParty(_, classIndex, member)
  for id, class in pairs(data.trainers.classes) do
    if class.index == classIndex then
      local row = class.trainers[member]
      return { id = row.id, classId = id, roster = row.party,
        items = id == "PRYCE" and { "HYPER_POTION", "FULL_HEAL" } or {} }
    end
  end
end

Debug.register(api, { Scaling = Scaling, Trainers = Trainers, Runtime = Runtime,
  reference = function(from) return Scaling.reference(save, from) end,
  mode = function() return mode end, scaleFrom = function() return Scaling.PARTY end })
local page = api.pages.gleaming_scaling
T.check(page ~= nil and page.title == "Scaling", "the Scaling tab")
local said
local game = { save = save, data = data, world = world }
local function ctx() return { game = game, say = function(t) said = t end, touch = function() end } end
local rows = page.rows(ctx())
T.eq(rows[1].value(), "58  (box 64)", "the reference, party and boxes (70 and 58)")
T.eq(rows[3].value, "Route 29", "the map of Wild here")

-- Preview: the classes, then Pryce's team.
rows[2].action(ctx())
local classes = api.lists[#api.lists]
local bossRows = classes.rows(1)
T.eq(bossRows[2].label, "Pryce", "Pryce on the Bosses tab")
T.eq(bossRows[2].value, "+33", "up 33 now (27 -> 60)")
T.eq(classes.rows(2)[1].value, "2 battles", "a class with two battles")
classes.onPick(bossRows[2], ctx())
local team = api.lists[#api.lists]
local teamRows = team.rows()
T.eq(teamRows[1].label, "Seel  27", "Crystal's Seel")
T.eq(teamRows[1].value, "Dewgong  60", "the battle's Dewgong")
T.eq(teamRows[2].value, "Full Restore", "the Hyper Potion follows the team")
T.eq(teamRows[3].value, "Full Heal", "Full Heal stays")
T.eq(teamRows[4].label, "Fight", "and Fight")
T.eq(teamRows[4].value, "BOSSES  ref 58", "with the option and the reference")
team.onPick(teamRows[1], ctx())
T.eq(#api.battles, 0, "A on a Pokemon does nothing")
team.onPick(teamRows[4], ctx())
local b = api.battles[#api.battles]
T.check(b and b.trainer and b.trainer.class == "PRYCE" and b.trainer.member == 1, "Fight: Pryce's battle")

mode = Scaling.OFF
teamRows = team.rows()
T.eq(teamRows[1].value, "Seel  27", "OFF: Crystal's team")
T.eq(teamRows[2].value, "Hyper Potion", "and Crystal's bag")
mode = Scaling.BOSSES

-- A class with two battles opens them.
classes.onPick(classes.rows(2)[1], ctx())
local members = api.lists[#api.lists]
T.eq(#members.rows(), 2, "Joey and Mikey")
T.eq(members.rows()[1].value, "-", "BOSSES: a Youngster stays")

-- Wild here.
rows[3].action(ctx())
local wild = api.lists[#api.lists]
T.eq(wild.title, "Route 29", "the map's name")
local day = wild.rows(2)
T.eq(day[1].label, "1  Pidgey  2", "slot, Crystal's Pokemon")
T.eq(day[1].value, "Pidgeot  47", "WILD SCALING's")
wild.onPick(day[1], ctx())
b = api.battles[#api.battles]
T.check(b and b.wild and b.wild.species == "PIDGEOT" and b.wild.level == 47, "A fights the raised slot")
api.battle = function() return nil, "no party" end
wild.onPick(day[1], ctx())
T.eq(said, "Cannot fight: no party", "a refused battle says why")

T.finish("gleaming_scaling debug")
