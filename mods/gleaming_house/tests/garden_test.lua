-- Gleaming House PR 5 (docs/dev/house-plan.md, decision 4): the garden's
-- rules and talks (src/Garden.lua), played without the game.  The real
-- garden (planted, watered, picked in the yard) is the driver's
-- (tests/drivers/yard.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Garden = require("mods.gleaming_house.src.Garden")
local Upgrades = require("mods.gleaming_house.src.Upgrades")

-- A store like mod.save: get/set, the value copied as a save would.
local function store(t)
  local data = t or {}
  local function deep(v)
    if type(v) ~= "table" then return v end
    local o = {}
    for k, x in pairs(v) do o[k] = deep(x) end
    return o
  end
  return {
    data = data,
    get = function(_, k) return deep(data[k]) end,
    set = function(_, k, v) data[k] = deep(v) end,
  }
end

-- A vm that keeps what it was told, and an env with a bag.
local function play(s, opts)
  opts = opts or {}
  local said = {}
  local vm = { showRaw = function(_, text) said[#said + 1] = text end }
  local bag = opts.bag or {}
  local answers = opts.answers or {}
  local picks = opts.picks or {}
  local env = {
    store = s, today = opts.today or 100, tid = 12345, player = "KRIS",
    itemName = function(id) return (id:gsub("_", " ")) end,
    plural = Garden.plural,
    yesNo = function(text)
      said[#said + 1] = text
      local a = table.remove(answers, 1)
      return a == nil and true or a
    end,
    menu = function(text, labels)
      said[#said + 1] = text
      said.labels = labels
      return table.remove(picks, 1) or 1
    end,
    held = function() return Garden.held(bag) end,
    count = function(item) return bag[item] or 0 end,
    take = function(item) bag[item] = (bag[item] or 0) - 1 end,
    add = function(item, n)
      if opts.full then return false end
      bag[item] = (bag[item] or 0) + n
      return true
    end,
    hasSquirtbottle = function() return (bag.SQUIRTBOTTLE or 0) > 0 end,
  }
  return vm, env, said, bag
end

-- The seeds: Crystal's ten Berries and seven Apricorns.
do
  T.eq(#Garden.SEEDS, 17, "seventeen seeds")
  T.check(Garden.isSeed("MIRACLEBERRY") and Garden.isSeed("PNK_APRICORN"), "Berries and Apricorns")
  T.check(not Garden.isSeed("POTION"), "nothing else")
  local held = Garden.held({ POTION = 3, ICE_BERRY = 2, BERRY = 1, RED_APRICORN = 0 })
  T.eq(#held, 2, "only seeds held")
  T.eq(held[1].item, "BERRY", "in the list's order")
  T.eq(Garden.plural("BERRY", 3), "BERRIES", "plural of BERRY")
  T.eq(Garden.plural("RED APRICORN", 2), "RED APRICORNS", "plural of an Apricorn")
  T.eq(Garden.plural("BERRY", 1), "BERRY", "one stays one")
end

-- Plots: 8, 12 with GARDEN.
do
  local s = store()
  T.eq(Garden.count(s), 8, "eight plots")
  Upgrades.mark(s, "garden", true)
  T.eq(Garden.count(s), 12, "twelve with GARDEN")
  T.eq(#Garden.looks(s, 1), 12, "twelve looks")
end

-- Planting, growing, ripe the next day.
do
  local s = store()
  T.eq(Garden.status(nil, 5), "empty", "empty")
  Garden.plant(s, 3, "ICE_BERRY", 10)
  local p = Garden.plot(s, 3)
  T.eq(p.item, "ICE_BERRY", "planted")
  T.eq(Garden.status(p, 10), "growing", "growing on the day")
  T.eq(Garden.status(p, 11), "ripe", "ripe the next day")
  local looks = Garden.looks(s, 10)
  T.eq(looks[3], "sprout", "a sprout")
  T.eq(looks[1], "soil", "the rest soil")
  T.eq(Garden.looks(s, 11)[3], "tree", "a tree when ripe")
  T.eq(type(next(s.data.plots)), "string", "saved by string keys")
  local ripe, growing = Garden.counts(s, 10)
  T.check(ripe == 0 and growing == 1, "counts")
end

-- The yield: 3 to 5, one more watered, the same for the same planting.
do
  local s = store()
  for day = 1, 60 do
    Garden.plant(s, 1, "BERRY", day)
    local n = Garden.yield(s, Garden.plot(s, 1), 1, 777)
    T.check(n >= Garden.MIN and n <= Garden.MAX, "yield in range on day " .. day)
    T.eq(Garden.yield(s, Garden.plot(s, 1), 1, 777), n, "the same twice")
    Garden.water(s, 1)
    T.eq(Garden.yield(s, Garden.plot(s, 1), 1, 777), n + 1, "watered: one more")
  end
  T.check(not Garden.water(s, 1), "watered once")
end

-- The scene: plant from the list.
do
  local s = store()
  local vm, env, said, bag = play(s, { bag = { MINT_BERRY = 2, RED_APRICORN = 1 }, picks = { 2 } })
  T.eq(Garden.scene(vm, env, 1), "planted", "planted")
  T.eq(said.labels[1], "MINT BERRY", "the list shows what you hold")
  T.eq(said.labels[3], "CANCEL", "and CANCEL")
  T.eq(Garden.plot(s, 1).item, "RED_APRICORN", "the second row: the Apricorn")
  T.eq(bag.RED_APRICORN, 0, "taken from the PACK")
  T.check(said[#said]:find("KRIS planted", 1, true) ~= nil, "says so")
end

-- Nothing to plant, NO, CANCEL.
do
  local s = store()
  local vm, env, said = play(s, { bag = {} })
  T.eq(Garden.scene(vm, env, 1), "none", "nothing to plant")
  T.eq(said[#said], Garden.TEXT.none, "says so")
  vm, env = play(s, { bag = { BERRY = 1 }, answers = { false } })
  T.eq(Garden.scene(vm, env, 1), "no", "NO")
  vm, env = play(s, { bag = { BERRY = 1 }, picks = { 2 } })
  T.eq(Garden.scene(vm, env, 1), "no", "CANCEL")
  T.eq(Garden.plot(s, 1), nil, "nothing planted")
end

-- Growing: water with the Squirtbottle, once.
do
  local s = store()
  Garden.plant(s, 2, "BERRY", 100)
  local vm, env = play(s, { bag = {} })
  T.eq(Garden.scene(vm, env, 2), "growing", "no Squirtbottle: growing")
  vm, env = play(s, { bag = { SQUIRTBOTTLE = 1 } })
  T.eq(Garden.scene(vm, env, 2), "watered", "watered")
  vm, env = play(s, { bag = { SQUIRTBOTTLE = 1 } })
  T.eq(Garden.scene(vm, env, 2), "growing", "only once")
end

-- Ripe: picked into the PACK, or left when it is full.
do
  local s = store()
  Garden.plant(s, 4, "GOLD_BERRY", 99)
  local vm, env = play(s, { full = true })
  T.eq(Garden.scene(vm, env, 4), "full", "a full PACK")
  T.check(Garden.plot(s, 4) ~= nil, "the fruit stays")
  local said, bag
  vm, env, said, bag = play(s, {})
  T.check(#said == 0, "nothing said before picking")
  T.eq(Garden.scene(vm, env, 4), "picked", "picked")
  T.check(bag.GOLD_BERRY >= 3 and bag.GOLD_BERRY <= 5, "3 to 5 GOLD BERRIES")
  T.eq(Garden.plot(s, 4), nil, "empty again")
end

-- The gardener: waters what is planted on a day he is hired; picks all;
-- plants again.
do
  local s = store()
  T.eq(Garden.gardenerDay(s, 50), nil, "not hired: no rounds")
  Upgrades.mark(s, "gardener", true)
  Garden.plant(s, 1, "BERRY", 40)
  T.eq(Garden.gardenerDay(s, 50), 50, "his rounds start the day the yard is entered")
  T.eq(Garden.gardenerDay(s, 60), 50, "and stay")
  T.check(not Garden.watered(s, Garden.plot(s, 1)), "a plot planted before him is not watered")
  Garden.plant(s, 2, "BERRY", 55)
  Garden.plant(s, 3, "MINT_BERRY", 55)
  T.check(Garden.watered(s, Garden.plot(s, 2)), "planted while he is hired: watered")
  local vm, env, said, bag = play(s, { today = 56, bag = { BERRY = 0, MINT_BERRY = 0 } })
  T.eq(Garden.gardener(vm, env), "replanted", "picks and plants again")
  T.check(said[1]:find("BERRIES", 1, true) ~= nil, "lists what he picked")
  T.eq(Garden.plot(s, 1).day, 56, "planted again today")
  T.check(bag.BERRY >= 2 * (Garden.MIN) - 1, "the BERRIES in the PACK, one planted")
  T.eq(select(2, Garden.counts(s, 56)), 3, "three growing")
  vm, env, said = play(s, { today = 56 })
  T.eq(Garden.gardener(vm, env), "none", "nothing ripe")
  T.eq(said[1], Garden.GARDENER_TEXT.none, "says so")
end

-- The texts fit the box (18 characters a line).
do
  local function fits(name, body)
    for line in (body .. "\n"):gmatch("(.-)[\n\v\f]") do
      local plain = line:gsub("%%s", "KRISTINE"):gsub("%%d", "5")
      T.check(#plain <= 18, name .. ": '" .. line .. "' fits")
    end
  end
  for name, body in pairs(Garden.TEXT) do
    if name ~= "planted" and name ~= "picked" and name ~= "growing" and name ~= "water" and name ~= "watered" then
      fits(name, body)
    end
  end
  for name, body in pairs(Garden.GARDENER_TEXT) do fits(name, body) end
end

T.finish("gleaming_house garden")
