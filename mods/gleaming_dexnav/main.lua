-- Gleaming DexNav: what lives where the player stands, for Pokemon Crystal
-- (docs/dev/dex-dexnav-box-plan.md).
--
-- This file only puts the pieces in place.  PR 1 is the data, with no
-- screen yet:
--   * src/Rows.lua: a map's ways of meeting Pokemon (the grass or a cave's
--     floor at a time of day, the water, each rod, the Headbutt trees, the
--     Rock Smash rocks), each with one row per species: its share, its
--     levels, seen and caught.  Read from the game's own wild tables, with
--     an active swarm in place (Roamers.Swarm, as a real roll draws from),
--     and the grass and water checked against the engine's preview
--     (`mod.world:effectiveEncounters`), which carries any other mod's
--     `encounter.table` change;
--   * src/Scaled.lua: with Gleaming Scaling's WILD SCALING on, the rows show
--     the raised levels and the evolved species the battles will have.
-- Nothing here changes the game; other mods (and the screen to come) read
-- it through the exports at the end.
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Rows = require(src .. "Rows")
  local Scaled = require(src .. "Scaled")
  local Roamers = require("src.core.gen2.Roamers")
  local Encounter = require("src.battle.gen2.Encounter")
  local Clock = require("src.core.gen2.Clock")
  local Palettes = require("src.world.gen2.Palettes")

  local game
  mod.events:on("game.ready", function(payload) game = payload and payload.game end)

  -- The time of day the wild tables use now: the overworld's own (the one
  -- a step in the grass reads), else the clock's.
  local function daytimeNow()
    local world = game and game.world
    if world and world.tod then return world.tod end
    local save = game and game.save
    return save and Palettes.clockDaytime(Clock.hour(save)) or "DAY"
  end

  local function currentMap()
    local world = game and game.world
    return world and world.map and world.map.id or nil
  end

  -- WILD SCALING's preview, when Gleaming Scaling is installed and it is on.
  local function scaler()
    local other = mod.find and mod.find("gleaming_scaling")
    local ex = other and other.exports
    if not (ex and ex.wild and ex.wild() and ex.Scaling and ex.reference) then return nil end
    return Scaled.new(ex.Scaling, ex.reference(), game and game.data and game.data.pokemon)
  end

  local function rodsInBag(save)
    local inventory = save and save.inventory or {}
    local rods = {}
    for _, rod in ipairs(Rows.RODS) do
      if (tonumber(inventory[rod.item]) or 0) > 0 then rods[rod.item] = true end
    end
    return rods
  end

  -- Rows.forMap's input for a map.  opts: daytime (default now), allRods
  -- (every rod, not only the bag's).
  local function inputFor(mapId, opts)
    opts = opts or {}
    local data, save = game and game.data, game and game.save
    local encounters = data and data.gen2Encounters
    if not (mapId and encounters) then return nil end
    local maps = data.gen2Maps or data.maps
    local map = maps and maps[mapId]
    local group = map and map.fishGroup
    if group and group ~= 0 and group ~= "FISHGROUP_NONE" then
      group = Encounter.fishGroupFor(encounters, group, save and Roamers.Swarm.fishing(save))
    end
    return {
      mapId = mapId,
      map = map,
      encounters = encounters,
      tables = save and Roamers.Swarm.tables(save, encounters, mapId) or encounters,
      fishGroup = group,
      daytime = opts.daytime or daytimeNow(),
      dex = save and save.pokedex,
      rods = not opts.allRods and rodsInBag(save) or nil,
      preview = function(terrain, daytime)
        if not (mod.world and mod.world.effectiveEncounters) then return nil end
        local ok, info = pcall(mod.world.effectiveEncounters, mod.world, mapId, terrain, { daytime = daytime })
        return ok and type(info) == "table" and info.dist or nil
      end,
      scale = scaler(),
    }
  end

  local exports = mod.exports or {}
  mod.exports = exports
  exports.Rows = Rows
  -- The ways of a map (default: where the player stands) at a time of day
  -- (default: now), each { way, chance, rows, ... } as Rows.forMap says.
  exports.rows = function(mapId, opts)
    local input = inputFor(mapId or currentMap(), opts)
    return input and Rows.forMap(input) or {}
  end
  -- The map's species over the three times of day and every way:
  -- { [species] = true }, how many, and how many of them are caught.
  exports.area = function(mapId)
    local input = inputFor(mapId or currentMap(), { allRods = true })
    if not input then return {}, 0, 0 end
    local all, n = Rows.areaSpecies(input)
    local caught = 0
    local dex = input.dex
    for species in pairs(all) do
      if dex and dex.caught and dex.caught[species] then caught = caught + 1 end
    end
    return all, n, caught
  end
  exports.daytime = daytimeNow
end
