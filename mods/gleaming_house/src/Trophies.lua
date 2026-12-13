-- The house's trophy case (docs/dev/house-plan.md, decision 9; pull request
-- 11): every trophy read from what the game and Gleaming Records keep,
-- nothing counted anew, nothing paid.  Ported from Gleaming Crystal's own
-- (gpicart/gleaming-crystal, cart/runtime/Trophies.lua).
--
-- Two kinds:
--   mark   won once: gold once won, a dark silhouette until then
--   tier   a counter with tiers; the trophy's colour is the highest tier
--          reached: bronze, silver, gold, platinum, and crystal for the
--          last tier whatever their number
--
-- Without Gleaming Records the case holds what Crystal's save says:
-- Champion (the Hall of Fame), Badges (8 and 16) and the Pokedex (50 to
-- every species but Mew and Celebi).  With it: Red, the Shinies met, the
-- five counters with the achievements' own tiers, and every mark of
-- RECORDS 2 the three above don't already tell (other mods' marks too).
--
-- Pure: `env` = { save, data (the game's data: the species), hof (bool),
-- badges (number), records (gleaming_records' exports, or nil) }.
local Trophies = {}

Trophies.PER_PAGE = 12
Trophies.COLOURS = { "bronze", "silver", "gold", "platinum" }
Trophies.TIER_NAMES = { bronze = "Bronze", silver = "Silver", gold = "Gold", platinum = "Platinum",
  crystal = "Crystal" }
-- The species the Pokedex's last tier leaves out (Crystal gives them only
-- at an event), as Gleaming Records' mark does.
Trophies.EVENT_ONLY = { MEW = true, CELEBI = true }

-- Each trophy: { key, name (the case's line), what (one line in the small
-- font), kind, figure (src/TrophyFigures.lua), tiers }.
local function mark(key, name, what, figure)
  return { key = key, name = name, what = what, kind = "mark", figure = figure or name }
end
local function tier(key, name, what, figure, tiers)
  return { key = key, name = name, what = what, kind = "tier", figure = figure or name, tiers = tiers }
end

Trophies.CHAMPION = mark("champion", "Champion", "Enter the HALL OF FAME.")
Trophies.BADGES = tier("badges", "Badges", "Gym badges won.", nil, { 8, 16 })
Trophies.DEX = tier("dex", "Pokédex", "Species caught.", "Pokedex", { 50, 100, 150, 200, "species" })

-- With Gleaming Records: its counters (the achievements' tiers) and marks.
Trophies.COUNTERS = {
  { key = "shiniesMet", name = "Shinies", what = "Shiny Pokémon met.", tiers = { 1, 5, 10, 25, 50 } },
  { key = "trainerWins", name = "Trainers", what = "Trainer battles won." },
  { key = "wildKOs", name = "Wild KOs", what = "Wild Pokémon beaten." },
  { key = "caught", name = "Caught", what = "Pokémon caught." },
  { key = "hatched", name = "Hatched", what = "Eggs hatched." },
  { key = "steps", name = "Steps", what = "Steps walked." },
}
-- RECORDS 2's marks as trophies: name, what, figure.  The case's order is
-- this one; a mark of another mod comes after, as "Mark".
Trophies.MARKS = {
  { key = "red", name = "Red", what = "Beat RED on Mt. Silver." },
  { key = "tower", name = "Tower", what = "Win the BATTLE TOWER." },
  { key = "unown", name = "Unown", what = "All 26 UNOWN caught." },
  { key = "beasts", name = "Beasts", what = "The three beasts caught." },
  { key = "lugia", name = "Lugia", what = "LUGIA caught." },
  { key = "hoOh", name = "Ho-Oh", what = "HO-OH caught." },
  { key = "gyarados", name = "Gyarados", what = "The red GYARADOS fought." },
  { key = "sudowoodo", name = "Sudowoodo", what = "SUDOWOODO fought." },
  { key = "snorlax", name = "Snorlax", what = "SNORLAX fought." },
  { key = "level100", name = "Lv. 100", what = "A Pokémon at level 100." },
  { key = "eevee", name = "Eeveelutions", what = "The five EEVEE forms." },
}
-- RECORDS 2's marks the tiered trophies already tell.
Trophies.TOLD = { champion = true, badges = true, dex = true, shiny = true }

local function achievementTiers(records, key)
  local A = records and records.Achievements
  local out = {}
  for _, t in ipairs(A and A.TIERS and A.TIERS[key] or {}) do out[#out + 1] = t.at end
  return out
end

-- The trophies a game has, in the case's order, each with `met` (a mark's
-- `met` from Gleaming Records) where it comes from there.
function Trophies.list(records)
  local out = { Trophies.CHAMPION, Trophies.BADGES }
  if not records then
    out[#out + 1] = Trophies.DEX
    return out
  end
  local ok, rows = pcall(records.marks)
  rows = ok and type(rows) == "table" and rows or {}
  local byKey = {}
  for _, r in ipairs(rows) do byKey[r.key] = r end
  local function markRow(m)
    local r = byKey[m.key]
    if not r then return end
    local t = mark(m.key, m.name, m.what, m.name)
    t.met = r.met and true or false
    out[#out + 1] = t
  end
  markRow(Trophies.MARKS[1])
  out[#out + 1] = Trophies.DEX
  for _, c in ipairs(Trophies.COUNTERS) do
    local tiers = c.tiers or achievementTiers(records, c.key)
    if #tiers > 0 then
      local t = tier(c.key, c.name, c.what, c.name, tiers)
      t.counter = true
      out[#out + 1] = t
    end
  end
  local known = {}
  for i = 2, #Trophies.MARKS do
    markRow(Trophies.MARKS[i])
    known[Trophies.MARKS[i].key] = true
  end
  known.red = true
  for _, r in ipairs(rows) do
    if not (known[r.key] or Trophies.TOLD[r.key]) then
      local label = tostring(r.label or r.key)
      local t = mark(r.key, label, "A mark of RECORDS 2.", "Mark")
      t.met = r.met and true or false
      out[#out + 1] = t
    end
  end
  return out
end

-- The species the Pokedex's last tier asks for, and how many are caught.
function Trophies.dex(save, data)
  local caught = type(save) == "table" and type(save.pokedex) == "table" and save.pokedex.caught or {}
  local have, all = 0, 0
  for id, def in pairs(data and data.pokemon or {}) do
    if type(id) == "string" and id ~= "EGG" and type(def) == "table" and def.baseStats
        and not Trophies.EVENT_ONLY[id] then
      all = all + 1
      if type(caught) == "table" and caught[id] then have = have + 1 end
    end
  end
  return have, all
end

-- A tiered trophy's value now.
function Trophies.value(t, env)
  if t.key == "badges" then return tonumber(env.badges) or 0 end
  if t.key == "dex" then return (Trophies.dex(env.save, env.data)) end
  if t.counter and env.records and env.records.get then
    local ok, v = pcall(env.records.get, t.key)
    return ok and tonumber(v) or 0
  end
  return 0
end

-- A trophy's tiers with "species" read: the Pokedex's last tier is every
-- species but Mew and Celebi (249 in Crystal).
function Trophies.tiersOf(t, env)
  local out = {}
  local _, all = Trophies.dex(env and env.save, env and env.data)
  for i, at in ipairs(t.tiers or {}) do
    if at == "species" then
      out[i] = math.max((out[i - 1] or 0) + 1, all > 0 and all or 249)
    else
      out[i] = at
    end
  end
  return out
end

-- The colour of tier n of `count` tiers: the last is crystal.
function Trophies.colour(n, count)
  if not n or n < 1 then return nil end
  if n >= count then return "crystal" end
  return Trophies.COLOURS[n]
end

-- Every trophy's state: { trophy, won, colour, tier, value, nextAt, prevAt }.
function Trophies.state(env)
  env = env or {}
  local out = {}
  for _, t in ipairs(Trophies.list(env.records)) do
    local s = { trophy = t }
    if t.kind == "mark" then
      if t.key == "champion" then s.won = env.hof == true else s.won = t.met == true end
      s.colour = s.won and "gold" or nil
    else
      local tiers = Trophies.tiersOf(t, env)
      local v = Trophies.value(t, env)
      local n = 0
      for _, at in ipairs(tiers) do if v >= at then n = n + 1 end end
      s.value, s.tier, s.won = v, n, n > 0
      s.colour = Trophies.colour(n, #tiers)
      s.nextAt = tiers[n + 1]
      s.prevAt = tiers[n] or 0
    end
    out[#out + 1] = s
  end
  return out
end

function Trophies.wonCount(states)
  local n = 0
  for _, s in ipairs(states) do if s.won then n = n + 1 end end
  return n
end

function Trophies.pages(total)
  return math.max(1, math.ceil((total or 0) / Trophies.PER_PAGE))
end

-- The cursor's step on the case: page, index (1..12, four to a board).
-- Left from the first column and right from the last turn the page; up and
-- down stay on the page.
function Trophies.step(page, index, key, total)
  local pages = Trophies.pages(total)
  local function onPage(p) return math.min(Trophies.PER_PAGE, total - (p - 1) * Trophies.PER_PAGE) end
  local col, row = (index - 1) % 4, math.floor((index - 1) / 4)
  if key == "left" then
    if col > 0 then return page, index - 1 end
    if page > 1 then return page - 1, math.min(onPage(page - 1), row * 4 + 4) end
  elseif key == "right" then
    if col < 3 and index < onPage(page) then return page, index + 1 end
    if page < pages then return page + 1, math.min(onPage(page + 1), row * 4 + 1) end
  elseif key == "up" then
    if row > 0 then return page, index - 4 end
  elseif key == "down" then
    if index + 4 <= onPage(page) then return page, index + 4 end
  end
  return page, index
end

-- 100000 -> "100,000".
function Trophies.number(n)
  local s = tostring(math.floor(tonumber(n) or 0))
  local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
  return (out:gsub("^,", ""))
end

return Trophies
