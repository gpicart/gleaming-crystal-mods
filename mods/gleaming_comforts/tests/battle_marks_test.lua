-- Gleaming Comforts PR 6 (docs/dev/options-plan.md, wave 2): EFFECTIVENESS
-- and STAT TAGS.  The rules on a real gen2 Battle (its own types, Foresight,
-- Hidden Power, the status refusals), then the mod loaded by gen1recomp's
-- loader with the battle screen's draw steps patched.  What is drawn, and
-- where, is the driver's (tests/drivers/battle_marks.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Battle = require("src.battle.gen2.Battle")
local Mon = require("src.battle.gen2.Mon")
local Effectiveness = require("mods.gleaming_comforts.src.Effectiveness")
local StatTags = require("mods.gleaming_comforts.src.StatTags")

local MOD = "mods/gleaming_comforts"

local function species(id, types)
  return {
    id = id, index = 1, name = id, types = types, catchRate = 45, baseExp = 100, growthRate = "GROWTH_SLOW",
    baseStats = { hp = 80, attack = 80, defense = 80, speed = 80, specialAttack = 80, specialDefense = 80 },
    genderRatio = 127, levelMoves = { { level = 1, move = "TACKLE" } }, evolutions = {},
  }
end
local function move(id, type_, power, effect)
  return { id = id, name = id, type = type_, power = power, accuracy = 100, pp = 10,
    effect = effect or "EFFECT_NORMAL_HIT" }
end
local function row(a, d, m) return { attacker = a, defender = d, multiplier = m } end

local data = {
  pokemon = {
    growthRates = { GROWTH_SLOW = { numerator = 5, denominator = 4, squared = 0, linear = 0, constant = 0 } },
    TYPHLOSION = species("TYPHLOSION", { "FIRE", "FIRE" }),
    GEODUDE = species("GEODUDE", { "ROCK", "GROUND" }),
    GASTLY = species("GASTLY", { "GHOST", "POISON" }),
  },
  moves = {
    SURF = move("SURF", "WATER", 95), EMBER = move("EMBER", "FIRE", 40), PSYCHIC_M = move("PSYCHIC_M", "PSYCHIC", 90),
    THUNDERBOLT = move("THUNDERBOLT", "ELECTRIC", 95), TACKLE = move("TACKLE", "NORMAL", 35),
    GROWL = move("GROWL", "NORMAL", 0, "EFFECT_ATTACK_DOWN"),
    THUNDER_WAVE = move("THUNDER_WAVE", "ELECTRIC", 0, "EFFECT_PARALYZE"),
    TOXIC = move("TOXIC", "POISON", 0, "EFFECT_TOXIC"),
    SEISMIC_TOSS = move("SEISMIC_TOSS", "FIGHTING", 1, "EFFECT_LEVEL_DAMAGE"),
    NIGHT_SHADE = move("NIGHT_SHADE", "GHOST", 1, "EFFECT_LEVEL_DAMAGE"),
    FISSURE = move("FISSURE", "GROUND", 1, "EFFECT_OHKO"),
    COUNTER = move("COUNTER", "FIGHTING", 1, "EFFECT_COUNTER"),
    HIDDEN_POWER = move("HIDDEN_POWER", "NORMAL", 1, "EFFECT_HIDDEN_POWER"),
  },
  text = require("tests.gen2_battle_text_fixture")(),
  type_chart = {
    battleRules = require("tests.gen2_battle_rules_fixture")(),
    types = {},
    matchups = {
      row("WATER", "ROCK", 20), row("WATER", "GROUND", 20), row("FIRE", "ROCK", 5),
      row("GRASS", "ROCK", 20), row("GRASS", "GROUND", 20), row("FIGHTING", "ROCK", 20),
      row("ELECTRIC", "GROUND", 0), row("NORMAL", "ROCK", 5), row("NORMAL", "GHOST", 0),
      row("FIGHTING", "GHOST", 0), row("GROUND", "POISON", 20), row("POISON", "GROUND", 5),
      row("POISON", "ROCK", 5), row("ICE", "GROUND", 20),
    },
    foresightMatchups = { row("NORMAL", "GHOST", 0), row("FIGHTING", "GHOST", 0) },
  },
}

