-- Battles, switches and "Copy a trainer's team" (plan, PR 3) on the
-- engine's own Mon, Trainers and Battle, with a small hand-made dataset (no
-- ROM data): the class lists, the battle's record, the world put back after
-- a battle, the copied team, the switches' links and the API's battle.
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = "./?.lua;" .. ENGINE .. "/?.lua;" .. package.path
local Mon = require("src.battle.gen2.Mon")
local Trainers = require("src.world.gen2.Trainers")
local BattleCore = require("src.battle.gen2.Battle")
local Hooks = require("src.mods.Hooks")
local Names = require("mods.gleaming_debug.src.Names")
local Battle = require("mods.gleaming_debug.src.Battle")
local Switches = require("mods.gleaming_debug.src.Switches")
local Patch = require("mods.gleaming_debug.src.Patch")

local failures, checks = 0, 0
local function check(ok, fmt, ...)
  checks = checks + 1
  if not ok then
    failures = failures + 1
    io.stderr:write("FAIL: " .. fmt:format(...) .. "\n")
  end
end

local function stats(n) return { hp = n, attack = n, defense = n, speed = n, specialAttack = n, specialDefense = n } end
local function species(name, dex, moves)
  return { name = name, dex = dex, baseStats = stats(55), growthRate = "GROWTH_MEDIUM_FAST",
    types = { "NORMAL", "NORMAL" }, genderRatio = 127, levelMoves = moves }
end
local data = {
  pokemon = {
    growthRates = { GROWTH_MEDIUM_FAST = { numerator = 1, denominator = 1 } },
    PIDGEY = species("PIDGEY", 16, { { level = 1, move = "TACKLE" }, { level = 5, move = "SAND_ATTACK" } }),
    PIKACHU = species("PIKACHU", 25, { { level = 1, move = "THUNDERSHOCK" }, { level = 1, move = "GROWL" } }),
    RATTATA = species("RATTATA", 19, { { level = 1, move = "TACKLE" } }),
  },
  moves = {
    TACKLE = { name = "TACKLE", pp = 35, power = 35, type = "NORMAL" },
    SAND_ATTACK = { name = "SAND-ATTACK", pp = 15, power = 0, type = "GROUND" },
    THUNDERSHOCK = { name = "THUNDERSHOCK", pp = 30, power = 40, type = "ELECTRIC" },
    GROWL = { name = "GROWL", pp = 40, power = 0, type = "NORMAL" },
    GUST = { name = "GUST", pp = 35, power = 40, type = "FLYING" },
    STRUGGLE = { name = "STRUGGLE", pp = 1, power = 50, type = "NORMAL" },
  },
  items = {},
  trainers = { classes = {
    FALKNER = { index = 1, name = "LEADER", baseMoney = 25, trainers = {
      { name = "FALKNER", id = "FALKNER1", party = { { species = "PIDGEY", level = 7 },
        { species = "PIDGEY", level = 9, moves = { "TACKLE", "GUST" } } } } } },
    RIVAL1 = { index = 9, name = "RIVAL", trainers = {
      { name = "?", id = "RIVAL1_1", party = { { species = "RATTATA", level = 5 } } },
      { name = "?", id = "RIVAL1_2",
        party = { { species = "RATTATA", level = 16 }, { species = "PIDGEY", level = 14 } } } } },
    YOUNGSTER = { index = 22, name = "YOUNGSTER", trainers = {
      { name = "JOEY", id = "JOEY1", party = { { species = "RATTATA", level = 4 } } },
      { name = "MIKEY", id = "MIKEY1",
        party = { { species = "PIDGEY", level = 2 }, { species = "RATTATA", level = 4 } } } } },
    GRUNTM = { index = 31, name = "ROCKET",
      trainers = { { name = "GRUNT", party = { { species = "RATTATA", level = 9 } } } } },
    GRUNTF = { index = 66, name = "ROCKET",
      trainers = { { name = "GRUNT", party = { { species = "PIDGEY", level = 9 } } } } },
    SWIMMERM = { index = 38, name = "SWIMMER\xe2\x99\x82",
      trainers = { { name = "HAROLD", party = { { species = "PIDGEY", level = 20 } } } } },
    RED = { index = 63, name = "<PK><MN> TRAINER",
      trainers = { { name = "RED", party = { { species = "PIKACHU", level = 81 } } } } },
    EMPTY = { index = 70, name = "NOBODY", trainers = { { name = "X", party = {} } } },
  } },
}
local save = { rival = { name = "SILVER" }, player = { money = 3000, id = 1234, name = "GOLD" },
  mom = { savedMoney = 500 }, pcItems = { { id = "POTION", count = 1 } }, decorations = {},
  inventory = { items = { { id = "POTION", count = 2 } } } }

-- ------------------------------------------------------------ the lists

