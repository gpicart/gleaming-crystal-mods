-- The garden pen and its honey tree (docs/dev/house-plan.md, decisions 5
-- and 6; pull request 6), Gleaming Crystal's GardenPen.lua and
-- HoneyTree.lua for Crystal's 251.  Pure: the save is the mod's store
-- (get/set), the world is asked through `env`.
--
-- One visitor arrives each part of the day (morning, day, night), three
-- stay at most (a new one takes the oldest one's place).  One in ten is
-- rare (PEN LVL 1 to 3: 15, 20, 30 in 100), from the groups the story has
-- opened; the rest are the common ones of the part of the day.  Honey on
-- the tree doubles the rare chance for the next three arrivals, and a
-- group's honey makes a rare one of its group.  Talking to a visitor is a
-- wild battle: caught or beaten, it leaves; run from, it stays.
local Day = require((...):gsub("Pen$", "Day"))
local Pen = {}

Pen.KEY = "pen"            -- the store's key: { last, count, visitors, honey }
Pen.SALT = "pen"
Pen.MAX = 3
-- The visitors' home cells in the pen (Yard.PEN), Gleaming's: one by the
-- south fence, two in the east half, the gate's inner cell (15, 9) and the
-- honey tree's front (17, 8) left free.
Pen.CELLS = { { x = 16, y = 10 }, { x = 18, y = 9 }, { x = 20, y = 9 } }

-- The clock's parts of the day (Crystal's MORN_HOUR, DAY_HOUR, NITE_HOUR).
Pen.PERIODS = { "MORN", "DAY", "NITE" }
Pen.MORN_HOUR, Pen.DAY_HOUR, Pen.NITE_HOUR = 4, 10, 18
-- The visitors' level: the badges' base, + 0..2.
Pen.LEVEL_SPREAD = 3
Pen.LEVEL_BY_BADGES = { [0] = 5, 8, 12, 16, 20, 24, 27, 30, 33, 36, 39, 42, 45, 48, 51, 54, 57 }

-- The pen's levels: the base and PEN LVL 1-3 (src/Upgrades.lua's pen1..3):
-- the rare chance in 100, the DVs at 15 (without Gleaming IVs) or IVs at
-- 31 (with it), the shiny odds (one in `shiny`).
Pen.LEVELS = {
  { key = "base", rare = 10, perfect = 3, shiny = 512 },
  { key = "pen1", label = "PEN LVL 1", rare = 15, perfect = 4, shiny = 128 },
  { key = "pen2", label = "PEN LVL 2", rare = 20, perfect = 5, shiny = 32 },
  { key = "pen3", label = "PEN LVL 3", rare = 30, perfect = 6, shiny = 6 },
}
Pen.RARE_MAX = 60

Pen.COMMON = {
  MORN = { "SPEAROW", "AIPOM", "LEDYBA", "EXEGGCUTE", "PINECO", "HERACROSS" },
  DAY = { "SPEAROW", "AIPOM", "LEDYBA", "EXEGGCUTE", "PINECO", "HERACROSS" },
  NITE = { "HOOTHOOT", "SPINARAK", "MURKROW", "VENONAT", "PINECO" },
}

-- The rare groups in the story's order; each opens with `opens` (see
-- Pen.reached).  `starters`: the Johto starters you did not choose.
Pen.GROUPS = {
  { key = "babies", label = "BABIES", opens = "house",
    list = { "TOGEPI", "PICHU", "CLEFFA", "IGGLYBUFF", "SMOOCHUM", "ELEKID", "MAGBY", "TYROGUE" } },
  { key = "johto4", label = "4 BADGES", opens = "johto4",
    list = { "EEVEE", "CHANSEY", "DITTO", "MAREEP", "PHANPY", "TEDDIURSA" } },
  { key = "johto8", label = "8 BADGES", opens = "johto8",
    list = { "DRATINI", "LARVITAR", "LAPRAS", "PORYGON", "SCYTHER", "PINSIR" } },
  { key = "starters", label = "STARTERS", opens = "hof", starters = true, list = {} },
  { key = "kanto4", label = "12 BADGES", opens = "kanto4", list = { "BULBASAUR", "CHARMANDER", "SQUIRTLE" } },
  { key = "kanto8", label = "16 BADGES", opens = "kanto8",
    list = { "KABUTO", "OMANYTE", "AERODACTYL", "SNEASEL", "KANGASKHAN" } },
  { key = "red", label = "RED", opens = "red", hidden = true,
    list = { "SNORLAX", "TAUROS", "MILTANK", "SKARMORY", "MR__MIME" } },
}
Pen.GROUP_BY_KEY = {}
for _, g in ipairs(Pen.GROUPS) do Pen.GROUP_BY_KEY[g.key] = g end
Pen.JOHTO_STARTERS = { "CHIKORITA", "CYNDAQUIL", "TOTODILE" }

