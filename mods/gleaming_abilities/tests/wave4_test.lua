-- Gleaming Abilities, PR 7 (docs/dev/abilities-plan.md): wave 4, the hard
-- ones and what was left, one check at least per ability, on the engine's
-- own battle (Battle.new) with the mod loaded by gen1recomp's loader.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Mon = require("src.battle.gen2.Mon")
local Battle = require("src.battle.gen2.Battle")
local Runtime = require("src.mods.Runtime")
local Wave4 = require("mods.gleaming_abilities.src.Wave4")

local MOD = "mods/gleaming_abilities"

local function species(id, index, types, speed)
  return {
    id = id, index = index, name = id,
    baseStats = { hp = 80, attack = 80, defense = 80, speed = speed or 50, specialAttack = 80, specialDefense = 80 },
    types = types, catchRate = 45, baseExp = 100, growthRate = "GROWTH_SLOW",
    genderRatio = 127, levelMoves = {}, evolutions = {},
  }
end

local function move(id, power, type_, effect, chance, accuracy)
  return { id = id, name = id:gsub("_", " "), power = power, type = type_, accuracy = accuracy or 100,
    accuracyRaw = 255, pp = 20, effect = effect or "EFFECT_NORMAL_HIT",
    effectChance = chance or 0, effectChanceRaw = chance and math.floor(chance * 255 / 100) or 0 }
end

local N, W, P = { "NORMAL", "NORMAL" }, { "WATER", "WATER" }, { "POISON", "POISON" }
local data = {
  pokemon = {
    growthRates = { GROWTH_SLOW = { numerator = 5, denominator = 4, squared = 0, linear = 0, constant = 0 } },
    PINSIR = species("PINSIR", 127, { "BUG", "BUG" }, 85),
    ESPEON = species("ESPEON", 196, { "PSYCHIC_TYPE", "PSYCHIC_TYPE" }, 110),
    WEEZING = species("WEEZING", 110, P, 60),
    KOFFING = species("KOFFING", 109, P, 35),
    GYARADOS = species("GYARADOS", 130, { "WATER", "FLYING" }, 81),
    DITTO = species("DITTO", 132, N, 48),
    QUAGSIRE = species("QUAGSIRE", 195, W, 35),
    SHUCKLE = species("SHUCKLE", 213, { "BUG", "ROCK" }, 5),
    NIDOKING = species("NIDOKING", 34, P, 85),
    CLOYSTER = species("CLOYSTER", 91, W, 70),
    OCTILLERY = species("OCTILLERY", 224, W, 45),
    EXEGGUTOR = species("EXEGGUTOR", 103, { "GRASS", "PSYCHIC_TYPE" }, 55),
    SNEASEL = species("SNEASEL", 215, { "DARK", "ICE" }, 115),
    CROBAT = species("CROBAT", 169, P, 130),
    ZAPDOS = species("ZAPDOS", 145, { "ELECTRIC", "FLYING" }, 100),
    HITMONLEE = species("HITMONLEE", 106, { "FIGHTING", "FIGHTING" }, 87),
    ARBOK = species("ARBOK", 24, P, 80),
    MUK = species("MUK", 89, P, 50),
    TENTACRUEL = species("TENTACRUEL", 73, W, 100),
    TAUROS = species("TAUROS", 128, N, 110),
    MACHAMP = species("MACHAMP", 68, { "FIGHTING", "FIGHTING" }, 55),
    GENGAR = species("GENGAR", 94, { "GHOST", "POISON" }, 110),
    GOLDUCK = species("GOLDUCK", 55, W, 85),
    CLEFABLE = species("CLEFABLE", 36, N, 60),
    SNORLAX = species("SNORLAX", 143, N, 30),
    RATTATA = species("RATTATA", 19, N, 72),
  },
  moves = {
    TACKLE = move("TACKLE", 40, "NORMAL"),
    EMBER = move("EMBER", 40, "FIRE"),
    WATER_GUN = move("WATER_GUN", 40, "WATER"),
    GROWL = move("GROWL", 0, "NORMAL", "EFFECT_ATTACK_DOWN"),
    FLAME_HIT = move("FLAME_HIT", 60, "FIRE", "EFFECT_BURN_HIT", 100),
    PIN_MISSILE = move("PIN_MISSILE", 14, "BUG", "EFFECT_MULTI_HIT"),
    ABSORB = move("ABSORB", 20, "GRASS", "EFFECT_LEECH_HIT"),
    DOUBLE_EDGE = move("DOUBLE_EDGE", 120, "NORMAL", "EFFECT_RECOIL_HIT"),
    STRUGGLE = move("STRUGGLE", 50, "NORMAL", "EFFECT_RECOIL_HIT"),
  },
  text = require("tests.gen2_battle_text_fixture")(),
  type_chart = { battleRules = require("tests.gen2_battle_rules_fixture")(),
    types = {
      NORMAL = { id = "NORMAL", index = 0, category = "physical" },
      BUG = { id = "BUG", index = 7, category = "physical" },
      POISON = { id = "POISON", index = 3, category = "physical" },
      FIRE = { id = "FIRE", index = 20, category = "special" },
      WATER = { id = "WATER", index = 21, category = "special" },
      GRASS = { id = "GRASS", index = 22, category = "special" },
    }, matchups = {} },
  items = {
    BERRY = { id = "BERRY", name = "BERRY", heldEffect = "HELD_BERRY", heldParameter = 10 },
    LEFTOVERS = { id = "LEFTOVERS", name = "LEFTOVERS", heldEffect = "HELD_LEFTOVERS", heldParameter = 10 },
    NUGGET = { id = "NUGGET", name = "NUGGET" },
  },
}

