-- Gleaming Frontier PR 2 (docs/dev/frontier-plan.md): the training items,
-- the mod loaded by gen1recomp's own loader (tests/modkit), a defeated
-- Pokemon paid by the engine's real Battle:awardExperience and the turn's
-- Speed read by the real Battle:effectiveSpeed.
--
-- No ROM: the two species and the items are typed below in the shape
-- gen1recomp's import writes them.  Gleaming EVs is another mod, so its
-- part is played by a stand-in: a gain that pays EVs as it does, and its
-- exports (MAX, TOTAL, isEvs, get).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Battle = require("src.battle.gen2.Battle")
local Mon = require("src.battle.gen2.Mon")
local Training = require("mods.gleaming_frontier.src.Training")

local MOD = "mods/gleaming_frontier"

local function evs(hp, atk, def, spe, spa, spd)
  return { hp = hp, attack = atk, defense = def, speed = spe, specialAttack = spa, specialDefense = spd }
end

-- ---------------------------------------------------------- the rules

T.eq(#Training.LIST, 7, "seven items")
for _, entry in ipairs(Training.LIST) do
  T.check(#entry.name <= 12, entry.id .. ": a name of 12 letters at most")
  local a, b = entry.description:match("^(.-)<NEXT>(.*)$")
  T.check(a and #a <= 18 and #b <= 18, entry.id .. ": two lines of 18 at most")
end
T.check(Training.NEEDS_EVS.POWER_LENS and not Training.NEEDS_EVS.MACHO_BRACE, "only the Power items need EVs")
T.check(Training.slows("MACHO_BRACE", false), "the brace always halves Speed")
T.check(not Training.slows("POWER_ANKLET", false), "a Power item without EVs does nothing, Speed included")
T.check(Training.slows("POWER_ANKLET", true), "with EVs it halves Speed")
T.check(not Training.slows("LEFTOVERS", true) and not Training.slows(nil, true), "other items do not")

do
  local e = evs(0, 0, 0, 0, 0, 0)
  Training.evBonus("POWER_LENS", e, evs(0, 0, 0, 0, 0, 0), false, 252, 510)
  T.eq(e.specialAttack, 8, "POWER LENS: 8 Special Attack")
  Training.evBonus("POWER_LENS", e, evs(0, 0, 0, 0, 8, 0), true, 252, 510)
  T.eq(e.specialAttack, 24, "Pokerus doubles the 8")
  e = evs(0, 0, 0, 0, 248, 0)
  Training.evBonus("POWER_LENS", e, e, false, 252, 510)
  T.eq(e.specialAttack, 252, "stopped at 252 a stat")
  e = evs(252, 252, 0, 0, 0, 0)
  Training.evBonus("POWER_BELT", e, e, false, 252, 510)
  T.eq(e.defense, 6, "and at 510 in all")
  e = evs(0, 0, 0, 3, 0, 0)
  Training.evBonus("MACHO_BRACE", e, evs(0, 0, 0, 1, 0, 0), false, 252, 510)
  T.eq(e.speed, 5, "the brace adds what was just gained once more")
  local s = { hp = 100, attack = 65530, defense = 0, speed = 0, special = 0 }
  Training.statExpBonus("MACHO_BRACE", s, { hp = 40, attack = 45, defense = 0, speed = 0, special = 0 })
  T.eq(s.hp .. "," .. s.attack, "140,65535", "stat experience: once more, up to 65535")
  Training.statExpBonus("POWER_WEIGHT", s, { hp = 40 })
  T.eq(s.hp, 140, "a Power item adds no stat experience")
end

-- ---------------------------------------------------------- the mod

local data = {
  pokemon = {
    growthRates = { GROWTH_SLOW = { numerator = 5, denominator = 4, squared = 0, linear = 0, constant = 0 } },
    MACHOP = {
      id = "MACHOP", index = 66, name = "MACHOP",
      baseStats = { hp = 70, attack = 80, defense = 50, speed = 35, specialAttack = 35, specialDefense = 35 },
      types = { "NORMAL", "NORMAL" }, catchRate = 180, baseExp = 75, growthRate = "GROWTH_SLOW",
      genderRatio = 63, levelMoves = { { level = 1, move = "TACKLE" } }, evolutions = {},
    },
    PIDGEY = {
      id = "PIDGEY", index = 16, name = "PIDGEY",
      baseStats = { hp = 40, attack = 45, defense = 40, speed = 56, specialAttack = 35, specialDefense = 35 },
      types = { "NORMAL", "NORMAL" }, catchRate = 255, baseExp = 55, growthRate = "GROWTH_SLOW",
      genderRatio = 127, levelMoves = { { level = 1, move = "TACKLE" } }, evolutions = {},
    },
  },
  moves = { TACKLE = { id = "TACKLE", name = "TACKLE", power = 35, type = "NORMAL", accuracy = 95, pp = 35,
    effect = "EFFECT_NORMAL_HIT" } },
  text = require("tests.gen2_battle_text_fixture")(),
  type_chart = { battleRules = require("tests.gen2_battle_rules_fixture")(),
    types = { NORMAL = { id = "NORMAL", index = 0, category = "physical" } }, matchups = {} },
  items = {
    EXP_SHARE = { id = "EXP_SHARE", name = "EXP.SHARE", index = 57, price = 3000, pocket = "ITEM",
      pocketId = 1, fieldMenu = "ITEMMENU_NOUSE", battleMenu = "ITEMMENU_NOUSE", canToss = true,
      canSelect = false, heldEffect = "HELD_NONE", heldParameter = 0, description = "Shares battle EXP.<NEXT>Points." },
    LEFTOVERS = { id = "LEFTOVERS", name = "LEFTOVERS", heldEffect = "HELD_LEFTOVERS", heldParameter = 10 },
  },
}

local run = T.sdk.loadMods({ MOD }, { data = data, generation = 2 })
local entry = run.mods.gleaming_frontier
T.check(entry ~= nil and entry.state == "loaded", "the mod loaded (" .. tostring(entry and entry.error) .. ")")
data = run.data or data
local exports = run.loader.exports.gleaming_frontier
T.eq(table.concat(exports.TRAINING_ITEMS, ","),
  "MACHO_BRACE,POWER_WEIGHT,POWER_BRACER,POWER_BELT,POWER_LENS,POWER_BAND,POWER_ANKLET",
  "the seven ids are exported for the shop")
T.check(exports.TRAINING_NEEDS_EVS.POWER_BAND and not exports.TRAINING_NEEDS_EVS.MACHO_BRACE,
  "with the ones that need Gleaming EVs")

for _, e in ipairs(Training.LIST) do
  local item = data.items[e.id]
  T.check(item ~= nil, e.id .. " is an item")
  if item then
    T.eq(item.name, e.name, e.id .. ": its name")
    T.eq(item.heldEffect, "HELD_NONE", e.id .. ": no held effect of Crystal's")
    T.eq(item.pocket .. "/" .. item.fieldMenu, "ITEM/ITEMMENU_NOUSE", e.id .. ": held, not used from the pack")
    T.eq(item.bagPocket, "HELD", e.id .. ": in the bag's Held items pocket (Gleaming Menus)")
    T.check(item.index ~= nil and item.index ~= data.items.EXP_SHARE.index, e.id .. ": an index of its own")
  end
end

local perfect = { attack = 15, defense = 15, speed = 15, special = 15 }
perfect.hp = Mon.hpDV(perfect)
local PLAYER_ID = 31337

local function fight(item, statExp, pokerus)
  local mon = Mon.new(data, "MACHOP", 20, { dvs = perfect })
  mon.otId = PLAYER_ID
  mon.item = item
  mon.pokerus = pokerus
  if statExp then mon.statExp = statExp end
  local wild = Mon.new(data, "PIDGEY", 14, { dvs = perfect })
  local battle = Battle.new({ data = data, party = { mon }, wild = wild,
    save = { player = { id = PLAYER_ID, badges = {} } },
    random = function(n) return (n or 1) > 1 and 1 or 0 end })
  battle.participants = { [1] = true }
  battle:awardExperience(wild)
  battle:takeEvents()
  return mon, battle
end

-- Crystal's stat experience: Pidgey gives its base stats.
do
  local plain = fight(nil)
  T.eq(plain.statExp.hp .. "," .. plain.statExp.speed, "40,56", "nothing held: Crystal's stat experience")
  local braced = fight("MACHO_BRACE")
  T.eq(braced.statExp.hp .. "," .. braced.statExp.speed .. "," .. braced.statExp.special, "80,112,70",
    "MACHO BRACE: twice Crystal's stat experience")
  local virus = fight("MACHO_BRACE", nil, 0x14)
  T.eq(virus.statExp.hp, 160, "with Pokerus: four times")
  local power = fight("POWER_WEIGHT")
  T.eq(power.statExp.hp, 40, "a Power item without Gleaming EVs gives nothing more")
end

-- Speed in battle.
do
  local mon, battle = fight(nil)
  local base = battle:effectiveSpeed(mon)
  mon.item = "MACHO_BRACE"
  T.eq(battle:effectiveSpeed(mon), math.floor(base / 2), "MACHO BRACE halves Speed")
  mon.item = "POWER_ANKLET"
  T.eq(battle:effectiveSpeed(mon), base, "a Power item without Gleaming EVs does not")
  mon.item = "LEFTOVERS"
  T.eq(battle:effectiveSpeed(mon), base, "another item does not")
end

-- With Gleaming EVs: its stand-in pays Pidgey's yield (1 Speed) once per
-- defeated Pokemon, Pokerus doubling, as that mod does.
do
  local function isEvs(s) return type(s) == "table" and s.special == nil and s.specialAttack ~= nil end
  local fake = { MAX = 252, TOTAL = 510, isEvs = isEvs,
    get = function(mon)
      if not isEvs(mon.statExp) then mon.statExp = evs(0, 0, 0, 0, 0, 0) end
      local out = {}
      for k, v in pairs(mon.statExp) do out[k] = v end
      return out
    end }
  -- The engine's gain under the wrap is replaced by the stand-in's.
  local wrapped = Mon.gainStatExp
  local inner
  for i = 1, 10 do
    local name, value = debug.getupvalue(wrapped, i)
    if name == nil then break end
    if name == "original" then inner = { i = i, value = value } end
  end
  T.check(inner ~= nil, "(the wrap holds the engine's gain)")
  local paid = {}
  debug.setupvalue(wrapped, inner.i, function(mon, _, _, doubled)
    if paid[mon] then return {} end
    paid[mon] = true
    mon.statExp.speed = mon.statExp.speed + (doubled and 2 or 1)
    return { speed = doubled and 2 or 1 }
  end)
  local before = Training.evs
  Training.evs = function() return fake end

  local braced = fight("MACHO_BRACE", evs(0, 0, 0, 0, 0, 0))
  T.eq(braced.statExp.speed, 2, "MACHO BRACE: twice the EVs")
  local lens = fight("POWER_LENS", evs(0, 0, 0, 0, 0, 0))
  T.eq(lens.statExp.speed .. "," .. lens.statExp.specialAttack, "1,8", "POWER LENS: the yield and 8 Special Attack")
  local virus = fight("POWER_LENS", evs(0, 0, 0, 0, 0, 0), 0x14)
  T.eq(virus.statExp.speed .. "," .. virus.statExp.specialAttack, "2,16", "Pokerus doubles both")
  local old = fight("POWER_BAND", { hp = 5000, attack = 0, defense = 0, speed = 0, special = 0 })
  T.eq(old.statExp.specialDefense, 8, "a Pokemon on Crystal's words is converted first, then trained")
  local full = fight("POWER_BRACER", evs(252, 252, 6, 0, 0, 0))
  T.eq(full.statExp.attack, 252, "510 in all: nothing more")

  -- Paid once per defeated Pokemon, as Gleaming EVs pays.
  local mon = Mon.new(data, "MACHOP", 20, { dvs = perfect })
  mon.otId, mon.item, mon.statExp = PLAYER_ID, "POWER_BELT", evs(0, 0, 0, 0, 0, 0)
  local wild = Mon.new(data, "PIDGEY", 14, { dvs = perfect })
  local battle = Battle.new({ data = data, party = { mon }, wild = wild,
    save = { player = { id = PLAYER_ID, badges = {} } }, random = function() return 0 end })
  battle.participants = { [1] = true }
  battle:awardExperience(wild)
  Mon.gainStatExp(mon, data.pokemon.PIDGEY, 1, false, false)
  T.eq(mon.statExp.defense, 16, "a gain outside a battle's award pays too (8 + 8)")

  local slow = fight("POWER_ANKLET", evs(0, 0, 0, 0, 0, 0))
  local _, bt = fight(nil, evs(0, 0, 0, 0, 0, 0))
  local base = bt:effectiveSpeed(slow)
  slow.item = nil
  T.eq(base, math.floor(bt:effectiveSpeed(slow) / 2), "with Gleaming EVs a Power item halves Speed")

  Training.evs = before
  debug.setupvalue(wrapped, inner.i, inner.value)
end

run.release()
T.finish("gleaming_frontier training items")
