-- The daily missions: from the Pokegear on, three missions a day, read on
-- a cork board the mod puts on the wall of every Pokemon Center.  Drawn
-- from the day and the trainer ID like every daily event, so a reload never
-- changes them; a mission not finished is gone at the next day's draw.
--
--   trainers   beat 3 or 5 trainers
--   wild       knock out 10 or 20 wild Pokemon
--   catch      catch 2 or 3 Pokemon
--   type       catch a Pokemon of one type (a type of the walked routes'
--              wild Pokemon)
--   hatch      hatch an Egg (with an Egg in the party)
--   steps      walk 1,000 or 2,000 steps
--   fish       catch 2 Pokemon on a fishing line (with a rod in the bag)
--
-- A mission's progress is the mod's own counter now minus its value when
-- the day's missions were drawn.  Done: at the next quiet moment on the
-- map, "Mission complete!" and the prize, an item drawn with the mission
-- (to the bag, or to the PC when its pocket is full) and MONEY.
local Today = require((...):gsub("Missions$", "Today"))

local Missions = {}

Missions.SALT = "missions"
Missions.COUNT = 3
Missions.MONEY = 1000
-- What a mission pays in place of the money with Gleaming Frontier.
Missions.BP = 3
Missions.MAX_MONEY = 999999

-- kind -> { the N choices, the board's line, the AGENDA's label, needs }
Missions.KINDS = {
  trainers = { ns = { 3, 5 }, line = "Beat %d trainers.", label = "Trainers" },
  wild = { ns = { 10, 20 }, line = "Beat %d wild mons.", label = "Wild KOs" },
  catch = { ns = { 2, 3 }, line = "Catch %d POKéMON.", label = "Catch" },
  type = { ns = { 1 }, line = "Catch 1 %s.", label = "Catch %s", needs = "types" },
  hatch = { ns = { 1 }, line = "Hatch an EGG.", label = "Hatch", needs = "egg" },
  steps = { ns = { 1000, 2000 }, line = "Walk %d steps.", label = "Steps" },
  fish = { ns = { 2 }, line = "Fish up %d POKéMON.", label = "Fishing", needs = "rod" },
}
Missions.ORDER = { "trainers", "wild", "catch", "type", "hatch", "steps", "fish" }

-- The prizes: Crystal's items; BERRY draws one of Crystal's berries, CAP is
-- Gleaming Abilities' ABILITY CAP when that mod is installed (a BERRY
-- otherwise).  With Gleaming Exp installed and its CANDY JAR in the bag,
-- Gleaming's two CANDY prizes join the list: an Exp. Candy sized by the
-- badges (S under 4, M under 8, then M or L).
Missions.REWARDS = { "RARE_CANDY", "PP_UP", "NUGGET", "BERRY", "BERRY", "CAP" }
Missions.CANDY_REWARDS = { "CANDY", "CANDY" }

-- The candy a CANDY prize is with `badges` badges (`roll(n)` draws 0..n-1).
function Missions.candyFor(badges, roll)
  badges = tonumber(badges) or 0
  if badges < 4 then return "EXP_CANDY_S" end
  if badges < 8 then return "EXP_CANDY_M" end
  return roll(2) == 0 and "EXP_CANDY_M" or "EXP_CANDY_L"
end
Missions.BERRIES = { "BERRY", "GOLD_BERRY", "MINT_BERRY", "PRZCUREBERRY", "ICE_BERRY", "BURNT_BERRY",
  "PSNCUREBERRY", "BITTER_BERRY", "MIRACLEBERRY", "MYSTERYBERRY" }
Missions.CAP = "ABILITY_CAP"
Missions.RODS = { "OLD_ROD", "GOOD_ROD", "SUPER_ROD" }

