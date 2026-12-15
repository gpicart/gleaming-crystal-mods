-- The basement's services, bought one by one at Nora's desk
-- (docs/dev/house-plan.md, decisions 3 and 11; pull request 3).
--
-- Pure: what each upgrade costs, from when it is sold, what it needs, and
-- what Nora offers a save.  Tested without LOVE (tests/agent_test.lua).
-- What each service does in the house comes with its own pull request; this
-- file only keeps the record of what was bought (the save key "upgrades",
-- a table key -> true).
--
-- Crystal's trainers pay four times their class's base reward times the
-- level of their last Pokemon (ComputeTrainerReward).  Every trainer of the
-- ROM fought once pays about ¥442,000, about ¥141,000 of it by the trainers
-- whose last Pokemon is level 25 or lower (the fourth badge's part of the
-- game); Gleaming's prices were set against ¥536,000.  So Gleaming's prices
-- stay: the house and every upgrade are ¥139,500, about a third of a first
-- pass (docs/dev/house-plan.md, "Prices").
local Upgrades = {}

-- The save keys (shared with the rest of the mod).
Upgrades.KEY = "upgrades"
Upgrades.OWNED = "owned"

-- The house's own price, and the badges from which Nora sells it.
Upgrades.HOUSE_PRICE = 10000
Upgrades.HOUSE_BADGES = 4

-- With the option CHEAP IMPROVEMENTS each upgrade costs this (the house
-- keeps its price).
Upgrades.CHEAP_PRICE = 100

-- `badges`: the badge count from which it is sold (Johto's and Kanto's
-- together); `hof`: from the Hall of Fame; `needs`: another upgrade bought
-- first; `mods`: sold only when one of these mods is installed.
Upgrades.LIST = {
  record = { badges = 0, price = 2000, label = "RECORD PLAYER" },
  dummy = { badges = 3, price = 5000, label = "DUMMY" },
  daycare = { badges = 3, price = 7500, label = "DAY CARE" },
  tms = { badges = 4, price = 7500, label = "TM COUNTER" },
  tutor = { badges = 4, price = 7500, label = "TUTOR MASTER", mods = { "gleaming_moveset" } },
  garden = { badges = 5, price = 5000, label = "GARDEN" },
  gardener = { badges = 5, price = 5000, label = "GARDENER" },
  shop = { badges = 6, price = 10000, label = "CATALOGUE" },
  boutique = { badges = 6, price = 10000, label = "BOUTIQUE", needs = "shop" },
  trainer = { hof = true, price = 25000, label = "TRAINER",
    mods = { "gleaming_evs", "gleaming_ivs", "gleaming_natures" } },
  pen1 = { badges = 0, price = 10000, label = "PEN LVL 1" },
  pen2 = { badges = 0, price = 15000, label = "PEN LVL 2", needs = "pen1" },
  pen3 = { badges = 0, price = 20000, label = "PEN LVL 3", needs = "pen2" },
}

-- Nora's order: by milestone, the pen's levels last.
Upgrades.ORDER = { "record", "dummy", "daycare", "tms", "tutor", "garden", "gardener", "shop", "boutique",
  "trainer", "pen1", "pen2", "pen3" }

-- ------------------------------------------------------------ the record

local function get(store, key)
  if type(store) ~= "table" then return nil end
  if type(store.get) == "function" then return store:get(key) end
  return store[key]
end

local function set(store, key, value)
  if type(store) ~= "table" then return end
  if type(store.set) == "function" then return store:set(key, value) end
  store[key] = value
end