local dvs = { attack = 15, defense = 15, speed = 15, special = 15 }
local function fight(foeSpecies, foeDvs)
  local user = Mon.new(data, "TYPHLOSION", 40, { dvs = dvs })
  local foe = Mon.new(data, foeSpecies, 20, { dvs = foeDvs or dvs })
  local battle = Battle.new({ data = data, party = { user }, wild = foe,
    save = { player = { id = 1, badges = {} } }, random = function() return 0 end })
  return battle, battle.player, battle.enemy
end
local function of(battle, user, foe, id) return Effectiveness.of(battle, user, foe, { id = id }) end

-- ------------------------------------------------------------ EFFECTIVENESS

do
  local battle, user, foe = fight("GEODUDE")
  T.eq(of(battle, user, foe, "SURF"), 40, "SURF on GEODUDE: x4 (both rows)")
  T.eq(of(battle, user, foe, "PSYCHIC_M"), 10, "PSYCHIC: neutral")
  T.eq(of(battle, user, foe, "EMBER"), 5, "EMBER: x.5")
  T.eq(of(battle, user, foe, "THUNDERBOLT"), 0, "THUNDERBOLT: no effect")
  T.eq(of(battle, user, foe, "GROWL"), nil, "a status move: no mark")
  T.eq(of(battle, user, foe, "THUNDER_WAVE"), 0, "THUNDER WAVE on a Ground type: Crystal refuses it, x0")
  T.eq(of(battle, user, foe, "TOXIC"), nil, "TOXIC on Rock/Ground: x.25 by type, but a status move only shows x0")
  T.eq(of(battle, user, foe, "SEISMIC_TOSS"), nil, "fixed damage: the type does not change it, no mark")
  T.eq(of(battle, user, foe, "FISSURE"), nil, "a one-hit KO that can land: no mark")
  T.eq(of(battle, user, foe, "COUNTER"), nil, "COUNTER: its damage is the foe's, no mark")
  T.eq(of(battle, user, foe, "NOT_A_MOVE"), nil, "a move the data does not know: no mark")

  -- Conversion and the like: the battle's types, not the species'.
  battle:volatile(foe).types = { "GHOST", "GHOST" }
  T.eq(of(battle, user, foe, "TACKLE"), 0, "the foe's types as the battle has them (Conversion to GHOST)")
end

do
  local battle, user, foe = fight("GASTLY")
  T.eq(of(battle, user, foe, "TACKLE"), 0, "TACKLE on GASTLY: x0")
  T.eq(of(battle, user, foe, "NIGHT_SHADE"), nil, "NIGHT SHADE on a Ghost: fixed damage, lands")
  T.eq(of(battle, user, foe, "SEISMIC_TOSS"), 0, "SEISMIC TOSS on a Ghost: fixed damage that cannot land, x0")
  T.eq(of(battle, user, foe, "TOXIC"), 0, "TOXIC on a Poison type: Crystal refuses it, x0")
  T.eq(of(battle, user, foe, "FISSURE"), nil, "FISSURE on GASTLY: x2 by type, but a one-hit KO shows no x2")
  battle:volatile(foe).identified = true
  T.eq(of(battle, user, foe, "TACKLE"), 10, "after Foresight: TACKLE lands on GASTLY, neutral")
end

