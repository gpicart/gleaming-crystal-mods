-- The house's lot (docs/dev/house-plan.md, decision 7; pull request 7),
-- Gleaming Crystal's HouseLot.lua for Crystal.  Pure: the store is the
-- mod's save (get/set), the game is asked through `env`.
--
-- While the house is yours, up to four Pokemon of your boxes stand in the
-- yard, drawn with their party icons:
--   * which: every boxed Pokemon but the Eggs is ranked by a hash of the
--     day, the trainer ID and the Pokemon itself (species, DVs, original
--     trainer), and the first four stand there.  A reload keeps the day's
--     four; one withdrawn or released is gone at the next visit without
--     moving the others;
--   * talking: its cry and a line by its happiness (the Name Rater's bands;
--     the middle one by the part of the day), and once a day each a point
--     of happiness;
--   * the find: one of the day's four, by the hash, has found something: a
--     Berry three days in four, else a TinyMushroom, a Stardust or a Silver
--     Leaf.  Once a day.  A full bag sends it to the PC.
--
-- Store key `lot`: { day, cells = { identity by cell }, talked = { [identity]
-- = true }, found = true }.
local Day = require((...):gsub("Lot$", "Day"))
local Lot = {}

Lot.KEY = "lot"
Lot.SALT, Lot.FIND_SALT = "lot", "lot_find"
-- Their cells in the yard (Yard.lua): on the grass and the paths round the
-- field, off the doors, the pen's gate, the plots' reading cells.
Lot.CELLS = { { x = 10, y = 9 }, { x = 12, y = 16 }, { x = 8, y = 14 }, { x = 18, y = 15 } }
Lot.COUNT = #Lot.CELLS
Lot.NUM_BOXES = 14
Lot.BERRIES = { "BERRY", "PRZCUREBERRY", "MINT_BERRY", "ICE_BERRY", "BURNT_BERRY", "PSNCUREBERRY",
  "BITTER_BERRY" }
Lot.ITEMS = { "TINYMUSHROOM", "STARDUST", "SILVER_LEAF" }
Lot.ITEM_ODDS = 4
Lot.HAPPINESS_MAX = 255

Lot.TEXT = {
  happy = "%s looks\nso happy to\vsee you!",
  MORN = "%s is\nenjoying the\vmorning sun.",
  DAY = "%s is\nenjoying the sun.",
  NITE = "%s is\nenjoying the\vcool night air.",
  unhappy = "%s glances\nat you warily.",
  found = "Oh? %s\nfound something!",
  got = "%s received\n%s.",
  toPc = "%s was\nsent to the PC.",
  gone = "Nobody's there.",
}

