-- Gleaming Difficulty PR 2 (docs/dev/ai-scaling-difficulty-plan.md):
-- ordinary trainers on HARD and ULTRA.  Evolving by level, company for
-- short teams, better sets, held items, and main.lua's hook sending a
-- non-boss team there.  Small fake game data; the real game's teams are
-- checked by tools/boss_report.sh --ordinary.
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = "./?.lua;" .. ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path
local FakeMod = dofile("mods/gleaming_difficulty/tests/FakeMod.lua")
local Trainers = require("mods.gleaming_difficulty.src.Trainers")
local Sets = require("mods.gleaming_difficulty.src.Sets")
local Items = require("mods.gleaming_difficulty.src.Items")
local Company = require("mods.gleaming_difficulty.src.Company")
local Evolve = require("mods.gleaming_difficulty.src.Evolve")
local Legal = require("mods.gleaming_difficulty.src.Legal")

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

-- ------------------------------------------------------------ fake data

local function species(types, base, levelMoves, tmhm, evolutions)
  local lm = {}
  for _, r in ipairs(levelMoves or {}) do lm[#lm + 1] = { level = r[1], move = r[2] } end
  return { types = types, levelMoves = lm, tmhm = tmhm or {}, evolutions = evolutions or {},
    baseStats = { hp = base[1], attack = base[2], defense = base[3], speed = base[4],
      specialAttack = base[5], specialDefense = base[6] } }
end
local data = {
  pokemon = {
    RATTATA = species({ "NORMAL" }, { 30, 56, 35, 72, 25, 35 },
      { { 1, "TACKLE" }, { 1, "TAIL_WHIP" }, { 7, "QUICK_ATTACK" }, { 13, "HYPER_FANG" } },
      { "DIG", "TOXIC", "SURF", "THUNDERBOLT" },
      { { method = "EVOLVE_LEVEL", level = 20, into = "RATICATE" } }),
    RATICATE = species({ "NORMAL" }, { 55, 81, 60, 97, 50, 70 }, { { 1, "TACKLE" }, { 1, "TAIL_WHIP" } },
      { "DIG", "TOXIC", "SURF", "THUNDERBOLT" }),
    ZUBAT = species({ "POISON", "FLYING" }, { 40, 45, 35, 55, 30, 40 },
      { { 1, "LEECH_LIFE" }, { 6, "SUPERSONIC" } }, {},
      { { method = "EVOLVE_LEVEL", level = 22, into = "GOLBAT" } }),
    GOLBAT = species({ "POISON", "FLYING" }, { 75, 80, 70, 90, 65, 75 }, { { 1, "LEECH_LIFE" } }),
    GEODUDE = species({ "ROCK", "GROUND" }, { 40, 80, 100, 20, 30, 30 },
      { { 1, "TACKLE" }, { 6, "DEFENSE_CURL" }, { 11, "ROCK_THROW" } }),
    PIKACHU = species({ "ELECTRIC" }, { 35, 55, 30, 90, 50, 40 },
      { { 1, "THUNDERSHOCK" }, { 6, "THUNDER_WAVE" } }),
    SHUCKLE = species({ "BUG", "ROCK" }, { 20, 10, 230, 5, 10, 230 }, { { 1, "WRAP" }, { 1, "WITHDRAW" } }),
    SNORLAX = species({ "NORMAL" }, { 160, 110, 65, 30, 65, 110 }, { { 1, "TACKLE" }, { 1, "REST" } }),
    MEOWTH = species({ "NORMAL" }, { 40, 45, 35, 90, 40, 40 }, { { 1, "SCRATCH" } }),
    EKANS = species({ "POISON" }, { 35, 60, 44, 55, 40, 54 }, { { 1, "WRAP" }, { 9, "POISON_STING" } }),
    MAGIKARP = species({ "WATER" }, { 20, 10, 55, 80, 15, 20 }, { { 1, "SPLASH" } }),
    UMBREON = species({ "DARK" }, { 95, 65, 110, 65, 60, 130 }, { { 1, "TACKLE" } }),
    SUICUNE = species({ "WATER" }, { 100, 75, 115, 85, 90, 115 }, { { 1, "BITE" } }),
  },
  moves = {
    TACKLE = { type = "NORMAL", power = 35, accuracy = 95, pp = 35, effect = "EFFECT_NORMAL_HIT" },
    SCRATCH = { type = "NORMAL", power = 40, accuracy = 100, pp = 35, effect = "EFFECT_NORMAL_HIT" },
    TAIL_WHIP = { type = "NORMAL", power = 0, accuracy = 100, pp = 30, effect = "EFFECT_DEFENSE_DOWN" },
    QUICK_ATTACK = { type = "NORMAL", power = 40, accuracy = 100, pp = 30, effect = "EFFECT_PRIORITY_HIT" },
    HYPER_FANG = { type = "NORMAL", power = 80, accuracy = 90, pp = 15, effect = "EFFECT_FLINCH_HIT" },
    DIG = { type = "GROUND", power = 60, accuracy = 100, pp = 10, effect = "EFFECT_FLY" },
    TOXIC = { type = "POISON", power = 0, accuracy = 85, pp = 10, effect = "EFFECT_TOXIC" },
    SURF = { type = "WATER", power = 95, accuracy = 100, pp = 15, effect = "EFFECT_NORMAL_HIT" },
    THUNDERBOLT = { type = "ELECTRIC", power = 95, accuracy = 100, pp = 15, effect = "EFFECT_PARALYZE_HIT" },
    LEECH_LIFE = { type = "BUG", power = 20, accuracy = 100, pp = 15, effect = "EFFECT_LEECH_HIT" },
    SUPERSONIC = { type = "NORMAL", power = 0, accuracy = 55, pp = 20, effect = "EFFECT_CONFUSE" },
    DEFENSE_CURL = { type = "NORMAL", power = 0, accuracy = 100, pp = 40, effect = "EFFECT_DEFENSE_CURL" },
    ROCK_THROW = { type = "ROCK", power = 50, accuracy = 90, pp = 15, effect = "EFFECT_NORMAL_HIT" },
    THUNDERSHOCK = { type = "ELECTRIC", power = 40, accuracy = 100, pp = 30, effect = "EFFECT_PARALYZE_HIT" },
    THUNDER_WAVE = { type = "ELECTRIC", power = 0, accuracy = 100, pp = 20, effect = "EFFECT_PARALYZE" },
    WRAP = { type = "NORMAL", power = 15, accuracy = 85, pp = 20, effect = "EFFECT_TRAP_TARGET" },
    WITHDRAW = { type = "WATER", power = 0, accuracy = 100, pp = 40, effect = "EFFECT_DEFENSE_UP" },
    REST = { type = "PSYCHIC_TYPE", power = 0, accuracy = 100, pp = 10, effect = "EFFECT_HEAL" },
    POISON_STING = { type = "POISON", power = 15, accuracy = 100, pp = 35, effect = "EFFECT_POISON_HIT" },
    SPLASH = { type = "NORMAL", power = 0, accuracy = 100, pp = 40, effect = "EFFECT_SPLASH" },
    BITE = { type = "DARK", power = 60, accuracy = 100, pp = 25, effect = "EFFECT_FLINCH_HIT" },
  },
  items = { BERRY = {}, GOLD_BERRY = {}, MIRACLEBERRY = {}, MINT_BERRY = {}, LEFTOVERS = {}, PINK_BOW = {},
    SOFT_SAND = {}, MAGNET = {}, LIGHT_BALL = {}, POISON_BARB = {}, HARD_STONE = {}, QUICK_CLAW = {},
    SILVERPOWDER = {}, KINGS_ROCK = {} },
  trainers = { classes = {
    YOUNGSTER = { trainers = {
      { id = "JOEY1", party = { { species = "RATTATA", level = 16 } } },
      { id = "MIKEY", party = { { species = "RATTATA", level = 22 }, { species = "ZUBAT", level = 18 },
        { species = "GEODUDE", level = 18 } } },
      { id = "GIVEN", party = { { species = "RATTATA", level = 16, moves = { "TACKLE", "TAIL_WHIP" } } } },
    } },
    GRUNTM = { trainers = { { id = "GRUNTM_1", party = { { species = "EKANS", level = 14 } } } } },
    KIMONO_GIRL = { trainers = { { id = "ZUKI", party = { { species = "UMBREON", level = 17 } } } } },
  } },
  gen2Encounters = {
    grass = { ROUTE_32 = { slots = { MORN = { { species = "MEOWTH", level = 10 }, { species = "SUICUNE", level = 40 } },
      DAY = { { species = "ZUBAT", level = 10 } }, NITE = {} } } },
    water = { ROUTE_32 = { slots = { { species = "MAGIKARP", level = 10 } } } },
  },
}
local categories = { NORMAL = "physical", GROUND = "physical", POISON = "physical", BUG = "physical",
  ROCK = "physical", FLYING = "physical", WATER = "special", ELECTRIC = "special", DARK = "special",
  PSYCHIC_TYPE = "special" }
local function categoryOf(_, def) return categories[def.type] end

local function mon(sp, level, moves, item)
  local list = {}
  for i, id in ipairs(moves or {}) do list[i] = { id = id, pp = 10, maxPp = 10 } end
  return { species = sp, level = level, moves = list, item = item,
    dvs = { attack = 9, defense = 8, speed = 8, special = 8 } }
end
local function ids(m)
  local out = {}
  for _, x in ipairs(m.moves or {}) do out[#out + 1] = x.id end
  return table.concat(out, ",")
end
local function has(list, id)
  for _, x in ipairs(list) do if x == id then return true end end
  return false
end
local function env(over)
  local e = {
    difficulty = "hard", badges = 1, data = data, mapId = "ROUTE_32", categoryOf = categoryOf,
    newMon = function(sp, level)
      local m = mon(sp, level)
      local def = data.pokemon[sp]
      for _, r in ipairs(def.levelMoves) do if r.level <= level then m.moves[#m.moves + 1] = { id = r.move } end end
      return m
    end,
    rebuild = function(m, sp, level, keep)
      m.species, m.level = sp, level
      if not keep then m.moves = {} end
    end,
  }
  for k, v in pairs(over or {}) do e[k] = v end
  return e
end

-- ------------------------------------------------------------ the gate

check(not Trainers.applies("YOUNGSTER", "JOEY1", "normal", 8), "Normal: Crystal's teams")
check(not Trainers.applies("FALKNER", "FALKNER1", "hard", 8), "a boss is not an ordinary trainer")
check(not Trainers.applies("YOUNGSTER", "JOEY1", "hard", 0), "no badge yet: Crystal's teams")
check(Trainers.applies("YOUNGSTER", "JOEY1", "hard", 1), "one badge on Hard: the rules")
check(Trainers.applies("YOUNGSTER", "JOEY1", "ultra", 1), "and on Ultra")
check(not Trainers.applies("YOUNGSTER", 4, "hard", 8), "the Battle Tower (a numbered member) is left alone")
eq(Trainers.team("YOUNGSTER", "NOBODY", { mon("RATTATA", 16) }, env()), nil, "a member with no roster row: nothing")

-- ------------------------------------------------------------ evolving

eq(Evolve.evolve(data.pokemon, "RATTATA", 20, {}), "RATICATE", "a Rattata at 20 is a Raticate")
eq(Evolve.evolve(data.pokemon, "RATTATA", 19, {}), "RATTATA", "at 19 it is not")
eq(Evolve.evolve(data.pokemon, "RATTATA", 30, { item = "EVERSTONE" }), "RATTATA", "never with an Everstone")
eq(Evolve.base(data.pokemon, "GOLBAT"), "ZUBAT", "Golbat's first stage is Zubat")

-- ------------------------------------------------------------ sets

do
  local m = mon("RATTATA", 16, { "TACKLE", "TAIL_WHIP", "QUICK_ATTACK", "HYPER_FANG" })
  local set = Sets.build(m, { pokemon = data.pokemon, moves = data.moves, Legal = Legal, badges = 1,
    categoryOf = categoryOf })
  eq(set[1], "HYPER_FANG", "a move it knew keeps its place whatever the stage cap")
  check(not has(set, "DIG"), "one badge: no TM yet")
  local fresh = mon("RATTATA", 16, { "TACKLE" })
  set = Sets.build(fresh, { pokemon = data.pokemon, moves = data.moves, Legal = Legal, badges = 1,
    categoryOf = categoryOf })
  check(not has(set, "HYPER_FANG"), "a new move over the stage cap (80 with one badge) is not handed out")
  set = Sets.build(fresh, { pokemon = data.pokemon, moves = data.moves, Legal = Legal, badges = 3,
    categoryOf = categoryOf })
  eq(set[1], "HYPER_FANG", "with three badges (cap 80) it is, as the best attack")
  eq(set[2], "DIG", "then the best attack of another type: one TM (two badges or more)")
  check(not has(set, "TOXIC"), "never a TM that is not an attack")
  check(not has(set, "SURF"), "never an HM move")
  check(not has(set, "THUNDERBOLT"), "and the cap holds for TMs")
  set = Sets.build(fresh, { pokemon = data.pokemon, moves = data.moves, Legal = Legal, badges = 8,
    categoryOf = categoryOf })
  local tms = 0
  for _, id in ipairs(set) do if id == "DIG" or id == "THUNDERBOLT" then tms = tms + 1 end end
  eq(tms, 1, "eight badges: still one TM at most")
  check(#set <= 4, "four moves at most")
end
do
  local m = mon("PIKACHU", 12, { "THUNDERSHOCK" })
  local set = Sets.build(m, { pokemon = data.pokemon, moves = data.moves, Legal = Legal, badges = 1,
    categoryOf = categoryOf })
  check(has(set, "THUNDER_WAVE"), "a status move from the list (Thunder Wave)")
end
do
  data.pokemon.GASTLY = species({ "GHOST", "POISON" }, { 30, 35, 30, 80, 100, 35 },
    { { 1, "LICK" }, { 1, "HYPNOSIS" }, { 8, "SPITE" }, { 13, "MEAN_LOOK" }, { 16, "CURSE" } })
  data.moves.LICK = { type = "GHOST", power = 20, accuracy = 100, pp = 30, effect = "EFFECT_PARALYZE_HIT" }
  data.moves.HYPNOSIS = { type = "PSYCHIC_TYPE", power = 0, accuracy = 60, pp = 20, effect = "EFFECT_SLEEP" }
  data.moves.SPITE = { type = "GHOST", power = 0, accuracy = 100, pp = 10, effect = "EFFECT_SPITE" }
  data.moves.MEAN_LOOK = { type = "NORMAL", power = 0, accuracy = 100, pp = 5, effect = "EFFECT_MEAN_LOOK" }
  data.moves.CURSE = { type = "CURSE_TYPE", power = 0, accuracy = 100, pp = 10, effect = "EFFECT_CURSE" }
  local m = mon("GASTLY", 16, { "LICK", "SPITE", "MEAN_LOOK", "CURSE" })
  local set = Sets.build(m, { pokemon = data.pokemon, moves = data.moves, Legal = Legal, badges = 1,
    categoryOf = categoryOf })
  eq(table.concat(set, ","), "LICK,HYPNOSIS,CURSE,SPITE",
    "Gastly: Hypnosis from the list, then its Curse before Spite and Mean Look")
end
eq(Sets.worth("SPLASH", data.moves.SPLASH, {}), 0, "Splash is not an attack")
check(Sets.worth("TACKLE", data.moves.TACKLE, { types = { "NORMAL" } })
  > Sets.worth("TACKLE", data.moves.TACKLE, { types = { "WATER" } }), "its own type counts more")

-- ------------------------------------------------------------ items

do
  local function pick(m, badges, extra)
    local ctx = { badges = badges, hash = 1, best = "NORMAL", exists = function(id) return data.items[id] ~= nil end }
    for k, v in pairs(extra or {}) do ctx[k] = v end
    return Items.pick(m, ctx)
  end
  eq(pick(mon("SNORLAX", 30, { "REST" }), 4), "MINT_BERRY", "Rest: a Mint Berry")
  eq(pick(mon("PIKACHU", 30, { "THUNDERSHOCK" }), 4), "LIGHT_BALL", "Pikachu with four badges: Light Ball")
  check(pick(mon("PIKACHU", 30, { "THUNDERSHOCK" }), 3) ~= "LIGHT_BALL", "not before")
  eq(pick(mon("SHUCKLE", 30, { "WRAP" }), 4, { wall = true }), "LEFTOVERS", "a wall: Leftovers")
  check(pick(mon("SHUCKLE", 30, { "WRAP" }), 4, { wall = true, leftoversTaken = true }) ~= "LEFTOVERS",
    "once a team")
  eq(pick(mon("RATTATA", 16, { "TACKLE" }), 1, { hash = 1 }), "PINK_BOW", "two in three: its type's booster")
  eq(pick(mon("RATTATA", 16, { "TACKLE" }), 1, { hash = 3 }), "BERRY", "one in three: a Berry")
  eq(pick(mon("RATTATA", 16, { "TACKLE" }), 4, { hash = 3 }), "GOLD_BERRY", "a Gold Berry from four badges")
  eq(pick(mon("RATTATA", 16, { "TACKLE" }), 0), nil, "no badge: nothing")
  for h = 0, 30 do
    for _, b in ipairs({ 1, 4, 8, 16 }) do
      local item = pick(mon("RATTATA", 40, { "TACKLE" }), b, { hash = h })
      check(not Items.LUCK[item or ""], "never a luck item (%s)", tostring(item))
    end
  end
end

-- ------------------------------------------------------------ company

eq(Company.count(1, "hard"), 1, "Hard: one more for a lone Pokemon")
eq(Company.count(1, "ultra"), 2, "Ultra: up to three")
eq(Company.count(2, "ultra"), 1, "a pair gets one")
eq(Company.count(3, "ultra"), 0, "three is enough")
check(not Company.picked("KIMONO_GIRL", "ZUKI", "ultra"), "never a Kimono Girl")
do
  local n, picked = 0, 0
  for i = 1, 300 do
    n = n + 1
    if Company.picked("YOUNGSTER", "T" .. i, "hard") then picked = picked + 1 end
  end
  check(picked > 70 and picked < 130, "Hard: about a third of the short teams (%d of %d)", picked, n)
  eq(Company.picked("YOUNGSTER", "T7", "hard"), Company.picked("YOUNGSTER", "T7", "hard"), "always the same ones")
end
do
  local party = { mon("RATTATA", 16) }
  local added = Company.team("YOUNGSTER", "JOEY1", party, { difficulty = "ultra", pokemon = data.pokemon,
    encounters = data.gen2Encounters, mapId = "ROUTE_32", trainers = data.trainers, Evolve = Evolve,
    newMon = function(sp, level) return mon(sp, level) end })
  eq(added, 2, "Ultra: a lone Rattata gets two")
  eq(party[3].species, "RATTATA", "the trainer's own goes last")
  eq(party[1].level, 16, "at the team's lowest level")
  for i = 1, 2 do
    check(has({ "MEOWTH", "ZUBAT", "MAGIKARP" }, party[i].species), "from the map's table (%s)", party[i].species)
    check(party[i].species ~= "SUICUNE", "never a legendary")
  end
  check(party[1].species ~= party[2].species, "two different species")
end
do
  local party = { mon("RATTATA", 25) }
  Company.team("YOUNGSTER", "JOEY1", party, { difficulty = "ultra", pokemon = data.pokemon,
    encounters = data.gen2Encounters, mapId = "ROUTE_32", trainers = data.trainers, Evolve = Evolve,
    newMon = function(sp, level) return mon(sp, level) end })
  for i = 1, 2 do
    check(party[i].species ~= "ZUBAT", "a Zubat at 25 comes as a Golbat")
  end
end
do
  local party = { mon("RATTATA", 16) }
  Company.team("GRUNTM", "GRUNTM_1", party, { difficulty = "ultra", pokemon = data.pokemon,
    encounters = data.gen2Encounters, mapId = "ROUTE_32", trainers = data.trainers, Evolve = Evolve,
    newMon = function(sp, level) return mon(sp, level) end })
  eq(party[1].species, "EKANS", "a grunt takes Team Rocket's species")
end
do
  local party = { mon("GEODUDE", 20), mon("GEODUDE", 21) }
  local pool = Company.team("HIKER", "H1", party, { difficulty = "ultra", pokemon = data.pokemon,
    encounters = data.gen2Encounters, mapId = "GYM", trainers = data.trainers, Evolve = Evolve,
    newMon = function(sp, level) return mon(sp, level) end })
  eq(pool, 0, "a map with no table and no wild species of the team's type: none")
end

-- ------------------------------------------------------------ the pass

do
  local party = { mon("RATTATA", 22, { "TACKLE" }), mon("ZUBAT", 18, { "LEECH_LIFE" }),
    mon("GEODUDE", 18, { "TACKLE" }) }
  local done = Trainers.team("YOUNGSTER", "MIKEY", party, env({ badges = 3 }))
  eq(party[1].species, "RATICATE", "a Rattata at 22 fights as a Raticate")
  eq(party[2].species, "ZUBAT", "a Zubat at 18 is still a Zubat")
  eq(done.evolved, 1, "one evolved")
  eq(#party, 3, "three Pokemon: no company")
  for _, m in ipairs(party) do
    check(m.item ~= nil, "%s holds an item", m.species)
    eq(m.gleamingDifficulty, "hard", m.species .. " is marked")
  end
  check(ids(party[3]):find("ROCK_THROW"), "Geodude's set has Rock Throw (%s)", ids(party[3]))
end
do
  local party = { mon("RATTATA", 16, { "TACKLE", "TAIL_WHIP" }) }
  Trainers.team("YOUNGSTER", "GIVEN", party, env({ badges = 3 }))
  eq(ids(party[#party]), "TACKLE,TAIL_WHIP", "a row given moves keeps them")
end
do
  local party = { mon("RATTATA", 16, { "TACKLE" }, "BERRY") }
  Trainers.team("YOUNGSTER", "JOEY1", party, env({ badges = 3, difficulty = "ultra" }))
  eq(party[#party].item, "BERRY", "a row's own item stays")
  eq(#party, 3, "Ultra: the lone Rattata has company")
end
do
  local party = { mon("UMBREON", 17, { "TACKLE" }) }
  Trainers.team("KIMONO_GIRL", "ZUKI", party, env({ badges = 3, difficulty = "ultra" }))
  eq(#party, 1, "a Kimono Girl keeps her one Pokemon")
end
do
  local a, b = { mon("RATTATA", 16, { "TACKLE" }) }, { mon("RATTATA", 16, { "TACKLE" }) }
  Trainers.team("YOUNGSTER", "JOEY1", a, env({ badges = 3, difficulty = "ultra" }))
  Trainers.team("YOUNGSTER", "JOEY1", b, env({ badges = 3, difficulty = "ultra" }))
  local same = #a == #b
  for i = 1, #a do
    same = same and a[i].species == b[i].species and a[i].item == b[i].item and ids(a[i]) == ids(b[i])
  end
  check(same, "the same trainer gets the same team every time")
end

-- ------------------------------------------------------------ EVs

do
  local Difficulty = require("mods.gleaming_difficulty.src.Difficulty")
  local function share(d, b) return Difficulty.ordinaryShare(d, b) end
  eq(share("normal", 8), 0, "Normal: no EVs")
  eq(share("hard", 0), 0, "Hard, no badge: none")
  eq(share("hard", 1), 1, "Hard, 1 badge: a third")
  eq(share("hard", 3), 1, "Hard, 3 badges: a third")
  eq(share("hard", 4), 2, "Hard, 4 badges: two thirds")
  eq(share("hard", 5), 2, "Hard, 5 badges: two thirds")
  eq(share("hard", 6), 3, "Hard, 6 badges: all of it")
  eq(share("hard", 16), 3, "Hard, 16 badges: all of it")
  eq(share("ultra", 1), 3, "Ultra, 1 badge: all of it")
  eq(share("ultra", 0), 0, "Ultra, no badge: Crystal's")

  local function spreadAt(badges, difficulty)
    local got = {}
    local party = { mon("RATTATA", 16, { "TACKLE" }), mon("GEODUDE", 18, { "TACKLE" }) }
    local done = Trainers.team("YOUNGSTER", "MIKEY", party, env({ badges = badges, difficulty = difficulty,
      setEvs = function(m, evs) got[#got + 1] = evs; m.statExp = evs end }))
    return got, done, party
  end
  local function total(evs)
    local n = 0
    for _, v in pairs(evs) do n = n + v end
    return n
  end
  local got, done, party = spreadAt(2, "hard")
  eq(done.trained, #party, "Hard: every Pokemon of the team (company too) trained")
  eq(#got, #party, "setEvs once each")
  eq(total(got[1]), 84 + 84 + 2, "2 badges: a third of 510")
  got = spreadAt(4, "hard")
  eq(total(got[1]), 168 + 168 + 4, "4 badges: two thirds")
  got = spreadAt(6, "hard")
  eq(total(got[1]), 510, "6 badges: 510")
  for _, evs in ipairs(got) do
    for k, v in pairs(evs) do check(v <= 252, "%s %d <= 252", k, v) end
  end
  got = spreadAt(1, "ultra")
  eq(total(got[1]), 510, "Ultra: 510 from the first badge")
  local party = { mon("RATTATA", 16, { "TACKLE" }) }
  done = Trainers.team("YOUNGSTER", "MIKEY", party, env({ badges = 8 }))
  eq(done.trained, 0, "without Gleaming EVs: no EVs, nothing breaks")
end

-- ------------------------------------------------------------ main.lua

do
  local fakeAi = { LEVELS = { SHARP = "sharp" }, request = function() end }
  local evsSet = 0
  local fakeEvs = { set = function() evsSet = evsSet + 1 end }
  local mod = FakeMod.new({ gleaming_ai = fakeAi, gleaming_evs = fakeEvs })
  dofile("mods/gleaming_difficulty/main.lua")(mod)
  local save = { player = { badges = { ZEPHYR = true, HIVE = true, PLAIN = true } } }
  mod.events:emit("game.ready", { game = { data = data, save = save, world = { map = { id = "ROUTE_32" } } } })
  local function battle(classId, memberId, party)
    return mod.hooks:call("trainer.party", function(_, _, p) return p end, classId, memberId, party)
  end
  local function team() return { mon("ZUBAT", 18, { "LEECH_LIFE" }), mon("GEODUDE", 18, { "TACKLE" }),
    mon("GEODUDE", 18, { "TACKLE" }) } end
  local t = battle("YOUNGSTER", "MIKEY", team())
  eq(t[1].item, nil, "Normal: an ordinary trainer's team is Crystal's")
  mod.options:set("difficulty", "hard")
  t = battle("YOUNGSTER", "MIKEY", team())
  check(t[1].item ~= nil and t[1].gleamingDifficulty == "hard", "Hard: the hook gives it the ordinary rules")
  check(t[1].stats ~= nil or t[1].maxHp ~= nil, "and its stats are worked out again")
  check(evsSet >= #t, "Hard: the hook gives the ordinary team EVs through Gleaming EVs (%d)", evsSet)
  check(mod.exports.Trainers == Trainers, "exports.Trainers")
end

if failures > 0 then
  io.stderr:write(("%d of %d checks failed\n"):format(failures, checks))
  os.exit(1)
end
print(("trainers_test: %d checks passed"):format(checks))
