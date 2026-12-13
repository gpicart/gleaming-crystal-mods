-- The garden (docs/dev/house-plan.md, decision 4; pull request 5): the
-- plots in the yard, what is planted in them and what they give.
--
-- Pure: the rules and the talks.  The talks take a `vm` (showRaw) and an
-- `env` of plain functions, so tests/garden_test.lua plays them without the
-- game; main.lua gives them the real ones.
--
--   * A on an empty plot: "Plant something?", then a list of the Berries
--     and Apricorns in the bag; one is taken and planted.
--   * A plot is ripe from the next day ("today", src/Day.lua: Gleaming
--     Clock's day counter, else the computer's date).  A picks it: 3 to 5
--     of what was planted (a hash of the day planted, the plot and the
--     trainer ID), one more if it was watered.  A full bag leaves the fruit
--     on the tree.
--   * A on a growing plot with the Squirtbottle: "Water it?", once per
--     planting.
--   * The GARDEN upgrade opens plots 9 to 12.  The GARDENER (an upgrade
--     too) waters every plot planted on a day he was already hired, and
--     talking to him picks every ripe plot and, with YES, plants each again
--     with one of its own fruit.
--
-- The save (the mod's store): "plots", plot number -> { item, day,
-- watered }; "gardenerDay", the first day the yard was entered with him
-- hired.
local base = (...):gsub("Garden$", "")
local Upgrades = require(base .. "Upgrades")

local Garden = {}

Garden.KEY = "plots"
Garden.GARDENER_KEY = "gardenerDay"
Garden.PLOTS, Garden.MAX_PLOTS = 8, 12
Garden.MIN, Garden.MAX = 3, 5
Garden.SALT = 53

-- What can be planted: Crystal's ten Berries and seven Apricorns, in the
-- order the list shows them.
Garden.SEEDS = {
  "BERRY", "GOLD_BERRY", "PSNCUREBERRY", "PRZCUREBERRY", "BURNT_BERRY", "ICE_BERRY",
  "BITTER_BERRY", "MINT_BERRY", "MIRACLEBERRY", "MYSTERYBERRY",
  "RED_APRICORN", "BLU_APRICORN", "YLW_APRICORN", "GRN_APRICORN", "WHT_APRICORN",
  "BLK_APRICORN", "PNK_APRICORN",
}
local SEED = {}
for i, id in ipairs(Garden.SEEDS) do SEED[id] = i end
function Garden.isSeed(id) return SEED[id] ~= nil end

Garden.TEXT = {
  plant = "Soft soil.\nPlant something?",
  which = "Plant what?",
  none = "You have no\nBERRIES or\vAPRICORNS to\nplant.",
  planted = "%s planted\nthe %s!",
  growing = "The %s\nis growing.",
  water = "The %s\nis growing.\vWater it?",
  watered = "%s watered\nthe %s.",
  picked = "%s picked\n%d %s!",
  full = "There's no room\nin the PACK. The\vfruit stays on\nthe tree.",
}

Garden.GARDENER_TEXT = {
  none = "Nothing's ripe\nyet. Patience is\vhalf of gardening!",
  picked = "I picked what was\nripe for you!",
  full = "Your PACK's full,\nso some fruit\vstays on the\ntrees.",
  replant = "Shall I plant\nthem again, one\vof each fruit?",
  replanted = "Done! They'll be\nripe tomorrow.",
  short = "Some had no fruit\nleft to plant.",
  bye = "Come by tomorrow!",
}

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

-- The plots as saved: a copy, plot number -> { item, day, watered }.
local function plots(store)
  local out = {}
  local rec = get(store, Garden.KEY)
  if type(rec) == "table" then
    for k, p in pairs(rec) do
      local i = tonumber(k)
      if i and type(p) == "table" and SEED[p.item] then
        out[i] = { item = p.item, day = tonumber(p.day) or 0, watered = p.watered == true }
      end
    end
  end
  return out
end

-- Saved with string keys: a save's table keeps them whatever its writer
-- does with holes in an array.
local function save(store, all)
  local rec = {}
  for i, p in pairs(all) do rec[tostring(i)] = p end
  set(store, Garden.KEY, rec)
end

-- How many plots the garden has: 8, or 12 with the GARDEN upgrade.
function Garden.count(store)
  return Upgrades.has(store, "garden") and Garden.MAX_PLOTS or Garden.PLOTS
