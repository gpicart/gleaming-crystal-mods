-- The facts the Stats and Bio tabs show (docs/dev/dex-dexnav-box-plan.md,
-- gleaming_dex PR 3), read off Crystal's own species data (the engine's
-- data.pokemon, from the ROM's base data and EvosAttacks):
--
--   Facts.stats(def)            the six base stats, in the summary's order,
--                               and their total
--   Facts.growth(id)            "GROWTH_MEDIUM_SLOW" -> "Medium Slow"
--   Facts.eggGroups(list)       { "EGG_GROUND", "EGG_FAIRY" } -> "Field, Fairy"
--   Facts.hatch(def)            the egg's steps (cycles of 256), nil when
--                               the species lays no egg
--   Facts.femaleShare(ratio)    the gender byte -> the female share (0-1),
--                               nil for a genderless species
--   Facts.how(evo, itemName)    one evolution's condition, short ("Lv16",
--                               "Fire Stone", "Trade", "Happiness, day",
--                               "Lv20, more Def")
--   Facts.line(pokemon, sp, seen)  the whole evolution line: { stages } for
--                               a straight line of up to three, else
--                               { links } (one per evolution, in order)
--   Facts.wildItems(def, itemName)  the items wild ones hold: { name, odds }
--
-- Pure: tested without LOVE.
local Facts = {}

Facts.STATS = {
  { key = "hp", name = "HP" }, { key = "attack", name = "Attack" }, { key = "defense", name = "Defense" },
  { key = "specialAttack", name = "Sp.Atk" }, { key = "specialDefense", name = "Sp.Def" },
  { key = "speed", name = "Speed" },
}

