-- Gleaming Frontier: Battle Points, the Trial Isle, the Battle Hall and the
-- Battle Arcade for Pokemon Crystal (docs/dev/frontier-plan.md).
--
-- This file only puts the pieces in place:
--   * the training items: MACHO BRACE and the six Power items
--     (src/Training.lua);
--   * the count (src/Points.lua) in this mod's save data, exported as
--     count(), give(n), take(n) for the other Gleaming mods;
--   * the BP shop (src/Shop.lua's shelves, src/ShopMenu.lua's buy list):
--     Crystal's mart paid in points, in Crystal's look or Gleaming Menus';
--   * the clerk in the Battle Tower's lobby (src/Clerk.lua);
--   * Crystal's Battle Tower pays points (src/Tower.lua);
--   * Trial Isle (src/Isle.lua): the island and the tower's lobby, maps of
--     the mod's own registered through the engine's maps registry, and the
--     sailor in Olivine's port who sails there from the fourth badge.
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Patch = require(src .. "Patch")
  local Points = require(src .. "Points")
  local Shop = require(src .. "Shop")
  local ShopMenu = require(src .. "ShopMenu")
  local Clerk = require(src .. "Clerk")
  local Tower = require(src .. "Tower")

  local exports = mod.exports or {}
  mod.exports = exports

  -- The training items.  Gleaming EVs, when installed, loads first
  -- (optional_dependencies), so the wraps sit outside its own.
  local Training = require(src .. "Training")
  Training.install(mod, Patch, function()
    local evs = mod.find and mod.find("gleaming_evs")
    return evs and evs.exports or nil
  end)
  -- The ids, for the shop: TRAINING_NEEDS_EVS[id] is true for the six
  -- Power items, sold only with Gleaming EVs.
  exports.TRAINING_ITEMS = Training.IDS
  exports.TRAINING_NEEDS_EVS = Training.NEEDS_EVS

  local game
  mod.events:on("game.ready", function(payload)
    game = (payload and payload.game) or game
  end)

  local function store() return mod.save end
  local function count() return Points.count(store()) end
  local function installed(id)
    local found = mod.find and mod.find(id)
    return found ~= nil and found ~= false
  end
  local function menusOn()
    local menus = mod.find and mod.find("gleaming_menus")
    local e = menus and menus.exports
    return e and e.martOn and e.martOn() or false
  end

  -- ------------------------------------------------------------ the shop
  local okMart, MartMenu = pcall(require, "src.ui.gen2.MartMenu")
  if okMart and type(MartMenu) == "table" then
    ShopMenu.install(Patch, MartMenu, require("src.ui.gen2.Chrome"), menusOn)
  end

  local function shelf(name)
    local data = game and game.data or {}
    return Shop.shelf(name, data.items, data.gen2Marts, installed)
  end

  local function openShelf(name, onClose)
    if not (game and game.stack) then return false end
    require("src.ui.Screens").push(game, "Gen2MartMenu", {
      save = game.save,
      items = game.data.items,
      marts = { lists = { {} } },
      martType = "PHARMACY",
      martId = 0,
      text = game.world and game.world.text,
      gleamingBP = { store = store(), rows = shelf(name), name = "BP Shop" },
      onClose = function()
        game.stack:pop()
        if onClose then onClose() end
      end,
    })
    return true
  end

  -- ------------------------------------------------------------ the clerk
  local CLERK_SCRIPT = "gleaming_frontier:clerk"
  local CLERK_OPEN = "gleaming_frontier:clerk_open"

  local function clerkSprite(data)
    for _, s in ipairs(Clerk.SPRITES) do
      if data.gen2Sprites and data.gen2Sprites[s] then return s end
    end
    return nil
  end

  local function placeClerk(mapId)
    local data = game and game.data
    local maps = data and data.gen2Maps
    local def = type(maps) == "table" and maps[Clerk.MAP]
    if type(def) ~= "table" or mapId ~= Clerk.MAP then return end
    def.objects = def.objects or {}
    for _, o in ipairs(def.objects) do
      if type(o) == "table" and o.gleamingFrontier == "clerk" then return end
    end
    local sprite = clerkSprite(data)
    if not sprite then return end
    data.gen2Scripts = data.gen2Scripts or {}
    data.gen2Scripts[CLERK_SCRIPT] = {
      { op = "faceplayer" },
      { op = "opentext" },
      { op = "modcommand", verb = CLERK_OPEN, args = {} },
      { op = "closetext" },
      { op = "end" },
    }
    local n = 0
    for _, other in ipairs(def.objects) do n = math.max(n, other.index or 0) end
    table.insert(def.objects, {
      index = n + 1, type = 0, sprite = sprite, movement = Clerk.NPC.movement,
      x = Clerk.NPC.x, y = Clerk.NPC.y, radius = { x = 0, y = 0 }, hours = { -1, -1 },
      palette = 0, sight = 0, eventFlag = 0xFFFF, scriptKey = CLERK_SCRIPT,
      gleamingFrontier = "clerk",
    })
  end

  local okW, World = pcall(require, "src.world.gen2.World")
  if okW and type(World) == "table" then
    Patch.wrap(World, "setMap", "gleaming_frontier.clerk", function(original, self, mapId, ...)
      if game and self == game.world then
        local ok, err = pcall(placeClerk, mapId)
        if not ok and mod.log then mod.log:warn("clerk: %s", tostring(err)) end
      end
      return original(self, mapId, ...)
    end)
  end
  -- A save loaded in the lobby: the map was set before the mod had the game.
  mod.events:on("game.ready", function()
    local world = game and game.world
    local map = world and world.map
    if map and map.id == Clerk.MAP and world.rebuildPeople then
      pcall(placeClerk, map.id)
      pcall(world.rebuildPeople, world)
    end
  end)

  mod.commands:register(CLERK_OPEN, function(ctx)
    local vm = ctx and ctx.vm
    if not (vm and game and game.world) then return nil end
    local S = require("src.script.gen2.Specials").shared
    local labels = {}
    for i, name in ipairs(Shop.SHELVES) do labels[i] = Shop.LABELS[name] end
    local header = Clerk.header(labels)
    local line = Clerk.TEXT.welcome
    while true do
      vm:showRaw(Clerk.say(line, Points.text(count())), true)
      local choice = S.block(vm, function(done)
        game.world:openScriptMenu(header, "vertical", done)
      end)
      local name = Shop.SHELVES[tonumber(choice) or 0]
      if not name then break end
      S.block(vm, function(done)
        if not openShelf(name, function() done(true) end) then done(false) end
      end)
      line = Clerk.TEXT.again
    end
    vm:showRaw(Clerk.TEXT.bye)
    return nil
  end)

  -- ------------------------------------------------- the Battle Tower pays
  local paid = setmetatable({}, { __mode = "k" })
  mod.events:on("battle.ended", function(payload)
    local b = payload and payload.battle
    if type(b) == "table" and type(b.battle) == "table" then b = b.battle end
    if type(b) ~= "table" or paid[b] or not b.battleTower then return end
    paid[b] = true
    local result = payload.result or b.outcome
    if result ~= "win" then return end
    local ok, Gen2Save = pcall(require, "src.core.gen2.Save")
    local tower = ok and game and game.save and Gen2Save.battleTowerState and Gen2Save.battleTowerState(game.save)
    local streak = tower and tower.streak or 1
    local n = Points.give(store(), Tower.pay(streak))
    if n > 0 and mod.log then mod.log:info("Battle Tower win %d: +%d BP", streak, n) end
  end)

  -- ------------------------------------------------------------ exports
  exports.Points, exports.Shop, exports.Tower, exports.Clerk = Points, Shop, Tower, Clerk
  -- The count, and the two ways it moves (whole numbers; take answers
  -- false, taking nothing, when there are not that many).
  exports.count = count
  exports.give = function(n) return Points.give(store(), n) end
  exports.take = function(n) return Points.take(store(), n) end
  exports.set = function(n) return Points.set(store(), n) end
  -- addRow{ shelf = "TRAINING" | "EVOLUTION" | "TMS", item, bp, needs }
  exports.addRow = Shop.addRow
  exports.shelf = shelf
  exports.openShelf = openShelf

  -- ------------------------------------------------------------ Trial Isle
  local Isle = require(src .. "Isle")
  exports.Isle = Isle
  local function warn(msg) if mod.log and mod.log.warn then mod.log:warn(msg) end end
  if mod.content and mod.content.maps then
    for _, rec in ipairs(Isle.records()) do
      local ok, err = pcall(function() mod.content.maps:register(rec.id, rec) end)
      if not ok then warn(rec.id .. " is not on the map: " .. tostring(err)) end
    end
  end
  -- The port's sailor sails from the fourth badge.
  local EngineFlags = require("src.core.gen2.EngineFlags")
  mod.commands:register(Isle.CAN_SAIL, function(ctx)
    local vm = ctx and ctx.vm
    local world = game and game.world
    local n = Isle.badges(function(name)
      local ok, id = pcall(EngineFlags.id, "ENGINE_" .. name .. "BADGE")
      return ok and id ~= nil and world ~= nil and world.engineFlag ~= nil and world:engineFlag(id) == true
    end)
    if vm then vm.scriptVar = n >= Isle.BADGES and 1 or 0 end
    return nil
  end)
  local function placeIsle()
    local ok, err = pcall(Isle.apply, game and game.data)
    if not ok then warn("Trial Isle's people are not in place: " .. tostring(err)) end
  end
  mod.events:on("game.ready", function() placeIsle() end)
  mod.events:on("map.entered", function() placeIsle() end)

  -- ------------------------------------------------------------ the annex
  -- The Battle Hall (pull request 6): src/annex/.  Two maps of the mod's
  -- own (the annex's lobby and the Hall's room, copies of Crystal's Battle
  -- Tower), the island's door into them, the desk, the room's battles with
  -- level-50 copies, the type list and the records.
  local Hall = require(src .. "annex.Hall")
  local Pool = require(src .. "annex.Pool")
  local Copy = require(src .. "annex.Copy")
  local Maps = require(src .. "annex.Maps")
  local Scenes = require(src .. "annex.Scenes")
  local HallTypes = require(src .. "annex.HallTypes")
  local function movesetOn()
    local moveset = mod.find and mod.find("gleaming_moveset")
    local e = moveset and moveset.exports
    if not (e and e.mode) then return false end
    return e.mode() ~= "CRYSTAL"
  end
  local function exportsOf(id)
    local found = mod.find and mod.find(id)
    return found and found.exports or nil
  end
  -- The pool and its sets by type, built again when Moveset's lists change.
  local pool = { key = nil }
  local function sets()
    local on = movesetOn()
    if pool.key ~= on or not pool.sets then
      pool.key, pool.sets, pool.byType = on, Pool.sets(game and game.data and game.data.pokemon, on), nil
    end
    return pool.sets
  end
  local function byType()
    local list = sets()
    if not pool.byType then
      local pokemon = game and game.data and game.data.pokemon or {}
      pool.byType = Hall.byType(list, function(species)
        local def = pokemon[species]
        return def and def.types
      end)
    end
    return pool.byType
  end
  -- Crystal's types, and FAIRY when a species has it (Gleaming Moveset).
  local function types()
    local fairy = false
    for _, def in pairs(game and game.data and game.data.pokemon or {}) do
      for _, t in ipairs(type(def) == "table" and def.types or {}) do
        if t == Hall.FAIRY then fairy = true end
      end
    end
    return Hall.types(fairy)
  end
  local function random(n)
    n = math.max(1, math.floor(n or 1))
    return love and love.math and love.math.random(n) - 1 or math.random(n) - 1
  end
  local deps = {
    game = function() return game end,
    store = store,
    Hall = Hall, Copy = Copy, Maps = Maps, Points = Points, HallTypes = HallTypes,
    give = function(n) return Points.give(store(), n) end,
    env = function()
      return { data = game.data, Mon = require("src.battle.gen2.Mon"),
        evs = exportsOf("gleaming_evs"), abilities = exportsOf("gleaming_abilities") }
    end,
    kit = function()
      local ui = exportsOf("gleaming_ui")
      return ui and ui.Draw and ui or nil
    end,
    random = random, types = types, sets = sets, byType = byType,
  }
  Scenes.install(mod, deps)
  mod.content.screens:register(HallTypes.ID, {
    new = function(g, opts) return HallTypes.new(g, opts) end,
  })
  if mod.content and mod.content.maps then
    for _, rec in ipairs(Maps.records()) do
      local ok, err = pcall(function() mod.content.maps:register(rec.id, rec) end)
      if not ok then warn(rec.id .. " is not on the map: " .. tostring(err)) end
    end
  end
  local scripts = Scenes.scripts(Maps)
  local function placeAnnex()
    local ok, err = pcall(Maps.apply, game and game.data, nil, scripts)
    if not ok then warn("the annex is not in place: " .. tostring(err)) end
  end
  mod.events:on("game.ready", function() placeAnnex() end)
  mod.events:on("map.entered", function() placeAnnex() end)

  exports.Annex = {
    Hall = Hall, Copy = Copy, Maps = Maps, Scenes = Scenes, HallTypes = HallTypes,
    movesetOn = movesetOn, sets = sets, byType = byType, types = types,
    state = function() return Hall.state(store() and store():get(Scenes.KEY)) end,
  }
end