-- Whether the house is bought (`store`: the mod's save, or a plain table).
function Upgrades.owned(store)
  return get(store, Upgrades.OWNED) == true
end

-- The bought upgrades: a copy, key -> true.
function Upgrades.bought(store)
  local out = {}
  local rec = get(store, Upgrades.KEY)
  if type(rec) == "table" then
    for k, v in pairs(rec) do
      if v == true and Upgrades.LIST[k] then out[k] = true end
    end
  end
  return out
end

function Upgrades.has(store, key)
  local rec = get(store, Upgrades.KEY)
  return type(rec) == "table" and rec[key] == true
end

-- Writes `key` as bought (`yes` false takes it back, for the debug tab).
function Upgrades.mark(store, key, yes)
  if not Upgrades.LIST[key] then return false end
  local rec = Upgrades.bought(store)
  rec[key] = (yes ~= false) or nil
  set(store, Upgrades.KEY, rec)
  return true
end

-- ------------------------------------------------------------ the rules

-- Whether `progress` ({ badges, hof, installed = fn(id) }) reaches `key`:
-- its milestone and, for TUTOR MASTER and the TRAINER, one of its mods.
function Upgrades.qualifies(key, progress)
  local u = Upgrades.LIST[key]
  if not u then return false end
  progress = progress or {}
  if u.badges and (progress.badges or 0) < u.badges then return false end
  if u.hof and not progress.hof then return false end
  if u.mods then
    local any = false
    for _, id in ipairs(u.mods) do
      if progress.installed and progress.installed(id) then any = true end
    end
    if not any then return false end
  end
  return true
end

-- Whether `key` is waiting on another upgrade.
function Upgrades.waiting(store, key)
  local u = Upgrades.LIST[key]
  return u ~= nil and u.needs ~= nil and not Upgrades.has(store, u.needs)
end

-- What Nora offers: the upgrades reached, not bought and not waiting, in
-- order; and the first one not reached yet (nil when none), for her
-- "later" line.  An upgrade whose mod is not installed is never "later".
function Upgrades.offers(store, progress)
  local open, later = {}, nil
  for _, key in ipairs(Upgrades.ORDER) do
    if not Upgrades.has(store, key) and not Upgrades.waiting(store, key) then
      if Upgrades.qualifies(key, progress) then
        open[#open + 1] = key
      elseif not later then
        local u = Upgrades.LIST[key]
        local modsOk = true
        if u.mods then
          modsOk = false
          for _, id in ipairs(u.mods) do
            if progress and progress.installed and progress.installed(id) then modsOk = true end
          end
        end
        if modsOk then later = key end
      end
    end
  end
  return open, later
end

-- An upgrade's price: CHEAP IMPROVEMENTS (`cheap`) makes each ¥100;
-- otherwise `pay(n)`, when given, is what the player pays for n (Gleaming
-- Comforts' CASUAL halves it, as Gleaming Crystal's CASUAL did).
function Upgrades.price(key, cheap, pay)
  local u = Upgrades.LIST[key]
  if not u then return 0 end
  if cheap then return Upgrades.CHEAP_PRICE end
  return pay and pay(u.price) or u.price
end

-- CASUAL's trainer (Gleaming Crystal's casualTrainer): with CASUAL on and
-- the house owned, the TRAINER is the house's, free, once one of his mods
-- is installed (`installed(id)`).  Answers whether he was given now.
function Upgrades.casualTrainer(store, installed)
  if not Upgrades.owned(store) or Upgrades.has(store, "trainer") then return false end
  local any = false
  for _, id in ipairs(Upgrades.LIST.trainer.mods) do
    if installed and installed(id) then any = true end
  end
  if not any then return false end
  Upgrades.mark(store, "trainer", true)
  return true
end

-- The purchase.  `env`: money(), spend(n), cheap.  Answers true, or false
-- and why: "house" (no house), "bought", "waiting", "early", "poor".
function Upgrades.buy(store, key, progress, env)
  local u = Upgrades.LIST[key]
  if not (u and Upgrades.owned(store)) then return false, "house" end
  if Upgrades.has(store, key) then return false, "bought" end
  if Upgrades.waiting(store, key) then return false, "waiting" end
  if not Upgrades.qualifies(key, progress) then return false, "early" end
  local price = Upgrades.price(key, env.cheap, env.pay)
  if (env.money() or 0) < price then return false, "poor" end
  env.spend(price)
  Upgrades.mark(store, key, true)
  return true
end

-- Whether buying `key` opened another upgrade on the spot (BOUTIQUE after
-- the CATALOGUE, the pen's next level): Nora says so then, as her calls
-- (pull request 11) never do.
function Upgrades.opensMore(store, key, progress)
  for _, other in ipairs(Upgrades.ORDER) do
    local u = Upgrades.LIST[other]
    if u.needs == key and not Upgrades.has(store, other) and Upgrades.qualifies(other, progress) then
      return true
    end
  end
  return false
end

-- ------------------------------------------------------------ the house

-- Whether Nora is in the store: the option on, and four badges or the
-- house already bought.
function Upgrades.noraHere(on, store, badges)
  if not on then return false end
  return (badges or 0) >= Upgrades.HOUSE_BADGES or Upgrades.owned(store)
end

-- What she says about the house: "owned", "early", "gift" (CASUAL: the
-- house is given, as in Gleaming Crystal), "poor" or "ask".
function Upgrades.offer(store, badges, money, casual)
  if Upgrades.owned(store) then return "owned" end
  if (badges or 0) < Upgrades.HOUSE_BADGES then return "early" end
  if casual then return "gift" end
  if (money or 0) < Upgrades.HOUSE_PRICE then return "poor" end
  return "ask"
end

-- ------------------------------------------------------------ the table

-- The price table (decision 11): every upgrade in order with its
-- milestone and price, and the sum with the house.
function Upgrades.table()
  local rows, total = {}, Upgrades.HOUSE_PRICE
  for _, key in ipairs(Upgrades.ORDER) do
    local u = Upgrades.LIST[key]
    rows[#rows + 1] = { key = key, label = u.label, price = u.price,
      from = u.hof and "HoF" or tostring(u.badges), needs = u.needs, mods = u.mods }
    total = total + u.price
  end
  return rows, total
end

return Upgrades
