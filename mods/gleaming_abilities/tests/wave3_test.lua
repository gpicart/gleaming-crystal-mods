-- Gleaming Abilities, wave 3 (docs/dev/abilities-plan.md, pull request 6),
-- on the engine's own battle (Battle.new) with the mod loaded by
-- gen1recomp's loader (tests/modkit):
--
--   * entering: Drizzle, Drought, Sand Stream, Trace (and what it copies),
--     Download, Frisk, Anticipation, Forewarn; leaving: Natural Cure and
--     Regenerator;
--   * after a hit: Static, Poison Point, Flame Body, Effect Spore, Cute
--     Charm, Aftermath, Poison Touch (contact only), Weak Armor, Justified,
--     Rattled (Intimidate too);
--   * the turn's end: Rain Dish, Dry Skin, Solar Power, the sandstorm's
--     immune abilities, Shed Skin, Hydration, Speed Boost; Dry Skin's Water
--     and Fire, Solar Power's Sp. Atk;
--   * the hidden ability's chance;
--   * ABILITIES OFF: nothing.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Mon = require("src.battle.gen2.Mon")
local Battle = require("src.battle.gen2.Battle")
local Hidden = require("mods.gleaming_abilities.src.Hidden")
local Slot = require("mods.gleaming_abilities.src.Slot")
local Species = require("mods.gleaming_abilities.src.Species")

local MOD = "mods/gleaming_abilities"

local SPECIES = {
  -- id, index, types
  { "POLITOED", 186, { "WATER", "WATER" } },
  { "VULPIX", 37, { "FIRE", "FIRE" } },
  { "TYRANITAR", 248, { "ROCK", "DARK" } },
  { "PORYGON", 137, { "NORMAL", "NORMAL" } },
  { "FURRET", 162, { "NORMAL", "NORMAL" } },
  { "EEVEE", 133, { "NORMAL", "NORMAL" } },
  { "HYPNO", 97, { "PSYCHIC_TYPE", "PSYCHIC_TYPE" } },
  { "PIKACHU", 25, { "ELECTRIC", "ELECTRIC" } },
  { "MAGMAR", 126, { "FIRE", "FIRE" } },
  { "NIDORAN_F", 29, { "POISON", "POISON" } },
  { "PARAS", 46, { "BUG", "GRASS" } },
  { "CLEFAIRY", 35, { "NORMAL", "NORMAL" } },
  { "MUK", 89, { "POISON", "POISON" } },
  { "ELECTRODE", 101, { "ELECTRIC", "ELECTRIC" } },
  { "ONIX", 95, { "ROCK", "GROUND" } },
  { "ARCANINE", 59, { "FIRE", "FIRE" } },
  { "MAGIKARP", 129, { "WATER", "WATER" } },
  { "GYARADOS", 130, { "WATER", "FLYING" } },
  { "YANMA", 193, { "BUG", "FLYING" } },
  { "SQUIRTLE", 7, { "WATER", "WATER" } },
  { "METAPOD", 11, { "BUG", "BUG" } },
  { "LAPRAS", 131, { "WATER", "ICE" } },
  { "STARYU", 120, { "WATER", "WATER" } },
  { "SLOWPOKE", 79, { "WATER", "PSYCHIC_TYPE" } },
  { "CHARMANDER", 4, { "FIRE", "FIRE" } },
  { "SANDSHREW", 27, { "GROUND", "GROUND" } },
  { "PIDGEY", 16, { "NORMAL", "FLYING" } },
  { "RATTATA", 19, { "NORMAL", "NORMAL" } },
  { "ODDISH", 43, { "GRASS", "POISON" } },
}