local run = T.sdk.loadMods({ MOD }, { data = data, generation = 2 })
local entry = run.mods.gleaming_abilities
T.check(entry ~= nil and entry.state == "loaded", "the mod loaded (" .. tostring(entry and entry.error) .. ")")
local ab = run.loader.exports.gleaming_abilities
for _, id in ipairs(Wave4.WORKS) do T.eq(ab.works(id), true, id .. " works") end
T.eq(ab.works("PICKUP"), false, "Pickup waits for the outside-battle pull request")
T.check(type(ab.weather) == "function" and type(ab.indirectOk) == "function", "weather and indirectOk exported")

local EVEN = { attack = 15, defense = 15, speed = 15, special = 15 }  -- slot 1
local function mon(id, slot, moves)
  local m = Mon.new(data, id, 40, { dvs = EVEN })
  m.hp = m.maxHp
  m.abilitySlot = slot or 1
  m.moves = {}
  for i, mv in ipairs(moves or { "TACKLE", "EMBER" }) do m.moves[i] = { id = mv, pp = 20 } end
  return m
end

-- `byte` answers BattleRandom's 0-255 rolls (100: no critical, every hit
-- lands, added effects at 100% only); `small` the rest.
local R = { byte = 100, small = 1 }
local function newBattle(party, wild)
  return Battle.new({ data = data, party = party, wild = wild,
    save = { player = { id = 1, badges = {} } },
    random = function(n)
      if R.fn then local v = R.fn(n) if v ~= nil then return v end end
      if n == 256 then return R.byte end
      return (n or 1) > 1 and math.min(R.small, n - 1) or 0
    end })
end

