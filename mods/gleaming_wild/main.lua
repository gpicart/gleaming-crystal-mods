-- Gleaming Wild: Gold's and Silver's wild Pokemon on Crystal's maps
-- (docs/dev/wild-plan.md).
--
-- This file only puts the pieces in place:
--   * the option: WILD, MIXED (the default: every encounter in the grass,
--     a cave or the water rolls Crystal's, Gold's or Silver's table, one in
--     three each) or CRYSTAL (Crystal's own tables only);
--   * Gold's and Silver's tables (src/Tables.lua, written by
--     tools/wild_tables.py from pret/pokegold), built once per game data in
--     the engine's shape (src/Mix.lua);
--   * the pick, on `encounter.roll` outside Gleaming Scaling, Gleaming
--     Daily and Gleaming Abilities' links: they and Crystal's own roll read
--     the picked version's table (ctx.tables), so WILD SCALING, outbreaks
--     and Magnet Pull work on it as on Crystal's.
--   * the readers (PR 2): the Pokedex's AREA page and the Pokegear map's
--     nests (Nests.find, the engine's, wrapped: Crystal's own Pokedex and
--     Gleaming Dex alike) list the maps of all three versions; the DexNav,
--     Gleaming Daily's outbreaks and alphas and Gleaming Runs' randomizer
--     read the exports below.
-- The step's encounter rate stays Crystal's (Gold and Silver's are the
-- same on every map but Route 39's night, Tohjo Falls, the Slowpoke Well's
-- water and the Lake of Rage's water).
--
-- Articuno, Zapdos and Moltres after the sixteen badges, Mewtwo and Mew after
-- RED (src/Legends.lua): one-time encounters on Kanto's maps, gone only once
-- caught.
--
-- exports: on() (MIXED in play), tables([data]) (Gold's and Silver's, built
-- for the game's data, the same tables every call), last() (the version the last encounter rolled), Mix,
-- union(encounters[, data]) (the three versions' rows of each map in one
-- table, Crystal's first, for readers; the encounters themselves with
-- CRYSTAL), entries(tables, mapId, terrain, daytime[, data]) (the mixed
-- table as the DexNav lists it, Mix.entries; nil with CRYSTAL), Legends,
-- legends ({ env, caught, open, setCaught, setRedBeaten, refresh,
-- redBeaten }), redBeaten().
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Mix = require(src .. "Mix")
  local Tables = require(src .. "Tables")

  mod.options:define({
    { key = "wild", type = "choice", label = "WILD", default = "mixed",
      choices = { { "MIXED", "mixed" }, { "CRYSTAL", "crystal" } } },
  })

  local game
  mod.events:on("game.ready", function(payload) game = payload and payload.game or game end)

  local built, builtFor
  local function tables(data)
    data = data or (game and game.data)
    if not data then return nil end
    if builtFor ~= data then
      built = Mix.build(Tables, data.pokemon)
      builtFor = data
    end
    return built
  end

  local function on()
    return mod.options:get("wild") ~= "crystal"
  end

  local lastVersion
  -- Outside Gleaming Scaling (0), Gleaming Daily (-5) and Gleaming
  -- Abilities (-10, 10); inside Gleaming Runs' refresh (1000).
  mod.hooks:wrap("encounter.roll", function(nextFn, rolled, ctx)
    if not (Mix.mixes(ctx) and on()) then return nextFn(rolled, ctx) end
    local data = ctx.data or (game and game.data)
    local version = Mix.pick(ctx.rng or math.random)
    local view = Mix.view(rolled, data and data.gen2Encounters, tables(data), version, ctx.mapId, ctx.terrain)
    if view == rolled then version = Mix.CRYSTAL end
    lastVersion = version
    ctx.tables = view
    ctx.version = version
    return nextFn(view, ctx)
  end, 100)

  -- The Pokedex's AREA page and the map's nests: all three versions' maps.
  local Patch = require(src .. "Patch")
  local Nests = require("src.core.gen2.Nests")
  Patch.wrap(Nests, "find", "gleaming_wild.nests", function(original, data, species, region, save)
    local enc = type(data) == "table" and data.gen2Encounters
    if not (enc and on()) then return original(data, species, region, save) end
    local view = setmetatable({ gen2Encounters = Mix.union(enc, tables(data)) }, { __index = data })
    return original(view, species, region, save)
  end)

  local Legends = require(src .. "Legends")
  local legends = Legends.install(mod, { game = function() return game end })

  -- The fossils: a scientist in the Ruins of Alph's research center, one
  -- per puzzle solved, and Kris's call about him (src/Fossils.lua).
  local Fossils = require(src .. "Fossils")
  local fossils = Fossils.attach(mod, function() return game end)

  -- The debug menu's rows (src/Debug.lua), only when gleaming_debug, a
  -- development tool, is installed.
  local debugAdded = false
  mod.events:on("game.ready", function()
    local debug = mod.find and mod.find("gleaming_debug")
    if debugAdded or not (debug and debug.exports and debug.exports.addPage) then return end
    debugAdded = true
    require(src .. "Debug").register(debug.exports, {
      Fossils = Fossils,
      store = function() return mod.save end,
      last = function() return lastVersion end,
      solved = fossils.solved,
      solve = function(name)
        local ok, FlagIds = pcall(require, "src.core.gen2.FlagIds")
        local world = game and game.world
        if not (ok and world and world.events) then return end
        local id = FlagIds.events(game.data.gen2Constants)[name]
        if id then world.events:set(id, true) end
      end,
      legends = function()
        return require(src .. "Debug").legendRows(legends, Legends.LIST)
      end,
    })
  end)

  local exports = mod.exports or {}
  mod.exports = exports
  exports.Legends = Legends
  exports.legends = legends
  exports.redBeaten = legends.redBeaten
  exports.Mix = Mix
  exports.on = on
  exports.tables = function(data) return tables(data) end
  exports.last = function() return lastVersion end
  exports.union = function(encounters, data)
    if not on() then return encounters end
    return Mix.union(encounters, tables(data))
  end
  exports.entries = function(t, mapId, terrain, daytime, data)
    if not on() then return nil end
    data = data or (game and game.data)
    local own = tables(data)
    if not own then return nil end
    return Mix.entries(t, data.gen2Encounters, own, mapId, terrain, daytime)
  end
end
