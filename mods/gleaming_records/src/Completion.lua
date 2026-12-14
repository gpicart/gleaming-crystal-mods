-- The COMPLETION page (docs/dev/events-plan.md, gleaming_records PR 4):
-- how much of Crystal is done, one row a part, and the total.
--
--   dex       species caught, but Mew and Celebi (only at an event;
--             src/EventOnly.lua: Gleaming Celebi has Celebi counted)
--   badges    Johto's and Kanto's badges
--   unown     Unown forms caught
--   legends   Raikou, Entei, Suicune, Lugia and Ho-Oh caught
--   trainers  trainers beaten: every trainer standing on a map, read off
--             its own EVENT_BEAT_ flag in the game's data
--   items     item balls picked up: every Poke Ball lying on a map, read
--             off the flag that hides it once taken
--   marks     the marks of the RECORDS 2 page
--   prizes    the achievements' tiers paid
--
-- Other mods add rows with `register` ({ key, label, count = function(save)
-- -> have, all, after }).  The total is the mean of the rows' shares, each
-- row weighing the same, floored: 100 only once every row is full.
local EventOnly = require((...):gsub("Completion$", "EventOnly"))

local Completion = {}

Completion.LIST = {
  { "dex", "Pokédex" }, { "badges", "Badges" }, { "unown", "Unown" }, { "legends", "Legends" },
  { "trainers", "Trainers" }, { "items", "Items" }, { "marks", "Marks" }, { "prizes", "Prizes" },
}
Completion.LEGENDS = { "RAIKOU", "ENTEI", "SUICUNE", "LUGIA", "HO_OH" }
Completion.BADGES = 8
Completion.UNOWN = 26
-- A map object's flag that means "no flag".
Completion.NO_FLAG = 65535

local function count(set)
  local n = 0
  for _, v in pairs(type(set) == "table" and set or {}) do if v then n = n + 1 end end
  return n
end

-- The badges row's count: Johto's and Kanto's badges.
function Completion.badges(save)
  local player = type(save) == "table" and type(save.player) == "table" and save.player or {}
  return count(player.badges) + count(player.kantoBadges)
end

-- The trainers' and item balls' flags, from the game's maps (once a data).
local flagCache = setmetatable({}, { __mode = "k" })
function Completion.flags(data)
  if type(data) ~= "table" then return { trainers = {}, items = {} } end
  local cached = flagCache[data]
  if cached then return cached end
  local maps = data.gen2Maps
  maps = type(maps) == "table" and (maps.maps or maps) or {}
  local trainers, items, seenT, seenI = {}, {}, {}, {}
  local names = (data.gen2Constants or {}).eventFlagOrder or {}
  for _, map in pairs(maps) do
    for _, o in ipairs(type(map) == "table" and map.objects or {}) do
      local t = type(o) == "table" and o.trainer
      local tf = type(t) == "table" and tonumber(t.event)
      if tf and tf ~= Completion.NO_FLAG and not seenT[tf] then
        local name = names[tf + 1]
        if type(name) ~= "string" or name:find("^EVENT_BEAT_") then
          seenT[tf] = true
          trainers[#trainers + 1] = tf
        end
      end
      local f = type(o) == "table" and o.itemball and tonumber(o.eventFlag)
      if f and f ~= Completion.NO_FLAG and not seenI[f] then
        seenI[f] = true
        items[#items + 1] = f
      end
    end
  end
  table.sort(trainers)
  table.sort(items)
  cached = { trainers = trainers, items = items }
  flagCache[data] = cached
  return cached
end

local function flagsSet(list, isSet)
  local n = 0
  for _, id in ipairs(list) do if isSet(id) then n = n + 1 end end
  return n
end

-- Other mods' rows.
Completion.extra = {}
function Completion.register(row)
  if type(row) ~= "table" or type(row.key) ~= "string" or type(row.count) ~= "function" then return false end
  for _, r in ipairs(Completion.LIST) do if r[1] == row.key then return false end end
  for i, r in ipairs(Completion.extra) do
    if r.key == row.key then
      Completion.extra[i] = row
      return true
    end
  end
  Completion.extra[#Completion.extra + 1] = row
  return true
end

local function caughtSet(save)
  return type(save.pokedex) == "table" and type(save.pokedex.caught) == "table" and save.pokedex.caught or {}
end

local function dexRow(save, data)
  local caught = caughtSet(save)
  local have, all = 0, 0
  for id, def in pairs(data.pokemon or {}) do
    if type(id) == "string" and id ~= "EGG" and type(def) == "table" and def.baseStats
      and not EventOnly.leftOut(id) then
      all = all + 1
      if caught[id] then have = have + 1 end
    end
  end
  return { have, all }
end

local function unownRow(save)
  local forms = {}
  for _, form in pairs(type(save.unownDex) == "table" and save.unownDex or {}) do
    if form then forms[form] = true end
  end
  return { math.min(count(forms), Completion.UNOWN), Completion.UNOWN }
end

local function legendsRow(save)
  local caught, n = caughtSet(save), 0
  for _, id in ipairs(Completion.LEGENDS) do if caught[id] then n = n + 1 end end
  return { n, #Completion.LEGENDS }
end

local function marksRow(marks)
  local done = 0
  for _, m in ipairs(marks or {}) do if m.done then done = done + 1 end end
  return { done, #(marks or {}) }
end

-- Other mods' rows, each after the row it names (else last).
local function addExtra(out, save)
  for _, r in ipairs(Completion.extra) do
    local ok, h, a = pcall(r.count, save)
    if ok and tonumber(h) and tonumber(a) then
      local row = { key = r.key, label = tostring(r.label or r.key), have = tonumber(h), all = tonumber(a) }
      local at = #out + 1
      for i, o in ipairs(out) do if o.key == r.after then at = i + 1 end end
      table.insert(out, at, row)
    end
  end
end

-- Every row: { key, label, have, all }, in the page's order.  `env`:
--   data      the game's data
--   flag(id)  an event flag by number (true once set)
--   marks     the marks' rows ({ done })
--   prizes    have, all: the tiers paid and in all
function Completion.rows(save, env)
  save = type(save) == "table" and save or {}
  env = env or {}
  local data = env.data or {}
  local flags = Completion.flags(data)
  local isSet = env.flag or function() return false end
  local prizes = env.prizes or {}
  local own = {
    dex = dexRow(save, data),
    badges = { Completion.badges(save), Completion.BADGES * 2 },
    unown = unownRow(save),
    legends = legendsRow(save),
    trainers = { flagsSet(flags.trainers, isSet), #flags.trainers },
    items = { flagsSet(flags.items, isSet), #flags.items },
    marks = marksRow(env.marks),
    prizes = { prizes[1] or 0, prizes[2] or 0 },
  }
  local out = {}
  for _, r in ipairs(Completion.LIST) do
    local v = own[r[1]]
    out[#out + 1] = { key = r[1], label = r[2], have = v[1], all = v[2] }
  end
  addExtra(out, save)
  return out
end

-- The total, 0 to 100: the mean of the rows' shares (a row with nothing to
-- do is left out), floored.
function Completion.total(rows)
  local sum, n = 0, 0
  for _, r in ipairs(rows or {}) do
    if (r.all or 0) > 0 then
      sum = sum + math.min(1, (r.have or 0) / r.all)
      n = n + 1
    end
  end
  if n == 0 then return 0 end
  return math.floor(sum / n * 100 + 1e-9)
end

return Completion