function Facts.stats(def)
  local base = def and def.baseStats or {}
  local rows, total = {}, 0
  for _, s in ipairs(Facts.STATS) do
    local value = tonumber(base[s.key]) or 0
    rows[#rows + 1] = { key = s.key, name = s.name, value = value }
    total = total + value
  end
  return rows, total
end

Facts.GROWTH = {
  GROWTH_MEDIUM_FAST = "Medium Fast", GROWTH_SLIGHTLY_FAST = "Slightly Fast",
  GROWTH_SLIGHTLY_SLOW = "Slightly Slow", GROWTH_MEDIUM_SLOW = "Medium Slow",
  GROWTH_FAST = "Fast", GROWTH_SLOW = "Slow",
}

function Facts.growth(id)
  return Facts.GROWTH[id or ""] or "---"
end

-- The groups by the names the later games gave them.
Facts.EGG_GROUP = {
  EGG_MONSTER = "Monster", EGG_WATER_1 = "Water 1", EGG_BUG = "Bug", EGG_FLYING = "Flying",
  EGG_GROUND = "Field", EGG_FAIRY = "Fairy", EGG_PLANT = "Grass", EGG_HUMANSHAPE = "Human-Like",
  EGG_WATER_3 = "Water 3", EGG_MINERAL = "Mineral", EGG_INDETERMINATE = "Amorphous",
  EGG_WATER_2 = "Water 2", EGG_DITTO = "Ditto", EGG_DRAGON = "Dragon", EGG_NONE = "Undiscovered",
}

function Facts.eggGroups(list)
  local out = {}
  for i, g in ipairs(list or {}) do
    local name = Facts.EGG_GROUP[g] or tostring(g)
    if i == 1 or name ~= out[1] then out[#out + 1] = name end
  end
  return #out > 0 and table.concat(out, ", ") or "---"
end

-- Whether the species lays no egg: both groups Undiscovered (the
-- legends, the babies; Ditto breeds, so it counts as laying).
function Facts.noEggs(def)
  local g = def and def.eggGroups or {}
  return g[1] == "EGG_NONE" and (g[2] == nil or g[2] == "EGG_NONE")
end

-- The egg's steps: Crystal counts cycles of 256 steps.
function Facts.hatch(def)
  if not def or Facts.noEggs(def) then return nil end
  local cycles = tonumber(def.eggSteps)
  if not cycles or cycles <= 0 then return nil end
  return cycles * 256
end

-- The gender byte is a threshold: a roll under it is female.  0 is all
-- male, 254 all female, 255 genderless; the rest are eighths (31 = 12.5%).
function Facts.femaleShare(ratio)
  ratio = tonumber(ratio)
  if ratio == nil or ratio >= 255 then return nil end
  if ratio == 0 then return 0 end
  if ratio >= 254 then return 1 end
  return math.floor((ratio + 1) / 32 + 0.5) / 8
end

-- "12.5%" / "50%".
function Facts.percent(share)
  local p = share * 100
  if p == math.floor(p) then return ("%d%%"):format(p) end
  return ("%.1f%%"):format(p)
end

Facts.TIME = { MORNDAY = "day", NITE = "night" }
-- The small font has no < or >: the stat evolutions in words.
Facts.COMPARE = { ATK_GT_DEF = "more Atk", ATK_LT_DEF = "more Def", ATK_EQ_DEF = "even" }

-- Gleaming Comforts' TRADE EVOS (set on game.ready when it is installed): a
-- function answering the level the trade rows with no item evolve at, or
-- nil while the row is off.  With it on, a trade row reads like the rule:
-- "Lv37", or its item alone like a stone ("Metal Coat").
Facts.tradeLevel = nil

-- One evolution's condition, short.  `itemName(id)` names an item.
function Facts.how(evo, itemName)
  local method = evo and evo.method
  local function item(id) return id and (itemName and itemName(id) or tostring(id)) or nil end
  if method == "EVOLVE_LEVEL" then return "Lv" .. tostring(evo.level or "?") end
  if method == "EVOLVE_ITEM" then return item(evo.item) or "Item" end
  local level = method == "EVOLVE_TRADE" and Facts.tradeLevel and Facts.tradeLevel() or nil
  if level then return item(evo.item) or ("Lv" .. tostring(level)) end
  if method == "EVOLVE_TRADE" then
    local it = item(evo.item)
    return it and ("Trade, " .. it) or "Trade"
  end
  if method == "EVOLVE_HAPPINESS" then
    local t = Facts.TIME[evo.time or ""]
    return t and ("Happiness, " .. t) or "Happiness"
  end
  if method == "EVOLVE_STAT" then
    return ("Lv%s, %s"):format(tostring(evo.level or "?"), Facts.COMPARE[evo.comparison or ""] or "?")
  end
  return "?"
end

-- species -> { from, evo } for every species something evolves into.
local parentCache = setmetatable({}, { __mode = "k" })
function Facts.parents(pokemon)
  local map = parentCache[pokemon]
  if map then return map end
  map = {}
  local ids = {}
  for id in pairs(pokemon or {}) do ids[#ids + 1] = id end
  table.sort(ids, function(a, b)
    local da, db = tonumber(pokemon[a].dex) or 0, tonumber(pokemon[b].dex) or 0
    if da ~= db then return da < db end
    return tostring(a) < tostring(b)
  end)
  for _, id in ipairs(ids) do
    for _, evo in ipairs(pokemon[id].evolutions or {}) do
      if evo.into and not map[evo.into] then map[evo.into] = { from = id, evo = evo } end
    end
  end
  parentCache[pokemon] = map
  return map
end

-- The first of the line.
function Facts.root(pokemon, species)
  local parents = Facts.parents(pokemon)
  local at, guard = species, 0
  while parents[at] and guard < 8 do
    at = parents[at].from
    guard = guard + 1
  end
  return at
end

-- The species' evolutions, one per species it becomes (Crystal lists some
-- twice, e.g. a happiness row per time).
local function children(pokemon, species)
  local out, seen = {}, {}
  for _, evo in ipairs((pokemon[species] or {}).evolutions or {}) do
    if evo.into and pokemon[evo.into] then
      if seen[evo.into] then
        local prev = seen[evo.into]
        prev.extra = prev.extra or {}
        prev.extra[#prev.extra + 1] = evo
      else
        local row = { into = evo.into, evo = evo }
        seen[evo.into] = row
        out[#out + 1] = row
      end
    end
  end
  return out
end

-- The line.  `seen(sp)` says whether the player has seen a species (its
-- name shows then), `itemName(id)` names an item.
--   { stages = { { species, seen, current, how } } }   a straight line
--   { links = { { from, into, fromSeen, intoSeen, how, current } } }
function Facts.line(pokemon, species, seen, itemName)
  local root = Facts.root(pokemon, species)
  local straight, at, stages = true, root, {}
  stages[1] = { species = root }
  for _ = 1, 8 do
    local next = children(pokemon, at)
    if #next == 0 then break end
    if #next > 1 then straight = false break end
    stages[#stages + 1] = { species = next[1].into, evo = next[1].evo }
    at = next[1].into
  end
  if straight and #stages > 3 then straight = false end
  local function shown(sp) return seen == nil or seen(sp) == true end
  if straight then
    for _, st in ipairs(stages) do
      st.seen = shown(st.species)
      st.current = st.species == species
      if st.evo then st.how = Facts.how(st.evo, itemName) end
      st.evo = nil
    end
    return { stages = stages }
  end
  local links = {}
  local function walk(from, depth)
    if depth > 8 then return end
    for _, c in ipairs(children(pokemon, from)) do
      local how = Facts.how(c.evo, itemName)
      for _, e in ipairs(c.extra or {}) do
        local other = Facts.how(e, itemName)
        if other ~= how then how = how .. " / " .. other end
      end
      links[#links + 1] = {
        from = from, into = c.into, fromSeen = shown(from), intoSeen = shown(c.into), how = how,
        current = c.into == species,
      }
      walk(c.into, depth + 1)
    end
  end
  walk(root, 1)
  return { links = links }
end

-- The items wild ones hold: Crystal's two slots, the common one (23%) and
-- the rare one (2%); the same item in both is 25%.  A list of
-- { name, odds }.
Facts.ITEM_ODDS = { "23%", "2%" }

function Facts.wildItems(def, itemName)
  local out = {}
  local items = def and def.items or {}
  if items[1] and items[1] ~= "NO_ITEM" and items[1] == items[2] then
    return { { name = itemName and itemName(items[1]) or tostring(items[1]), odds = "25%" } }
  end
  for i = 1, 2 do
    local id = items[i]
    if id and id ~= "NO_ITEM" then
      out[#out + 1] = { name = itemName and itemName(id) or tostring(id), odds = Facts.ITEM_ODDS[i] }
    end
  end
  return out
end

return Facts
