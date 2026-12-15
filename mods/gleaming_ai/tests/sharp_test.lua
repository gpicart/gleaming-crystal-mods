-- SHARP (src/Value.lua, src/Sharp.lua and SHARP's switches in
-- src/Switches.lua: PR 4) on gen1recomp's real Crystal battle engine with
-- the mod loaded through the real loader.  No ROM: the moves, species and
-- types are typed here, with the effects Crystal gives them.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Json = require("src.link.Json")
local Battle = require("src.battle.gen2.Battle")
local Mon = require("src.battle.gen2.Mon")
local Works = require("mods.gleaming_ai.src.Works")
local Switches = require("mods.gleaming_ai.src.Switches")
local Record = require("mods.gleaming_ai.src.Record")
local Value = require("mods.gleaming_ai.src.Value")
local Sharp = require("mods.gleaming_ai.src.Sharp")

local MOD = "mods/gleaming_ai"

local manifest
do
  local f = assert(io.open(ENGINE .. "/tools/rom_manifest_crystal.json", "r"))
  manifest = Json.decode(f:read("*a"))
  f:close()
end
local crystalMoves = {}
for i, id in ipairs(manifest.constants.moveOrder) do crystalMoves[id] = i end

local function species(id, types, speed)
  return { id = id, index = 1, name = id, baseStats = {
    hp = 100, attack = 100, defense = 100, speed = speed or 100,
    specialAttack = 100, specialDefense = 100 }, types = types,
    catchRate = 45, baseExp = 100, growthRate = "GROWTH_MEDIUM_FAST",
    genderRatio = 127, levelMoves = {}, evolutions = {} }
end

local function gameData()
  local data = T.fixtures.fresh()
  data.moves = { generation = 2, source = "ROM:Moves" }
  local function move(id, type_, power, effect, accuracy)
    data.moves[id] = { id = id, index = crystalMoves[id] or 251, name = id, type = type_,
      power = power, accuracy = accuracy or 100, accuracyRaw = 255, pp = 20,
      effect = effect, effectChance = 0, effectChanceRaw = 0 }
  end
  move("TACKLE", "NORMAL", 35, "EFFECT_NORMAL_HIT")
  move("EMBER", "FIRE", 40, "EFFECT_BURN_HIT")
  move("EARTHQUAKE", "GROUND", 100, "EFFECT_EARTHQUAKE")
  move("LICK", "GHOST", 20, "EFFECT_PARALYZE_HIT")
  move("NIGHT_SHADE", "GHOST", 1, "EFFECT_LEVEL_DAMAGE")
  move("THUNDER_WAVE", "ELECTRIC", 0, "EFFECT_PARALYZE")
  move("POISONPOWDER", "POISON", 0, "EFFECT_POISON")
  move("SING", "NORMAL", 0, "EFFECT_SLEEP")
  move("SUPERSONIC", "NORMAL", 0, "EFFECT_CONFUSE")
  move("GROWL", "NORMAL", 0, "EFFECT_ATTACK_DOWN")
  move("HARDEN", "NORMAL", 0, "EFFECT_DEFENSE_UP")
  move("TELEPORT", "PSYCHIC_TYPE", 0, "EFFECT_TELEPORT")
  move("DISABLE", "NORMAL", 0, "EFFECT_DISABLE")
  move("SPITE", "GHOST", 0, "EFFECT_SPITE")
  move("FORESIGHT", "NORMAL", 0, "EFFECT_FORESIGHT")
  move("PSYCH_UP", "NORMAL", 0, "EFFECT_PSYCH_UP")
  move("FOCUS_ENERGY", "NORMAL", 0, "EFFECT_FOCUS_ENERGY")
  move("SNORE", "NORMAL", 40, "EFFECT_SNORE")
  move("SLEEP_TALK", "NORMAL", 0, "EFFECT_SLEEP_TALK")
  move("REFLECT", "PSYCHIC_TYPE", 0, "EFFECT_REFLECT")
  move("SAFEGUARD", "NORMAL", 0, "EFFECT_SAFEGUARD")
  move("BELLY_DRUM", "NORMAL", 0, "EFFECT_BELLY_DRUM")
  move("RECOVER", "NORMAL", 0, "EFFECT_HEAL")
  move("COUNTER", "FIGHTING", 1, "EFFECT_COUNTER")
  move("MIRROR_COAT", "PSYCHIC_TYPE", 1, "EFFECT_MIRROR_COAT")
  move("SPLASH", "NORMAL", 0, "EFFECT_SPLASH")
  move("LEECH_SEED", "GRASS", 0, "EFFECT_LEECH_SEED")
  move("SANDSTORM", "ROCK", 0, "EFFECT_SANDSTORM")
  move("DREAM_EATER", "PSYCHIC_TYPE", 100, "EFFECT_DREAM_EATER")
  move("DOUBLE_TEAM", "NORMAL", 0, "EFFECT_EVASION_UP")
  move("TOXIC", "POISON", 0, "EFFECT_TOXIC", 85)
  move("REST", "PSYCHIC_TYPE", 0, "EFFECT_HEAL")
  move("EXPLOSION", "NORMAL", 250, "EFFECT_SELFDESTRUCT")
  move("DESTINY_BOND", "GHOST", 0, "EFFECT_DESTINY_BOND")
  move("QUICK_ATTACK", "NORMAL", 40, "EFFECT_PRIORITY_HIT")
  move("TAKE_DOWN", "NORMAL", 90, "EFFECT_RECOIL_HIT", 85)
  move("HYPER_BEAM", "NORMAL", 150, "EFFECT_HYPER_BEAM", 90)
  move("DIG", "GROUND", 60, "EFFECT_FLY")
  move("DRAGON_RAGE", "DRAGON", 40, "EFFECT_STATIC_DAMAGE")
  move("SWORDS_DANCE", "NORMAL", 0, "EFFECT_ATTACK_UP_2")
  move("HAZE", "ICE", 0, "EFFECT_RESET_STATS")
  move("ROAR", "NORMAL", 0, "EFFECT_FORCE_SWITCH")
  move("AMNESIA", "PSYCHIC_TYPE", 0, "EFFECT_SP_DEF_UP_2")
  move("SCREECH", "NORMAL", 0, "EFFECT_DEFENSE_DOWN_2", 85)
  move("PROTECT", "NORMAL", 0, "EFFECT_PROTECT")
  move("SUCKER_PUNCH", "DARK", 80, "EFFECT_SUCKER_PUNCH")
  move("SPIKES", "GROUND", 0, "EFFECT_SPIKES")
  move("SUBSTITUTE", "NORMAL", 0, "EFFECT_SUBSTITUTE")
  for _, m in pairs(data.moves) do
    if type(m) == "table" then m.accuracyRaw = math.floor(m.accuracy * 255 / 100) end
  end
  data.pokemon = {
    growthRates = { GROWTH_MEDIUM_FAST = { numerator = 1, denominator = 1,
      squared = 0, linear = 0, constant = 0 } },
    PLAIN = species("PLAIN", { "NORMAL", "NORMAL" }),
    SLOW = species("SLOW", { "NORMAL", "NORMAL" }, 20),
    FAST = species("FAST", { "NORMAL", "NORMAL" }, 200),
    BIRD = species("BIRD", { "NORMAL", "FLYING" }),
    MUD = species("MUD", { "GROUND", "GROUND" }),
    SPOOK = species("SPOOK", { "GHOST", "GHOST" }),
    WEED = species("WEED", { "GRASS", "POISON" }),
    TANK = species("TANK", { "NORMAL", "NORMAL" }),
    SHELL = species("SHELL", { "WATER", "ROCK" }),
  }
  data.items = {}
  data.text = require("tests.fixture_data.gen2_rom_text_s7_a").text(
    require("tests.fixture_data.gen2_rom_text_s7_b").text(nil, "crystal"), "crystal")
  data.type_chart = { types = {}, matchups = {
    { attacker = "GROUND", defender = "FLYING", multiplier = 0 },
    { attacker = "ELECTRIC", defender = "GROUND", multiplier = 0 },
    { attacker = "GHOST", defender = "NORMAL", multiplier = 0 },
    { attacker = "NORMAL", defender = "GHOST", multiplier = 0 },
    { attacker = "FIGHTING", defender = "GHOST", multiplier = 0 },
    { attacker = "GROUND", defender = "GHOST", multiplier = 20 },
    { attacker = "FIRE", defender = "GRASS", multiplier = 20 },
    { attacker = "FIRE", defender = "WATER", multiplier = 5 },
    { attacker = "FIRE", defender = "ROCK", multiplier = 5 },
  }, battleRules = require("tests.gen2_battle_rules_fixture")() }
  for name, index in pairs(manifest.constants.types) do
    data.type_chart.types[name] = { index = index, name = name,
      category = index >= 20 and "special" or "physical" }
  end
  return data
