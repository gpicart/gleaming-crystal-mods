-- Gleaming Scaling: trainers' and wild Pokemon's levels follow the
-- player's team (docs/dev/ai-scaling-difficulty-plan.md).
--
-- This file only puts the pieces in place:
--   * the options: LEVEL SCALING (OFF / BOSSES / ALL) and SCALE FROM
--     (PARTY / PARTY+BOX), read when each team is built, so a change
--     counts from the next battle, with no restart;
--   * the `trainer.party` hook: the team Crystal built goes up, and
--     evolves on the way, as src/Scaling.lua says, before the battle reads
--     its stats;
--   * the trainer's bag: a raised team's potions go up with it, on
--     `battle.started`;
--   * WILD SCALING (OFF / ON): the wild rolls go up as they are rolled
--     (`encounter.roll`, `encounter.fishing`, `script.command`'s
--     `loadwildmon`), and Headbutt's and Rock Smash's, which no hook
--     reaches, through two engine functions (src/Patch.lua).
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Scaling = require(src .. "Scaling")
  local Mon = require("src.battle.gen2.Mon")
  local Patch = require(src .. "Patch")

  mod.options:define({
    { key = "levelScaling", type = "choice", label = "LEVEL SCALING", default = Scaling.BOSSES,
      choices = { { "OFF", Scaling.OFF }, { "BOSSES", Scaling.BOSSES }, { "ALL", Scaling.ALL } } },
    { key = "wildScaling", type = "toggle", label = "WILD SCALING", default = false },
    { key = "scaleFrom", type = "choice", label = "SCALE FROM", default = Scaling.PARTY,
      choices = { { "PARTY", Scaling.PARTY }, { "PARTY+BOX", Scaling.BOXES } } },
  })

  local game
  mod.events:on("game.ready", function(payload) game = payload and payload.game end)

  -- LEVEL SCALING as it counts now: the option, or a stronger mode another
  -- mod asks for with `exports.request` (gleaming_difficulty's ULTRA: the
  -- bosses always at the reference + 2).
  local requests = {}
  local function levelMode()
    local mode = mod.options:get("levelScaling")
    for _, ask in ipairs(requests) do
      local ok, wanted = pcall(ask)
      if ok and wanted then mode = Scaling.strongerMode(mode, wanted) end
    end
    return mode
  end

  -- A Pokemon at its new species and level: its experience, the level's
  -- moves unless the trainer was given its own, and full health at the new
  -- stats (Mon.refreshStats also renames it and gives it its new types).
  local function rebuild(data, mon, species, level, keepMoves)
    local def = data.pokemon and data.pokemon[species]
    if not def then return end
    mon.species = species
    mon.level = level
    mon.experience = Mon.experienceForLevel(Mon.growthFor(data, def.growthRate), level)
    if not keepMoves then mon.moves = Mon.movesAtLevel(def, level, data.moves) end
    mon.hp = nil
    Mon.refreshStats(mon, data)
  end

  mod.hooks:wrap("trainer.party", function(nextFn, classId, memberId, party)
    party = nextFn(classId, memberId, party)
    local data = game and game.data
    local save = game and game.save
    if not (data and save and type(party) == "table") then return party end
    local rows = Scaling.roster(data, classId, memberId)
    if not rows then return party end
    Scaling.trainerParty(classId, memberId, party, {
      mode = levelMode(),
      scaleFrom = mod.options:get("scaleFrom"),
      save = save,
      rows = rows,
      pokemon = data.pokemon,
      statsAt = function(mon, species, level)
        local def = data.pokemon[species]
        return def and def.baseStats and Mon.stats(def.baseStats, mon.dvs, level, mon.statExp)
      end,
      rebuild = function(mon, species, level, keepMoves) rebuild(data, mon, species, level, keepMoves) end,
      moveDef = function(id) return data.moves and data.moves[id] end,
      makeMove = function(id)
        local m = data.moves and data.moves[id]
        return { id = id, pp = m and m.pp or 0, maxPp = m and m.pp or 0 }
      end,
      restat = function(mon) Mon.refreshStats(mon, data) end,
    })
    return party
  end)

  -- The trainer's bag (PR 4): when the battle opens, after `trainer.party`
  -- raised the team, its potions follow the team's new level
  -- (Scaling.liftBag).  `trainer.items` is the battle's own copy
  -- (Trainers.lookup builds one per battle), so the class keeps Crystal's.
  mod.events:on("battle.started", function(payload)
    if type(payload) ~= "table" or payload.kind ~= "trainer" then return end
    local b, trainer = payload.battle, payload.trainer
    if type(b) ~= "table" or type(trainer) ~= "table" then return end
    Scaling.liftBag(trainer.items, b.enemyParty)
  end)

  -- ---------------------------------------------------------- wild (PR 3)

  -- The reference for a wild roll, or nil with WILD SCALING off.
  local function wildEnv(mapId)
    if not mod.options:get("wildScaling") then return nil end
    local save = game and game.save
    if not save then return nil end
    return {
      reference = Scaling.reference(save, mod.options:get("scaleFrom")),
      pokemon = game.data and game.data.pokemon,
      mapId = mapId,
    }
  end

  -- Grass, caves, water, Sweet Scent, a script's `randomwildmon` and the
  -- Bug-Catching Contest.
  local MAP_TABLE = { wild = true, sweet_scent = true, script = true }
  mod.hooks:wrap("encounter.roll", function(nextFn, tables, ctx)
    local enc = nextFn(tables, ctx)
    if type(enc) ~= "table" or type(ctx) ~= "table" then return enc end
    local env = wildEnv(ctx.mapId)
    if not env then return enc end
    if ctx.kind == "contest" then
      local data = ctx.data or (game and game.data)
      local rows = data and data.gen2Encounters and data.gen2Encounters.bugContest
      Scaling.raiseRoll(enc, Scaling.contestTop(rows), nil, env)
    elseif MAP_TABLE[ctx.kind] then
      local slots = Scaling.rolledSlots(ctx.tables or tables, ctx.mapId, ctx.terrain, ctx.daytime)
      local top = slots and Scaling.highest(slots) or enc.level
      Scaling.raiseRoll(enc, top, not Scaling.isRareSlot(ctx.terrain, enc.slot), env)
    end
    return enc
  end)

  -- The rods: the rod's list of the map's group, as the bite came from it.
  mod.hooks:wrap("encounter.fishing", function(nextFn, rod, mapId, candidates, ctx)
    local enc = nextFn(rod, mapId, candidates, ctx)
    if type(enc) ~= "table" then return enc end
    local env = wildEnv(mapId)
    if not env then return enc end
    local tod = type(ctx) == "table" and (ctx.tod or ctx.daytime) or nil
    local night = tod == "NITE" or tod == "DARK"
    Scaling.raiseRoll(enc, Scaling.highest(candidates),
      not Scaling.isLastEntry(candidates, enc.species, night), env)
    return enc
  end)

  -- A species as a script names it: its id, or its index (a number, or a
  -- number's text, as the hook's view of a command row may give it).
  local function speciesId(value)
    local mons = game and game.data and game.data.pokemon or {}
    if type(value) == "string" and mons[value] then return value end
    local index = tonumber(value)
    if not index then return value end
    for key, def in pairs(mons) do
      if type(def) == "table" and def.index == index then return key end
    end
    return nil
  end

  -- The scripted wild battles of Scaling.SCRIPTED.  The command row is the
  -- game's own script, so the raised level is handed down for this command
  -- only and the row gets Crystal's level back.
  mod.hooks:wrap("script.command", function(nextFn, ctx, op, args, cmd)
    if op ~= "loadwildmon" or type(cmd) ~= "table" then return nextFn(ctx, op, args, cmd) end
    local level = tonumber(cmd.level)
    if not (level and Scaling.isScripted(speciesId(cmd.species), level)) then return nextFn(ctx, op, args, cmd) end
    local env = wildEnv(nil)
    local raised = env and Scaling.wildLevel(level, level, env.reference)
    if not raised or raised == level then return nextFn(ctx, op, args, cmd) end
    cmd.level = raised
    local results = { pcall(nextFn, ctx, op, args, cmd) }
    cmd.level = level
    if not results[1] then error(results[2], 0) end
    return unpack(results, 2, table.maxn(results))
  end)

  -- Headbutt: the tree's two lists.
  local Encounter = require("src.battle.gen2.Encounter")
  Patch.wrap(Encounter, "treeSlot", "gleaming_scaling.wild", function(original, encounters, mapId, ...)
    local roll = original(encounters, mapId, ...)
    local env = type(roll) == "table" and wildEnv(mapId)
    if not env then return roll end
    local setName = Encounter.treeSet(encounters, mapId)
    local set = setName and encounters.treeSets and encounters.treeSets[setName] or {}
    local top = math.max(Scaling.highest(set.common), Scaling.highest(set.rare))
    local rare = Scaling.isLastEntry(set.rare, roll.species) or Scaling.isLastEntry(set.common, roll.species)
    Scaling.raiseRoll(roll, top, not rare, env)
    return roll
  end)

  -- Rock Smash: the rock's list.  The engine holds the rock's Pokemon by
  -- its index until the script's battle.
  local World = require("src.world.gen2.World")
  Patch.wrap(World, "rockMonEncounter", "gleaming_scaling.wild", function(original, self, ...)
    local result = original(self, ...)
    local temp = self.tempWildMon
    local env = type(temp) == "table" and self.map and wildEnv(self.map.id)
    if not env then return result end
    local enc = self.encounters
    local setName = enc and enc.rocks and enc.rocks[self.map.id]
    local set = setName and enc.treeSets and enc.treeSets[setName] or {}
    local mons = env.pokemon or {}
    local id = speciesId(temp.species)
    if not (id and mons[id]) then return result end
    local roll = { species = id, level = temp.level }
    Scaling.raiseRoll(roll, Scaling.highest(set.common), not Scaling.isLastEntry(set.common, id), env)
    local def = mons[roll.species]
    if def and def.index then
      temp.species, temp.level = def.index, roll.level
      return temp.species
    end
    return result
  end)

  -- The debug menu's rows (src/Debug.lua), only when gleaming_debug, a
  -- development tool, is installed.  Asked when the game is ready, when
  -- every mod has run: no manifest entry names it, so a player's launcher
  -- never lists it.
  mod.events:on("game.ready", function()
    local debug = mod.find and mod.find("gleaming_debug")
    if debug and debug.exports and debug.exports.addPage then
      require(src .. "Debug").register(debug.exports, {
        Scaling = Scaling,
        Trainers = require("src.world.gen2.Trainers"),
        Runtime = require("src.mods.Runtime"),
        reference = function(scaleFrom) return Scaling.reference(game and game.save, scaleFrom) end,
        mode = levelMode,
        scaleFrom = function() return mod.options:get("scaleFrom") end,
      })
    end
  end)

  local exports = mod.exports or {}
  mod.exports = exports
  exports.Scaling = Scaling
  -- The reference as the options read it now (the debug rows, later mods).
  exports.reference = function()
    return Scaling.reference(game and game.save, mod.options:get("scaleFrom"))
  end
  -- LEVEL SCALING as it counts now (the option, or a stronger mode asked for).
  exports.mode = levelMode
  -- Another mod asks for at least a mode: `ask()` answers "bosses", "all"
  -- or nil, read when each team is built.
  exports.request = function(ask)
    if type(ask) == "function" then requests[#requests + 1] = ask end
  end
  exports.wild = function() return mod.options:get("wildScaling") == true end
end
