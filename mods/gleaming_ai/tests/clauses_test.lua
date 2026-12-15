-- Finish first and the clauses (src/Clauses.lua, src/Switches.lua,
-- src/Record.lua, src/Hits.lua: PR 3) on gen1recomp's real Crystal battle
-- engine with the mod loaded through the real loader.  No ROM: the moves,
-- species and types are typed here, with the effects Crystal gives them.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Json = require("src.link.Json")
local Battle = require("src.battle.gen2.Battle")
local Mon = require("src.battle.gen2.Mon")
local Works = require("mods.gleaming_ai.src.Works")
local Clauses = require("mods.gleaming_ai.src.Clauses")
local Switches = require("mods.gleaming_ai.src.Switches")
local Record = require("mods.gleaming_ai.src.Record")
local Hits = require("mods.gleaming_ai.src.Hits")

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
    data.moves[id] = { id = id, index = crystalMoves[id], name = id, type = type_,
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
  move("KINESIS", "PSYCHIC_TYPE", 0, "EFFECT_ACCURACY_DOWN", 80)
  move("CONFUSION", "PSYCHIC_TYPE", 50, "EFFECT_CONFUSE_HIT")
  move("TOXIC", "POISON", 0, "EFFECT_TOXIC", 85)
  move("REST", "PSYCHIC_TYPE", 0, "EFFECT_HEAL")
  move("EXPLOSION", "NORMAL", 250, "EFFECT_SELFDESTRUCT")
  move("DESTINY_BOND", "GHOST", 0, "EFFECT_DESTINY_BOND")
  move("QUICK_ATTACK", "NORMAL", 40, "EFFECT_PRIORITY_HIT")
  move("TAKE_DOWN", "NORMAL", 90, "EFFECT_RECOIL_HIT", 85)
  move("HYPER_BEAM", "NORMAL", 150, "EFFECT_HYPER_BEAM", 90)
  move("DIG", "GROUND", 60, "EFFECT_FLY")
  move("DRAGON_RAGE", "DRAGON", 40, "EFFECT_STATIC_DAMAGE")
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


setLevel("improved")

local function ctx(b) return Clauses.context(b, (Works.split(b, b.enemy))) end
local function why(b, id) return Clauses.reason(ctx(b), id) end
local function frac(mon, part) mon.hp = math.max(1, math.floor(mon.maxHp * part)) end

-- The damage reading: the lowest roll under the highest, no critical, and
-- nothing for a move that charges first; fixed damage as the game deals it.
do
  local b = battle({ { "PLAIN", { "TACKLE", "DIG", "DRAGON_RAGE", "GROWL" } } }, { { "PLAIN", { "TACKLE" } } })
  local lo = Hits.damage(b, b.enemy, b.player, "TACKLE", "min")
  local hi = Hits.damage(b, b.enemy, b.player, "TACKLE", "max")
  T.check(lo > 0 and hi > lo, ("Tackle reads %d to %d"):format(lo or -1, hi or -1))
  T.eq(Hits.damage(b, b.enemy, b.player, "DIG"), 0, "Dig hits next turn")
  T.eq(Hits.damage(b, b.enemy, b.player, "DRAGON_RAGE"), 40, "Dragon Rage does 40")
  T.eq(Hits.damage(b, b.enemy, b.player, "GROWL"), 0, "Growl does no damage")
  b.screens.player.reflect = 5
  T.check(Hits.damage(b, b.enemy, b.player, "TACKLE", "min") < lo, "Reflect cuts the reading")
end

-- Finish first: the knock-out is taken by every class, also one with no
-- AI flags (Crystal picks at random) and one that runs no AGGRESSIVE.
for _, flags in ipairs({ 0, 0x0001 + 0x0004 + 0x0010 }) do
  local taken = 0
  for _ = 1, 30 do
    local b = battle({ { "PLAIN", { "GROWL", "TACKLE", "HARDEN", "SING" } } }, { { "PLAIN", { "TACKLE" } } }, flags)
    b.player.hp = 5
    if b:enemyMove() == "TACKLE" then taken = taken + 1 end
  end
  T.eq(taken, 30, ("flags %d: the knock-out is always taken"):format(flags))
end
do
  -- No recoil, no recharge when a plain hit does it.
  local b = battle({ { "PLAIN", { "TAKE_DOWN", "HYPER_BEAM", "TACKLE" } } }, { { "PLAIN", { "TACKLE" } } })
  b.player.hp = 5
  T.eq(b:enemyMove(), "TACKLE", "the knock-out with no drawback")
  -- From behind, the one with priority.
  local slow = battle({ { "SLOW", { "TACKLE", "QUICK_ATTACK" } } }, { { "PLAIN", { "TACKLE" } } })
  slow.player.hp = 5
  T.eq(slow:enemyMove(), "QUICK_ATTACK", "the slower one takes it with Quick Attack")
  -- Behind a Substitute there is no knock-out to take.
  local sub = battle({ { "PLAIN", { "GROWL", "TACKLE" } } }, { { "PLAIN", { "TACKLE" } } })
  sub.player.hp = 5
  sub:volatile(sub.player).substitute = 20
  T.eq(Clauses.finisher(ctx(sub)), nil, "no knock-out through a Substitute")
  -- CRYSTAL keeps the game's choice.
  setLevel("crystal")
  local seen = {}
  for _ = 1, 40 do
    local c = battle({ { "PLAIN", { "GROWL", "TACKLE" } } }, { { "PLAIN", { "TACKLE" } } })
    c.player.hp = 5
    seen[c:enemyMove()] = true
  end
  T.check(seen.GROWL, "CRYSTAL still passes up a knock-out")
  setLevel("improved")
end

-- The sleep clause and a sleep move once per target.
do
  local b = battle({ { "PLAIN", { "SING", "TACKLE" } } }, { { "PLAIN", { "TACKLE" } }, { "SLOW", { "TACKLE" } } })
  T.eq(why(b, "SING"), nil, "Sing on a fresh target")
  local r = Record.of(b)
  local other = b.party[2]
  other.status = "sleep"
  Record.statusInflicted({ battle = b, side = "player", status = "sleep", target = other })
  T.eq(why(b, "SING"), "clause", "not while another Pokemon of the player's sleeps from the trainer")
  other.status = nil
  T.eq(why(b, "SING"), nil, "once it woke up")
  r.slept[b.player] = true
  T.eq(why(b, "SING"), "slept", "not on a Pokemon it put to sleep before")
end

-- A status move that failed twice in a row from this Pokemon.
do
  local b = battle({ { "PLAIN", { "SING", "TACKLE" } } }, { { "PLAIN", { "TACKLE" } } })
  local r = Record.of(b)
  for i = 1, 2 do
    Record.moveUsed({ battle = b, side = "enemy", user = b.enemy, moveId = "SING",
      move = b:moveDef("SING") })
    r.pending.event = { missed = true }
    Record.settle(r)
    T.eq(why(b, "SING"), i >= 2 and "failing" or nil, ("Sing after %d misses"):format(i))
  end
  Record.moveUsed({ battle = b, side = "enemy", user = b.enemy, moveId = "TACKLE",
    move = b:moveDef("TACKLE") })
  Record.settle(r)
  T.eq(why(b, "SING"), nil, "an attack in between ends the run")
end

-- Self-Destruct and Explosion only when cornered and worth it.
do
  local b = battle({ { "PLAIN", { "EXPLOSION", "TACKLE" } }, { "PLAIN", { "TACKLE" } } },
    { { "PLAIN", { "TACKLE" } }, { "PLAIN", { "TACKLE" } } })
  T.eq(why(b, "EXPLOSION"), "early", "not at full HP")
  frac(b.enemy, 0.3)
  T.eq(why(b, "EXPLOSION"), nil, "at a third of the HP or less")
  b.enemyParty[2].hp = 0
  T.eq(why(b, "EXPLOSION"), "last", "not with no bench while the player has more")
  b.enemyParty[2].hp = 10
  b.enemy.hp = b.enemy.maxHp
  Record.of(b).shown[b.player] = { EXPLOSION = true }
  b.player.moves[1].id = "EXPLOSION"
  T.eq(why(b, "EXPLOSION"), nil, "at full HP when the player's shown move knocks it out first")
end

-- Destiny Bond: first to move and about to fall.
do
  local b = battle({ { "FAST", { "DESTINY_BOND", "TACKLE" } } }, { { "PLAIN", { "TACKLE" } } })
  T.eq(why(b, "DESTINY_BOND"), "bond", "with no threat shown")
  Record.of(b).shown[b.player] = { TACKLE = true }
  b.enemy.hp = 5
  T.eq(why(b, "DESTINY_BOND"), nil, "faster, and the player's Tackle knocks it out")
  local slow = battle({ { "SLOW", { "DESTINY_BOND", "TACKLE" } } }, { { "PLAIN", { "TACKLE" } } })
  Record.of(slow).shown[slow.player] = { TACKLE = true }
  slow.enemy.hp = 5
  T.eq(why(slow, "DESTINY_BOND"), "bond", "slower: it falls before it moves")
end

-- Healing: not above three quarters; Rest only when it saves the Pokemon.
do
  local b = battle({ { "PLAIN", { "RECOVER", "REST", "TACKLE" } } }, { { "PLAIN", { "TACKLE" } } })
  frac(b.enemy, 0.8)
  T.eq(why(b, "RECOVER"), "healthy", "Recover at 80%")
  T.eq(why(b, "REST"), "rest", "Rest at 80%")
  frac(b.enemy, 0.6)
  T.eq(why(b, "RECOVER"), nil, "Recover at 60%")
  T.eq(why(b, "REST"), "rest", "Rest at 60% with nothing wearing it down")
  b.enemy.status = "toxic"
  T.eq(why(b, "REST"), nil, "Rest at 60% when badly poisoned")
  b.enemy.status = nil
  frac(b.enemy, 0.3)
  T.eq(why(b, "REST"), nil, "Rest at 30%")
end

-- Low on HP: an attack over a status or a stat-down move.
do
  local b = battle({ { "PLAIN", { "GROWL", "THUNDER_WAVE", "HARDEN", "TACKLE" } } }, { { "PLAIN", { "TACKLE" } } })
  frac(b.enemy, 0.2)
  T.eq(why(b, "GROWL"), "low", "Growl at 20%")
  T.eq(why(b, "THUNDER_WAVE"), "low", "Thunder Wave at 20%")
  T.eq(why(b, "TACKLE"), nil, "Tackle at 20%")
  frac(b.enemy, 0.5)
  T.eq(why(b, "GROWL"), nil, "Growl at half HP")
end

-- Evasion up to +2.
do
  local b = battle({ { "PLAIN", { "DOUBLE_TEAM", "TACKLE" } } }, { { "PLAIN", { "TACKLE" } } })
  b.stages.enemy.evasion = 1
  T.eq(why(b, "DOUBLE_TEAM"), nil, "Double Team at +1")
  b.stages.enemy.evasion = 2
  T.eq(why(b, "DOUBLE_TEAM"), "evasive", "Double Team at +2")
end

-- The player's stats lowered down to -2, not past (Kinesis vs a resisted
-- Confusion), while an attack does damage.
do
  local b = battle({ { "PLAIN", { "KINESIS", "GROWL", "CONFUSION" } } }, { { "PLAIN", { "TACKLE" } } })
  b.stages.player.accuracy = -1
  T.eq(why(b, "KINESIS"), nil, "Kinesis at -1")
  b.stages.player.accuracy = -2
  T.eq(why(b, "KINESIS"), "lowered", "Kinesis at -2")
  T.eq(why(b, "GROWL"), nil, "Growl with Attack untouched")
  b.stages.player.attack = -2
  T.eq(why(b, "GROWL"), "lowered", "Growl at -2")
  T.eq(why(b, "CONFUSION"), nil, "the attack stays")
  local only = battle({ { "PLAIN", { "KINESIS", "TELEPORT" } } }, { { "PLAIN", { "TACKLE" } } })
  only.stages.player.accuracy = -3
  T.eq(why(only, "KINESIS"), nil, "Kinesis at -3 with no attack")
