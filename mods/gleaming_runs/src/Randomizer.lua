-- RANDOMIZER (docs/dev/runs-plan.md, PR 4): Wild or All, from the save's
-- five-digit seed.
--
-- The mapping is one species-to-species permutation built from the seed, as
-- in Gleaming Crystal: the 251 species sorted by base stat total, cut into
-- bands where each species is within 20 % of the band's first (about ±10 %
-- around its middle), a band of one joined to the band before it, and each
-- band shuffled by a generator of the mod's own seeded from the seed (not the
-- game's RNG, so one seed is one mapping on every machine).  The legendaries
-- are out of both sides and Unown is fixed.
--
--   * Wild: every slot of the wild tables (data.gen2Encounters: grass,
--     water, the swarms, the rods, headbutt trees and Rock Smash), rewritten
--     in place with the originals kept, so the Pokedex's area page and the
--     mods that read the same tables follow.  The Bug-Catching Contest and
--     the roaming beasts keep theirs.
--   * All: Wild, Elm's three balls (src/Lab.lua) and every trainer's Pokemon
--     (the `trainer.party` chain, outermost: after the mods that raise,
--     evolve or train a team, so the swap always lands on a Pokemon of the
--     same strength): the species is mapped; the level, held item, DVs and
--     stat experience stay; the moves become the new species' last four by
--     level.  The Battle Tower, Gleaming Frontier's Trial Isle and annex and
--     the weekly cup are left alone.
--   * Statics, gifts, eggs, trades and the roamers are never mapped.
--
-- Nothing above `install` reads the engine, so the tests run it alone.
local Randomizer = {}

Randomizer.LEGENDARY = {
  ARTICUNO = true, ZAPDOS = true, MOLTRES = true, MEWTWO = true, MEW = true,
  RAIKOU = true, ENTEI = true, SUICUNE = true, LUGIA = true, HO_OH = true, CELEBI = true,
}
Randomizer.FIXED = { UNOWN = true }
Randomizer.BAND = 1.2
Randomizer.SPECIES_MAX = 251
-- The wild tables left alone.
Randomizer.KEEP_TABLES = { bugContest = true, roamMons = true, roamMaps = true }
-- The maps and trainers whose teams are a facility's own.
Randomizer.KEEP_MAP_PREFIXES = { "BATTLE_TOWER", "GLEAMING_TRIAL_ISLE", "GLEAMING_FRONTIER" }
Randomizer.KEEP_MEMBERS = { GLEAMING_CUP = true, GLEAMING_TRIAL_ISLE_BOSS = true }
-- Outermost on `trainer.party` (Gleaming Difficulty is 10).
Randomizer.PRIORITY = 1000

-- ------------------------------------------------------------ the generator