local data = {
  pokemon = {
    growthRates = { GROWTH_SLOW = { numerator = 5, denominator = 4, squared = 0, linear = 0, constant = 0 } },
  },
  moves = {},
  text = require("tests.gen2_battle_text_fixture")(),
  type_chart = { battleRules = require("tests.gen2_battle_rules_fixture")(), types = {}, matchups = {
    { attacker = "WATER", defender = "FIRE", multiplier = 20 },
    { attacker = "GROUND", defender = "ELECTRIC", multiplier = 20 },
  } },
  items = { LEFTOVERS = { id = "LEFTOVERS", name = "LEFTOVERS" } },
}
for _, row in ipairs(SPECIES) do
  data.pokemon[row[1]] = {
    id = row[1], index = row[2], name = row[1],
    baseStats = { hp = 80, attack = 80, defense = 70, speed = 60, specialAttack = 80, specialDefense = 90 },
    types = row[3], catchRate = 45, baseExp = 100, growthRate = "GROWTH_SLOW",
    genderRatio = 127, levelMoves = {}, evolutions = {},
  }
end
data.pokemon.YANMA.baseStats.speed = 95
local CATEGORY = { NORMAL = "physical", FIGHTING = "physical", FLYING = "physical", POISON = "physical",
  GROUND = "physical", ROCK = "physical", BUG = "physical", GHOST = "physical", STEEL = "physical",
  FIRE = "special", WATER = "special", GRASS = "special", ELECTRIC = "special",
  PSYCHIC_TYPE = "special", ICE = "special", DRAGON = "special", DARK = "special" }
local i = 0
for kind, cat in pairs(CATEGORY) do
  data.type_chart.types[kind] = { id = kind, index = i, category = cat }
  i = i + 1
end
local function move(id, kind, power, effect)
  data.moves[id] = { id = id, name = id, power = power, type = kind, accuracy = 100, pp = 20,
    effect = effect or "EFFECT_NORMAL_HIT" }
end
move("TACKLE", "NORMAL", 35)
move("EMBER", "FIRE", 40)
move("WATER_GUN", "WATER", 40)
move("BITE", "DARK", 60)
move("SWIFT", "NORMAL", 60)
move("FURY_CUTTER", "BUG", 10)
move("FISSURE", "GROUND", 1, "EFFECT_OHKO")
move("HYDRO_PUMP", "WATER", 120)
move("THUNDERSHOCK", "ELECTRIC", 40)

local run = T.sdk.loadMods({ MOD }, { data = data, generation = 2 })
local entry = run.mods.gleaming_abilities
T.check(entry ~= nil and entry.state == "loaded", "the mod loaded (" .. tostring(entry and entry.error) .. ")")
local ab = run.loader.exports.gleaming_abilities

local WAVE3 = { "DRIZZLE", "DROUGHT", "SAND_STREAM", "TRACE", "DOWNLOAD", "FRISK", "ANTICIPATION",
  "FOREWARN", "NATURAL_CURE", "REGENERATOR", "STATIC", "POISON_POINT", "FLAME_BODY", "EFFECT_SPORE",
  "CUTE_CHARM", "AFTERMATH", "POISON_TOUCH", "WEAK_ARMOR", "JUSTIFIED", "RATTLED", "RAIN_DISH",
  "DRY_SKIN", "SOLAR_POWER", "ICE_BODY", "SHED_SKIN", "HYDRATION", "SPEED_BOOST" }
for _, id in ipairs(WAVE3) do T.eq(ab.works(id), true, id .. " works") end

local EVEN = { attack = 14, defense = 14, speed = 14, special = 14 }
local function mon(id, slot, moves)
  local m = Mon.new(data, id, 30, { dvs = EVEN })
  m.hp = m.maxHp
  m.abilitySlot = slot or 1
  m.moves = {}
  for n, mv in ipairs(moves or { "TACKLE" }) do m.moves[n] = { id = mv, pp = 20 } end
  return m
end

-- Dice: queued answers first, then n-1 (no 30% ever fires, no variation).
local rolls = {}
local function random(n)
  if #rolls > 0 then return table.remove(rolls, 1) end
  return (n or 1) > 1 and n - 1 or 0
end