end

-- Toxic and Leech Seed when the battle lasts long enough to pay.
do
  local b = battle({ { "PLAIN", { "TOXIC", "TACKLE" } } }, { { "PLAIN", { "TACKLE" } } })
  T.eq(why(b, "TOXIC"), nil, "Toxic when it takes a while")
  b.player.hp = 30
  T.eq(why(b, "TOXIC"), "quick", "not when Tackle knocks out in two hits")
  b.player.hp = b.player.maxHp
  Record.of(b).shown[b.player] = { TACKLE = true }
  b.enemy.hp = 30
  T.eq(why(b, "TOXIC"), "frail", "not when two of the player's hits knock it out")
end

-- In the hook: the moves that are not for now are out of the choice.
do
  local seen = {}
  for _ = 1, 30 do
    local b = battle({ { "PLAIN", { "GROWL", "TACKLE" } } }, { { "PLAIN", { "TACKLE" } } })
    frac(b.enemy, 0.2)
    seen[b:enemyMove()] = true
  end
  T.check(seen.TACKLE and not seen.GROWL, "at 20% only Tackle comes out")
  local all = battle({ { "PLAIN", { "GROWL" } } }, { { "PLAIN", { "TACKLE" } } })
  frac(all.enemy, 0.2)
  T.eq(all:enemyMove(), "GROWL", "when every move is set aside the choice stands")