-- A number for a Pokemon that does not change while it is boxed.
function Lot.identity(mon)
  if type(mon) ~= "table" then return 0 end
  local h = 7
  for c in tostring(mon.species or ""):gmatch(".") do h = (h * 31 + c:byte()) % 1000003 end
  local dvs = type(mon.dvs) == "table" and mon.dvs or {}
  local keys = {}
  for k in pairs(dvs) do keys[#keys + 1] = tostring(k) end
  table.sort(keys)
  for _, k in ipairs(keys) do h = (h * 31 + (tonumber(dvs[k]) or 0)) % 1000003 end
  h = (h * 31 + (tonumber(mon.otId) or 0)) % 1000003
  return h
end

-- Every boxed Pokemon but the Eggs: { { box, slot, mon, id } }.
function Lot.candidates(save)
  local out = {}
  local boxes = type(save) == "table" and save.boxes or nil
  if type(boxes) ~= "table" then return out end
  for box = 1, Lot.NUM_BOXES do
    for slot, mon in ipairs(type(boxes[box]) == "table" and boxes[box] or {}) do
      if type(mon) == "table" and mon.species and not mon.isEgg and mon.species ~= "EGG" then
        out[#out + 1] = { box = box, slot = slot, mon = mon, id = Lot.identity(mon) }
      end
    end
  end
  return out
end

-- The day's Pokemon, at most Lot.COUNT, in their cells' order.
function Lot.pick(save, day, tid)
  local list = Lot.candidates(save)
  for _, c in ipairs(list) do c.key = Day.hash(day or 0, tid or 0, c.id, Lot.SALT) end
  table.sort(list, function(a, b)
    if a.key ~= b.key then return a.key < b.key end
    if a.box ~= b.box then return a.box < b.box end
    return a.slot < b.slot
  end)
  local out = {}
  for i = 1, math.min(#list, Lot.COUNT) do out[i] = list[i] end
  return out
end

-- The day's four by cell: { [cell] = pick }.  The cells the day already
-- gave keep their Pokemon while it is still boxed; an empty cell takes the
-- next of the ranking.  The day's cells are kept in the store's record.
function Lot.cells(store, save, day, tid)
  local daily = Lot.daily(store, day)
  local prev = type(daily.cells) == "table" and daily.cells or {}
  local list = Lot.candidates(save)
  for _, c in ipairs(list) do c.key = Day.hash(day or 0, tid or 0, c.id, Lot.SALT) end
  table.sort(list, function(a, b)
    if a.key ~= b.key then return a.key < b.key end
    if a.box ~= b.box then return a.box < b.box end
    return a.slot < b.slot
  end)
  local byId, used, out = {}, {}, {}
  for _, c in ipairs(list) do byId[tostring(c.id)] = byId[tostring(c.id)] or c end
  for cell = 1, Lot.COUNT do
    local p = prev[cell] and byId[tostring(prev[cell])]
    if p and not used[p] then out[cell] = p used[p] = true end
  end
  local k = 1
  for cell = 1, Lot.COUNT do
    if not out[cell] then
      while list[k] and used[list[k]] do k = k + 1 end
      if list[k] then out[cell] = list[k] used[list[k]] = true end
    end
  end
  local ids = {}
  for cell = 1, Lot.COUNT do ids[cell] = out[cell] and out[cell].id or false end
  daily.cells = ids
  if store then store:set(Lot.KEY, daily) end
  return out
end

-- Which of `n` picks found something today (1..n), or nil.
function Lot.finder(n, day, tid)
  if (n or 0) < 1 then return nil end
  return Day.hash(day or 0, tid or 0, Lot.FIND_SALT) % n + 1
end

-- What was found today.
function Lot.find(day, tid)
  local h = Day.hash(day or 0, tid or 0, Lot.FIND_SALT, 2)
  if h % Lot.ITEM_ODDS == 0 then
    return Lot.ITEMS[math.floor(h / Lot.ITEM_ODDS) % #Lot.ITEMS + 1]
  end
  return Lot.BERRIES[math.floor(h / Lot.ITEM_ODDS) % #Lot.BERRIES + 1]
end

-- The day's record (a new day starts it again).
function Lot.daily(store, day)
  local d = store and store:get(Lot.KEY)
  if type(d) ~= "table" or d.day ~= day then d = { day = day } end
  d.talked = type(d.talked) == "table" and d.talked or {}
  return d
end

-- The line for a happiness value in a part of the day ("MORN", "DAY",
-- "NITE"): the Name Rater's bands (under 50, under 150, the rest).
function Lot.line(happiness, period)
  happiness = tonumber(happiness) or 0
  if happiness < 50 then return Lot.TEXT.unhappy end
  if happiness >= 150 then return Lot.TEXT.happy end
  return Lot.TEXT[period or "DAY"] or Lot.TEXT.DAY
end

-- The scene of the lot's cell `i`.  `env`: store, save, today, tid,
-- player, period, name(mon), cry(mon), itemName(id), give(id) -> "bag" or
-- "pc" or nil, sfx(name).
function Lot.scene(vm, env, i)
  local T = Lot.TEXT
  local picks = Lot.cells(env.store, env.save, env.today, env.tid)
  local p = picks[i]
  if not p then vm:showRaw(T.gone) return "gone" end
  local mon = p.mon
  local name = env.name(mon)
  if env.cry then env.cry(mon) end
  local daily = Lot.daily(env.store, env.today)
  local result = "talked"
  if not daily.talked[tostring(p.id)] then
    daily.talked[tostring(p.id)] = true
    mon.happiness = math.min(Lot.HAPPINESS_MAX, (tonumber(mon.happiness) or 0) + 1)
    result = "raised"
  end
  env.store:set(Lot.KEY, daily)
  vm:showRaw(Lot.line(mon.happiness, env.period):format(name))
  if daily.found or Lot.finder(Lot.COUNT, env.today, env.tid) ~= i then return result end
  local id = Lot.find(env.today, env.tid)
  local where = env.give(id)
  if not where then return result end
  daily.found = true
  env.store:set(Lot.KEY, daily)
  if env.sfx then env.sfx("Sfx_Item") end
  vm:showRaw(T.found:format(name))
  vm:showRaw(T.got:format(env.player, env.itemName(id)))
  if where == "pc" then vm:showRaw(T.toPc:format(env.itemName(id))) end
  return "found:" .. id
end

return Lot