end

function Garden.plot(store, i)
  return plots(store)[i]
end

-- "empty", "growing" or "ripe" on `today`.
function Garden.status(plot, today)
  if not plot then return "empty" end
  if (today or 0) > (plot.day or 0) then return "ripe" end
  return "growing"
end

function Garden.plant(store, i, item, today)
  local all = plots(store)
  all[i] = { item = item, day = today or 0, watered = false }
  save(store, all)
end

function Garden.water(store, i)
  local all = plots(store)
  local p = all[i]
  if not p or p.watered then return false end
  p.watered = true
  save(store, all)
  return true
end

function Garden.clear(store, i)
  local all = plots(store)
  all[i] = nil
  save(store, all)
end

-- The day the gardener's rounds began, or nil while he is not hired.
-- `today` (when given) starts them: the first time the yard is entered
-- with him hired.
function Garden.gardenerDay(store, today)
  if not Upgrades.has(store, "gardener") then return nil end
  local day = tonumber(get(store, Garden.GARDENER_KEY))
  if day == nil and today then
    day = today
    set(store, Garden.GARDENER_KEY, day)
  end
  return day
end

-- Watered by the Squirtbottle, or by the gardener's round on the day it
-- was planted.
function Garden.watered(store, plot)
  if not plot then return false end
  if plot.watered then return true end
  local day = Garden.gardenerDay(store)
  return day ~= nil and day <= (plot.day or 0)
end

-- A small hash of whole numbers (FNV-1a over their bytes).
function Garden.hash(...)
  local h = 2166136261
  for _, v in ipairs({ ... }) do
    v = math.floor(tonumber(v) or 0) % 4294967296
    for _ = 1, 4 do
      h = bit.bxor(h, v % 256)
      h = (h * 16777619) % 4294967296
      v = math.floor(v / 256)
    end
  end
  return h
end

-- How many a ripe plot gives.
function Garden.yield(store, plot, i, tid)
  if not plot then return 0 end
  local n = Garden.MIN + Garden.hash(plot.day or 0, i, tid or 0, Garden.SALT) % (Garden.MAX - Garden.MIN + 1)
  if Garden.watered(store, plot) then n = n + 1 end
  return n
end

-- What the AGENDA (or the debug tab) says: ripe and growing plots.
function Garden.counts(store, today)
  local ripe, growing = 0, 0
  for i = 1, Garden.count(store) do
    local s = Garden.status(Garden.plot(store, i), today)
    if s == "ripe" then ripe = ripe + 1 elseif s == "growing" then growing = growing + 1 end
  end
  return ripe, growing
end

-- What each plot looks like: "soil", "sprout" or "tree" (nil past the
-- plots the garden has).
function Garden.looks(store, today)
  local out = {}
  for i = 1, Garden.count(store) do
    local s = Garden.status(Garden.plot(store, i), today)
    out[i] = (s == "empty" and "soil") or (s == "growing" and "sprout") or "tree"
  end
  return out
end

-- ------------------------------------------------------------ the talks