end

-- The switch and the item.  A class that switches often (OFTEN) and a
-- bench Pokemon that resists the player's type with a super-effective hit.
local OFTEN = 0x0001
-- Every roll 0: Crystal's switch roll always says yes.
local function switcher(foes, players, items)
  local b = battle(foes, players, 0x0001, { 0, 0, 0, 0, 0, 0, 0, 0 })
  b.trainer.attributes[6] = OFTEN
  b.trainer.items = items or {}
  return b
end
do
  -- The player's Normal type against a Ghost on the bench, and a matchup
  -- score that says the player's moves are winning.
  local function make()
    local b = switcher({ { "PLAIN", { "TACKLE" } }, { "SPOOK", { "LICK", "NIGHT_SHADE" } } },
      { { "PLAIN", { "TACKLE" } } }, { "HYPER_POTION" })
    b.playerMatchupScore = function() return 5 end
    return b
  end
  local switched = 0
  for _ = 1, 20 do
    local d = Switches.decide(make())
    if type(d) == "table" and d.kind == "switch" then switched = switched + 1 end
  end
  T.eq(switched, 20, "Crystal's switch still happens when nothing holds it")

  -- Finish first: no switch and no potion with a knock-out in hand.
  for _ = 1, 20 do
    local b = make()
    b.player.hp = 5
    frac(b.enemy, 0.3)
    T.eq(Switches.decide(b), false, "a knock-out in hand: no switch, no item")
  end

  -- +2 stays in; a Pokemon just switched in stays; two per foe.
  for _ = 1, 20 do
    local b = make()
    b.stages.enemy.attack = 2
    local d = Switches.decide(b)
    T.check(not (type(d) == "table" and d.kind == "switch"), "+2 Attack stays in")
  end
  for _ = 1, 20 do
    local b = make()
    b.turn = 5
    Record.of(b).lastSwitch = { turn = 4, from = 2, to = 1 }
    local d = Switches.decide(b)
    T.check(not (type(d) == "table" and d.kind == "switch"), "switched in last turn: stays")
  end
  for _ = 1, 20 do
    local b = make()
    b.turn = 9
    Record.of(b).lastSwitch = { turn = 7, from = 2, to = 3 }
    local d = Switches.decide(b)
    T.check(not (type(d) == "table" and d.kind == "switch"), "the one switched out does not come back for three turns")
  end
  for _ = 1, 20 do
    local b = make()
    Record.of(b).switches = { foe = b.player, n = 2 }
    local d = Switches.decide(b)
    T.check(not (type(d) == "table" and d.kind == "switch"), "two switches against this Pokemon already")
  end
end

-- The record fills from the battle's own events.
do
  local b = battle({ { "FAST", { "SING" } } }, { { "PLAIN", { "TACKLE" } }, { "PLAIN", { "TACKLE" } } },
    0, { 255, 255 })
  local slept = b.player
  b:takeTurn({ kind = "move", move = "TACKLE" })
  T.eq(slept.status, "sleep", "the trainer's Sing landed")
  T.eq(Record.of(b).slept[slept], true, "and is recorded")
  local c = battle({ { "SLOW", { "TACKLE" } } }, { { "PLAIN", { "TACKLE" } } })
  c:takeTurn({ kind = "move", move = "TACKLE" })
  local shown = Record.of(c).shown[c.player]
  T.check(shown and shown.TACKLE, "the player's Tackle is shown")
end

run.release()
T.finish("gleaming_ai clauses")