end

local run = T.sdk.loadMods({ MOD }, { data = gameData(), generation = 2 })
local loaded = run.loader.mods.gleaming_ai
T.eq(loaded and loaded.state, "loaded", "the mod loads: "
  .. tostring(loaded and (loaded.failure or loaded.skipReason)))
T.eq(#run.errors, 0, "with no load error: " .. table.concat(run.errors, "; "))
local data = run.data

local function setLevel(level)
  run.loader.modOptions = run.loader.modOptions or {}
  run.loader.modOptions.gleaming_ai = run.loader.modOptions.gleaming_ai or {}
  run.loader.modOptions.gleaming_ai.trainerAi = level
end

local function newMon(id, moves, level)
  local mon = Mon.new(data, id, level or 50, { dvs = { attack = 15, defense = 15, speed = 15, special = 15 } })
  mon.moves = {}
  for _, m in ipairs(moves) do mon.moves[#mon.moves + 1] = { id = m, pp = 20, maxPp = 20 } end
  return mon
end

-- A trainer battle: `enemies` and `players` are { species, { moves } } rows.
-- `flags` is the class's AI word (0: Crystal picks at random).
local counter = 0
local function battle(enemies, players, flags, rolls)
  local party, foes = {}, {}
  for i, row in ipairs(players) do party[i] = newMon(row[1], row[2], row[3]) end
  for i, row in ipairs(enemies) do foes[i] = newMon(row[1], row[2], row[3]) end
  local queue = rolls or {}
  return Battle.new({ data = data, party = party,
    trainer = { class = 1, classId = "TEST", name = "TEST", party = foes, items = {},
      attributes = { 0, 0, 0, (flags or 0) % 256, math.floor((flags or 0) / 256), 0, 0, 0 } },
    random = function(n)
      local value = table.remove(queue, 1)
      if value == nil then counter = counter + 1 value = counter end
      return value % n
    end })
end


setLevel("sharp")

local function frac(mon, part) mon.hp = math.max(1, math.floor(mon.maxHp * part)) end
local function usable(b) return (Works.split(b, b.enemy)) end
-- The moves `b` would use over `n` battles built by `make`.
local function picks(make, n)
  local seen = {}
  for _ = 1, n or 30 do
    local b = make()
    local id = b:enemyMove()
    seen[id] = (seen[id] or 0) + 1
  end
  return seen
end
local function only(seen, id)
  for k in pairs(seen) do if k ~= id then return false end end
  return seen[id] ~= nil
end

-- No coin flips among attacks: the one worth the most, for a class that
-- picks at random too.
for _, flags in ipairs({ 0, 0x0001 + 0x0010 }) do
  local seen = picks(function()
    return battle({ { "PLAIN", { "TACKLE", "EARTHQUAKE" } } }, { { "PLAIN", { "TACKLE" } } }, flags)
  end)
  T.check(only(seen, "EARTHQUAKE"), ("flags %d: the strongest attack every time"):format(flags))
end

-- A set-up move that does not change the race is set aside: Harden
-- against Ember, a special hit (PR 3 left Harden three turns running);
-- against Tackle alone it holds three more hits, which pays, up to +2.
do
  -- Four moves shown: nothing assumed.
  local function make(shown)
    local b = battle({ { "PLAIN", { "HARDEN", "TACKLE" } } }, { { "PLAIN", { shown, "GROWL", "SING", "SPLASH" } } })
    Record.of(b).shown[b.player] = { [shown] = true, GROWL = true, SING = true, SPLASH = true }
    return b
  end
  local seen = picks(function() return make("EMBER") end)
  T.check(only(seen, "TACKLE"), "no Harden against Ember")
  local b = make("EMBER")
  T.eq(Value.verdict(b, Value.race(b, usable(b)), { id = "HARDEN" }, usable(b)), "no", "Harden's verdict")
  local t = make("TACKLE")
  T.eq(Value.verdict(t, Value.race(t, usable(t)), { id = "HARDEN" }, usable(t)), "yes", "Harden against Tackle")
  t.stages.enemy.defense = 2
  T.eq(Value.verdict(t, Value.race(t, usable(t)), { id = "HARDEN" }, usable(t)), "no", "not past +2")
  -- IMPROVED keeps Crystal's roll.
  setLevel("improved")
  local mixed = picks(function()
    return battle({ { "PLAIN", { "HARDEN", "TACKLE" } } }, { { "PLAIN", { "TACKLE" } } })
  end, 40)
  T.check(mixed.HARDEN and mixed.TACKLE, "IMPROVED still rolls between Harden and Tackle")
  setLevel("sharp")
end

-- A boost that changes the race by two hits is worth its turn: Swords
-- Dance on a Pokemon that takes a while to knock out; not past +2.
do
  local function make(level)
    -- Four moves shown: nothing assumed, Tackle is all the threat.
    local b = battle({ { "PLAIN", { "SWORDS_DANCE", "TACKLE" }, level } },
      { { "PLAIN", { "TACKLE", "GROWL", "SING", "HARDEN" } } })
    Record.of(b).shown[b.player] = { TACKLE = true, GROWL = true, SING = true, HARDEN = true }
    return b
  end
  local b = make(50)
  local v = Value.race(b, usable(b))
  T.check(v.eHits >= 4, "Tackle takes four hits or more: " .. tostring(v.eHits))
  T.eq(Value.verdict(b, v, { id = "SWORDS_DANCE" }, usable(b)), "yes", "Swords Dance pays")
  b.stages.enemy.attack = 2
  T.eq(Value.verdict(b, Value.race(b, usable(b)), { id = "SWORDS_DANCE" }, usable(b)), "no", "not past +2")
  -- Not when the player's hits take it out first.
  local frail = make(50)
  frac(frail.enemy, 0.1)
  T.eq(Value.verdict(frail, Value.race(frail, usable(frail)), { id = "SWORDS_DANCE" }, usable(frail)), "no",
    "not when it falls in two hits")
end

-- Sleep by the matchup: on a long race, not when two hits knock out.
do
  local b = battle({ { "PLAIN", { "SING", "TACKLE" } } }, { { "PLAIN", { "TACKLE" } } })
  T.eq(b:enemyMove(), "SING", "Sing when Tackle takes a while")
  local c = battle({ { "PLAIN", { "SING", "EARTHQUAKE" } } }, { { "PLAIN", { "TACKLE" } } })
  c.player.hp = math.floor(c.player.maxHp * 0.4)
  local v = Value.race(c, usable(c))
  T.check(v.eHits <= 2, "Earthquake knocks out in two: " .. tostring(v.eHits))
  if v.first then
    T.eq(Value.verdict(c, v, { id = "SING" }, usable(c)), "no", "no Sing when two hits do it")
  end
end

-- Recover only when it holds more of the player's hits than it costs.
do
  local b = battle({ { "PLAIN", { "RECOVER", "TACKLE" } } }, { { "PLAIN", { "EARTHQUAKE" } } })
  Record.of(b).shown[b.player] = { EARTHQUAKE = true }
  frac(b.enemy, 0.4)
  T.eq(Value.verdict(b, Value.race(b, usable(b)), { id = "RECOVER" }, usable(b)), "no",
    "Recover only trades with Earthquake")
  local c = battle({ { "PLAIN", { "RECOVER", "TACKLE" } } }, { { "PLAIN", { "TACKLE" } } })
  Record.of(c).shown[c.player] = { TACKLE = true }
  frac(c.enemy, 0.4)
  T.eq(Value.verdict(c, Value.race(c, usable(c)), { id = "RECOVER" }, usable(c)), "yes",
    "Recover against Tackle")
end

-- Protect not twice in a row; Focus Energy and Spite never while an
-- attack does damage.
do
  local b = battle({ { "PLAIN", { "PROTECT", "FOCUS_ENERGY", "SPITE", "TACKLE" } } }, { { "PLAIN", { "TACKLE" } } })
  local v = Value.race(b, usable(b))
  T.eq(Value.verdict(b, v, { id = "PROTECT" }, usable(b)), nil, "Protect is left to Crystal")
  b:volatile(b.enemy).protectCount = 1
  T.eq(Value.verdict(b, v, { id = "PROTECT" }, usable(b)), "no", "not twice in a row")
  T.eq(Value.verdict(b, v, { id = "FOCUS_ENERGY" }, usable(b)), "no", "no Focus Energy")
  T.eq(Value.verdict(b, v, { id = "SPITE" }, usable(b)), "no", "no Spite")
end

-- Losing the race to a set-up: Haze from +2, from +1 right after the
-- set-up move; nothing to answer at +1 otherwise.
do
  local function make()
    local b = battle({ { "PLAIN", { "HAZE", "TACKLE" } } }, { { "PLAIN", { "SWORDS_DANCE", "TACKLE" } } })
    return b
  end
  local b = make()
  T.eq(Value.losingRace(b), false, "no boost, no race")
  b.stages.player.attack = 2
  T.eq(Value.losingRace(b), true, "+2 Attack and Tackle takes more than two hits")
  T.eq(b:enemyMove(), "HAZE", "Haze at +2")
  local c = make()
  c.stages.player.attack = 1
  T.eq(Value.losingRace(c), false, "+1 alone")
  c:volatile(c.player).lastMove = "SWORDS_DANCE"
  T.eq(Value.losingRace(c), true, "+1 right after Swords Dance")
  T.eq(c:enemyMove(), "HAZE", "Haze right after Swords Dance")
  -- A sleep move slows it down first.
  local d = battle({ { "PLAIN", { "HAZE", "SING", "TACKLE" } } }, { { "PLAIN", { "SWORDS_DANCE", "TACKLE" } } })
  d.stages.player.attack = 2
  T.eq(d:enemyMove(), "SING", "Sing before Haze")
  -- Roar fails moving first in Crystal: only from behind, with a bench.
  local fast = battle({ { "FAST", { "ROAR", "TACKLE" } } },
    { { "PLAIN", { "SWORDS_DANCE", "TACKLE" } }, { "PLAIN", { "TACKLE" } } })
  fast.stages.player.attack = 2
  T.eq(Value.answer(fast, fast:moveDef("ROAR"), Value.race(fast, usable(fast))), nil, "no Roar moving first")
  local slow = battle({ { "SLOW", { "ROAR", "TACKLE" } } },
    { { "PLAIN", { "SWORDS_DANCE", "TACKLE" } }, { "PLAIN", { "TACKLE" } } })
  slow.stages.player.attack = 2
  T.eq(Value.answer(slow, slow:moveDef("ROAR"), Value.race(slow, usable(slow))), "roar", "Roar from behind")
end

-- Losing the race with no answer: a bench Pokemon that has one comes in;
-- not at a third of the HP or less, and not under PR 3's guards.
do
  local function make()
    local b = battle({ { "PLAIN", { "TACKLE" } }, { "PLAIN", { "HAZE", "TACKLE" } } },
      { { "PLAIN", { "SWORDS_DANCE", "TACKLE" }, 30 } }, 0x0001, { 255, 255, 255, 255, 255, 255 })
    Record.of(b).shown[b.player] = { SWORDS_DANCE = true, TACKLE = true }
    b.stages.player.attack = 2
    return b
  end
  local d = Switches.decide(make(), true)
  T.check(type(d) == "table" and d.kind == "switch" and d.index == 2, "the Haze user comes in")
  local i = Switches.decide(make(), false)
  T.check(not (type(i) == "table" and i.kind == "switch"), "IMPROVED leaves it to Crystal's roll")
  local low = make()
  frac(low.enemy, 0.3)
  local l = Switches.decide(low, true)
  T.check(not (type(l) == "table" and l.kind == "switch"), "at a third: it stays")
  local guarded = make()
  guarded.turn = 5
  Record.of(guarded).lastSwitch = { turn = 4, from = 2, to = 1 }
  local g = Switches.decide(guarded, true)
  T.check(not (type(g) == "table" and g.kind == "switch"), "switched in last turn: stays")
end

-- Crystal's switch needs a reason: an incoming Pokemon that keeps more
-- than half its HP.
do
  local b = battle({ { "PLAIN", { "TACKLE" } }, { "PLAIN", { "TACKLE" } }, { "SPOOK", { "LICK" } } },
    { { "PLAIN", { "TACKLE" } } })
  Record.of(b).shown[b.player] = { TACKLE = true }
  b.enemyParty[2].hp = 5
  T.eq(Sharp.reasonedTarget(b, 2), 3, "not the hurt one: the Ghost takes nothing")
  b.enemyParty[3].hp = 0
  T.eq(Sharp.reasonedTarget(b, 2), nil, "with none that passes, it stays")
end

-- Sucker Punch: set aside against a Pokemon that made it fail.
do
  local b = battle({ { "PLAIN", { "SUCKER_PUNCH", "TACKLE" } } }, { { "PLAIN", { "TACKLE" } } })
  local r = Record.of(b)
  Record.moveUsed({ battle = b, side = "enemy", user = b.enemy, moveId = "SUCKER_PUNCH",
    move = b:moveDef("SUCKER_PUNCH") })
  r.pending.event = { missed = true }
  Record.settle(r)
  T.eq(Record.baited(b, r), true, "a failed Sucker Punch is remembered")
  local choice = Sharp.decide(b, usable(b))
  T.check(choice == "TACKLE" or (type(choice) == "table" and #choice == 1 and choice[1].id == "TACKLE"),
    "Tackle, not Sucker Punch")
  local alone = battle({ { "PLAIN", { "SUCKER_PUNCH", "GROWL" } } }, { { "PLAIN", { "TACKLE" } } })
  Record.of(alone).baited[alone.player] = true
  local before = Sharp.stats.sharp.sucker
  Sharp.decide(alone, usable(alone))
  T.eq(Sharp.stats.sharp.sucker, before, "kept when it is the only attack")
end

-- Nothing SHARP reads changes the battle: stages and a bench Pokemon's
-- table are as they were.
do
  local b = battle({ { "PLAIN", { "SWORDS_DANCE", "TACKLE" } }, { "PLAIN", { "HAZE", "TACKLE" } } },
    { { "PLAIN", { "SWORDS_DANCE", "TACKLE" } } })
  b.stages.player.attack = 2
  local bench = b.enemyParty[2]
  Value.raceAnswer(b, bench)
  Value.race(b, usable(b))
  Value.verdict(b, Value.race(b, usable(b)), { id = "SWORDS_DANCE" }, usable(b))
  T.eq(b.stages.player.attack, 2, "the player's stages are put back")
  T.eq(b.stages.enemy.attack or 0, 0, "the trainer's stages are put back")
  T.eq(bench.volatile, nil, "no volatile on the bench Pokemon")
end

-- SHARP's item (docs/dev/boss-bags-plan.md, PR 2): the last Pokemon
-- standing may heal too; no heal when a shown move knocks it out from full.
do
  local Hits = require("mods.gleaming_ai.src.Hits")
  -- The ace (level 50) is down; the level 40 left is the last one.
  local function last(items)
    local b = battle({ { "PLAIN", { "TACKLE" }, 40 }, { "PLAIN", { "TACKLE" }, 50 } },
      { { "PLAIN", { "TACKLE" } } })
    b.enemyParty[2].hp = 0
    b.trainer.items = items or { "HYPER_POTION" }
    Record.of(b).shown[b.player] = { TACKLE = true }
    frac(b.enemy, 0.3)
    return b
  end
  local before = Switches.itemStats.last
  local d = Switches.item(last(), true)
  T.check(type(d) == "table" and d.item == "HYPER_POTION", "SHARP: the last Pokemon heals")
  T.eq(Switches.itemStats.last, before + 1, "counted as the last one's heal")
  T.eq(Switches.item(last(), false), false, "IMPROVED: only the highest level heals")
  local decided = Switches.decide(last(), true)
  T.check(type(decided) == "table" and decided.item == "HYPER_POTION", "through the whole decision too")
  -- Not the last while another can fight.
  local two = last()
  two.enemyParty[2].hp = 10
  T.eq(Switches.item(two, true), false, "with the ace still up, no heal for the other")
  -- Above half HP: Crystal's threshold holds for the last one too.
  local high = last()
  frac(high.enemy, 0.8)
  T.eq(Switches.item(high, true), false, "the last one waits for half HP")

  -- Wasted: Earthquake from a level 100 knocks a level 20 out from full.
  local function frail(items, shown)
    local b = battle({ { "PLAIN", { "TACKLE" }, 20 } }, { { "PLAIN", { "EARTHQUAKE", "TACKLE" }, 100 } })
    b.trainer.items = items or { "HYPER_POTION" }
    Record.of(b).shown[b.player] = shown or { EARTHQUAKE = true }
    frac(b.enemy, 0.3)
    return b
  end
  local w = frail()
  T.check((Hits.threat(w, Record.shownBy(w, Record.of(w)))) >= w.enemy.maxHp,
    "Earthquake knocks it out from full")
  T.eq(Switches.wasted(w), true, "the heal is wasted")
  local wastedBefore = Switches.itemStats.wasted
  T.eq(Switches.item(w, true), false, "SHARP keeps the potion and attacks")
  T.eq(Switches.itemStats.wasted, wastedBefore + 1, "counted as wasted")
  T.eq(Switches.item(frail(), false), false, "IMPROVED keeps it too")
  local unseen = Switches.item(frail(nil, {}), true)
  T.check(type(unseen) == "table" and unseen.item == "HYPER_POTION",
    "nothing shown yet: it heals")
  -- Full Heal is not a heal: it still cures the status.
  local cured = frail({ "HYPER_POTION", "FULL_HEAL" })
  cured.enemy.status = "paralysis"
  local c = Switches.item(cured, true)
  T.check(type(c) == "table" and c.item == "FULL_HEAL", "Full Heal still used: " .. tostring(c and c.item))
  -- The bag itself is left as it was.
  local bag = frail({ "MAX_POTION" })
  Switches.item(bag, true)
  T.eq(#bag.trainer.items, 1, "the potion stays in the bag")
end

-- Heals only in danger (docs/dev/ai-gaps-plan.md, PR 3): half the HP or
-- less and the player's threat takes the rest in two hits or fewer; and a
-- heal must outlast the player's shown knock-out.
do
  local Hits = require("mods.gleaming_ai.src.Hits")
  -- A level 50 trainer's Pokemon against `level`'s Tackle.
  local function hurt(level, part, items)
    local b = battle({ { "PLAIN", { "TACKLE" }, 50 } }, { { "PLAIN", { "TACKLE" }, level } })
    b.trainer.items = items or { "HYPER_POTION" }
    Record.of(b).shown[b.player] = { TACKLE = true }
    frac(b.enemy, part)
    return b
  end
  -- A weak Tackle (level 5) leaves a Pokemon at 45% in no danger.
  for _, sharp in ipairs({ true, false }) do
    local calm = hurt(5, 0.45)
    T.eq(Switches.inDanger(calm, sharp), false, "a level 5 Tackle is no danger")
    local before = Switches.itemStats.calm
    T.eq(Switches.item(calm, sharp), false, "no heal with no danger, sharp " .. tostring(sharp))
    T.eq(Switches.itemStats.calm, before + 1, "counted as no danger")
  end
  -- The same Pokemon against a level 50 Tackle at 20%: in danger, heals.
  local near = hurt(50, 0.2)
  local hit = Hits.threat(near, Record.shownBy(near, Record.of(near)))
  T.check(hit * 2 >= near.enemy.hp, "two Tackles take the rest")
  for _, sharp in ipairs({ true, false }) do
    local d = Switches.item(hurt(50, 0.2), sharp)
    T.check(type(d) == "table" and d.item == "HYPER_POTION", "in danger it heals, sharp " .. tostring(sharp))
  end
  -- Above half HP Crystal's own rule already says no.
  T.eq(Switches.item(hurt(50, 0.6), true), false, "above half HP: no heal")
  -- A Full Restore still cures a status with no danger.
  local sick = hurt(5, 0.45, { "FULL_RESTORE" })
  sick.enemy.status = "poison"
  local fr = Switches.item(sick, true)
  T.check(type(fr) == "table" and fr.item == "FULL_RESTORE", "a Full Restore still cures")

  -- Outlasts: a Super Potion that the shown knock-out goes through is
  -- left; a Max Potion that outlasts it is used.  The player's level is
  -- the one whose Tackle takes 50% to 90% of the enemy's HP.
  local found
  for level = 20, 100, 2 do
    local b = hurt(level, 0.5)
    local t = Hits.threat(b, Record.shownBy(b, Record.of(b)))
    if t >= b.enemy.maxHp * 0.5 and t <= b.enemy.maxHp * 0.9 and t - 51 >= 1 then
      found = { level = level, threat = t }
      break
    end
  end
  T.check(found ~= nil, "a level with a Tackle between half and 90% of the HP")
  if found then
    local function through(items)
      local b = hurt(found.level, 0.5, items)
      b.enemy.hp = math.min(found.threat - 51, math.floor(b.enemy.maxHp / 2))
      return b
    end
    T.eq(Switches.wasted(through(), "SUPER_POTION"), true, "the knock-out goes through a Super Potion")
    T.eq(Switches.wasted(through(), "MAX_POTION"), false, "a Max Potion outlasts it")
    local before = Switches.itemStats.wasted
    T.eq(Switches.item(through({ "SUPER_POTION" }), true), false, "the Super Potion stays")
    T.eq(Switches.itemStats.wasted, before + 1, "counted as wasted")
    local max = Switches.item(through({ "MAX_POTION" }), true)
    T.check(type(max) == "table" and max.item == "MAX_POTION", "the Max Potion is used")
  end
end

-- The poison follow-up (docs/dev/ai-gaps-plan.md, PR 3): with the player's
-- Pokemon poisoned or seeded, a turn the trainer does not lose plays.
do
  local function drained(moves, how, part)
    local b = battle({ { "TANK", moves, 50 } }, { { "PLAIN", { "TACKLE", "GROWL", "SING", "SPLASH" }, 30 } })
    Record.of(b).shown[b.player] = { TACKLE = true, GROWL = true, SING = true, SPLASH = true }
    if how == "seed" then b:volatile(b.player).leechSeed = true
    elseif how then b.player.status = how end
    frac(b.enemy, part or 1)
    return b
  end
  local function pick(b) return Sharp.decide(b, usable(b)) end

  -- Protect while the poison ticks, not twice in a row, not without it.
  local S = Sharp.stats.sharp
  local before = S.follow_protect
  T.eq(pick(drained({ "PROTECT", "TACKLE" }, "toxic")), "PROTECT", "badly poisoned: Protect")
  T.eq(S.follow_protect, before + 1, "counted as a follow-up")
  T.eq(pick(drained({ "PROTECT", "TACKLE" }, "poison")), "PROTECT", "poisoned: Protect")
  T.eq(pick(drained({ "PROTECT", "TACKLE" }, "seed")), "PROTECT", "seeded: Protect")
  local again = drained({ "PROTECT", "TACKLE" }, "toxic")
  again:volatile(again.enemy).protectCount = 1
  T.check(pick(again) ~= "PROTECT", "not Protect twice in a row")
  T.check(pick(drained({ "PROTECT", "TACKLE" }, nil)) ~= "PROTECT", "no poison: no Protect follow-up")

  -- A healing move under two thirds of the HP.
  T.eq(pick(drained({ "RECOVER", "TACKLE" }, "toxic", 0.6)), "RECOVER", "poisoned at 60%: Recover")
  T.check(pick(drained({ "RECOVER", "TACKLE" }, "toxic", 0.8)) ~= "RECOVER", "at 80%: attacks")

  -- Substitute above half the HP with none up.
  T.eq(pick(drained({ "SUBSTITUTE", "TACKLE" }, "seed", 0.8)), "SUBSTITUTE", "seeded at 80%: Substitute")
  T.check(pick(drained({ "SUBSTITUTE", "TACKLE" }, "seed", 0.4)) ~= "SUBSTITUTE", "at 40%: no Substitute")
  local up = drained({ "SUBSTITUTE", "TACKLE" }, "seed", 0.8)
  up:volatile(up.enemy).substitute = 20
  T.check(pick(up) ~= "SUBSTITUTE", "one up already: no second Substitute")
end

-- docs/dev/ai-gaps-plan.md, PR 1: SHARP's three switch rules.
do
  -- The threat: a faster level 100 has shown Earthquake, which knocks the
  -- level 50 out first at 60% HP; the Flying bench Pokemon takes nothing from it.
  -- Four moves shown, so nothing is assumed.
  local function make(enemyMoves)
    local b = battle({ { "PLAIN", enemyMoves or { "TACKLE" } }, { "BIRD", { "TACKLE" } } },
      { { "PLAIN", { "EARTHQUAKE", "GROWL", "SING", "SPLASH" }, 100 } })
    Record.of(b).shown[b.player] = { EARTHQUAKE = true, GROWL = true, SING = true, SPLASH = true }
    frac(b.enemy, 0.6)
    return b
  end
  local before = Sharp.stats.sharp.threatSwitch
  local d = Switches.decide(make(), true)
  T.check(type(d) == "table" and d.kind == "switch" and d.index == 2, "a KO coming: the Flying one comes in")
  T.eq(Sharp.stats.sharp.threatSwitch, before + 1, "counted as the threat's switch")
  local i = Switches.decide(make(), false)
  T.check(not (type(i) == "table" and i.kind == "switch"), "IMPROVED: no threat switch")
  local low = make()
  frac(low.enemy, 0.3)
  local l = Switches.decide(low, true)
  T.check(not (type(l) == "table" and l.kind == "switch"), "at a third: it stays")
  -- A bench Pokemon the threat takes half from does not come in.
  local heavy = make()
  heavy.enemyParty[2] = newMon("PLAIN", { "TACKLE" })
  local h = Switches.decide(heavy, true)
  T.check(not (type(h) == "table" and h.kind == "switch"), "no bench Pokemon survives it: stays")
  -- Its own priority knock-out goes first: it stays.
  local quick = make({ "QUICK_ATTACK", "TACKLE" })
  quick.player.hp = 1
  local q = Switches.decide(quick, true)
  T.check(not (type(q) == "table" and q.kind == "switch"), "a priority KO first: it stays")
  -- The count holds it: two switches against this Pokemon already.
  local counted = make()
  Record.of(counted).switches = { foe = counted.player, n = Switches.PER_FOE }
  local cd = Switches.decide(counted, true)
  T.check(not (type(cd) == "table" and cd.kind == "switch"), "switched enough: stays")
  -- The boost guard does not: +2 and a KO coming, it still goes.
  local boosted = make()
  boosted.stages.enemy.attack = 2
  local bd = Switches.decide(boosted, true)
  T.check(type(bd) == "table" and bd.kind == "switch", "boosted, a KO coming: it goes")
end

do
  -- No attack touches: Ember into Water/Rock is a quarter; the bench
  -- Pokemon's Tackle hits it.
  local function make()
    local b = battle({ { "PLAIN", { "EMBER" } }, { "PLAIN", { "TACKLE" } } },
      { { "SHELL", { "TACKLE", "GROWL", "SING", "SPLASH" } } })
    Record.of(b).shown[b.player] = { TACKLE = true, GROWL = true, SING = true, SPLASH = true }
    return b
  end
  local b = make()
  T.eq(Sharp.touches(b, b.enemy), false, "Ember into Water/Rock does not touch")
  T.eq(Sharp.touches(b, b.enemyParty[2]), true, "Tackle does")
  local before = Sharp.stats.sharp.noTouchSwitch
  local d = Switches.decide(make(), true)
  T.check(type(d) == "table" and d.kind == "switch" and d.index == 2, "the Tackle user comes in")
  T.eq(Sharp.stats.sharp.noTouchSwitch, before + 1, "counted as no attack touches")
  local i = Switches.decide(make(), false)
  T.check(not (type(i) == "table" and i.kind == "switch"), "IMPROVED: no such switch")
  -- Fixed damage touches whatever the type.
  local fixed = battle({ { "PLAIN", { "DRAGON_RAGE" } }, { "PLAIN", { "TACKLE" } } }, { { "SHELL", { "TACKLE" } } })
  T.eq(Sharp.touches(fixed, fixed.enemy), true, "Dragon Rage touches")
  -- A bench with nothing better: it stays.
  local none = make()
  none.enemyParty[2] = newMon("PLAIN", { "EMBER" })
  local n = Switches.decide(none, true)
  T.check(not (type(n) == "table" and n.kind == "switch"), "no bench Pokemon touches: stays")
  -- Just switched in: the guard holds.
  local stay = make()
  stay.turn = 5
  Record.of(stay).lastSwitch = { turn = 4, from = 2, to = 1 }
  local s = Switches.decide(stay, true)
  T.check(not (type(s) == "table" and s.kind == "switch"), "switched in last turn: stays")
end

do
  -- Crystal's matchup switch with no coin on SHARP.
  local sometimes = { 0, 0, 0, 0, 0, 0x04, 0, 0 }
  T.eq(Sharp.matchupSwitch(sometimes, 0x10), false, "$10: stays")
  T.eq(Sharp.matchupSwitch(sometimes, 0x20), true, "$20: switches")
  T.eq(Sharp.matchupSwitch(sometimes, 0x30), true, "$30: switches")
  T.eq(Sharp.matchupSwitch({ 0, 0, 0, 0, 0, 0, 0, 0 }, 0x20), false, "no switch style: stays")
  T.eq(Sharp.matchupSwitch(sometimes, 0), false, "no score: stays")
end

-- docs/dev/ai-gaps-plan.md, PR 4: the small rules.
do
  -- Spikes: three of the player's Pokemon to come, the user's first turn.
  local function spikes(players)
    local b = battle({ { "PLAIN", { "SPIKES", "TACKLE" } } }, players)
    Record.of(b).shown[b.player] = { TACKLE = true, GROWL = true, SING = true, SPLASH = true }
    return b, Value.race(b, usable(b))
  end
  local three = { { "PLAIN", { "TACKLE" } }, { "PLAIN", { "TACKLE" } }, { "PLAIN", { "TACKLE" } } }
  local b, v = spikes(three)
  T.eq(Value.verdict(b, v, { id = "SPIKES" }, usable(b)), "yes", "Spikes with three to come")
  b:volatile(b.enemy).turnsTaken = 1
  T.eq(Value.verdict(b, v, { id = "SPIKES" }, usable(b)), nil, "after the first turn: left to Crystal")
  local b2, v2 = spikes({ { "PLAIN", { "TACKLE" } }, { "PLAIN", { "TACKLE" } } })
  T.eq(Value.verdict(b2, v2, { id = "SPIKES" }, usable(b2)), "no", "no Spikes with two left")
end

do
  -- Low HP: the player's next Earthquake knocks the user out.
  local function low(kind, moves)
    local b = battle({ { kind, moves } }, { { "PLAIN", { "EARTHQUAKE", "GROWL", "SING", "SPLASH" } } })
    Record.of(b).shown[b.player] = { EARTHQUAKE = true, GROWL = true, SING = true, SPLASH = true }
    frac(b.enemy, 0.25)
    return b, Value.race(b, usable(b))
  end
  local b, v = low("SLOW", { "GROWL", "PROTECT", "SING", "TACKLE" })
  T.eq(v.pHits, 1, "the next hit knocks it out")
  T.eq(Value.verdict(b, v, { id = "GROWL" }, usable(b)), "no", "Growl wastes the last turn")
  T.eq(Value.verdict(b, v, { id = "PROTECT" }, usable(b)), "yes", "Protect stops the hit")
  T.eq(Value.verdict(b, v, { id = "SING" }, usable(b)), "no", "Sing from behind does not")
  local f, fv = low("FAST", { "SING", "TACKLE" })
  T.eq(Value.verdict(f, fv, { id = "SING" }, usable(f)), "yes", "Sing moving first does")
  f.player.status = "paralysis"
  T.eq(Value.verdict(f, fv, { id = "SING" }, usable(f)), "no", "not on a Pokemon with a status")
  local p, pv = low("SLOW", { "PROTECT", "TACKLE" })
  p:volatile(p.enemy).protectCount = 1
  T.eq(Value.verdict(p, pv, { id = "PROTECT" }, usable(p)), "no", "not Protect twice running")
  local d, dv = low("SLOW", { "DESTINY_BOND", "TACKLE" })
  T.check(Value.verdict(d, dv, { id = "DESTINY_BOND" }, usable(d)) ~= "no", "Destiny Bond keeps its own rule")
  local h = low("SLOW", { "GROWL", "TACKLE" })
  h.enemy.hp = h.enemy.maxHp
  T.eq(Value.lowHp(h, Value.race(h, usable(h)), h:moveDef("GROWL")), nil, "at full HP the rule is quiet")
end

do
  -- Sucker Punch after the player's status move, before it ever failed.
  local b = battle({ { "PLAIN", { "SUCKER_PUNCH", "TACKLE" } } }, { { "PLAIN", { "TACKLE", "GROWL" } } })
  b:volatile(b.player).lastMove = "GROWL"
  T.eq(Sharp.statusLast(b), true, "the player's last move was a status move")
  local before = Sharp.stats.sharp.sucker
  local choice = Sharp.decide(b, usable(b))
  T.check(choice == "TACKLE" or (type(choice) == "table" and #choice == 1 and choice[1].id == "TACKLE"),
    "Tackle, not Sucker Punch, after Growl")
  T.eq(Sharp.stats.sharp.sucker, before + 1, "counted")
  local a = battle({ { "PLAIN", { "SUCKER_PUNCH", "TACKLE" } } }, { { "PLAIN", { "TACKLE" } } })
  a:volatile(a.player).lastMove = "TACKLE"
  T.eq(Sharp.statusLast(a), false, "after an attack Sucker Punch stays in")
end

run.release()
T.finish("gleaming_ai sharp")