-- A 31-bit linear congruential generator (glibc's constants), exact in
-- doubles; `next(n)` answers 1..n.
function Randomizer.generator(seed)
  local state = (tonumber(seed) or 0) % 2147483648
  local g = {}
  function g.next(n)
    state = (state * 1103515245 + 12345) % 2147483648
    return math.floor(state / 65536) % n + 1
  end
  return g
end

-- ------------------------------------------------------------ the mapping

function Randomizer.bst(def)
  local s = type(def) == "table" and def.baseStats or {}
  return (s.hp or 0) + (s.attack or 0) + (s.defense or 0) + (s.speed or 0)
    + (s.specialAttack or 0) + (s.specialDefense or 0)
end

-- The species of the mapping, from the species table: { id, bst }, sorted by
-- total then id.  Only the 251 numbered species (no EGG, no table that is not
-- a species).
function Randomizer.pool(pokemon)
  local list = {}
  for id, def in pairs(pokemon or {}) do
    if type(id) == "string" and type(def) == "table" and def.baseStats
        and type(def.index) == "number" and def.index >= 1 and def.index <= Randomizer.SPECIES_MAX
        and not Randomizer.LEGENDARY[id] and not Randomizer.FIXED[id] then
      list[#list + 1] = { id = id, bst = Randomizer.bst(def) }
    end
  end
  table.sort(list, function(a, b)
    if a.bst ~= b.bst then return a.bst < b.bst end
    return a.id < b.id
  end)
  return list
end

-- The bands of a sorted pool.
function Randomizer.bands(pool)
  local bands = {}
  local current
  for _, s in ipairs(pool) do
    if current and s.bst <= current.first * Randomizer.BAND then
      current.members[#current.members + 1] = s.id
    else
      current = { first = s.bst, members = { s.id } }
      bands[#bands + 1] = current
    end
  end
  -- A band of one joins the band before it (or after it, for the first).
  local i = 1
  while i <= #bands do
    if #bands[i].members < 2 and #bands > 1 then
      local into = bands[i - 1] or bands[i + 1]
      for _, id in ipairs(bands[i].members) do into.members[#into.members + 1] = id end
      table.remove(bands, i)
    else
      i = i + 1
    end
  end
  return bands
end

-- The permutation: { from -> to }.
function Randomizer.mapping(seed, pokemon)
  local g = Randomizer.generator(seed)
  local map = {}
  for _, band in ipairs(Randomizer.bands(Randomizer.pool(pokemon))) do
    local shuffled = {}
    for i, id in ipairs(band.members) do shuffled[i] = id end
    for i = #shuffled, 2, -1 do
      local j = g.next(i)
      shuffled[i], shuffled[j] = shuffled[j], shuffled[i]
    end
    for i, id in ipairs(band.members) do map[id] = shuffled[i] end
  end
  return map
end

function Randomizer.mapped(map, species)
  return (map and map[species]) or species
end

-- ------------------------------------------------------------ the wild

-- Every slot of the tables (a table whose `species` is a species the game
-- has), with its species as the import gave it.
function Randomizer.collectSlots(encounters, pokemon)
  local slots, seen = {}, {}
  local function walk(t)
    if type(t) ~= "table" or seen[t] then return end
    seen[t] = true
    if type(t.species) == "string" and pokemon[t.species] then
      slots[#slots + 1] = { slot = t, species = t.species }
    end
    for k, v in pairs(t) do
      if type(v) == "table" and not Randomizer.KEEP_TABLES[k] then walk(v) end
    end
  end
  for k, v in pairs(encounters or {}) do
    if not Randomizer.KEEP_TABLES[k] then walk(v) end
  end
  return slots
end

-- The slots as the mapping says (nil: as the import gave them).
function Randomizer.applyWild(slots, map)
  for _, s in ipairs(slots) do s.slot.species = Randomizer.mapped(map, s.species) end
end

-- Gleaming Wild's Gold and Silver tables (`wild`, its exports.tables()):
-- their slots collected once, before any run touched them, and mapped as
-- Crystal's.
function Randomizer.applyWildTables(state, wild, pokemon)
  if state.wildOf ~= wild then
    state.wildSlots = wild and Randomizer.collectSlots(wild, pokemon) or nil
    state.wildOf = wild
  end
  if state.wildSlots then Randomizer.applyWild(state.wildSlots, state.map) end
end

-- ------------------------------------------------------------ the trainers

-- Whether a battle's team is a facility's own (left alone).
function Randomizer.kept(mapId, memberId)
  if memberId ~= nil and Randomizer.KEEP_MEMBERS[memberId] then return true end
  if type(mapId) == "string" then
    for _, prefix in ipairs(Randomizer.KEEP_MAP_PREFIXES) do
      if mapId:sub(1, #prefix) == prefix then return true end
    end
  end
  return false
end

-- A built team: each species mapped, through `rebuild(mon, species)`.
-- Returns how many changed.
function Randomizer.trainerParty(party, map, rebuild)
  if not map or type(party) ~= "table" then return 0 end
  local n = 0
  for _, mon in ipairs(party) do
    if type(mon) == "table" and not mon.gleamingRunsRandomized then
      local to = Randomizer.mapped(map, mon.species)
      if to ~= mon.species then
        rebuild(mon, to)
        n = n + 1
      end
      mon.gleamingRunsRandomized = true
    end
  end
  return n
end

-- ------------------------------------------------------------ the wiring

-- env: rules() (the save's normalized rules or nil), Lab (src/Lab.lua),
-- Mon (src.battle.gen2.Mon).  Returns the state the exports read.
function Randomizer.install(mod, env)
  local Mon, Lab = env.Mon, env.Lab
  local state = { applied = "off", map = nil, mode = "off" }
  local game

  local function data() return game and game.data end

  -- Gleaming Wild's Gold and Silver tables for this data, when installed:
  -- randomized with Crystal's, so its mixed rolls are the run's too.
  local function wildTables(d)
    local found = mod.find and mod.find("gleaming_wild")
    local tables = found and found.exports and found.exports.tables
    local ok, t = pcall(function() return tables and tables(d) end)
    return ok and type(t) == "table" and t or nil
  end

  -- The tables for the save in play: rewritten when its mode or seed is not
  -- the one applied last, put back when it has none.
  local function refresh()
    local d = data()
    if not (d and d.pokemon) then return end
    local r = env.rules()
    local on = r and (r.randomizer == "wild" or r.randomizer == "all") and r.seed ~= nil
    local key = on and (r.randomizer .. ":" .. r.seed) or "off"
    local wild = wildTables(d)
    if key == state.applied and state.data == d and state.wildOf == wild then return end
    state.applied, state.data = key, d
    state.mode = on and r.randomizer or "off"
    state.map = on and Randomizer.mapping(r.seed, d.pokemon) or nil
    if not state.slots or state.slotsOf ~= d then
      state.slots = Randomizer.collectSlots(d.gen2Encounters, d.pokemon)
      state.slotsOf = d
    end
    Randomizer.applyWild(state.slots, state.map)
    Randomizer.applyWildTables(state, wild, d.pokemon)
    if not state.lab or state.labOf ~= d then
      state.lab = Lab.collect(d)
      state.labOf = d
    end
    Lab.apply(state.lab, state.mode == "all" and state.map or nil, d)
    if mod.log then mod.log:info("randomizer: %s", key) end
  end
  state.refresh = refresh

  mod.events:on("game.ready", function(payload)
    game = payload and payload.game or game
    state.applied = nil
    refresh()
  end)
  mod.events:on("save.loaded", refresh)
  mod.events:on("save.created", refresh)
  mod.events:on("map.entered", refresh)

  -- Outermost on the wild rolls: the tables are this save's before the roll.
  mod.hooks:wrap("encounter.roll", function(nextFn, ...)
    refresh()
    return nextFn(...)
  end, Randomizer.PRIORITY)
  mod.hooks:wrap("encounter.fishing", function(nextFn, ...)
    refresh()
    return nextFn(...)
  end, Randomizer.PRIORITY)

  -- A Pokemon at its new species: the level's moves, full health at the new
  -- stats (Mon.refreshStats renames it and gives it its types); its ability
  -- slot, with Gleaming Abilities, back to the first when the new species has
  -- no such slot.
  local function rebuild(mon, species)
    local d = data()
    local def = d and d.pokemon and d.pokemon[species]
    if not def then return end
    mon.species = species
    mon.moves = Mon.movesAtLevel(def, mon.level or 1, d.moves)
    mon.hp = nil
    Mon.refreshStats(mon, d)
    local ab = mod.find and mod.find("gleaming_abilities")
    ab = ab and ab.exports
    if ab and ab.list and ab.setSlot then
      local ok, list = pcall(ab.list, species)
      local slot = mon.abilitySlot
      if ok and type(list) == "table" and slot and not list[slot] then pcall(ab.setSlot, mon, 1) end
    end
  end

  mod.hooks:wrap("trainer.party", function(nextFn, classId, memberId, party)
    party = nextFn(classId, memberId, party)
    refresh()
    if state.mode ~= "all" or type(party) ~= "table" then return party end
    local mapId = game and game.world and game.world.map and game.world.map.id
    if Randomizer.kept(mapId, memberId) then return party end
    Randomizer.trainerParty(party, state.map, rebuild)
    return party
  end, Randomizer.PRIORITY)

  return state
end

return Randomizer