-- The honeys, bought at the tree (Crystal has no Sweet Honey to bring):
-- plain HONEY for any rare one, then one per rare group (offered once its
-- first group is open).  Each lasts Pen.HONEY_ARRIVALS arrivals.
Pen.HONEY_ARRIVALS = 3
Pen.HONEYS = {
  { key = "honey", label = "HONEY", price = 300,
    colour = { 232, 176, 40 } },
  { key = "baby", label = "BABY HONEY", groups = { "babies" }, price = 500,
    colour = { 240, 152, 176 } },
  { key = "meadow", label = "MEADOW HONEY", groups = { "johto4" }, price = 1000,
    colour = { 96, 184, 72 } },
  { key = "wild", label = "WILD HONEY", groups = { "johto8" }, price = 1500,
    colour = { 64, 120, 216 } },
  { key = "starter", label = "STARTER HONEY", groups = { "starters", "kanto4" }, price = 2500,
    colour = { 216, 72, 56 } },
  { key = "amber", label = "AMBER HONEY", groups = { "kanto8" }, price = 2000,
    colour = { 184, 112, 40 } },
  { key = "exotic", label = "EXOTIC HONEY", groups = { "red" }, price = 3000,
    colour = { 152, 88, 200 } },
}
Pen.HONEY_BY_KEY = {}
for _, h in ipairs(Pen.HONEYS) do Pen.HONEY_BY_KEY[h.key] = h end

-- ------------------------------------------------------------ the record

function Pen.record(store)
  local r = store and store:get(Pen.KEY)
  if type(r) ~= "table" then r = {} end
  r.visitors = type(r.visitors) == "table" and r.visitors or {}
  r.count = tonumber(r.count) or 0
  return r
end
function Pen.save(store, r) if store then store:set(Pen.KEY, r) end end

-- The pen's level: 1 the base, then one per PEN LVL bought in order.
-- `has(key)` answers whether an upgrade is bought.
function Pen.level(has)
  local level = 1
  for i = 2, #Pen.LEVELS do
    if not (has and has(Pen.LEVELS[i].key)) then break end
    level = i
  end
  return level
end
function Pen.odds(has) return Pen.LEVELS[Pen.level(has)] end

-- ------------------------------------------------------------ the clock

function Pen.periodOf(hour)
  hour = math.floor(tonumber(hour) or 12) % 24
  if hour < Pen.MORN_HOUR then return "NITE" end
  if hour < Pen.DAY_HOUR then return "MORN" end
  if hour < Pen.NITE_HOUR then return "DAY" end
  return "NITE"
end

-- The number of a part of the day: day * 3 + 0, 1, 2.  The hours after
-- midnight belong to the night before.
function Pen.periodIndex(day, hour)
  local p = Pen.periodOf(hour)
  day = math.floor(tonumber(day) or 0)
  if p == "NITE" and (math.floor(tonumber(hour) or 12) % 24) < Pen.MORN_HOUR then day = day - 1 end
  return day * 3 + (p == "MORN" and 0 or (p == "DAY" and 1 or 2))
end
function Pen.periodName(index) return Pen.PERIODS[math.floor(tonumber(index) or 0) % 3 + 1] end

-- ------------------------------------------------------------ the groups

-- The groups open: { key -> true }.  `progress`: badges (Johto and Kanto
-- together), hof, red (booleans).
function Pen.reached(progress)
  progress = progress or {}
  local b = tonumber(progress.badges) or 0
  return {
    babies = true, johto4 = b >= 4, johto8 = b >= 8, starters = progress.hof and true or false,
    kanto4 = b >= 12, kanto8 = b >= 16, red = progress.red and true or false,
  }
end