local groups = Battle.classes(data.trainers, save, Names)
local function labels(list)
  local out = {}
  for i, c in ipairs(list) do out[i] = c.label end
  return table.concat(out, ",")
end
check(labels(groups.bosses) == "Leader Falkner,Rival Silver,PKMN Trainer Red", "the bosses, in class order (%s)",
  labels(groups.bosses))
check(labels(groups.trainers) == "Youngster,Rocket Grunt M,Swimmer M Harold,Rocket Grunt F",
  "the other trainers; no empty class; the two grunts told apart (%s)", labels(groups.trainers))
local rival = groups.bosses[2]
check(#rival.rows == 2 and rival.rows[2].name == "Silver", "the rival's battles carry his name (%s)",
  tostring(rival.rows[2].name))
check(Battle.teamText(rival.rows[2]) == "Lv 16, 2 mons", "a battle's team (%s)", Battle.teamText(rival.rows[2]))
check(Battle.teamText(rival.rows[1]) == "Lv 5, 1 mon", "one mon")
local unnamed = Battle.classes(data.trainers, { rival = { name = "???" } }, Names)
check(unnamed.bosses[2].label == "Rival" and unnamed.bosses[2].rows[1].name == "Rival", "before he is named: Rival")

-- ------------------------------------------------------------ the record

local world = { trainerParty = function(_, class, member) return Trainers.lookup(data.trainers, class, member) end }
local opts = Battle.trainerOpts(world, data, save, 1, 1, Trainers, Names)
check(opts and opts.battleType == Battle.BATTLETYPE_CANLOSE, "a debug battle can be lost")
check(opts.trainer.classId == "FALKNER" and opts.trainer.name == "LEADER FALKNER" and #opts.trainer.party == 2,
  "Falkner's record as startbattle builds it (%s)", tostring(opts.trainer.name))
check(opts.trainer.party[2].moves[2].id == "GUST", "his rows' own moves")
local r = Battle.trainerOpts(world, data, save, 9, 2, Trainers, Names)
check(r.trainer.name == "SILVER" and r.trainer.trainerName == "SILVER", "the rival fights under his name")
local none, noneWhy = Battle.trainerOpts(world, data, save, 1, 5, Trainers, Names)
check(none == nil and noneWhy == "no such trainer", "a missing battle says so")

-- ------------------------------------------------------------ the wild one