local function texts(b)
  local out = {}
  for _, e in ipairs(b:takeEvents()) do
    if e.text then out[#out + 1] = (e.text:gsub("[\n\v]", " ")) end
  end
  return table.concat(out, " | ")
end

local function newBattle(party, foe)
  return Battle.new({ data = data, party = party, wild = foe,
    save = { player = { id = 1, badges = {} } }, random = random })
end

local function has(t, s) return t:find(s, 1, true) ~= nil end

-- Weather on entering: the faster first, the slower's stands.
do
  local b = newBattle({ mon("POLITOED", 3) }, mon("TYRANITAR", 1))
  local t = texts(b)
  T.eq(b.weather, "sandstorm", "Sand Stream after Drizzle: the sandstorm stands")
  T.eq(b.weatherTurns, 5, "five turns")
  T.check(has(t, "POLITOED's Drizzle!") and has(t, "A downpour started!") and has(t, "Sand Stream!")
    and has(t, "SANDSTORM brewed!"), "both lines: " .. t)
  b = newBattle({ mon("VULPIX", 3) }, mon("PIDGEY", 1))
  T.eq(b.weather, "sun", "Drought: harsh sunlight")
end

-- Trace: copies, then that ability's entry; not Trace itself.
do
  local b = newBattle({ mon("PORYGON", 1) }, mon("GYARADOS", 1))
  local t = texts(b)
  T.eq(ab.active(b, b.player), "INTIMIDATE", "Trace took Intimidate")
  T.eq(b.stages.enemy.attack, -1, "and used it on entering")
  T.check(has(t, "traced the foe's Intimidate!"), "the line: " .. t)
  b = newBattle({ mon("PORYGON", 1) }, mon("POLITOED", 3))
  T.eq(b.weather, "rain", "a traced Drizzle starts the rain")
  b = newBattle({ mon("PORYGON", 1) }, mon("PORYGON", 1))
  T.eq(ab.active(b, b.player), "TRACE", "Trace does not copy Trace")
end

-- Download: the lower defence decides (Sp. Def 90 > Defense 70: Attack).
do
  local b = newBattle({ mon("PORYGON", 2) }, mon("PIDGEY", 1))
  T.eq(b.stages.player.attack, 1, "Download: Attack up")
  data.pokemon.RATTATA.baseStats.defense = 200
  b = newBattle({ mon("PORYGON", 2) }, mon("RATTATA", 1))
  data.pokemon.RATTATA.baseStats.defense = 70
  T.eq(b.stages.player.specialAttack, 1, "a sturdier Defense: Sp. Atk up")
end

-- Frisk, Anticipation, Forewarn.
do
  local foe = mon("PIDGEY", 1, { "TACKLE", "FISSURE" })
  foe.item = "LEFTOVERS"
  local b = newBattle({ mon("FURRET", 3) }, foe)
  local t = texts(b)
  T.check(has(t, "Frisk!") and has(t, "is holding LEFTOVERS!"), "Frisk: " .. t)
  b = newBattle({ mon("EEVEE", 3) }, mon("PIDGEY", 1, { "TACKLE", "FISSURE" }))
  T.check(has(texts(b), "shuddered!"), "Anticipation: a one-hit KO move")
  b = newBattle({ mon("EEVEE", 3) }, mon("PIDGEY", 1, { "TACKLE" }))
  T.check(not has(texts(b), "shuddered!"), "nothing dangerous: silent")
  b = newBattle({ mon("HYPNO", 2) }, mon("PIDGEY", 1, { "TACKLE", "HYDRO_PUMP", "FISSURE" }))
  T.check(has(texts(b), "alerted to Enemy PIDGEY's FISSURE!"), "Forewarn: a one-hit KO move counts 150")
end

-- Natural Cure and Regenerator on switching out.
do
  local star, slow = mon("STARYU", 2), mon("SLOWPOKE", 3)
  star.status = "poison"
  slow.hp = 10
  local b = newBattle({ star, slow, mon("PIDGEY", 1) }, mon("RATTATA", 1))
  b:takeEvents()
  b:switch(2)
  T.eq(star.status, nil, "Natural Cure: healed on switching out")
  b:switch(3)
  T.eq(slow.hp, 10 + math.floor(slow.maxHp / 3), "Regenerator: a third back")
end

-- Contact: a forced roll (0) makes the 30% fire.
local function strike(attacker, holder, moveId, queued)
  local b = newBattle({ attacker }, holder)
  b:takeEvents()
  for _, r in ipairs(queued or {}) do rolls[#rolls + 1] = r end
  b:dealDamage(attacker, holder, 5, { move = data.moves[moveId], moveId = moveId, kind = "physical" })
  rolls = {}
  return b, texts(b)
end
do
  local att = mon("RATTATA", 1)
  local _, t = strike(att, mon("PIKACHU", 1), "TACKLE", { 0 })
  T.eq(att.status, "paralyze", "Static paralyzes on contact")
  T.check(has(t, "Static!"), "with its line: " .. t)
  att = mon("RATTATA", 1)
  strike(att, mon("PIKACHU", 1), "SWIFT", { 0 })
  T.eq(att.status, nil, "not without contact (Swift)")
  att = mon("RATTATA", 1)
  strike(att, mon("PIKACHU", 1), "TACKLE")
  T.eq(att.status, nil, "not when the roll misses")
  local zap = mon("ELECTRODE", 1)
  strike(zap, mon("PIKACHU", 1), "TACKLE", { 0 })
  T.eq(zap.status, nil, "an Electric type is not paralyzed")
  att = mon("RATTATA", 1)
  strike(att, mon("MAGMAR", 1), "TACKLE", { 0 })
  T.eq(att.status, "burn", "Flame Body burns")
  att = mon("RATTATA", 1)
  strike(att, mon("NIDORAN_F", 1), "TACKLE", { 0 })
  T.eq(att.status, "poison", "Poison Point poisons")
  local muk = mon("MUK", 1)
  strike(muk, mon("NIDORAN_F", 1), "TACKLE", { 0 })
  T.eq(muk.status, nil, "not a Poison type")
  att = mon("RATTATA", 1)
  strike(att, mon("PARAS", 1), "TACKLE", { 25 })
  T.eq(att.status, "sleep", "Effect Spore: 19-29 is sleep")
  local grass = mon("ODDISH", 1)
  strike(grass, mon("PARAS", 1), "TACKLE", { 0 })
  T.eq(grass.status, nil, "a Grass type is immune to Effect Spore")
  att = mon("RATTATA", 1)
  local clef = mon("CLEFAIRY", 1)
  clef.dvs = { attack = 2, defense = 14, speed = 14, special = 14 }  -- female (Crystal's rule)
  T.eq(att.gender .. "/" .. Mon.gender(data.pokemon.CLEFAIRY, clef.dvs), "male/female", "(genders)")
  clef.gender = "female"
  local b = strike(att, clef, "TACKLE", { 0 })
  T.eq(b:volatile(att).attract, true, "Cute Charm: in love")
  local target = mon("RATTATA", 1)
  strike(mon("MUK", 3), target, "TACKLE", { 0 })
  T.eq(target.status, "poison", "Poison Touch poisons the target")
end

-- Aftermath: the holder fainted on contact.
do
  local att, boom = mon("RATTATA", 1), mon("ELECTRODE", 3)
  boom.hp = 3
  local _, t = strike(att, boom, "TACKLE")
  T.eq(att.hp, att.maxHp - math.floor(att.maxHp / 4), "Aftermath: a quarter of the attacker's HP")
  T.check(has(t, "Aftermath!") and has(t, "was hurt!"), "with its lines: " .. t)
end

-- Weak Armor, Justified, Rattled.
do
  local onix = mon("ONIX", 3)
  local b = strike(mon("RATTATA", 1), onix, "TACKLE")
  T.eq(b.stages.enemy.defense .. "/" .. b.stages.enemy.speed, "-1/2", "Weak Armor: Defense -1, Speed +2")
  b = strike(mon("RATTATA", 1), mon("ARCANINE", 3), "BITE")
  T.eq(b.stages.enemy.attack, 1, "Justified: a Dark move raises Attack")
  b = strike(mon("RATTATA", 1), mon("MAGIKARP", 3), "FURY_CUTTER")
  T.eq(b.stages.enemy.speed, 1, "Rattled: a Bug move raises Speed")
  b = newBattle({ mon("GYARADOS", 1) }, mon("MAGIKARP", 3))
  T.eq(b.stages.enemy.attack .. "/" .. b.stages.enemy.speed, "-1/1", "Rattled after Intimidate's drop")
end

-- The turn's end.
do
  local sq, ch = mon("SQUIRTLE", 3), mon("CHARMANDER", 3)
  sq.hp = 20
  local b = newBattle({ sq }, ch)
  b:takeEvents()
  b.weather, b.weatherTurns = "rain", 5
  b:betweenTurnEffects()
  T.eq(sq.hp, 20 + math.floor(sq.maxHp / 16), "Rain Dish: a sixteenth in the rain")
  b.weather, b.weatherTurns = "sun", 5
  local before = ch.hp
  b:betweenTurnEffects()
  T.eq(ch.hp, before - math.floor(ch.maxHp / 8), "Solar Power: an eighth lost in the sun")
end
do
  local paras = mon("PARAS", 2)
  paras.hp = 20
  local b = newBattle({ paras }, mon("PIDGEY", 1))
  b:takeEvents()
  b.weather, b.weatherTurns = "rain", 5
  b:betweenTurnEffects()
  T.eq(paras.hp, 20 + math.floor(paras.maxHp / 8), "Dry Skin: an eighth in the rain")
  local hp = paras.hp
  local dealt = b:hitOnce(b.enemy, paras, data.moves.WATER_GUN, { moveId = "WATER_GUN" })
  T.eq(dealt, 0, "Dry Skin drinks Water")
  T.eq(paras.hp, math.min(paras.maxHp, hp + math.floor(paras.maxHp / 4)), "a quarter back")
  local opts = { moveId = "EMBER", calculateOnly = true, noVariation = true }
  local fire = b:hitOnce(b.enemy, paras, data.moves.EMBER, opts)
  local plain = b:hitOnce(b.enemy, mon("PARAS", 1), data.moves.EMBER, opts)
  T.check(fire > plain, ("Dry Skin: Fire hits harder (%d > %d)"):format(fire, plain))
end
do
  local ch = mon("CHARMANDER", 3)
  local b = newBattle({ ch }, mon("PIDGEY", 1))
  b:takeEvents()
  local opts = { moveId = "EMBER", calculateOnly = true, noVariation = true }
  local dry = b:hitOnce(ch, b.enemy, data.moves.EMBER, opts)
  b.weather = "sun"
  local sunny = b:hitOnce(ch, b.enemy, data.moves.EMBER, opts)
  T.check(sunny > dry, ("Solar Power: Sp. Atk up in the sun (%d > %d)"):format(sunny, dry))
end
do
  local pid = mon("PIDGEY", 1)
  local b = newBattle({ mon("RATTATA", 1) }, pid)
  b:takeEvents()
  -- A Normal-type Sand Veil (Sandshrew's type swapped) shows the immunity.
  data.pokemon.SANDSHREW.types = { "NORMAL", "NORMAL" }
  b.player = mon("SANDSHREW", 1)
  b.weather, b.weatherTurns = "sandstorm", 5
  b:betweenTurnEffects()
  T.eq(b.player.hp, b.player.maxHp, "Sand Veil: the sandstorm does not hurt it")
  T.eq(pid.hp, pid.maxHp - math.floor(pid.maxHp / 8), "but it hurts the foe")
  T.eq(b:volatile(b.player).vanished, nil, "(the Dig trick is put back)")
  data.pokemon.SANDSHREW.types = { "GROUND", "GROUND" }
end
do
  local meta, lap, yan = mon("METAPOD", 1), mon("LAPRAS", 3), mon("YANMA", 1)
  meta.status, lap.status = "poison", "burn"
  local b = newBattle({ meta }, lap)
  b:takeEvents()
  b.weather, b.weatherTurns = "rain", 5
  rolls = { 0 }
  b:betweenTurnEffects()
  rolls = {}
  T.eq(meta.status, nil, "Shed Skin: healed on a good roll")
  T.eq(lap.status, nil, "Hydration: healed in the rain")
  b = newBattle({ yan }, mon("PIDGEY", 1))
  b:takeEvents()
  b.turn = 1
  b:betweenTurnEffects()
  T.eq(b.stages.player.speed, 1, "Speed Boost at the turn's end")
  b:volatile(yan).gleamingEntered = 2
  b.turn = 2
  b:betweenTurnEffects()
  T.eq(b.stages.player.speed, 1, "not on the turn it came in")
end

-- The hidden ability's chance.
do
  local n = 0
  local function roll(k) n = n + 1; return n == 1 and 0 or k - 1 end
  T.eq(Hidden.slot(roll, true), 3, "a 0 on the d20: hidden")
  T.eq(Hidden.slot(function(k) return k - 1 end, true), 2, "else the first or second")
  T.eq(Hidden.slot(function() return 0 end, false), 1, "no hidden ability: never 3")
  local hits = 0
  math.randomseed(7)
  for _ = 1, 4000 do
    local m = { species = "POLITOED" }
    Hidden.give(m, Slot, Species)
    if m.abilitySlot == 3 then hits = hits + 1 end
  end
  T.check(hits > 120 and hits < 290, ("about one in twenty is hidden (%d of 4000)"):format(hits))
  local kept = { species = "POLITOED", abilitySlot = 1 }
  T.eq(Hidden.give(kept, Slot, Species), false, "a slot already there is kept")
  local egg = { species = "POLITOED" }
  Hidden.egg(egg, { species = "POLITOED", abilitySlot = 3 }, {}, Slot, Species, function() return 0 end)
  T.eq(egg.abilitySlot, 3, "an Egg of a hidden mother: inherited (60%)")
  egg = { species = "POLITOED" }
  Hidden.egg(egg, { species = "DITTO" }, { species = "POLITOED", abilitySlot = 3 }, Slot, Species,
    function() return 0 end)
  T.eq(egg.abilitySlot, 3, "beside a Ditto, the other parent passes it")
  local wild = mon("POLITOED", 1)
  wild.abilitySlot = nil
  rolls = { 0 }
  newBattle({ mon("PIDGEY", 1) }, wild)
  rolls = {}
  T.eq(wild.abilitySlot, 3, "a wild Pokemon rolls its slot when the battle starts")
end

-- ABILITIES OFF: nothing.
do
  run.loader.modOptions.gleaming_abilities = run.loader.modOptions.gleaming_abilities or {}
  run.loader.modOptions.gleaming_abilities.abilities = false
  local b = newBattle({ mon("POLITOED", 3) }, mon("PIDGEY", 1))
  T.eq(b.weather, nil, "OFF: no Drizzle")
  local att = mon("RATTATA", 1)
  strike(att, mon("PIKACHU", 1), "TACKLE", { 0 })
  T.eq(att.status, nil, "OFF: no Static")
  local paras = mon("PARAS", 2)
  b = newBattle({ paras }, mon("PIDGEY", 1))
  b:takeEvents()
  T.check(b:hitOnce(b.enemy, paras, data.moves.WATER_GUN, { moveId = "WATER_GUN" }) > 0, "OFF: Water hurts Dry Skin")
  run.loader.modOptions.gleaming_abilities.abilities = true
end

run.release()
T.finish("gleaming_abilities wave 3")