local function texts(b)
  local out = {}
  for _, e in ipairs(b:takeEvents()) do
    if e.text then out[#out + 1] = (e.text:gsub("[\n\v]", " ")) end
  end
  return table.concat(out, " | ")
end

local function has(t, s) return t:find(s, 1, true) ~= nil end

local function hit(b, a, d, moveId)
  b.firstMover = b:sideOf(a)
  local before = d.hp
  b:useMove(a, d, moveId)
  return before - d.hp
end

-- Mold Breaker: the line on entering; Magic Bounce does not answer it.
do
  local pinsir = mon("PINSIR", 2, { "GROWL", "TACKLE" })
  local espeon = mon("ESPEON", 3)
  local b = newBattle({ pinsir }, espeon)
  T.check(has(texts(b), "PINSIR's Mold Breaker!"), "Mold Breaker says so on entering")
  b:useMove(pinsir, espeon, "GROWL")
  T.eq(b.stages.enemy.attack, -1, "Mold Breaker's Growl goes through Magic Bounce")
  T.eq(b.stages.player.attack, 0, "and is not bounced")
  b.gleamingBreaker = pinsir
  T.eq(ab.active(b, espeon), nil, "a breakable ability reads none during the move")
  b.gleamingBreaker = nil
  T.eq(ab.active(b, espeon), "MAGIC_BOUNCE", "and comes back after")
end

-- Magic Bounce: the move goes back; the user's PP is spent.
do
  local rattata = mon("RATTATA", 1, { "GROWL", "TACKLE" })
  local espeon = mon("ESPEON", 3)
  local b = newBattle({ rattata }, espeon)
  b:takeEvents()
  b:useMove(rattata, espeon, "GROWL")
  T.eq(b.stages.player.attack, -1, "Magic Bounce sends Growl back")
  T.eq(b.stages.enemy.attack, 0, "the holder keeps its Attack")
  T.eq(rattata.moves[1].pp, 19, "the user's PP is spent")
  local t = texts(b)
  T.check(has(t, "Magic Bounce!") and has(t, "bounced back"), "the lines: " .. t)
end

-- Neutralizing Gas: Intimidate stays quiet; the gas wears off on fainting.
do
  local gy = mon("GYARADOS", 1)
  local weezing = mon("WEEZING", 2)
  local b = newBattle({ gy }, weezing)
  T.eq(b.stages.enemy.attack, 0, "Intimidate does nothing under Neutralizing Gas")
  T.eq(ab.active(b, gy), nil, "Gyarados's ability reads none")
  local t = texts(b)
  T.check(has(t, "Neutralizing gas") and has(t, "filled the area"), "the gas line: " .. t)
  T.check(not has(t, "Intimidate!"), "no Intimidate line")
  weezing.hp = 0
  b:announceEnemyFaint()
  T.check(has(texts(b), "gas wore off"), "the gas wears off when its holder faints")
  T.eq(ab.active(b, gy), "INTIMIDATE", "and abilities come back")
end

-- Imposter: transforms (after the send-outs) and takes the foe's ability.
do
  local gy = mon("GYARADOS", 1)
  local ditto = mon("DITTO", 3)
  local b = newBattle({ gy }, ditto)
  T.eq(ditto.species, "DITTO", "not yet: waits for the screen or the first turn")
  local screen = { battle = b, shownMon = { player = gy, enemy = ditto }, queue = {} }
  function screen:pushAll(events) for _, e in ipairs(events) do self.queue[#self.queue + 1] = e end end
  Runtime.emit("battle.started", { battle = screen })
  T.eq(ditto.species, "GYARADOS", "Imposter transformed")
  T.eq(screen.shownMon.enemy.species, "DITTO", "the screen still shows a Ditto until the transform line")
  T.eq(ab.active(b, ditto), "INTIMIDATE", "and has the foe's ability")
  local t = {}
  for _, e in ipairs(screen.queue) do if e.text then t[#t + 1] = e.text:gsub("[\n\v]", " ") end end
  t = table.concat(t, " | ")
  T.check(has(t, "Imposter!"), "the Imposter line: " .. t)
  -- No screen: the first turn.
  local gy2, ditto2 = mon("GYARADOS", 1), mon("DITTO", 3)
  local b2 = newBattle({ gy2 }, ditto2)
  b2:takeTurn({ kind = "move", move = "TACKLE" })
  T.eq(ditto2.volatile and ditto2.volatile.transformed, true, "with no screen, at the first turn")
end

-- Unaware: the foe's Attack stages left out; its own sums ignore Defense.
do
  local rattata = mon("RATTATA", 1)
  local quag = mon("QUAGSIRE", 3)
  local b = newBattle({ rattata }, quag)
  local def = data.moves.TACKLE
  local base = b:hitOnce(rattata, quag, def, { calculateOnly = true })
  b.stages.player.attack = 4
  local boosted = b:hitOnce(rattata, quag, def, { calculateOnly = true })
  T.eq(boosted, base, "Unaware ignores the attacker's +4")
  local q1 = b:hitOnce(quag, rattata, def, { calculateOnly = true })
  b.stages.player.defense = 6
  local q2 = b:hitOnce(quag, rattata, def, { calculateOnly = true })
  T.eq(q2, q1, "and the defender's +6 when it attacks")
  local plain = mon("QUAGSIRE", 1)
  local b2 = newBattle({ mon("RATTATA", 1) }, plain)
  local p1 = b2:hitOnce(b2.player, plain, def, { calculateOnly = true })
  b2.stages.player.attack = 4
  T.check(b2:hitOnce(b2.player, plain, def, { calculateOnly = true }) > p1, "without Unaware the +4 counts")
end

-- Contrary.
do
  local rattata = mon("RATTATA", 1, { "GROWL" })
  local shuckle = mon("SHUCKLE", 3)
  local b = newBattle({ rattata }, shuckle)
  b:useMove(rattata, shuckle, "GROWL")
  T.eq(b.stages.enemy.attack, 1, "Contrary turns Growl into a rise")
end

-- Sheer Force: no burn, 30% more.
do
  local plain, sheer = mon("NIDOKING", 1, { "FLAME_HIT" }), mon("NIDOKING", 3, { "FLAME_HIT" })
  local b1 = newBattle({ plain }, mon("SNORLAX", 1))
  local b2 = newBattle({ sheer }, mon("SNORLAX", 1))
  local d1 = b1:hitOnce(plain, b1.enemy, data.moves.FLAME_HIT, { calculateOnly = true })
  local d2 = b2:hitOnce(sheer, b2.enemy, data.moves.FLAME_HIT, { calculateOnly = true })
  T.check(d2 > d1 and d2 <= math.ceil(d1 * 1.35), ("Sheer Force hits harder (%d vs %d)"):format(d2, d1))
  b1:useMove(plain, b1.enemy, "FLAME_HIT")
  b2:useMove(sheer, b2.enemy, "FLAME_HIT")
  T.eq(b1.enemy.status, "burn", "without it the 100% burn lands")
  T.eq(b2.enemy.status, nil, "with it the burn never comes")
end

-- Skill Link: five hits.
do
  local cloyster = mon("CLOYSTER", 2, { "PIN_MISSILE" })
  local b = newBattle({ cloyster }, mon("SNORLAX", 1))
  b:takeEvents()
  b:useMove(cloyster, b.enemy, "PIN_MISSILE")
  local n = 0
  for _, e in ipairs(b:takeEvents()) do if e.kind == "damage" and e.side == "enemy" then n = n + 1 end end
  T.eq(n, 5, "Skill Link hits five times")
  local plain = mon("CLOYSTER", 1, { "PIN_MISSILE" })
  local b2 = newBattle({ plain }, mon("SNORLAX", 1))
  b2:takeEvents()
  b2:useMove(plain, b2.enemy, "PIN_MISSILE")
  n = 0
  for _, e in ipairs(b2:takeEvents()) do if e.kind == "damage" and e.side == "enemy" then n = n + 1 end end
  T.check(n < 5, "without it fewer (" .. n .. ")")
end

-- Moody, at the turn's end.
do
  local octillery = mon("OCTILLERY", 3)
  local b = newBattle({ octillery }, mon("SNORLAX", 1))
  b:betweenTurnEffects()
  local ups, downs = 0, 0
  for _, s in ipairs(Wave4.MOODY_STATS) do
    local v = b.stages.player[s]
    if v == 2 then ups = ups + 1 elseif v == -1 then downs = downs + 1 end
  end
  T.eq(ups .. "/" .. downs, "1/1", "Moody: one stat +2, another -1")
  T.check(has(texts(b), "Moody!"), "with its line")
end

-- Harvest: a Berry eaten comes back (always in sunlight).
do
  local egg = mon("EXEGGUTOR", 3)
  egg.item = "BERRY"
  egg.hp = 10
  local b = newBattle({ egg }, mon("SNORLAX", 1))
  b.weather, b.weatherTurns = "sun", 5
  b:betweenTurnEffects()
  T.eq(egg.item, "BERRY", "the Berry grew back")
  local t = texts(b)
  T.check(has(t, "recovered") and has(t, "Harvest!") and has(t, "harvested"), "eaten, then harvested: " .. t)
end

-- Pickpocket: takes the attacker's item on contact; the player's comes back.
do
  local rattata = mon("RATTATA", 1)
  rattata.item = "NUGGET"
  local sneasel = mon("SNEASEL", 3)
  local b = newBattle({ rattata }, sneasel)
  hit(b, rattata, sneasel, "TACKLE")
  T.eq(sneasel.item, "NUGGET", "Pickpocket took it")
  T.eq(rattata.item, nil, "from the attacker")
  b:endBattle("win")
  T.eq(rattata.item, "NUGGET", "the player's item comes back after the battle")
  local r2, s2 = mon("RATTATA", 1), mon("SNEASEL", 3)
  r2.item = "NUGGET"
  local b2 = newBattle({ r2 }, s2)
  hit(b2, r2, s2, "EMBER")
  T.eq(s2.item, nil, "not on a move that does not touch")
end

-- Infiltrator: through a Substitute and Reflect.
do
  local crobat = mon("CROBAT", 3)
  local foe = mon("SNORLAX", 1)
  local b = newBattle({ crobat }, foe)
  b:volatile(foe).substitute = 30
  T.check(hit(b, crobat, foe, "TACKLE") > 0, "Infiltrator hits behind the Substitute")
  T.eq(b:volatile(foe).substitute, 30, "which stays up")
  local plain = mon("CROBAT", 1)
  local foe2 = mon("SNORLAX", 1)
  local b2 = newBattle({ plain }, foe2)
  b2:volatile(foe2).substitute = 30
  T.eq(hit(b2, plain, foe2, "TACKLE"), 0, "without it the Substitute takes it")
end

-- Pressure: two PP.
do
  local rattata = mon("RATTATA", 1)
  local b = newBattle({ rattata }, mon("ZAPDOS", 1))
  T.check(has(texts(b), "Pressure!"), "Pressure says so on entering")
  b:useMove(rattata, b.enemy, "TACKLE")
  T.eq(rattata.moves[1].pp, 18, "a move aimed at it spends two PP")
end

-- Unburden: Speed doubles once the item is gone.
do
  local lee = mon("HITMONLEE", 3)
  lee.item = "NUGGET"
  local b = newBattle({ lee }, mon("SNORLAX", 1))
  local s1 = b:effectiveSpeed(lee)
  lee.item = nil
  T.eq(b:effectiveSpeed(lee), s1 * 2, "Unburden doubles Speed")
end

-- Unnerve: the foe's Berry waits.
do
  local rattata = mon("RATTATA", 1)
  rattata.item = "BERRY"
  rattata.hp = 10
  local b = newBattle({ rattata }, mon("ARBOK", 3))
  T.check(has(texts(b), "too nervous to eat"), "Unnerve's line")
  b:betweenTurnEffects()
  T.eq(rattata.item, "BERRY", "the Berry is not eaten")
end

-- Sticky Hold against Thief.
do
  local rattata = mon("RATTATA", 1)
  local muk = mon("MUK", 2)
  muk.item = "NUGGET"
  local b = newBattle({ rattata }, muk)
  b:thief(rattata, muk, { effectChanceRaw = 255 })
  T.eq(muk.item, "NUGGET", "Sticky Hold keeps the item")
end

-- Stench: one flinch in ten.
do
  local koffing = mon("KOFFING", 3)
  local foe = mon("SNORLAX", 1)
  local b = newBattle({ koffing }, foe)
  R.fn = function(n) if n == 10 then return 0 end end
  hit(b, koffing, foe, "TACKLE")
  R.fn = nil
  T.eq(b:volatile(foe).flinched, true, "Stench made it flinch")
end

-- Liquid Ooze: drain and Leech Seed hurt the drainer.
do
  local rattata = mon("RATTATA", 1, { "ABSORB" })
  local tenta = mon("TENTACRUEL", 2)
  local b = newBattle({ rattata }, tenta)
  rattata.hp = rattata.maxHp - 5
  local hp = rattata.hp
  b:takeEvents()
  b:useMove(rattata, tenta, "ABSORB")
  T.check(rattata.hp < hp, "Absorb hurt the user")
  local t = texts(b)
  T.check(has(t, "liquid ooze") and not has(t, "Sucked health"), "the ooze line: " .. t)
  b:volatile(tenta).leechSeed = true
  hp = rattata.hp
  b:tickSeedAndCurse(tenta)
  T.check(rattata.hp < hp, "Leech Seed hurt the seeder")
end

-- Anger Point: a critical hit maxes Attack.
do
  local rattata = mon("RATTATA", 1)
  local tauros = mon("TAUROS", 2)
  local b = newBattle({ rattata }, tauros)
  R.byte = 0
  hit(b, rattata, tauros, "TACKLE")
  R.byte = 100
  T.eq(b.stages.enemy.attack, 6, "Anger Point maxed Attack")
end

-- Steadfast.
do
  local machamp = mon("MACHAMP", 3)
  local b = newBattle({ machamp }, mon("SNORLAX", 1))
  b:volatile(machamp).flinched = true
  T.eq(b:canAct(machamp, "TACKLE"), false, "it flinched")
  T.eq(b.stages.player.speed, 1, "Steadfast raised Speed")
end

-- Cursed Body.
do
  local rattata = mon("RATTATA", 1)
  local gengar = mon("GENGAR", 1)
  local b = newBattle({ rattata }, gengar)
  hit(b, rattata, gengar, "TACKLE")
  T.eq(b:volatile(rattata).disabled, "TACKLE", "Cursed Body disabled Tackle")
end

-- Moxie.
do
  local gy = mon("GYARADOS", 3)
  local foe = mon("SNORLAX", 1)
  local b = newBattle({ gy }, foe)
  foe.hp = 1
  hit(b, gy, foe, "TACKLE")
  T.eq(b.stages.player.attack, 1, "Moxie raised Attack on the knockout")
end

-- Cloud Nine: no weather inside moves; no sandstorm chip; the weather stays.
do
  local function waterDamage(slot, weather)
    local foe = mon("GOLDUCK", slot)
    local user = mon("RATTATA", 1, { "WATER_GUN" })
    local b = newBattle({ user }, foe)
    b.weather, b.weatherTurns = weather, 5
    return hit(b, user, foe, "WATER_GUN"), b
  end
  local none = waterDamage(2, nil)
  local rain = waterDamage(1, "rain")
  local cloud, b = waterDamage(2, "rain")
  T.check(rain > none, "rain powers Water up")
  T.eq(cloud, none, "not with Cloud Nine out")
  T.eq(b.weather, "rain", "the rain itself stays")
  local golduck = mon("GOLDUCK", 2)
  local b2 = newBattle({ mon("RATTATA", 1) }, golduck)
  b2.weather, b2.weatherTurns = "sandstorm", 5
  local hp = b2.player.hp
  b2:tickWeather()
  T.eq(b2.player.hp, hp, "no sandstorm chip under Cloud Nine")
  T.eq(ab.weather(b2), nil, "exports.weather reads none")
end

-- Magic Guard: no poison, recoil or sandstorm.
do
  local clef = mon("CLEFABLE", 2, { "DOUBLE_EDGE" })
  local b = newBattle({ clef }, mon("SNORLAX", 1))
  clef.status = "poison"
  local hp = clef.hp
  b:tickStatus(clef)
  T.eq(clef.hp, hp, "no poison damage")
  b:takeEvents()
  hit(b, clef, b.enemy, "DOUBLE_EDGE")
  T.eq(clef.hp, hp, "no recoil")
  T.check(not has(texts(b), "recoil"), "and no recoil line")
  b.weather, b.weatherTurns = "sandstorm", 5
  b:tickWeather()
  T.eq(clef.hp, hp, "no sandstorm chip")
  T.eq(ab.indirectOk(b, clef), false, "indirectOk says no")
end

-- ABILITIES OFF: nothing.
do
  run.loader.modOptions.gleaming_abilities = run.loader.modOptions.gleaming_abilities or {}
  run.loader.modOptions.gleaming_abilities.abilities = false
  T.eq(ab.on(), false, "(OFF)")
  local rattata = mon("RATTATA", 1, { "GROWL" })
  local shuckle = mon("SHUCKLE", 3)
  local b = newBattle({ rattata }, shuckle)
  b:useMove(rattata, shuckle, "GROWL")
  T.eq(b.stages.enemy.attack, -1, "OFF: Contrary does nothing")
  run.loader.modOptions.gleaming_abilities.abilities = true
end

run.release()
T.finish("gleaming_abilities wave 4")