-- A group's species: { { species, hidden } }.  `chosen`: your starter.
function Pen.groupList(group, chosen)
  local out = {}
  if group.starters then
    for _, id in ipairs(Pen.JOHTO_STARTERS) do
      if id ~= chosen then out[#out + 1] = { species = id } end
    end
  end
  for _, id in ipairs(group.list or {}) do out[#out + 1] = { species = id, hidden = group.hidden or nil } end
  return out
end

function Pen.rarePool(reached, chosen, only)
  local want
  if only then
    want = {}
    for _, k in ipairs(only) do want[k] = true end
  end
  local out = {}
  for _, g in ipairs(Pen.GROUPS) do
    if reached[g.key] and (not want or want[g.key]) then
      for _, e in ipairs(Pen.groupList(g, chosen)) do out[#out + 1] = e end
    end
  end
  return out
end

function Pen.honeyOpen(honey, reached)
  if not honey then return false end
  if not honey.groups then return true end
  return (reached or {})[honey.groups[1]] and true or false
end

function Pen.rareChance(odds, honey)
  local rare = tonumber(odds and odds.rare) or 0
  if honey then rare = math.min(Pen.RARE_MAX, rare * 2) end
  return rare
end

-- ------------------------------------------------------------ the draw

-- One arrival: { species, level, shiny, rare, hidden } or nil.  `env`: tid,
-- odds, honey (the kind on the tree), reached, chosen, badges,
-- known(species) (optional).
function Pen.draw(index, env)
  local h = Day.hash(index, env.tid or 0, Pen.SALT)
  local rare = h % 100 < Pen.rareChance(env.odds, env.honey)
  local function kept(pool)
    if not env.known then return pool end
    local out = {}
    for _, e in ipairs(pool) do if env.known(e.species) then out[#out + 1] = e end end
    return out
  end
  local pool
  if rare then
    local reached = env.reached or { babies = true }
    local honey = Pen.HONEY_BY_KEY[env.honey or ""]
    if honey and honey.groups then pool = kept(Pen.rarePool(reached, env.chosen, honey.groups)) end
    if not pool or #pool == 0 then pool = kept(Pen.rarePool(reached, env.chosen)) end
  else
    pool = {}
    for _, id in ipairs(Pen.COMMON[Pen.periodName(index)] or {}) do pool[#pool + 1] = { species = id } end
    pool = kept(pool)
  end
  if #pool == 0 then return nil end
  local pick = pool[Day.hash(h, 1) % #pool + 1]
  local base = Pen.LEVEL_BY_BADGES[math.min(16, math.max(0, tonumber(env.badges) or 0))]
  local shinyOdds = tonumber(env.odds and env.odds.shiny) or 512
  return {
    species = pick.species, level = base + Day.hash(h, 2) % Pen.LEVEL_SPREAD,
    shiny = Day.hash(h, 3) % shinyOdds == 0, rare = rare or nil, hidden = pick.hidden,
  }
end

-- Puts a visitor in a free cell, or in the place of the one that came first.
function Pen.arrive(r, v)
  local used = {}
  for _, o in ipairs(r.visitors) do used[o.cell] = true end
  for cell = 1, Pen.MAX do
    if not used[cell] then
      v.cell = cell
      r.visitors[#r.visitors + 1] = v
      return v
    end
  end
  local oldest = 1
  for i, o in ipairs(r.visitors) do
    if (tonumber(o.id) or 0) < (tonumber(r.visitors[oldest].id) or 0) then oldest = i end
  end
  v.cell = r.visitors[oldest].cell
  r.visitors[oldest] = v
  return v
end

-- The arrivals due since the last part of the day handled, up to `now` (a
-- period index): the last three at most.  Returns how many came.
function Pen.update(store, now, env)
  local r = Pen.record(store)
  local last = tonumber(r.last)
  local due = last == nil and 1 or now - last
  if due <= 0 then return 0 end
  if due > Pen.MAX then due = Pen.MAX end
  local came = 0
  for k = due - 1, 0, -1 do
    local e = {}
    for key, v in pairs(env or {}) do e[key] = v end
    local honey = type(r.honey) == "table" and (tonumber(r.honey.left) or 0) > 0 and r.honey or nil
    e.honey = honey and honey.kind or nil
    local v = Pen.draw(now - k, e)
    if v then
      if honey then
        honey.left = honey.left - 1
        if honey.left <= 0 then r.honey = nil end
      end
      r.count = r.count + 1
      v.id = r.count
      Pen.arrive(r, v)
      came = came + 1
    end
  end
  r.last = now
  Pen.save(store, r)
  return came
end

function Pen.visitorAt(store, cell)
  for _, v in ipairs(Pen.record(store).visitors) do
    if v.cell == cell then return v end
  end
  return nil
end

function Pen.leave(store, cell)
  local r = Pen.record(store)
  for i, v in ipairs(r.visitors) do
    if v.cell == cell then
      table.remove(r.visitors, i)
      Pen.save(store, r)
      return v
    end
  end
  return nil
end

-- The honey on the tree: { kind, left } or nil.
function Pen.honey(store)
  local h = Pen.record(store).honey
  if type(h) ~= "table" or not Pen.HONEY_BY_KEY[h.kind] or (tonumber(h.left) or 0) <= 0 then return nil end
  return h
end
function Pen.spread(store, kind)
  if not Pen.HONEY_BY_KEY[kind] then return nil end
  local r = Pen.record(store)
  r.honey = { kind = kind, left = Pen.HONEY_ARRIVALS }
  Pen.save(store, r)
  return r.honey
end

-- The honeys offered: the open ones, in order.
function Pen.honeysOpen(reached)
  local out = {}
  for _, h in ipairs(Pen.HONEYS) do
    if Pen.honeyOpen(h, reached) then out[#out + 1] = h end
  end
  return out
end

-- The sign's chances: "PEN LVL 1\nRare: 15/100\vShiny: 1/128".
function Pen.oddsText(odds, honey)
  local head = odds.label or "GARDEN PEN"
  return ("%s\nRare: %d/100\vShiny: 1/%d"):format(head, Pen.rareChance(odds, honey), odds.shiny)
end

return Pen