-- 18 glyphs a line.
Missions.TEXT = {
  header = "DAILY MISSIONS\nEach: item+¥%d.",
  headerBP = "DAILY MISSIONS\nEach: item+%d BP.",
  none = "No missions yet.\nGet a POKéGEAR!",
  off = "The board is\nempty today.",
  done = "Done!",
  sofar = "So far: %d/%d.",
  -- the mission's line, the player's name, the item's name, the money
  complete = "Mission complete!\n%s\f%s got\n%s!\fAnd ¥%d too!",
  toPc = "Mission complete!\n%s\f%s got\n%s!\fAnd ¥%d too!\fThe item went to\nthe PC.",
  -- the same, paid in Battle Points
  completeBP = "Mission complete!\n%s\f%s got\n%s!\fAnd %d BP too!",
  toPcBP = "Mission complete!\n%s\f%s got\n%s!\fAnd %d BP too!\fThe item went to\nthe PC.",
}

-- "PSYCHIC_TYPE" -> "PSYCHIC".
function Missions.typeName(t)
  return (tostring(t or ""):gsub("_TYPE$", ""))
end

-- ------------------------------------------------------------ the draw

-- Three distinct kinds for (day, trainer ID).  ctx: { rod = bool, egg =
-- bool, types = { sorted type ids }, berries = { ids }, cap = bool, candy =
-- bool (Gleaming Exp and its jar), badges = n }.  Returns rows { kind, n,
-- type, item, candy } (`candy`: the item is one of Gleaming Exp's candies).
function Missions.draw(day, tid, ctx)
  ctx = ctx or {}
  local kinds = {}
  for _, kind in ipairs(Missions.ORDER) do
    local needs = Missions.KINDS[kind].needs
    local ok = true
    if needs == "rod" and not ctx.rod then ok = false end
    if needs == "egg" and not ctx.egg then ok = false end
    if needs == "types" and not (ctx.types and #ctx.types > 0) then ok = false end
    if ok then kinds[#kinds + 1] = kind end
  end
  local berries = ctx.berries and #ctx.berries > 0 and ctx.berries or { "BERRY" }
  local rewards = Missions.REWARDS
  if ctx.candy then
    rewards = {}
    for _, r in ipairs(Missions.REWARDS) do rewards[#rewards + 1] = r end
    for _, r in ipairs(Missions.CANDY_REWARDS) do rewards[#rewards + 1] = r end
  end
  local rows = {}
  for i = 1, math.min(Missions.COUNT, #kinds) do
    local kind = table.remove(kinds, Today.roll(#kinds, day, tid, Missions.SALT, "kind", i) + 1)
    local k = Missions.KINDS[kind]
    local row = { kind = kind, n = k.ns[Today.roll(#k.ns, day, tid, Missions.SALT, "n", i) + 1] }
    if kind == "type" then row.type = ctx.types[Today.roll(#ctx.types, day, tid, Missions.SALT, "type", i) + 1] end
    local item = rewards[Today.roll(#rewards, day, tid, Missions.SALT, "item", i) + 1]
    if item == "CAP" then item = ctx.cap and Missions.CAP or "BERRY" end
    if item == "CANDY" then
      item = Missions.candyFor(ctx.badges, function(n) return Today.roll(n, day, tid, Missions.SALT, "candy", i) end)
      row.candy = true
    end
    if item == "BERRY" then item = berries[Today.roll(#berries, day, tid, Missions.SALT, "berry", i) + 1] end
    row.item = item
    rows[#rows + 1] = row
  end
  return rows
end

-- ------------------------------------------------------------ the counters

-- The counter a row reads in `counts` ({ trainers, wild, catch, hatch,
-- steps, fish, types = { [type] = n } }).
function Missions.counter(counts, row)
  counts = counts or {}
  if row.kind == "type" then return tonumber(counts.types and counts.types[row.type]) or 0 end
  return tonumber(counts[row.kind]) or 0
end

function Missions.progress(counts, row)
  return math.max(0, math.min(row.n, Missions.counter(counts, row) - (row.base or 0)))
end

function Missions.isDone(counts, row)
  return row.done == true or Missions.progress(counts, row) >= row.n
end

-- Adds `by` to a counter (a type with `kind` "type").
function Missions.bump(counts, kind, by, typeId)
  if kind == "type" then
    counts.types = type(counts.types) == "table" and counts.types or {}
    counts.types[typeId] = (tonumber(counts.types[typeId]) or 0) + (by or 1)
  else
    counts[kind] = (tonumber(counts[kind]) or 0) + (by or 1)
  end
  return counts
end

-- A row's line: "Beat 3 trainers."
function Missions.line(row)
  local k = Missions.KINDS[row.kind]
  if row.kind == "type" then return k.line:format(Missions.typeName(row.type)) end
  return k.line:format(row.n)
end

-- The AGENDA's label: "Trainers", "Catch WATER".
function Missions.label(row)
  local k = Missions.KINDS[row.kind]
  if row.kind == "type" then return k.label:format(Missions.typeName(row.type)) end
  return k.label
end

-- The board's pages for a record (nil before the Pokegear); `bp` true when
-- missions pay Battle Points (Gleaming Frontier).
function Missions.board(rec, counts, bp)
  if not rec then return { Missions.TEXT.none } end
  if #rec.rows == 0 then return { Missions.TEXT.off } end
  local pages = { bp and Missions.TEXT.headerBP:format(Missions.BP) or Missions.TEXT.header:format(Missions.MONEY) }
  for _, row in ipairs(rec.rows) do
    local state = Missions.isDone(counts, row) and Missions.TEXT.done
      or Missions.TEXT.sofar:format(Missions.progress(counts, row), row.n)
    pages[#pages + 1] = Missions.line(row) .. "\n" .. state
  end
  return pages
end

-- The rows done and not paid yet, marked paid.
function Missions.toPay(rec, counts)
  local out = {}
  for _, row in ipairs(rec and rec.rows or {}) do
    if not row.paid and Missions.isDone(counts, row) then
      row.done, row.paid = true, true
      out[#out + 1] = row
    end
  end
  return out
end

-- The sorted types of the species living on `maps` (onRoute[map] = set of
-- species; pokemon = the game's species records).
function Missions.typesOf(maps, onRoute, pokemon)
  local seen, out = {}, {}
  for _, m in ipairs(maps or {}) do
    for species in pairs(onRoute and onRoute[m] or {}) do
      local def = pokemon and pokemon[species]
      for _, t in ipairs(def and def.types or {}) do
        if not seen[t] then
          seen[t] = true
          out[#out + 1] = t
        end
      end
    end
  end
  table.sort(out)
  return out
end

-- ------------------------------------------------------------ the board

-- The board's picture, two 16x16 halves: a dark wooden frame round the
-- cork, three notes pinned on it.  The colour { r, g, b } (0-255) of a
-- pixel, or nil where it is clear.
local FRAME, CORK, PAPER, YELLOW, INK, PIN = { 96, 56, 24 }, { 208, 152, 80 }, { 248, 248, 224 },
  { 248, 232, 160 }, { 96, 96, 96 }, { 224, 48, 48 }
local NOTES = { { 4, 10, PAPER }, { 13, 19, PAPER }, { 23, 28, YELLOW } }
function Missions.boardPixel(half, x, y)
  if y < 2 or y > 14 then return nil end
  local gx = x + (half - 1) * 16
  if gx <= 1 or gx >= 30 or y <= 3 or y >= 13 then return FRAME end
  for _, note in ipairs(NOTES) do
    if gx >= note[1] and gx <= note[2] and y >= 5 and y <= 11 then
      if y == 5 and gx == math.floor((note[1] + note[2]) / 2) then return PIN end
      if gx > note[1] and gx < note[2] and (y == 7 or y == 9) then return INK end
      return note[3]
    end
  end
  return CORK
end

-- The board's two wall cells in a Pokemon Center: on the top wall, above
-- the leftmost two cells of the rightmost floor run under it (every
-- Center's (6,0)-(7,0), the Indigo Plateau's (14,0)-(15,0)).  `map` has
-- isWalkableCell and widthCells.  Returns x, or nil.
function Missions.boardX(map)
  local w = tonumber(map and map.widthCells) or 0
  local runEnd
  for x = w - 1, 0, -1 do
    local floor = map:isWalkableCell(x, 1) and not map:isWalkableCell(x, 0)
    if floor and not runEnd then runEnd = x end
    if runEnd and (not floor or x == 0) then
      local start = floor and x or x + 1
      if runEnd - start + 1 >= 2 then return start end
      runEnd = nil
    end
  end
  return nil
end

return Missions