local wild = Battle.wildMon(data, { species = "PIKACHU", level = 30, shiny = true }, Mon)
check(wild and wild.level == 30 and Mon.vanillaShiny(wild.dvs), "a shiny wild Pikachu Lv 30")
check(wild.moves[1].id == "THUNDERSHOCK", "its level-up moves")
local plain = Battle.wildMon(data, { species = "PIDGEY", level = 10, moves = { "GUST" } }, Mon)
check(#plain.moves == 1 and plain.moves[1].id == "GUST" and plain.moves[1].pp == 35, "chosen moves, full PP")
for _ = 1, 50 do
  local m = Battle.wildMon(data, { species = "PIDGEY", level = 10 }, Mon)
  if Mon.vanillaShiny(m.dvs) then check(false, "shiny off never rolls a shiny") break end
end
check(Battle.wildMon(data, { species = "MISSINGNO", level = 5 }, Mon) == nil, "an unknown species")

-- ------------------------------------------------------------ the world put back

local function makeParty()
  local a = Mon.new(data, "PIDGEY", 12)
  local b = Mon.new(data, "RATTATA", 8)
  Mon.stampOT(save, a)
  Mon.stampOT(save, b)
  return { a, b }
end
save.party = makeParty()
local first = save.party[1]
local events = { bytes = "A" }
local w = { events = { serialize = function() return events.bytes end, restore = function(_, b) events.bytes = b end } }
local snap = Battle.snapshot(save, w, false)
first.hp, first.level = 0, 50
save.party[3] = Mon.new(data, "PIKACHU", 5)  -- a catch
save.player.money = 0
save.mom.savedMoney = 0
save.pcItems[2] = { id = "BIG_DOLL", count = 1 }
save.inventory.items[1].count = 0
events.bytes = "B"
Battle.restore(save, w, snap)
check(save.party[1] == first and first.hp > 0 and first.level == 12, "the same Pokemon, as it was")
check(#save.party == 3 and save.party[3].species == "PIKACHU", "a caught Pokemon stays")
check(save.player.money == 3000 and save.mom.savedMoney == 500 and #save.pcItems == 1, "money, Mom's and her buys back")
check(save.inventory.items[1].count == 2, "the bag back")
check(events.bytes == "A", "the flags back")

save.party = makeParty()
first = save.party[1]
snap = Battle.snapshot(save, w, true)
first.level = 40
save.player.money = 10
Battle.restore(save, w, snap)
check(first.level == 40 and save.player.money == 3000, "Keeps changes: the party stays, the money comes back")

check(Battle.canFight(save), "a party with HP can fight")
check(not Battle.canFight({ party = { { hp = 0 } } }), "a fainted party cannot")

-- Battle.run on a stand-in world: the menus close, the battle opens, the
-- world comes back when it ends.
local stack = { items = { "menu" } }
function stack.clear(s) s.items = {} end
local started
local game = { save = save, data = data, stack = stack,
  world = { events = w.events,
    startBattle = function(_, o, done) started = { opts = o, done = done } return true end } }
local ok, why = Battle.run(game, { wild = wild }, false)
check(ok and #stack.items == 0 and started.opts.wild == wild and started.opts.battleType == 1, "run starts it (%s)",
  tostring(why))
save.player.money = 1
started.done("lose")
check(save.player.money == 3000 and Battle.lastResult == "lose", "and puts the world back after it")
save.party[1].hp, save.party[2].hp = 0, 0
local no, reason = Battle.run(game, { wild = wild }, false)
check(not no and reason:find("heal"), "a fainted party is told to heal (%s)", tostring(reason))
save.party = makeParty()

-- The API's battle.
started = nil
check(not Battle.fromApi(game, { trainer = { class = "YOUNGSTER", member = 2 } },
  { Mon = Mon, Trainers = Trainers, Names = Names }) and started == nil, "no trainer record, no battle")
game.world.trainerParty = world.trainerParty
ok, why = Battle.fromApi(game, { trainer = { class = "YOUNGSTER", member = 2 } },
  { Mon = Mon, Trainers = Trainers, Names = Names })
check(ok and started and started.opts.trainer.name == "YOUNGSTER MIKEY", "battle{ trainer } by class id (%s)",
  tostring(why))
started.done("win")
ok = Battle.fromApi(game, { wild = { species = "PIDGEY", level = 7, moves = { "GUST" } } },
  { Mon = Mon, Trainers = Trainers, Names = Names })
check(ok and started.opts.wild.species == "PIDGEY" and started.opts.wild.moves[1].id == "GUST", "battle{ wild }")
started.done("win")
check(select(2, Battle.fromApi(game, {}, {})) ~= nil, "battle{} says what it needs")

-- ------------------------------------------------------------ copying a team

local deps = { Mon = Mon, Trainers = Trainers, Names = Names, BattleCore = BattleCore }
local copied, cwhy = Battle.copyTeam(game, 1, 1, deps)
check(copied and #save.party == 2 and save.party[2].species == "PIDGEY" and save.party[2].level == 9,
  "the party is Falkner's team (%s)", tostring(cwhy))
check(save.party[2].moves[2].id == "GUST" and save.party[2].moves[2].pp == 35, "with his moves, full PP")
check(save.party[1].hp == save.party[1].maxHp and save.party[1].hp > 0, "healed")
check(save.party[1].otId == save.player.id, "the player's own (%s)", tostring(save.party[1].otId))
check(Battle.copyTeam(game, 1, 9, deps) == nil, "a missing battle copies nothing")

-- ------------------------------------------------------------ the switches

Switches.reset()
check(Switches.count() == 0, "all off at the start")
local hooks = Hooks.new()
local player = {}
local fakeWorld = { player = player }
local World = {
  tryWildEncounter = function() return "wild" end,
  checkTrainerBattle = function() return "seen" end,
}
Switches.install({ hooks = hooks }, World, Patch, function() return fakeWorld end)
Switches.install({ hooks = Hooks.new() }, World, Patch, function() return fakeWorld end)  -- twice: no stacking
local function step(mover, why0, x)
  local ctx = { mover = mover, reason = why0, toX = x or 1, toY = 1,
    map = { inBounds = function(_, tx) return tx < 10 end } }
  return hooks:call("movement.collision", function(allowed) return allowed end, false, ctx), ctx
end
check(World.tryWildEncounter(fakeWorld) == "wild" and World.checkTrainerBattle(fakeWorld) == "seen",
  "off: the game as it is")
check(step(player, "tile") == false, "off: a wall stops the player")
Switches.on.noWild, Switches.on.walls, Switches.on.blind = true, true, true
check(Switches.count() == 3, "three on")
check(World.tryWildEncounter(fakeWorld) == false, "no wild encounters")
check(World.checkTrainerBattle(fakeWorld) == false, "trainers do not see the player")
local through, stepCtx = step(player, "tile")
check(through == true and stepCtx.reason == nil, "the player walks through a wall")
check(step(player, "entity") == true, "and through people")
check(step({}, "tile") == false, "an NPC still bumps")
check(step(player, "bounds") == false, "the map's edge stays an edge")
check(step(player, "tile", 12) == false, "nothing out of the map")
Switches.reset()
check(World.tryWildEncounter(fakeWorld) == "wild" and step(player, "tile") == false, "off again")

if failures > 0 then
  io.stderr:write(("%d of %d checks failed\n"):format(failures, checks))
  os.exit(1)
end
print(("battle: %d checks passed"):format(checks))
