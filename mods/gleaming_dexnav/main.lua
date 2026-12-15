-- Gleaming DexNav: what lives where the player stands, for Pokemon Crystal
-- (docs/dev/dex-dexnav-box-plan.md).
--
-- This file only puts the pieces in place:
--   * src/Rows.lua: a map's ways of meeting Pokemon (the grass or a cave's
--     floor at a time of day, the water, each rod, the Headbutt trees, the
--     Rock Smash rocks), each with one row per species: its share, its
--     levels, seen and caught.  Read from the game's own wild tables, with
--     an active swarm in place (Roamers.Swarm, as a real roll draws from),
--     and the grass and water checked against the engine's preview
--     (`mod.world:effectiveEncounters`), which carries any other mod's
--     `encounter.table` change; with Gleaming Wild's WILD on MIXED the
--     grass and water are its mixed table (Crystal's, Gold's and Silver's
--     rows, a third each);
--   * src/Scaled.lua: with Gleaming Scaling's WILD SCALING on, the rows show
--     the raised levels and the evolved species the battles will have;
--   * src/Area.lua (drawn by src/AreaView.lua with gleaming_ui's kit): the
--     area screen, opened from a DEXNAV row of START right after POKeDEX
--     (`ui.start_menu.items`), there once the player has the Pokedex.  With
--     Gleaming Menus' phone the row wears the phone's DexNav icon;
--   * src/Card.lua (drawn by src/CardView.lua): A on a species opens its
--     card (picture, types, levels, where by time of day);
--   * src/Call.lua: with DEXNAV CALL on, A on the card calls the species
--     into a wild battle, by what is in front of the player (Gleaming
--     Comforts' TREE MALLET stands in for HEADBUTT, through its export
--     `treeMallet`);
--   * src/Chain.lua: with DEXNAV CHAIN on, beating or catching the same
--     species in a row gives the next one better DVs, an egg move and more
--     shiny tries; the area marks the chained species, its card the count.
-- Other mods read the data through the exports at the end.
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Rows = require(src .. "Rows")
  local Scaled = require(src .. "Scaled")
  local Roamers = require("src.core.gen2.Roamers")
  local Encounter = require("src.battle.gen2.Encounter")
  local Clock = require("src.core.gen2.Clock")
  local Palettes = require("src.world.gen2.Palettes")

  local Area = require(src .. "Area")
  local Call = require(src .. "Call")
  local Chain = require(src .. "Chain")

  mod.options:define({
    { key = "call", type = "choice", label = "DEXNAV CALL", default = "on",
      choices = { { "ON", "on" }, { "OFF", "off" } } },
    { key = "chain", type = "choice", label = "DEXNAV CHAIN", default = "on",
      choices = { { "ON", "on" }, { "OFF", "off" } } },
  })
  -- Gleaming Unlocks' gates: no answer, or no mod, means open.
  local function unlocked(id)
    local u = mod.find and mod.find("gleaming_unlocks")
    local has = u and u.exports and u.exports.has
    return has == nil or has(id) == true
  end
  local function callOn() return mod.options:get("call") ~= "off" end
  -- The chain also waits for Gleaming Unlocks' NAV BOOSTER.
  local function chainOn() return mod.options:get("chain") ~= "off" and unlocked("NAV_BOOSTER") end
  -- What is in front, with Gleaming Unlocks' NAV ANTENNA.
  local function front(g)
    local f = Call.front(g)
    if type(f) == "table" then f.antenna = unlocked("NAV_ANTENNA") end
    return f
  end
  -- The chain (src/Chain.lua) in the mod's save data; nil with CHAIN off.
  local function chainNow()
    if not chainOn() then return nil end
    return Chain.valid(mod.save and mod.save:get("chain"))
  end
  local function setChain(chain) if mod.save then mod.save:set("chain", chain) end end

  local game, kit
  mod.events:on("game.ready", function(payload)
    game = payload and payload.game
    local ui = mod.find and mod.find("gleaming_ui")
    kit = ui and ui.exports
    if not (kit and kit.Draw and kit.Palette and kit.SmallFont) then
      kit = nil
      mod.log:warn("gleaming_ui's kit is missing: no DexNav screen")
    end
    -- Gleaming Comforts' TREE MALLET stands in for HEADBUTT on a tree call.
    local comforts = mod.find and mod.find("gleaming_comforts")
    local mallet = comforts and type(comforts.exports) == "table" and comforts.exports.treeMallet
    Call.treeTool = type(mallet) == "function" and mallet or nil
    -- The debug menu's DexNav tab (src/Debug.lua), only when gleaming_debug,
    -- a development tool, is installed.
    local debug = mod.find and mod.find("gleaming_debug")
    if debug and debug.exports and debug.exports.addPage then
      require(src .. "Debug").register(debug.exports, { exports = mod.exports, Chain = Chain, setChain = setChain,
        chain = function() return Chain.valid(mod.save and mod.save:get("chain")) end })
    end
  end)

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

  -- Gleaming Wild's mixed table (Crystal's, Gold's and Silver's rows, a
  -- third each), when installed and WILD is MIXED: fn(tables, terrain,
  -- daytime) -> entries, chance, list (Rows.forMap's `mixed`).
  local function mixer(data)
    local found = mod.find and mod.find("gleaming_wild")
    local ex = found and found.exports
    if not (ex and ex.entries and ex.on and ex.on()) then return nil end
    return function(tables, mapId, terrain, daytime) return ex.entries(tables, mapId, terrain, daytime, data) end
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
      mixed = mixer(data),
    }
  end

  Chain.install(mod, {
    on = chainOn, get = function() return mod.save and mod.save:get("chain") end, set = setChain,
    game = function() return game end,
    random = function(n)
      if rawget(_G, "love") and love.math and love.math.random then return love.math.random(0, n - 1) end
      return math.random(0, n - 1)
    end,
    -- Gleaming Shiny's SHINY ODDS roll, once more a try.
    extraShiny = function(mon)
      local shiny = mod.find and mod.find("gleaming_shiny")
      local apply = shiny and shiny.exports and shiny.exports.apply
      return apply and apply(mon) == true or false
    end,
    -- Gleaming IVs: the chain raises IVs and marks the shiny (Chain.bless).
    ivs = function()
      local found = mod.find and mod.find("gleaming_ivs")
      return found and found.exports or nil
    end,
  })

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

  -- The area screen, pushed on the game's stack.  Answers it, or nil.
  local function open(g, mapId)
    g = g or game
    if not (kit and g and g.stack) then return nil end
    local screen = Area.new(g, { kit = kit, rows = exports.rows, area = exports.area, daytime = daytimeNow,
      mapId = mapId, call = { on = callOn, front = front, start = Call.start }, chain = chainNow,
      ivsOn = function() return mod.find ~= nil and mod.find("gleaming_ivs") ~= nil end })
    g.stack:push(screen)
    return screen
  end
  exports.open = open
  exports.Area = Area
  exports.Card = require(src .. "Card")
  exports.CardView = require(src .. "CardView")
  exports.Call = Call
  exports.callOn = callOn
  exports.Chain = Chain
  exports.Icons = require(src .. "Icons")
  exports.chainOn = chainOn
  -- The chain now ({ species, count, map }), or nil (none, or CHAIN off).
  exports.chain = chainNow
  exports.setChain = setChain
  -- How many area screens and species cards were drawn (the drivers').
  exports.drawn = function() return Area.drawn, exports.Card.drawn end

  -- START's DEXNAV row, right after POKeDEX (so only once the player has it).
  mod.hooks:wrap("ui.start_menu.items", function(nextFn, g, items)
    local out = nextFn(g, items)
    if type(out) ~= "table" or not kit then return out end
    for i, item in ipairs(out) do
      if item.value == "pokedex" then
        table.insert(out, i + 1, {
          label = "DEXNAV", mixedLabel = "DexNav", icon = "dexnav", gleamingDexNav = true,
          desc = { "POK\195\169MON", "nearby" },
          onSelect = function(game2) open(game2) end,
        })
        break
      end
    end
    return out
  end)
end
