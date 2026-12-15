-- The BP shop's shelves (docs/dev/frontier-plan.md, decision 3).
--
-- Three shelves, each a buy list of Crystal's mart paid in Battle Points:
-- TRAINING, EVOLUTION and TMs.  A row is { item, bp, needs }: `needs` names
-- the mod the row waits for (its item is that mod's), and a row whose item
-- the game does not have is never shown.  Other mods add rows with
-- Shop.addRow.
local Shop = {}

Shop.SHELVES = { "TRAINING", "EVOLUTION", "TMS" }

-- The shelves' names as the clerk's menu writes them.
Shop.LABELS = { TRAINING = "TRAINING", EVOLUTION = "EVOLUTION", TMS = "TMs" }

Shop.TM_BP = 32

Shop.ROWS = {
  TRAINING = {
    { "RARE_CANDY", 16 },
    { "PP_UP", 24 },
    -- Pull request 2's training items (this mod's own).
    { "MACHO_BRACE", 16 },
    { "POWER_WEIGHT", 24, "gleaming_evs" }, { "POWER_BRACER", 24, "gleaming_evs" },
    { "POWER_BELT", 24, "gleaming_evs" }, { "POWER_LENS", 24, "gleaming_evs" },
    { "POWER_BAND", 24, "gleaming_evs" }, { "POWER_ANKLET", 24, "gleaming_evs" },
    { "ABILITY_CAP", 32, "gleaming_abilities" },
    -- Gleaming Items' twelve battle items (docs/dev/items-plan.md).
    { "MUSCLE_BAND", 24, "gleaming_items" }, { "WISE_GLASSES", 24, "gleaming_items" },
    { "EXPERT_BELT", 24, "gleaming_items" }, { "LIFE_ORB", 24, "gleaming_items" },
    { "CHOICE_BAND", 24, "gleaming_items" }, { "CHOICE_SPECS", 24, "gleaming_items" },
    { "CHOICE_SCARF", 24, "gleaming_items" }, { "EVIOLITE", 24, "gleaming_items" },
    { "ASSAULT_VEST", 24, "gleaming_items" }, { "FOCUS_SASH", 24, "gleaming_items" },
    { "ROCKY_HELMET", 24, "gleaming_items" }, { "SHELL_BELL", 24, "gleaming_items" },
  },
  EVOLUTION = {
    { "FIRE_STONE", 16 }, { "WATER_STONE", 16 }, { "THUNDERSTONE", 16 },
    { "LEAF_STONE", 16 }, { "SUN_STONE", 16 }, { "MOON_STONE", 16 },
    { "KINGS_ROCK", 24 }, { "METAL_COAT", 24 }, { "DRAGON_SCALE", 24 }, { "UP_GRADE", 24 },
  },
  TMS = {},
}

-- The Game Corners' prizes: bought again and again with coins, so not
-- one-copy TMs (Goldenrod: Thunder, Blizzard, Fire Blast; Celadon: Double
-- Team, Psychic, Hyper Beam).
Shop.PRIZE_TMS = {
  TM_THUNDER = true, TM_BLIZZARD = true, TM_FIRE_BLAST = true,
  TM_DOUBLE_TEAM = true, TM_PSYCHIC = true, TM_HYPER_BEAM = true,
}

-- Rows other mods added: { shelf = { row, ... } }.
Shop.extra = {}

-- addRow{ shelf = "TRAINING", item = "CHOICE_BAND", bp = 48, needs = "my_mod" }
function Shop.addRow(row)
  if type(row) ~= "table" or type(row.item) ~= "string" then return false end
  local shelf = Shop.ROWS[row.shelf] and row.shelf or "TRAINING"
  local list = Shop.extra[shelf] or {}
  Shop.extra[shelf] = list
  for _, r in ipairs(list) do
    if r[1] == row.item then r[2] = tonumber(row.bp) or r[2] return true end
  end
  list[#list + 1] = { row.item, math.max(1, math.floor(tonumber(row.bp) or 1)), row.needs }
  return true
end

-- Crystal's one-copy TMs: TM01 to TM50 that no mart sells and no Game
-- Corner gives, in TM order.  `items` is the game's items table, `marts`
-- its marts (lists of item ids).
function Shop.oneCopyTms(items, marts)
  local sold = {}
  for _, list in ipairs((marts and marts.lists) or {}) do
    for _, id in ipairs(list) do sold[id] = true end
  end
  for _, id in ipairs((marts and marts.default) or {}) do sold[id] = true end
  local tms = {}
  for id, def in pairs(items or {}) do
    if type(def) == "table" and def.pocket == "TM_HM" and type(def.tmNumber) == "number"
      and def.tmNumber >= 1 and def.tmNumber <= 50 and def.id == id
      and not sold[id] and not Shop.PRIZE_TMS[id] then
      tms[#tms + 1] = { id = id, n = def.tmNumber }
    end
  end
  table.sort(tms, function(a, b) return a.n < b.n end)
  local rows = {}
  for i, t in ipairs(tms) do rows[i] = { t.id, Shop.TM_BP } end
  return rows
end

-- A shelf's rows for this game: { { id, bp } } in order.  `has(modId)`
-- answers whether another mod is installed.
function Shop.shelf(name, items, marts, has)
  local out, seen = {}, {}
  local function add(list)
    for _, row in ipairs(list or {}) do
      local id, bp, needs = row[1], row[2], row[3]
      local def = items and items[id]
      if type(def) == "table" and not seen[id] and (not needs or (has and has(needs))) then
        seen[id] = true
        out[#out + 1] = { id = id, bp = bp }
      end
    end
  end
  if name == "TMS" then add(Shop.oneCopyTms(items, marts)) else add(Shop.ROWS[name]) end
  add(Shop.extra[name])
  return out
end

return Shop
