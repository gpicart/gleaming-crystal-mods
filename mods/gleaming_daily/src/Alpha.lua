-- The day's alpha: one wild Pokemon, far stronger than the others, standing
-- in the grass of a route the player has walked.
--
--   * the route: one of the routes with grass the player has entered since
--     the mod was installed (Johto; Kanto too after the Hall of Fame), with
--     a free grass cell (src/Spots.lua);
--   * the species: one of that route's grass species (any time of day),
--     grown by level up to the last stage its level allows;
--   * the level: the route's highest grass level + LEVEL_UP (that highest
--     level raised first when Gleaming Scaling's WILD SCALING is ON);
--   * all four DVs at 15 and a held item: LEFTOVERS, its type's item, a
--     MIRACLEBERRY or a GOLD_BERRY;
--   * one chance a day: won, caught or fled, it is gone until tomorrow's;
--     lost, it waits.
--
-- Chosen from the day and the trainer ID like every daily event.
local Today = require((...):gsub("Alpha$", "Today"))

local Alpha = {}

Alpha.SALT = "alpha"
Alpha.LEVEL_UP = 8
Alpha.SPRITE = "SPRITE_GLEAMING_DAILY_ALPHA"
Alpha.ITEMS = { "LEFTOVERS", "TYPE", "MIRACLEBERRY", "GOLD_BERRY" }
Alpha.TYPE_ITEMS = {
  NORMAL = "PINK_BOW", FIGHTING = "BLACKBELT_I", FLYING = "SHARP_BEAK", POISON = "POISON_BARB",
  GROUND = "SOFT_SAND", ROCK = "HARD_STONE", BUG = "SILVERPOWDER", GHOST = "SPELL_TAG",
  STEEL = "METAL_COAT", FIRE = "CHARCOAL", WATER = "MYSTIC_WATER", GRASS = "MIRACLE_SEED",
  ELECTRIC = "MAGNET", PSYCHIC = "TWISTEDSPOON", PSYCHIC_TYPE = "TWISTEDSPOON", ICE = "NEVERMELTICE",
  DRAGON = "DRAGON_FANG", DARK = "BLACKGLASSES",
}

local function sortedKeys(t)
  local out = {}
  for k in pairs(t or {}) do out[#out + 1] = k end
  table.sort(out, function(a, b) return tostring(a) < tostring(b) end)
  return out
end

-- Per route with grass: its species (sorted) and its highest level.
-- `routes` is the outbreak's route list (src/Outbreak.lua's pools).
function Alpha.build(encounters, routes)
  local out = { species = {}, top = {} }
  local grass = encounters and encounters.grass or {}
  for _, map in ipairs(routes or {}) do
    local row = grass[map]
    local seen, top = {}, nil
    for _, list in pairs(type(row) == "table" and row.slots or {}) do
      for _, slot in ipairs(type(list) == "table" and list or {}) do
        if type(slot.species) == "string" then seen[slot.species] = true end
        if slot.level and (top == nil or slot.level > top) then top = slot.level end
      end
    end
    if top then
      out.species[map] = sortedKeys(seen)
      out.top[map] = top
    end
  end
  return out
end

-- `species` grown by level-up evolutions as far as `level` allows (the
-- first one listed when there are several, as Tyrogue's).
function Alpha.grow(pokemon, species, level)
  local guard = 0
  while guard < 4 do
    guard = guard + 1
    local def = pokemon and pokemon[species]
    local next
    for _, e in ipairs(type(def) == "table" and def.evolutions or {}) do
      if e.method == "EVOLVE_LEVEL" and e.into and pokemon[e.into] and (e.level or 101) <= level then
        next = e.into
        break
      end
    end
    if not next then break end
    species = next
  end
  return species
end

-- The held item: one of ITEMS (TYPE = the species' first type's item),
-- LEFTOVERS when the game has no such item.
function Alpha.itemFor(pokemon, items, species, h)
  local pick = Alpha.ITEMS[h % #Alpha.ITEMS + 1]
  if pick == "TYPE" then
    local def = pokemon and pokemon[species]
    local t = type(def) == "table" and def.types and def.types[1]
    pick = Alpha.TYPE_ITEMS[tostring(t)] or "LEFTOVERS"
  end
  if type(items) == "table" and not items[pick] then pick = "LEFTOVERS" end
  return pick
end

-- The day's alpha: { map, x, y, species, level, item } or nil.  `env`:
--   pools    src/Outbreak.lua's pools (johto, kanto)
--   alpha    Alpha.build's tables
--   visited  fn(map) -> true when the player has entered it
--   kanto    true once the Hall of Fame is entered
--   cells    fn(map) -> the map's free grass cells
--   raise    optional fn(level) -> the route's highest level raised (Gleaming
--            Scaling's WILD SCALING), before LEVEL_UP is added
--   pokemon, items, day, trainerId
function Alpha.pick(env)
  local routes = {}
  local lists = { env.pools and env.pools.johto }
  if env.kanto then lists[2] = env.pools and env.pools.kanto end
  for _, list in ipairs(lists) do
    for _, map in ipairs(list or {}) do
      if env.alpha.top[map] and env.visited(map) then routes[#routes + 1] = map end
    end
  end
  if #routes == 0 then return nil end
  local day, tid = env.day, env.trainerId
  local start = Today.roll(#routes, day, tid, Alpha.SALT, "route")
  for i = 0, #routes - 1 do
    local map = routes[(start + i) % #routes + 1]
    local cells = env.cells(map) or {}
    if #cells > 0 then
      local cell = Today.pick(cells, day, tid, Alpha.SALT, "cell", map)
      local top = env.alpha.top[map]
      top = env.raise and env.raise(top) or top
      local level = math.min(100, top + Alpha.LEVEL_UP)
      local base = Today.pick(env.alpha.species[map], day, tid, Alpha.SALT, "species", map)
      local species = Alpha.grow(env.pokemon, base, level)
      return {
        map = map, x = cell.x, y = cell.y, species = species, level = level,
        item = Alpha.itemFor(env.pokemon, env.items, species, Today.roll(1000, day, tid, Alpha.SALT, "item")),
        day = day,
      }
    end
  end
  return nil
end

-- What the player reads before the fight.
function Alpha.line(name)
  return ("The wild\n%s looks\vfar stronger than\vthe others!"):format(name)
end

Alpha.DVS = { attack = 15, defense = 15, speed = 15, special = 15 }

return Alpha