-- `env`: store, today, tid, player, itemName(id), plural(name, n),
-- yesNo(text) -> bool, menu(text, labels) -> index (0 on B),
-- held() -> { { item, count } } of the seeds in the bag, take(item),
-- add(item, n) -> bool, hasSquirtbottle(), sfx(name).
-- Answers "planted", "no", "none", "growing", "watered", "picked", "full".
function Garden.scene(vm, env, i)
  local T = Garden.TEXT
  local store = env.store
  local plot = Garden.plot(store, i)
  local status = Garden.status(plot, env.today)
  if status == "empty" then
    if not env.yesNo(T.plant) then return "no" end
    local held = env.held()
    if #held == 0 then
      vm:showRaw(T.none)
      return "none"
    end
    local labels = {}
    for k, h in ipairs(held) do labels[k] = env.itemName(h.item):upper() end
    labels[#labels + 1] = "CANCEL"
    local pick = held[env.menu(T.which, labels) or 0]
    if not pick then return "no" end
    env.take(pick.item)
    Garden.plant(store, i, pick.item, env.today)
    if env.sfx then env.sfx("Sfx_GrassRustle") end
    vm:showRaw(T.planted:format(env.player, env.itemName(pick.item):upper()))
    return "planted"
  elseif status == "growing" then
    local name = env.itemName(plot.item):upper()
    if Garden.watered(store, plot) or not env.hasSquirtbottle() then
      vm:showRaw(T.growing:format(name))
      return "growing"
    end
    if not env.yesNo(T.water:format(name)) then return "growing" end
    Garden.water(store, i)
    if env.sfx then env.sfx("Sfx_WaterGun") end
    vm:showRaw(T.watered:format(env.player, name))
    return "watered"
  end
  local n = Garden.yield(store, plot, i, env.tid)
  if not env.add(plot.item, n) then
    vm:showRaw(T.full)
    return "full"
  end
  Garden.clear(store, i)
  if env.sfx then env.sfx("Sfx_Item") end
  vm:showRaw(T.picked:format(env.player, n, env.plural(env.itemName(plot.item):upper(), n)))
  return "picked"
end

-- Every ripe plot at once (the gardener's round).  Answers the picked
-- ({ plot, item, n }, the plots cleared) and whether some stayed.
function Garden.pickAll(store, env)
  local picked, full = {}, false
  for i = 1, Garden.count(store) do
    local plot = Garden.plot(store, i)
    if Garden.status(plot, env.today) == "ripe" then
      local n = Garden.yield(store, plot, i, env.tid)
      if env.add(plot.item, n) then
        picked[#picked + 1] = { plot = i, item = plot.item, n = n }
        Garden.clear(store, i)
      else
        full = true
      end
    end
  end
  return picked, full
end

-- What was picked, a kind a line ("8 ICE BERRIES"), two lines a box.
function Garden.pickedWords(picked, env)
  local rows, byItem = {}, {}
  for _, p in ipairs(picked) do
    local row = byItem[p.item]
    if not row then
      row = { item = p.item, n = 0 }
      byItem[p.item] = row
      rows[#rows + 1] = row
    end
    row.n = row.n + p.n
  end
  local out = {}
  for k, row in ipairs(rows) do
    if k > 1 then out[#out + 1] = (k % 2 == 0) and "\n" or "\f" end
    out[#out + 1] = ("%d %s"):format(row.n, env.plural(env.itemName(row.item):upper(), row.n))
  end
  return table.concat(out)
end

-- Each picked plot planted again with one of its own fruit.
function Garden.replant(store, picked, env)
  local planted, short = 0, 0
  for _, p in ipairs(picked) do
    if Garden.plot(store, p.plot) == nil and (env.count(p.item) or 0) > 0 then
      env.take(p.item)
      Garden.plant(store, p.plot, p.item, env.today)
      planted = planted + 1
    else
      short = short + 1
    end
  end
  return planted, short
end

-- The gardener's talk.  `env`: Garden.scene's and count(item).  Answers
-- "none", "full", "picked" or "replanted".
function Garden.gardener(vm, env)
  local T = Garden.GARDENER_TEXT
  local store = env.store
  local picked, full = Garden.pickAll(store, env)
  if #picked == 0 then
    vm:showRaw(full and T.full or T.none)
    return full and "full" or "none"
  end
  if env.sfx then env.sfx("Sfx_Item") end
  vm:showRaw(T.picked .. "\f" .. Garden.pickedWords(picked, env))
  if full then vm:showRaw(T.full) end
  if not env.yesNo(T.replant) then
    vm:showRaw(T.bye)
    return "picked"
  end
  local planted, short = Garden.replant(store, picked, env)
  if planted > 0 and env.sfx then env.sfx("Sfx_GrassRustle") end
  if short > 0 then vm:showRaw(T.short) end
  vm:showRaw(planted > 0 and T.replanted or T.bye)
  return planted > 0 and "replanted" or "picked"
end

-- The seeds in `inventory` (item -> count), in Garden.SEEDS' order.
function Garden.held(inventory)
  local out = {}
  for _, id in ipairs(Garden.SEEDS) do
    local n = tonumber(type(inventory) == "table" and inventory[id]) or 0
    if n > 0 then out[#out + 1] = { item = id, count = n } end
  end
  return out
end

-- "BERRY" -> "BERRIES", "RED APRICORN" -> "RED APRICORNS".
function Garden.plural(name, n)
  if n == 1 then return name end
  if name:sub(-1) == "Y" then return name:sub(1, -2) .. "IES" end
  return name .. "S"
end

return Garden
