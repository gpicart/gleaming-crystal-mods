-- Gleaming Difficulty PR 1 (docs/dev/ai-scaling-difficulty-plan.md): the
-- option, the bosses, the share, the spread, the DVs, and main.lua's
-- `trainer.party` hook and SHARP request on gen1recomp's real hook chain
-- (tests/FakeMod.lua).  gleaming_ai and gleaming_evs are small fakes here:
-- a mod's tests never use another mod's folder.
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = "./?.lua;" .. ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path
local FakeMod = dofile("mods/gleaming_difficulty/tests/FakeMod.lua")
local Difficulty = require("mods.gleaming_difficulty.src.Difficulty")

local failures, checks = 0, 0
local function check(ok, fmt, ...)
  checks = checks + 1
  if not ok then
    failures = failures + 1
    io.stderr:write("FAIL: " .. fmt:format(...) .. "\n")
  end
end
local function eq(got, want, what)
  check(got == want, "%s: got %s, want %s", what, tostring(got), tostring(want))
end
local function spreadText(s)
  local out = {}
  for _, k in ipairs(Difficulty.STATS) do out[#out + 1] = tostring(s[k] or 0) end
  return table.concat(out, "/")
end
local function total(s)
  local n = 0
  for _, k in ipairs(Difficulty.STATS) do n = n + (s[k] or 0) end
  return n
end

-- ------------------------------------------------------------ the option

eq(Difficulty.normalize("hard"), "hard", "hard stays hard")
eq(Difficulty.normalize(nil), "normal", "nothing stored reads as NORMAL")
eq(Difficulty.normalize("insane"), "normal", "an unknown value reads as NORMAL")
check(Difficulty.raised("ultra") and Difficulty.raised("hard") and not Difficulty.raised("normal"),
  "Hard and Ultra are raised, Normal is not")

-- ------------------------------------------------------------ the bosses

check(Difficulty.isBoss("FALKNER") and Difficulty.isBoss("RED") and Difficulty.isBoss("RIVAL2")
  and Difficulty.isBoss("EXECUTIVEM") and Difficulty.isBoss("CHAMPION") and Difficulty.isBoss("BLUE"),
  "leaders, Red, the rival, the executives and the Champion are bosses")
check(not Difficulty.isBoss("YOUNGSTER") and not Difficulty.isBoss("GRUNTM"), "a Youngster and a grunt are not")
check(Difficulty.untouched("RIVAL1_1_CHIKORITA"), "the rival's first battle is left alone")
check(not Difficulty.untouched("RIVAL1_2_CHIKORITA"), "his second is not")
check(Difficulty.untouched(3), "a Battle Tower member (a number) is left alone")

-- ------------------------------------------------------------ the share

eq(Difficulty.share("normal", 16), 0, "Normal: nothing")
eq(Difficulty.share("ultra", 0), 3, "Ultra: the whole spread from the first boss")
eq(Difficulty.share("hard", 0), 1, "Hard, Falkner (no badge): a third")
eq(Difficulty.share("hard", 1), 1, "Hard, Bugsy (one): a third")
eq(Difficulty.share("hard", 2), 2, "Hard, Whitney (two): two thirds")
eq(Difficulty.share("hard", 3), 3, "Hard, Morty (three): all of it")
eq(Difficulty.share("hard", 16), 3, "never more than all of it")
eq(Difficulty.badges({ player = { badges = { ZEPHYR = true, HIVE = true }, kantoBadges = { BOULDER = true } } }), 3,
  "badges: Johto's and Kanto's")
eq(Difficulty.badges({ player = { badges = { ZEPHYR = true, HIVE = false } } }), 1, "a badge off is not counted")
eq(Difficulty.badges(nil), 0, "no save: none")

-- ------------------------------------------------------------ the spread

local moveDefs = {
  TACKLE = { type = "NORMAL", power = 35 }, EMBER = { type = "FIRE", power = 40 },
  FLAMETHROWER = { type = "FIRE", power = 95 }, BITE = { type = "DARK", power = 60 },
  GROWL = { type = "NORMAL", power = 0 }, SEISMIC_TOSS = { type = "FIGHTING", power = 1 },
  CRUNCH = { type = "DARK", power = 80 }, HEADBUTT = { type = "NORMAL", power = 70 },
}
local CATEGORY = { NORMAL = "physical", FIGHTING = "physical", FIRE = "special", DARK = "special" }
local function byType(_, def) return CATEGORY[def.type] end

eq(Difficulty.side({ { id = "EMBER" }, { id = "FLAMETHROWER" }, { id = "TACKLE" } }, {}, byType, moveDefs),
  "specialAttack", "two special attacks against one physical: Special Attack")
eq(Difficulty.side({ { id = "TACKLE" }, { id = "HEADBUTT" }, { id = "BITE" } }, {}, byType, moveDefs),
  "attack", "two physical against one special: Attack")
eq(Difficulty.side({ { id = "GROWL" }, { id = "SEISMIC_TOSS" } }, { attack = 50, specialAttack = 80 },
    byType, moveDefs),
  "specialAttack", "no real attack (Growl, a fixed-damage move): the higher base stat")
eq(Difficulty.side({ { id = "TACKLE" }, { id = "EMBER" } }, { attack = 90, specialAttack = 60 }, byType, moveDefs),
  "attack", "a tie: the higher base stat")
do
  -- With gleaming_split's categories Bite and Crunch are physical.
  local split = function(id, def)
    if id == "BITE" or id == "CRUNCH" then return "physical" end
    return byType(id, def)
  end
  eq(Difficulty.side({ { id = "BITE" }, { id = "CRUNCH" }, { id = "EMBER" } }, {}, split, moveDefs),
    "attack", "the categories given are the ones read")
end

do
  local spread, first = Difficulty.fullSpread({ hp = 80, attack = 80, defense = 60, speed = 100,
    specialAttack = 130, specialDefense = 75 }, "specialAttack")
  eq(spreadText(spread), "6/0/0/252/252/0", "a fast special attacker (Gengar): Sp. Atk, Speed, 6 HP")
  eq(table.concat(first, ","), "specialAttack,speed,hp", "and keeps them in that order")
  eq(total(spread), 510, "510 in all")
end
do
  local spread = Difficulty.fullSpread({ hp = 95, attack = 80, defense = 105, speed = 100,
    specialAttack = 40, specialDefense = 70 }, "attack")
  eq(spreadText(spread), "6/252/0/252/0/0", "Miltank: Attack and Speed")
end
do
  local spread = Difficulty.fullSpread({ hp = 75, attack = 85, defense = 200, speed = 30,
    specialAttack = 55, specialDefense = 65 }, "attack")
  eq(spreadText(spread), "252/252/6/0/0/0", "a slow attacker (Steelix): Attack, HP, 6 to its better defence")
end
do
  local spread = Difficulty.fullSpread({ hp = 60, attack = 55, defense = 50, speed = 40,
    specialAttack = 65, specialDefense = 95 }, "specialAttack")
  eq(spreadText(spread), "252/0/0/0/6/252", "a slow wall with little attack: HP, its better defence, 6 to its side")
end
do
  local full = { hp = 6, attack = 252, defense = 0, speed = 252, specialAttack = 0, specialDefense = 0 }
  local half = Difficulty.atShare(full, 1)
  eq(spreadText(half), "2/84/0/84/0/0", "a third of it")
  local two = Difficulty.atShare(full, 2)
  eq(spreadText(two), "4/168/0/168/0/0", "two thirds of it")
end

-- ------------------------------------------------------------ the DVs

do
  local dvs = { attack = 9, defense = 8, speed = 8, special = 8 }
  Difficulty.raiseDVs(dvs, 3)
  eq(dvs.attack .. "/" .. dvs.defense .. "/" .. dvs.speed .. "/" .. dvs.special, "9/15/15/15",
    "the whole share: Defense, Speed and Special to 15, Attack kept")
  eq(dvs.hp, 15, "the HP DV follows (9, 15, 15, 15 all odd)")
  local third = { attack = 9, defense = 8, speed = 8, special = 8 }
  Difficulty.raiseDVs(third, 1)
  eq(third.defense, 10, "a third: 8 -> 10")
  eq(third.hp, 8, "HP DV from 9/10/10/10")
  check(not (third.defense == 10 and third.speed == 10 and third.special == 10 and
    ({ [2] = 1, [3] = 1, [6] = 1, [7] = 1, [10] = 1, [11] = 1, [14] = 1, [15] = 1 })[third.attack]),
    "10/10/10 with Attack 9 is not shiny")
  local high = { attack = 9, defense = 15, speed = 12, special = 8 }
  Difficulty.raiseDVs(high, 1)
  check(high.defense == 15 and high.speed >= 12, "never down")
  local none = { attack = 9, defense = 8, speed = 8, special = 8 }
  Difficulty.raiseDVs(none, 0)
  eq(none.defense, 8, "no share: as Crystal")
end

-- ------------------------------------------------------------ legality

do
  local Legal = require("mods.gleaming_difficulty.src.Legal")
  local pokemon = {
    MACHOP = { levelMoves = { { level = 1, move = "LOW_KICK" }, { level = 37, move = "SUBMISSION" } },
      tmhm = { "EARTHQUAKE" }, eggMoves = { "MEDITATE" }, evolutions = { { into = "MACHOKE" } } },
    MACHOKE = { levelMoves = { { level = 1, move = "LOW_KICK" } }, tmhm = { "EARTHQUAKE" },
      tutorMoves = { "THUNDERPUNCH" }, evolutions = { { into = "MACHAMP" } } },
    MACHAMP = { levelMoves = { { level = 1, move = "LOW_KICK" }, { level = 52, move = "CROSS_CHOP" } },
      tmhm = { "EARTHQUAKE", "FIRE_PUNCH" } },
  }
  eq(Legal.how(pokemon, "MACHAMP", 46, "FIRE_PUNCH"), "machine", "a TM")
  eq(Legal.how(pokemon, "MACHAMP", 46, "SUBMISSION"), "level", "a level-up move of a stage before")
  eq(Legal.how(pokemon, "MACHAMP", 46, "CROSS_CHOP"), nil, "not before its level")
  eq(Legal.how(pokemon, "MACHAMP", 46, "MEDITATE"), "egg", "an egg move of its line")
  eq(Legal.how(pokemon, "MACHAMP", 46, "THUNDERPUNCH"), "tutor", "a tutor move of a stage before")
  eq(Legal.how(pokemon, "MACHAMP", 46, "ROCK_SLIDE"), nil, "a move no rule gives")
  eq(table.concat(Legal.illegal(pokemon, { species = "MACHAMP", level = 46,
    moves = { { id = "LOW_KICK" }, { id = "ROCK_SLIDE" } } }), ","), "ROCK_SLIDE", "the illegal ones listed")
  eq(Legal.evProblem({ hp = 6, attack = 252, defense = 0, speed = 252, specialAttack = 0, specialDefense = 0 }), nil,
    "510 is legal")
  eq(Legal.evProblem({ hp = 252, attack = 252, defense = 252, speed = 0, specialAttack = 0, specialDefense = 0 }),
    "total 756 > 510", "756 is not")
  eq(Legal.evProblem({ hp = 0, attack = 253 }), "attack 253 > 252", "253 in a stat is not")
  eq(Legal.evProblem({ hp = 0, attack = 0, defense = 0, speed = 0, special = 0 }), nil,
    "Crystal's stat experience is not EVs")
end

-- ------------------------------------------------------------ main.lua

local data = {
  moves = moveDefs,
  type_chart = { types = {
    NORMAL = { category = "physical" }, FIGHTING = { category = "physical" },
    FIRE = { category = "special" }, DARK = { category = "special" } } },
  pokemon = {
    PIDGEOTTO = { baseStats = { hp = 63, attack = 60, defense = 55, speed = 71,
      specialAttack = 50, specialDefense = 50 } },
    CHARMELEON = { baseStats = { hp = 58, attack = 64, defense = 58, speed = 80,
      specialAttack = 80, specialDefense = 65 } },
  },
}
local save = { player = { badges = {}, kantoBadges = {} }, party = {} }

local requests, setCalls = {}, {}
local fakeAi = { LEVELS = { SHARP = "sharp" }, request = function(fn) requests[#requests + 1] = fn end }
local fakeEvs = {
  set = function(mon, evs, first, d)
    setCalls[#setCalls + 1] = { mon = mon, first = first, data = d }
    mon.statExp = evs
    mon.stats = { hp = 99 }
    mon.maxHp = 99
    if mon.hp == nil then mon.hp = 99 end
  end,
}
local fakeSplit = { enabled = function() return true end,
  categoryOf = function(id) if id == "BITE" then return "physical" end return nil end }

local mod = FakeMod.new({ gleaming_ai = fakeAi, gleaming_evs = fakeEvs })
dofile("mods/gleaming_difficulty/main.lua")(mod)
local rows = mod.options.rows()
check(#rows == 1 and rows[1].key == "difficulty" and rows[1].label == "DIFFICULTY", "one option row, DIFFICULTY")
local labels = {}
for _, c in ipairs(rows[1].choices or {}) do labels[#labels + 1] = c[1] .. "=" .. c[2] end
eq(table.concat(labels, ","), "NORMAL=normal,HARD=hard,ULTRA=ultra", "its choices")
eq(mod.exports.difficulty(), "normal", "NORMAL by default")
eq(#requests, 1, "SHARP asked from gleaming_ai once")
eq(requests[1]({}), nil, "Normal asks for nothing")
mod.options:set("difficulty", "hard")
eq(requests[1]({}), "sharp", "Hard asks for SHARP")
mod.options:set("difficulty", "ultra")
eq(requests[1]({}), "sharp", "Ultra asks for SHARP")
mod.events:emit("game.ready", { game = { data = data, save = save } })
eq(#requests, 1, "and not again when the game is ready")

local function mon(species, level, moves)
  local list = {}
  for i, id in ipairs(moves) do list[i] = { id = id, pp = 10, maxPp = 10 } end
  return { species = species, level = level, moves = list, hp = 30,
    dvs = { attack = 9, defense = 8, speed = 8, special = 8, hp = 8 },
    statExp = { hp = 0, attack = 0, defense = 0, speed = 0, special = 0 } }
end
-- Member ids with no written team (src/teams/: tests/teams_*_test.lua), so
-- these checks see PR 1's spread rule alone.
local function battle(classId, memberId, party)
  return mod.hooks:call("trainer.party", function(_, _, p) return p end, classId, memberId, party)
end

mod.options:set("difficulty", "normal")
setCalls = {}
local team = battle("FALKNER", "FALKNER0", { mon("PIDGEOTTO", 9, { "TACKLE", "GROWL" }) })
eq(#setCalls, 0, "Normal: a boss is left as Crystal built it")
eq(team[1].dvs.defense, 8, "its DVs too")

mod.options:set("difficulty", "hard")
team = battle("FALKNER", "FALKNER0", { mon("PIDGEOTTO", 9, { "TACKLE", "GROWL" }) })
eq(#setCalls, 1, "Hard: the boss's Pokemon is trained")
eq(spreadText(team[1].statExp), "84/84/2/0/0/0", "no badge: a third (a slow Pidgeotto: 252 Attack, 252 HP, 6 Defense)")
eq(team[1].dvs.defense, 10, "and a third of the DVs")
eq(team[1].hp, 99, "at full health with its new stats")
eq(team[1].gleamingDifficulty, "hard", "marked with the difficulty")
check(setCalls[1].data == data, "gleaming_evs is handed the game's data")

save.player.badges = { ZEPHYR = true, HIVE = true, PLAIN = true }
setCalls = {}
team = battle("BUGSY", "BUGSY0", { mon("CHARMELEON", 20, { "EMBER", "FLAMETHROWER", "TACKLE" }) })
eq(spreadText(team[1].statExp), "6/0/0/252/252/0", "three badges on Hard: the whole spread, Sp. Atk and Speed")
eq(table.concat(setCalls[1].first, ","), "specialAttack,speed,hp", "with its order for gleaming_evs' legal cut")
eq(team[1].dvs.speed .. "/" .. team[1].dvs.attack, "15/9", "DVs: Speed 15, Attack 9")

setCalls = {}
battle("YOUNGSTER", "JOEY1", { mon("PIDGEOTTO", 9, { "TACKLE" }) })
eq(#setCalls, 0, "Hard: an ordinary trainer is not trained (PR 2's)")
battle("RIVAL1", "RIVAL1_1_CHIKORITA", { mon("PIDGEOTTO", 5, { "TACKLE" }) })
eq(#setCalls, 0, "the rival's first battle is left alone")
battle("FALKNER", 3, { mon("PIDGEOTTO", 9, { "TACKLE" }) })
eq(#setCalls, 0, "a Battle Tower team is left alone")
do
  local egg = mon("PIDGEOTTO", 5, { "TACKLE" })
  egg.isEgg = true
  battle("FALKNER", "FALKNER0", { egg })
  eq(#setCalls, 0, "an egg is not trained")
end

save.player.badges = {}
mod.options:set("difficulty", "ultra")
setCalls = {}
team = battle("RIVAL2", "RIVAL2_0_CHIKORITA",
  { mon("PIDGEOTTO", 30, { "TACKLE" }), mon("CHARMELEON", 30, { "EMBER" }) })
eq(#setCalls, 2, "Ultra: every Pokemon of the team")
eq(total(team[1].statExp), 510, "the whole spread with no badge")

-- Further out than a level-scaling hook at the default priority: the team
-- is trained at its raised level.
do
  local seen
  mod.hooks:wrap("trainer.party", function(nextFn, c, m, p)
    p = nextFn(c, m, p)
    for _, x in ipairs(p) do x.level = 40 end
    return p
  end, 0)
  local evsSet = fakeEvs.set
  fakeEvs.set = function(m, ...) seen = m.level return evsSet(m, ...) end
  battle("FALKNER", "FALKNER0", { mon("PIDGEOTTO", 9, { "TACKLE" }) })
  eq(seen, 40, "trained after gleaming_scaling's raise")
  fakeEvs.set = evsSet
end

-- gleaming_split's categories, when installed and on.
do
  local m2 = FakeMod.new({ gleaming_ai = fakeAi, gleaming_evs = fakeEvs, gleaming_split = fakeSplit })
  dofile("mods/gleaming_difficulty/main.lua")(m2)
  m2.events:emit("game.ready", { game = { data = data, save = save } })
  m2.options:set("difficulty", "ultra")
  local t = m2.hooks:call("trainer.party", function(_, _, p) return p end, "KAREN", "KAREN0",
    { mon("CHARMELEON", 45, { "BITE", "TACKLE", "EMBER" }) })
  eq(t[1].statExp.attack, 252, "with gleaming_split Bite is physical: Attack")
end

-- ULTRA (PR 5): gleaming_scaling is asked for BOSSES.  The extras
-- themselves are tests/teams_ultra_test.lua's and tools/boss_report.sh's.
do
  local asked = {}
  local fakeScaling = { request = function(fn) asked[#asked + 1] = fn end }
  local m4 = FakeMod.new({ gleaming_ai = fakeAi, gleaming_evs = fakeEvs, gleaming_scaling = fakeScaling })
  dofile("mods/gleaming_difficulty/main.lua")(m4)
  eq(#asked, 1, "gleaming_scaling asked once")
  eq(asked[1](), nil, "Normal asks it for nothing")
  m4.options:set("difficulty", "hard")
  eq(asked[1](), nil, "Hard asks it for nothing")
  m4.options:set("difficulty", "ultra")
  eq(asked[1](), "bosses", "Ultra asks it for BOSSES")
  m4.events:emit("game.ready", { game = { data = data, save = save } })
  eq(#asked, 1, "and not again when the game is ready")
  -- Without gleaming_scaling nothing is asked and nothing breaks.
  local m5 = FakeMod.new({ gleaming_ai = fakeAi, gleaming_evs = fakeEvs })
  dofile("mods/gleaming_difficulty/main.lua")(m5)
  m5.events:emit("game.ready", { game = { data = data, save = save } })
end

-- No gleaming_evs (it is a dependency, but never break a battle).
do
  local m3 = FakeMod.new({ gleaming_ai = fakeAi })
  dofile("mods/gleaming_difficulty/main.lua")(m3)
  m3.events:emit("game.ready", { game = { data = data, save = save } })
  m3.options:set("difficulty", "ultra")
  local t = m3.hooks:call("trainer.party", function(_, _, p) return p end, "FALKNER", "FALKNER0",
    { mon("PIDGEOTTO", 9, { "TACKLE" }) })
  eq(t[1].statExp.special, 0, "without gleaming_evs the team is Crystal's")
end

-- ------------------------------------------------------------ natures

-- The rule on its own.
do
  local function nat(side, spread) return table.concat({ Difficulty.natureFor(side, spread) }, ">") end
  eq(nat("attack", { attack = 252, hp = 252, defense = 6 }), "attack>specialAttack", "a slow attacker: Adamant")
  eq(nat("specialAttack", { specialAttack = 252, hp = 252 }), "specialAttack>attack", "a slow special one: Modest")
  eq(nat("attack", { attack = 252, speed = 252, hp = 6 }), "speed>specialAttack", "a fast attacker: Jolly")
  eq(nat("specialAttack", { specialAttack = 252, speed = 252 }), "speed>attack", "a fast special one: Timid")
  eq(nat("specialAttack", { hp = 252, defense = 252, specialAttack = 6 }), "defense>attack", "a wall: Bold")
  eq(nat("attack", { hp = 252, specialDefense = 252, attack = 6 }), "specialDefense>specialAttack",
    "a special wall that hits physically: Careful")
  eq(nat("attack", { hp = 252, attack = 252, specialDefense = 6 }), "attack>specialAttack",
    "252 HP and 252 Attack is an attacker, not a wall")
  eq(nat(nil, nil), "attack>specialAttack", "nothing known: Adamant")
  check(not Difficulty.naturesOn("hard", 2, "X1"), "two badges: no natures yet")
  check(Difficulty.naturesOn("hard", 0, "FALKNER1", true), "a boss: from the first battle")
  check(not Difficulty.naturesOn("ultra", 0, "RIVAL1_1_TOTODILE", true), "but never the rival's first")
  check(Difficulty.naturesOn("hard", 3, "X1") and Difficulty.naturesOn("ultra", 3, "X1"), "three badges: natures")
  check(not Difficulty.naturesOn("normal", 8, "X1"), "Normal: never")
  check(not Difficulty.naturesOn("ultra", 8, "RIVAL1_1_TOTODILE"), "the rival's first battle: never")
  check(not Difficulty.naturesOn("ultra", 8, 3), "the Battle Tower: never")
end

-- Through the hook, with a fake Gleaming Natures (the real pick table).
do
  local NAMES = {
    "Hardy", "Lonely", "Brave", "Adamant", "Naughty", "Bold", "Docile", "Relaxed", "Impish", "Lax",
    "Timid", "Hasty", "Serious", "Jolly", "Naive", "Modest", "Mild", "Quiet", "Bashful", "Rash",
    "Calm", "Gentle", "Sassy", "Careful", "Quirky" }
  local STATS = { "attack", "defense", "speed", "specialAttack", "specialDefense" }
  local AT = {}
  for i, k in ipairs(STATS) do AT[k] = i - 1 end
  local natSets = {}
  local fakeNatures = {
    hasNature = function(dvs) return type(dvs) == "table" and dvs.natUp ~= nil end,
    pick = function(up, down) return NAMES[AT[up] * 5 + AT[down] + 1] end,
    set = function(m, name, d)
      natSets[#natSets + 1] = { mon = m, data = d }
      m.dvs.natUp, m.nature = 0, name
      return name
    end,
  }
  local m6 = FakeMod.new({ gleaming_ai = fakeAi, gleaming_evs = fakeEvs, gleaming_natures = fakeNatures })
  dofile("mods/gleaming_difficulty/main.lua")(m6)
  local save6 = { player = { badges = { ZEPHYR = true, HIVE = true }, kantoBadges = {} }, party = {} }
  m6.events:emit("game.ready", { game = { data = data, save = save6 } })
  local function fight(c, id, p) return m6.hooks:call("trainer.party", function(_, _, x) return x end, c, id, p) end
  m6.options:set("difficulty", "hard")
  local t = fight("FALKNER", "FALKNER0", { mon("PIDGEOTTO", 9, { "TACKLE" }) })
  eq(t[1].nature, "Adamant", "a boss on Hard: a nature from the first battle")
  t = fight("YOUNGSTER", "JOEY1", { mon("PIDGEOTTO", 9, { "TACKLE" }) })
  eq(t[1].nature, nil, "an ordinary trainer, two badges: none yet")
  save6.player.badges.PLAIN = true
  t = fight("FALKNER", "FALKNER0", { mon("CHARMELEON", 30, { "EMBER", "FLAMETHROWER" }) })
  eq(t[1].nature, "Timid", "three badges: a fast special boss Pokemon is Timid")
  check(natSets[#natSets].data == data, "Gleaming Natures is handed the game's data")
  t = fight("YOUNGSTER", "JOEY1", { mon("PIDGEOTTO", 9, { "TACKLE" }) })
  eq(t[1].nature, "Adamant", "an ordinary trainer's slow attacker is Adamant")
  local own = mon("PIDGEOTTO", 30, { "TACKLE" })
  own.dvs.natUp, own.nature = 1, "Bold"
  t = fight("YOUNGSTER", "JOEY1", { own })
  eq(t[1].nature, "Bold", "a Pokemon given a nature already (a rival's) keeps it")
  t = fight("RIVAL1", "RIVAL1_1_CHIKORITA", { mon("PIDGEOTTO", 5, { "TACKLE" }) })
  eq(t[1].nature, nil, "the rival's first battle: none")
  m6.options:set("difficulty", "normal")
  t = fight("FALKNER", "FALKNER0", { mon("CHARMELEON", 30, { "EMBER" }) })
  eq(t[1].nature, nil, "Normal: none")
  m6.options:set("difficulty", "ultra")
  local egg = mon("PIDGEOTTO", 5, { "TACKLE" })
  egg.isEgg = true
  fight("FALKNER", "FALKNER0", { egg })
  eq(egg.nature, nil, "an Egg: none")
end

if failures > 0 then
  io.stderr:write(("%d of %d checks failed\n"):format(failures, checks))
  os.exit(1)
end
print(("difficulty_test: %d checks passed"):format(checks))