do
  -- Hidden Power with its own type, as the engine works it out from the DVs.
  local battle, user, foe = fight("GEODUDE")
  local _, hpType = battle:hiddenPower(user)
  data.type_chart.matchups[#data.type_chart.matchups + 1] = row(hpType, "ROCK", 20)
  T.eq(of(battle, user, foe, "HIDDEN_POWER"), 20, "HIDDEN POWER counts with its own type (" .. tostring(hpType) .. ")")
  table.remove(data.type_chart.matchups)
end

T.eq(Effectiveness.mark(40), "up", "x4: the up mark")
T.eq(Effectiveness.mark(20), "up", "x2: the up mark")
T.eq(Effectiveness.mark(10), nil, "neutral: no mark")
T.eq(Effectiveness.mark(5), "down", "x.5: the down mark")
T.eq(Effectiveness.mark(2), "down", "x.25: the down mark")
T.eq(Effectiveness.mark(0), "none", "x0: the cross")
T.eq(Effectiveness.mark(nil), nil, "no multiplier: no mark")
T.eq(Effectiveness.label(40), "\xc3\x974", "the info box: x4")
T.eq(Effectiveness.label(10), "\xc3\x971", "x1")
T.eq(Effectiveness.label(5), "\xc3\x97.5", "x.5")
T.eq(Effectiveness.label(2), "\xc3\x97.25", "x.25 (Crystal floors 2.5 to 2)")
T.eq(Effectiveness.label(0), "\xc3\x970", "x0")
T.eq(Effectiveness.label(nil), nil, "a status move: nothing beside the PP")

-- ---------------------------------------------------------------- STAT TAGS

do
  local stages = Battle.newStages()
  T.eq(#StatTags.list(stages), 0, "no change: no tag")
  stages.evasion, stages.attack, stages.speed = -1, 2, 1
  local tags = StatTags.list(stages)
  local seen = {}
  for i, tag in ipairs(tags) do
    local label, kind, size = StatTags.parts(tag)
    seen[i] = label .. (kind == "up" and "^" or "v") .. size
  end
  T.eq(table.concat(seen, " "), "ATK^2 SPD^1 EVAv1", "in Crystal's stat order, up or down and how far")
  for _, key in ipairs({ "defense", "specialAttack", "specialDefense", "accuracy" }) do stages[key] = -6 end
  T.eq(#StatTags.list(stages, 4), 4, "at most the four that fit")
  T.eq(StatTags.list(stages, 4)[4].label, "SAT", "the first four in order")
  T.eq(#StatTags.list(nil), 0, "no stages: nothing")
end

-- ----------------------------------------------------------- the mod loaded

do
  local BattleState = require("src.ui.gen2.BattleState")
  local before = { BattleState.drawEnemyHud, BattleState.drawBottom, BattleState.drawMoveInfoBox }
  local run = T.sdk.loadMods({ MOD }, { data = data, generation = 2 })
  local entry = run.mods.gleaming_comforts
  T.check(entry ~= nil and entry.state == "loaded", "the mod loaded (" .. tostring(entry and entry.error) .. ")")
  T.check(BattleState.drawEnemyHud ~= before[1] and BattleState.drawBottom ~= before[2]
    and BattleState.drawMoveInfoBox ~= before[3], "the battle screen's three draw steps are wrapped")
  local exports = run.loader.exports.gleaming_comforts
  T.check(exports.Effectiveness ~= nil and exports.StatTags ~= nil, "the rules are exported")
end

-- ------------------------------------- Gleaming Battle draws the move box

do
  -- The wraps over a stand-in screen class: the marks' calls are counted,
  -- Crystal's own draw steps do nothing.
  local real = package.loaded["src.ui.gen2.BattleState"]
  local Fake = { drawEnemyHud = function() end, drawBottom = function() end, drawMoveInfoBox = function() end }
  package.loaded["src.ui.gen2.BattleState"] = Fake
  package.loaded["mods.gleaming_comforts.src.BattleMarks"] = nil
  local BattleMarks = require("mods.gleaming_comforts.src.BattleMarks")
  local Patch = require("mods.gleaming_comforts.src.Patch")
  local asked = 0
  local function rows() asked = asked + 1; return {} end
  local elsewhere, cards = false, false
  BattleMarks.install(Patch, function() return true end, function() return elsewhere end,
    function() return cards end)
  BattleMarks.moveRows = rows
  local screen = { phase = "moves", bottomUIVisible = function() return true end }
  Fake.drawBottom(screen, 0)
  T.eq(asked, 1, "the move list's marks drawn in Crystal's box")
  elsewhere = true
  Fake.drawBottom(screen, 0)
  T.eq(asked, 1, "none while Gleaming Battle draws the move box")
  -- The player's tags on the FIGHT menu, unless the cards carry them.
  local listed = 0
  local StatTagsMod = require("mods.gleaming_comforts.src.StatTags")
  local realList = StatTagsMod.list
  StatTagsMod.list = function(...) listed = listed + 1; return {} end
  local menu = { phase = "menu", bottomUIVisible = function() return true end, messageLines = function() return {} end,
    battle = { stages = { player = {} }, matchupsAgainst = function() end },
    activeMon = function() return {} end }
  Fake.drawBottom(menu, 0)
  T.eq(listed, 1, "the player's tags in Crystal's menu box")
  cards = true
  Fake.drawBottom(menu, 0)
  T.eq(listed, 1, "none while Gleaming Battle's cards carry them")
  StatTagsMod.list = realList
  package.loaded["src.ui.gen2.BattleState"] = real
end

T.finish("gleaming_comforts battle marks")
