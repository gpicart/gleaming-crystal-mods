-- Ordinary trainers on HARD and ULTRA (docs/dev/ai-scaling-difficulty-
-- plan.md, gleaming_difficulty PR 2).
--
-- Who: every trainer that is not a boss (src/Difficulty.lua), once the
-- player has a badge: Sprout Tower and Routes 29 to 31 stay Crystal's.
-- The Battle Tower and link battles never reach here (no roster row).
--
-- On a team as Crystal built it (after any level scaling), in this order:
--   1. a Pokemon past its evolution level evolves (src/Evolve.lua), as
--      gleaming_scaling evolves a raised one;
--   2. a short team gets company (src/Company.lua);
--   3. a Pokemon built from the level-up list gets a better set
--      (src/Sets.lua); a row given moves keeps them;
--   4. a Pokemon with no item gets one (src/Items.lua);
--   5. with Gleaming EVs, every Pokemon gets EVs as a boss's are spread
--      (src/Difficulty.lua fullSpread, 510 in all), at
--      Difficulty.ordinaryShare: on Hard a third up to three badges, two
--      thirds with four and five, all from the sixth; on Ultra all.
-- Nothing is stored: the same trainer gets the same team every time.
local MODULE = ...
local BASE = MODULE and MODULE:match("^(.-)[^%.]+$") or "mods.gleaming_difficulty.src."
local Difficulty = require(BASE .. "Difficulty")
local Evolve = require(BASE .. "Evolve")
local Company = require(BASE .. "Company")
local Sets = require(BASE .. "Sets")
local Items = require(BASE .. "Items")
local Legal = require(BASE .. "Legal")

local Trainers = {}

Trainers.MIN_BADGES = 1

-- Does a team get the ordinary trainers' rules?
function Trainers.applies(classId, memberId, difficulty, badges)
  if not Difficulty.raised(difficulty) then return false end
  if Difficulty.isBoss(classId) or Difficulty.untouched(memberId) then return false end
  return (tonumber(badges) or 0) >= Trainers.MIN_BADGES
end

-- The roster rows of a member (data.trainers.classes[classId].trainers),
-- or nil.
function Trainers.roster(data, classId, memberId)
  local classes = data and data.trainers and data.trainers.classes
  local class = classes and classes[classId]
  if type(class) ~= "table" or type(memberId) ~= "string" then return nil end
  for _, row in pairs(class.trainers or {}) do
    if type(row) == "table" and row.id == memberId then return row.party or {} end
  end
  return nil
end

local function moveId(m) return type(m) == "table" and m.id or m end

