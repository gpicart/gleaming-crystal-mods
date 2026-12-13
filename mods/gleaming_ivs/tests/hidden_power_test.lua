-- Gleaming IVs, PR 3 (docs/dev/ivs-plan.md): Hidden Power takes the modern
-- type from the six IVs and always has 60 power; Crystal's DVs keep
-- Crystal's rule.  The sixteen types reachable, six 31s give Dark, the
-- engine's own Battle:hiddenPower wrapped (what the battle, the AI and the
-- other mods ask), Transform's copy, and the export.
--
-- No ROM: the species the tests need are typed below.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Mon = require("src.battle.gen2.Mon")
local Battle = require("src.battle.gen2.Battle")
local Ivs = require("mods.gleaming_ivs.src.Ivs")
local HiddenPower = require("mods.gleaming_ivs.src.HiddenPower")

local MOD = "mods/gleaming_ivs"

local function ivs(hp, atk, def, spe, spa, spd)
  return { hp = hp, attack = atk, defense = def, speed = spe, specialAttack = spa, specialDefense = spd }
end

-- ------------------------------------------------------------ the rule, pure

T.eq(HiddenPower.typeOf(Ivs.perfect()), "DARK", "six IVs of 31: Dark")
T.eq(HiddenPower.typeOf(Ivs.zero()), "FIGHTING", "six IVs of 0: Fighting")
-- The modern games' well-known spreads (HP, Atk, Def, Spe, SpA, SpD).
T.eq(HiddenPower.typeOf(ivs(31, 30, 30, 31, 31, 31)), "ICE", "Attack and Defense 30: Ice")
T.eq(HiddenPower.typeOf(ivs(31, 30, 31, 30, 30, 31)), "FIRE", "Attack, Speed and Sp. Atk 30: Fire")
T.eq(HiddenPower.typeOf(ivs(31, 30, 31, 31, 30, 31)), "GRASS", "Attack and Sp. Atk 30: Grass")
T.eq(HiddenPower.typeOf(ivs(31, 31, 31, 31, 30, 31)), "ELECTRIC", "Sp. Atk 30: Electric")
T.eq(HiddenPower.typeOf(ivs(31, 31, 31, 31, 30, 30)), "GROUND", "both specials 30: Ground")

do
  local seen, count = {}, 0
  for sum = 0, 63 do
    local spread = {}
    for i, key in ipairs(Ivs.ORDER) do
      spread[key] = 30 + math.floor(sum / 2 ^ (i - 1)) % 2
    end
    local t = HiddenPower.typeOf(spread)
    if not seen[t] then seen[t], count = true, count + 1 end
  end
  T.eq(count, 16, "all sixteen types are reachable")
  T.check(not seen.NORMAL, "never Normal")
end

-- Crystal's list is the engine's own.
T.eq(table.concat(HiddenPower.TYPES, ","), table.concat(Battle.HIDDEN_POWER_TYPES, ","),
  "the sixteen types in Crystal's order")

-- ------------------------------------------------------------ with the mod

local data = T.fixtures.fresh()
data.pokemon.TESTMON = { id = "TESTMON", name = "TESTMON", types = { "NORMAL", "NORMAL" },
  growthRate = "MEDIUM_FAST", dex = 1, genderRatio = 127,
  baseStats = { hp = 80, attack = 82, defense = 83, speed = 80, specialAttack = 100, specialDefense = 100 } }

local crystalBefore = { Battle.hiddenPower(nil, { dvs = { attack = 15, defense = 15, speed = 15, special = 15 } }) }

math.randomseed(20261213)
local run = T.sdk.loadMods({ MOD }, { data = data, generation = 2 })
local entry = run.mods.gleaming_ivs
T.check(entry ~= nil and entry.state == "loaded", "the mod loaded (" .. tostring(entry and entry.error) .. ")")
local exports = run.loader.exports.gleaming_ivs
local save = { party = {}, boxes = {}, player = { name = "GOLD", id = 1 } }
run.loader.events:emit("game.ready", { game = { data = data, save = save } })

local battle = setmetatable({}, Battle)

do
  local mon = Mon.new(data, "TESTMON", 50)
  exports.set(mon, Ivs.perfect(), data)
  local power, type_ = battle:hiddenPower(mon)
  T.eq(power, 60, "a Pokemon on IVs: power 60")
  T.eq(type_, "DARK", "six 31s on a real Pokemon: Dark")

  exports.set(mon, ivs(31, 30, 30, 31, 31, 31), data)
  power, type_ = battle:hiddenPower(mon)
  T.eq(type_ .. "/" .. power, "ICE/60", "the IVs it holds now: Ice, still 60")
  -- Crystal would read the table's own four keys (Attack 15, Defense 15):
  -- the mod's rule is the one asked.
  T.eq(mon.dvs.attack .. "/" .. mon.dvs.defense, "15/15", "(Crystal's keys alone would say Dark)")

  local t, p = exports.hiddenPower(mon)
  T.eq(t .. "/" .. p, "ICE/60", "the export answers type, power")
end

do
  local crystal = { dvs = { attack = 15, defense = 15, speed = 15, special = 15 } }
  local power, type_ = battle:hiddenPower(crystal)
  T.eq(type_ .. "/" .. power, crystalBefore[2] .. "/" .. crystalBefore[1],
    "Crystal's DVs (an enemy trainer's): Crystal's rule, as before the mod")
  T.eq(type_ .. "/" .. power, "DARK/70", "(Crystal: all 15 is Dark 70)")
  crystal.dvs = { attack = 12, defense = 13, speed = 0, special = 2 }
  power, type_ = battle:hiddenPower(crystal)
  T.eq(type_ .. "/" .. power, "FLYING/62", "Crystal's DVs 12/13/0/2: Flying 62")
  T.check(battle:hiddenPower({}) == nil, "no DVs at all: nil, as the engine answers")
end

do
  -- Transform: the user reads the target's table.
  local target = Mon.new(data, "TESTMON", 50)
  exports.set(target, ivs(31, 31, 31, 31, 30, 31), data)   -- Electric
  local user = { dvs = { attack = 15, defense = 15, speed = 15, special = 15 },
    volatile = { transformDvs = target.dvs } }
  local power, type_ = battle:hiddenPower(user)
  T.eq(type_ .. "/" .. power, "ELECTRIC/60", "transformed into a Pokemon on IVs: its type, 60")
  local mine = Mon.new(data, "TESTMON", 50)
  exports.set(mine, Ivs.perfect(), data)
  mine.volatile = { transformDvs = { attack = 12, defense = 12, speed = 0, special = 0 } }
  power, type_ = battle:hiddenPower(mine)
  T.eq(type_ .. "/" .. power, "FIGHTING/61", "transformed into one on DVs: Crystal's rule on its DVs")
end

do
  -- Loading twice does not stack a second wrapper.
  local Patch = require("mods.gleaming_ivs.src.Patch")
  T.eq(HiddenPower.install(Patch, Battle, Ivs), false, "the wrapper goes on once")
end

run.release()
T.finish("gleaming_ivs hidden power")
