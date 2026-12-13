-- Gleaming Comforts: CASUAL (docs/dev/casual-cup-shiny-plan.md, part 4).
-- The price rule on its own, then the mod loaded by gen1recomp's loader with
-- the engine's own Prize.award paying a trainer, the way a Gen 2 battle does.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Casual = require("mods.gleaming_comforts.src.Casual")

local MOD = "mods/gleaming_comforts"

-- ---------------------------------------------------------------- the prices

do
  T.eq(Casual.price(10000, true), 5000, "half")
  T.eq(Casual.price(1500, true), 700, "half, rounded down to 100")
  T.eq(Casual.price(150, true), 100, "never below 100")
  T.eq(Casual.price(40, true), 100, "a price under 100 costs 100")
  T.eq(Casual.price(0, true), 0, "free stays free")
  T.eq(Casual.price(-5, true), -5, "a negative amount is left alone")
  T.eq(Casual.price(1500, false), 1500, "CASUAL off: the price itself")
  T.eq(Casual.price(1499.7, false), 1499, "a whole number either way")
  T.eq(Casual.price(nil, true), 0, "no price: nothing")
end

-- ---------------------------------------------------------------- the pay

do
  local opts = { baseMoney = 48, level = 30, amuletCoin = true }
  local out = Casual.awardOpts(opts, true)
  T.eq(out.baseMoney, 96, "the base doubled")
  T.eq(out.level .. "," .. tostring(out.amuletCoin), "30,true", "the rest kept")
  T.eq(opts.baseMoney, 48, "the engine's own table is not changed")
  T.check(Casual.awardOpts(opts, false) == opts, "CASUAL off: the same table")
  T.eq(Casual.awardOpts(nil, true), nil, "no options: none")
end

-- ---------------------------------------------------- the mod in the engine

local data = T.fixtures.fresh()
local run = T.sdk.loadMods({ MOD }, { data = data, generation = 2 })
local entry = run.mods.gleaming_comforts
T.check(entry ~= nil and entry.state == "loaded", "the mod loaded (" .. tostring(entry and entry.error) .. ")")
local loader = run.loader
local exports = loader.exports.gleaming_comforts

local function setOption(key, value)
  loader.modOptions = loader.modOptions or {}
  loader.modOptions.gleaming_comforts = loader.modOptions.gleaming_comforts or {}
  loader.modOptions.gleaming_comforts[key] = value
end

do
  local rows = loader.optionSchemas and loader.optionSchemas.gleaming_comforts or {}
  local seen, last = {}, nil
  for _, row in ipairs(rows) do seen[row.label] = row.default; last = row.label end
  T.eq(seen["CASUAL"], false, "CASUAL starts OFF (it changes what money is worth)")
  T.eq(last, "CASUAL", "CASUAL is the group's last row")
end

local Prize = require("src.battle.gen2.Prize")
local function pay(amulet)
  local save = { player = { money = 0 }, mom = {} }
  local award = Prize.award(save, { baseMoney = 48, level = 30, amuletCoin = amulet })
  return save.player.money, award.total
end

do
  T.eq(exports.casual(), false, "off by default")
  T.eq(exports.price(3000), 3000, "off: the price itself")
  local money, total = pay(false)
  T.eq(money .. "," .. total, "5760,5760", "off: Crystal's pay (48 x 30, four quarters)")

  setOption("casual", true)
  T.eq(exports.casual(), true, "on")
  T.eq(exports.price(3000), 1500, "on: half")
  money, total = pay(false)
  T.eq(money .. "," .. total, "11520,11520", "on: trainers pay double, and the line says so")
  money, total = pay(true)
  T.eq(money .. "," .. total, "23040,23040", "the Amulet Coin doubles the doubled pay")

  local save = { player = { money = 0 }, mom = { active = true, savingMoney = true, savedMoney = 0 } }
  Prize.award(save, { baseMoney = 48, level = 30 })
  T.eq(save.player.money .. "," .. save.mom.savedMoney, "8640,2880", "Mom's quarter comes out of the doubled pay")

  setOption("casual", false)
  money = pay(false)
  T.eq(money, 5760, "switched off: Crystal's pay again at once")
end

T.finish("gleaming_comforts casual")