-- A Pokemon's moves as the battle holds them.
function Trainers.moveList(ids, moves)
  local out = {}
  for _, id in ipairs(ids) do
    local def = moves and moves[id]
    out[#out + 1] = { id = id, pp = def and def.pp or 0, maxPp = def and def.pp or 0 }
  end
  return out
end

-- The type of a Pokemon's best attack, as src/Sets.lua weighs them.
function Trainers.bestType(mon, env)
  local def = env.data.pokemon[mon.species] or {}
  local ctx = { level = mon.level, types = def.types, base = def.baseStats, categoryOf = env.categoryOf }
  local best, bestType = 0, nil
  for _, m in ipairs(mon.moves or {}) do
    local id = moveId(m)
    local mdef = env.data.moves[id]
    local v = Sets.worth(id, mdef, ctx)
    if v > best then best, bestType = v, mdef.type end
  end
  return bestType
end

-- A wall: little attack and a strong defence (src/Difficulty.lua's rule).
function Trainers.wall(base)
  base = base or {}
  local offence = math.max(base.attack or 0, base.specialAttack or 0)
  local bulk = math.max(base.defense or 0, base.specialDefense or 0)
  return offence < Difficulty.WALL_ATTACK and bulk >= Difficulty.WALL_DEFENCE
end

-- 1. Evolving by level.  Marks in `given` the Pokemon whose rows were
-- given moves.
local function evolveAll(classId, memberId, party, rows, given, env)
  local pokemon = env.data.pokemon or {}
  local seed = Evolve.trainerSeed(classId, memberId)
  local n = 0
  for i, mon in ipairs(party) do
    local row = rows[i]
    given[mon] = type(row) == "table" and type(row.moves) == "table" and #row.moves > 0
    if not mon.isEgg then
      local species = Evolve.evolve(pokemon, mon.species, tonumber(mon.level) or 1, {
        item = mon.item, classId = classId, seed = seed,
        stats = env.statsAt and function(s) return env.statsAt(mon, s, mon.level) end,
      })
      if species ~= mon.species and pokemon[species] then
        mon.gleamingEvolvedFrom = mon.gleamingEvolvedFrom or mon.species
        env.rebuild(mon, species, mon.level, given[mon])
        n = n + 1
      end
    end
  end
  return n
end

local function bare(item) return item == nil or item == "" or item == "NO_ITEM" end

-- 3. and 4.: one Pokemon's set and item.  `state.leftovers` once a team.
local function dress(mon, slot, classId, memberId, given, state, env, done)
  local data = env.data
  if not given then
    local set = Sets.build(mon, { pokemon = data.pokemon, moves = data.moves, Legal = Legal,
      badges = env.badges, categoryOf = env.categoryOf })
    if set and #set > 0 then
      mon.moves = Trainers.moveList(set, data.moves)
      done.sets = done.sets + 1
    end
  end
  if bare(mon.item) then
    local def = data.pokemon[mon.species] or {}
    local item = Items.pick(mon, {
      badges = env.badges, hash = Company.hash(tostring(classId) .. "/" .. tostring(memberId) .. "#" .. slot),
      best = Trainers.bestType(mon, env), wall = Trainers.wall(def.baseStats),
      leftoversTaken = state.leftovers, exists = state.exists,
    })
    if item then
      mon.item = item
      if item == "LEFTOVERS" then state.leftovers = true end
      done.items = done.items + 1
    end
  end
  mon.gleamingDifficulty = Difficulty.normalize(env.difficulty)
  if env.restat then env.restat(mon) end
end

-- 5. EVs at the ordinary share, once moves and species are final.
local function train(party, env)
  if not env.setEvs then return 0 end
  local share = Difficulty.ordinaryShare(env.difficulty, env.badges)
  if share <= 0 then return 0 end
  local pokemon = env.data.pokemon or {}
  local n = 0
  for _, mon in ipairs(party) do
    if type(mon) == "table" and not mon.isEgg then
      local def = pokemon[mon.species] or {}
      local base = def.baseStats or {}
      local side = Difficulty.side(mon.moves, base, env.categoryOf, env.data.moves)
      local full, first = Difficulty.fullSpread(base, side)
      mon.hp = nil
      env.setEvs(mon, Difficulty.atShare(full, share), first)
      n = n + 1
    end
  end
  return n
end

-- The pass.  `env`:
--   difficulty, badges, data (the game's: pokemon, moves, items,
--   trainers, gen2Encounters), mapId, categoryOf(id, def),
--   statsAt(mon, species, level), newMon(species, level),
--   rebuild(mon, species, level, keepMoves), restat(mon),
--   setEvs(mon, spread, first) (Gleaming EVs' `set`; optional)
-- Answers a summary { evolved, added, sets, items, trained } or nil.
function Trainers.team(classId, memberId, party, env)
  if type(party) ~= "table" or #party == 0 then return nil end
  if not Trainers.applies(classId, memberId, env.difficulty, env.badges) then return nil end
  local data = env.data or {}
  local rows = Trainers.roster(data, classId, memberId)
  if not rows then return nil end
  local done = { evolved = 0, added = 0, sets = 0, items = 0, trained = 0 }
  local given = {}
  done.evolved = evolveAll(classId, memberId, party, rows, given, env)
  -- 2. Company.
  done.added = Company.team(classId, memberId, party, {
    difficulty = Difficulty.normalize(env.difficulty), pokemon = data.pokemon or {},
    encounters = data.gen2Encounters, mapId = env.mapId, trainers = data.trainers,
    Evolve = Evolve, newMon = env.newMon,
  })
  local state = { leftovers = false, exists = function(id) return data.items == nil or data.items[id] ~= nil end }
  for _, mon in ipairs(party) do
    if not mon.isEgg and mon.item == "LEFTOVERS" then state.leftovers = true end
  end
  for slot, mon in ipairs(party) do
    if not mon.isEgg then dress(mon, slot, classId, memberId, given[mon], state, env, done) end
  end
  done.trained = train(party, env)
  return done
end

return Trainers
