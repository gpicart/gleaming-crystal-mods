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
--     sailor in Olivine's port who sails there from the fourth badge;
--   * the tower's run (src/Run.lua, src/Rules.lua): the hallway, the rooms,
--     their battles and the points, and a second BP clerk in the lobby.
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

  local function openRows(rows, onClose)
    if not (game and game.stack) then return false end
    require("src.ui.Screens").push(game, "Gen2MartMenu", {
      save = game.save,
      items = game.data.items,
      marts = { lists = { {} } },
      martType = "PHARMACY",
      martId = 0,
      text = game.world and game.world.text,
      gleamingBP = { store = store(), rows = rows, name = "BP Shop" },
      onClose = function()
        game.stack:pop()
        if onClose then onClose() end
      end,
    })
    return true
  end
  local function openShelf(name, onClose) return openRows(shelf(name), onClose) end

  -- ------------------------------------------------------------ the clerk
  local CLERK_SCRIPT = "gleaming_frontier:clerk"
  local CLERK_OPEN = "gleaming_frontier:clerk_open"

  local function clerkSprite(data)
    for _, s in ipairs(Clerk.SPRITES) do
      if data.gen2Sprites and data.gen2Sprites[s] then return s end
    end
    return nil
  end

  local function clerkScript(data)
    data.gen2Scripts = data.gen2Scripts or {}
    data.gen2Scripts[CLERK_SCRIPT] = {
      { op = "faceplayer" },
      { op = "opentext" },
      { op = "modcommand", verb = CLERK_OPEN, args = {} },
      { op = "closetext" },
      { op = "end" },
    }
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
    clerkScript(data)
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
  -- The badges the sailor counts (Johto's or Kanto's).
  local function badgeCount()
    local world = game and game.world
    return Isle.badges(function(name)
      local ok, id = pcall(EngineFlags.id, "ENGINE_" .. name .. "BADGE")
      return ok and id ~= nil and world ~= nil and world.engineFlag ~= nil and world:engineFlag(id) == true
    end)
  end
  mod.commands:register(Isle.CAN_SAIL, function(ctx)
    local vm = ctx and ctx.vm
    local n = badgeCount()
    if vm then vm.scriptVar = n >= Isle.BADGES and 1 or 0 end
    return nil
  end)
  local function placeIsle()
    local ok, err = pcall(Isle.apply, game and game.data)
    if not ok then warn("Trial Isle's people are not in place: " .. tostring(err)) end
  end
  mod.events:on("game.ready", function() placeIsle() end)
  mod.events:on("map.entered", function() placeIsle() end)

  -- ------------------------------------------------------------ the run
  local Run = require(src .. "Run")
  local R = Run.R
  exports.Run = Run
  if mod.content and mod.content.maps then
    for _, rec in ipairs(Run.records()) do
      local ok, err = pcall(function() mod.content.maps:register(rec.id, rec) end)
      if not ok then warn(rec.id .. " is not on the map: " .. tostring(err)) end
    end
  end
  local function placeRun()
    local data = game and game.data
    if not data then return end
    local ok, err = pcall(function()
      local sprite = clerkSprite(data)
      if sprite then clerkScript(data) end
      Run.apply(data, sprite and CLERK_SCRIPT, sprite)
    end)
    if not ok then warn("Trial Isle's run is not in place: " .. tostring(err)) end
  end
  mod.events:on("game.ready", function() placeRun() end)
  mod.events:on("map.entered", function() placeRun() end)

  local S = require("src.script.gen2.Specials").shared
  local BattleTower = require("src.core.gen2.BattleTower")
  local BattleTowerText = require("src.script.gen2.BattleTowerText")
  local Mon = require("src.battle.gen2.Mon")
  local Bag = require("src.inventory.Bag")
  local state = { noItems = false, battle = false }
  local pool

  local env = {}
  local function data() return game and game.data or {} end
  local function world() return game and game.world end
  function env.store() return store() end
  function env.maps() return data().gen2Maps or {} end
  function env.party() return game and game.save and game.save.party or {} end
  function env.playerName()
    local p = game and game.save and game.save.player
    return p and p.name or "YOU"
  end
  function env.ask(vm, text)
    S.showRawHeld(vm, text)
    return coroutine.yield({ kind = "yesorno" }) and true or false
  end
  function env.heal()
    local w = world()
    if w and w.healParty then w:healParty() end
  end
  function env.seed()
    if love and love.math and love.math.random then return love.math.random(1, 2147483646) end
    return math.random(1, 2147483646)
  end
  function env.wait(vm, n)
    if vm and vm.waitFrames and n and n > 0 then vm:waitFrames(n) end
  end
  -- Until the warp's fade-in is over: nothing is drawn over its white.
  function env.arrive()
    local w, vm = world(), state.vm
    if not (vm and vm.waitFrames and w) then return end
    for _ = 1, Run.ARRIVAL_MAX do
      if not (w.mapSetup or w.pendingWarp ~= nil) then return end
      vm:waitFrames(1)
    end
  end
  function env.setFlag(n, value)
    local w = world()
    if w and w.events then w.events:set(n, value and true or false) end
  end
  function env.hasSprite(name)
    local sprites = rawget(data(), "gen2Sprites") or data().sprites or {}
    return sprites[name] ~= nil
  end
  function env.moveTo(obj, cell)
    local w = world()
    if w and w.moveObject then w:moveObject(obj, cell[1], cell[2]) end
  end
  function env.setMovement(vm, k, bytes)
    if vm then
      vm.movements = vm.movements or {}
      vm.movements[k] = bytes
    end
  end
  function env.roster() return BattleTower.roster(data()) end
  function env.wildPool()
    if not pool then
      local w = world()
      local found = R.wildPool(w and w.encounters or data().encounters)
      pool = {}
      for _, p in ipairs(found) do
        if data().pokemon and data().pokemon[p.species] then pool[#pool + 1] = p end
      end
    end
    return pool
  end
  -- The species at `level`: Gleaming Scaling's evolutions when installed,
  -- else the plain level ones.
  function env.evolve(species, level)
    local scaling = mod.find and mod.find("gleaming_scaling")
    local Scaling = scaling and scaling.exports and scaling.exports.Scaling
    if Scaling and Scaling.evolve then
      local ok, into = pcall(Scaling.evolve, data().pokemon, species, level)
      if ok and into then return into end
    end
    local current = species
    for _ = 1, 3 do
      local def = data().pokemon and data().pokemon[current]
      local nextSpecies
      for _, row in ipairs(def and def.evolutions or {}) do
        local at = tonumber(row.level)
        if at and at <= level and (row.method == nil or row.method == "EVOLVE_LEVEL") and row.into then
          nextSpecies = row.into
        end
      end
      if not nextSpecies then break end
      current = nextSpecies
    end
    return current
  end
  function env.itemName(id)
    local def = data().items and data().items[id]
    return def and def.name or id
  end
  function env.giveItem(id)
    return game and game.save and Bag.add(game.save, id, 1, data()) and true or false
  end
  function env.pay(points) return Points.give(store(), points) end
  function env.menu(vm, text, labels)
    local w = world()
    if not (w and w.openScriptMenu) then return 1 end
    local width = 0
    for _, l in ipairs(labels) do width = math.max(width, #l) end
    local header = { left = 0, top = 0, right = width + 3, bottom = #labels * 2 + 1,
      dataFlags = 0x80, cursor = 1, items = labels }
    local choice = 0
    for _ = 1, 20 do
      vm:showRaw(text, true)
      choice = tonumber(S.block(vm, function(done) w:openScriptMenu(header, "vertical", done) end)) or 0
      if choice >= 1 then break end
    end
    return choice
  end
  local function battle(vm, opts)
    local w = world()
    state.noItems = not R.state(store()).bag
    state.battle = true
    local ok, outcome = pcall(S.block, vm, function(done)
      if not w:startBattle(opts, function(result) done(result or "lose") end) then done("win") end
    end)
    state.noItems, state.battle = false, false
    if not ok then error(outcome, 0) end
    return outcome
  end
  function env.wildBattle(vm, species, level)
    local mon = Mon.new(data(), species, level, { wild = true })
    if not mon then return "win" end
    return battle(vm, { wild = mon, battleType = Run.BATTLETYPE_CANLOSE })
  end
  local function towerParty(roster, s, level, size, statExp)
    local rows = roster.groups[R.levelGroup(level, roster.levelGroups)] or {}
    local party = {}
    for _, index in ipairs(R.setPicks(rows, s.seed, s.floor, size)) do
      local row = rows[index]
      local moves = {}
      for slot, id in ipairs(row.moves or {}) do
        local def = data().moves and data().moves[id]
        local max = def and def.pp or 0
        moves[slot] = { id = id, pp = max, maxPp = max }
      end
      local dvs = row.dvs or {}
      local mon = Mon.new(data(), row.species, level, {
        moves = #moves > 0 and moves or nil, item = row.item,
        dvs = { attack = dvs.attack, defense = dvs.defense, speed = dvs.speed, special = dvs.special },
        statExp = { hp = statExp, attack = statExp, defense = statExp, speed = statExp, special = statExp },
        happiness = row.happiness,
      })
      if mon then party[#party + 1] = mon end
    end
    return party
  end
  -- A Battle Tower trainer, with sets of the level group that fits the
  -- floor's level, rebuilt at that level with the floor's stat experience.
  function env.trainerBattle(vm, plan, level, size, statExp)
    local roster = env.roster()
    local trainer = plan.trainer
    if not (roster and trainer) then return "win" end
    local s = R.state(store())
    local party = towerParty(roster, s, level, size, statExp)
    if #party == 0 then return "win" end
    local text = roster.text
    local line = 0
    if type(text) == "table" then
      local set = BattleTowerText.set(text, trainer)
      line = R.rng(s.seed, s.floor, 7)(math.max(1, set and set.intro and #set.intro or 1))
    end
    local function say(kind)
      if type(text) ~= "table" then return nil end
      local ok, body = pcall(BattleTowerText.pick, roster, plan.index, kind, line)
      return ok and body or nil
    end
    local greeting = say(BattleTowerText.INTRO)
    if greeting then vm:showRaw(greeting) end
    local classes = data().trainers and data().trainers.classes or {}
    local class = classes[trainer.classId] or {}
    local className = class.name or trainer.classId
    return battle(vm, {
      battleType = Run.BATTLETYPE_CANLOSE,
      trainer = {
        class = trainer.class, classId = trainer.classId, memberId = "GLEAMING_TRIAL_ISLE",
        className = className, name = className and (className .. " " .. trainer.name) or trainer.name,
        trainerName = trainer.name, party = party, attributes = class.attributes,
        baseMoney = 0, items = {},
        winText = say(BattleTowerText.LOSS), lossText = say(BattleTowerText.WIN),
      },
    })
  end

  -- The bosses, the ??? rooms and the prize (pull request 5).
  require(src .. "RunEnv").install(env, {
    game = function() return game end,
    store = store,
    exportsOf = function(id)
      local found = mod.find and mod.find(id)
      return found and found.exports or nil
    end,
    battle = battle,
    CANLOSE = Run.BATTLETYPE_CANLOSE,
    clerkSprite = clerkSprite,
    openRows = openRows,
    Points = Points,
    S = S,
    askNickname = function(vm, mon) return require("src.script.gen2.Specials").askNickname(vm, mon) end,
  })

  -- The scenes run inside their script row: the row's command passes
  -- through `script.command`, where the next link runs any other row.
  mod.hooks:wrap("script.command", function(nextFn, ctx, op, args, cmd)
    if not (op == "modcommand" and type(cmd) == "table" and cmd.verb == Run.VERB) then
      return nextFn(ctx, op, args, cmd)
    end
    local vm = ctx and ctx.vm
    if not (vm and world()) then return nil end
    local function run(o, row)
      row.op = o
      return nextFn(ctx, o, row.args or {}, row)
    end
    state.vm = vm
    local a = cmd.args or {}
    local ok, err = pcall(Run.scene, a[1], vm, run, env, a[2])
    state.vm = nil
    if not ok then error(err, 0) end
    return nil
  end)
  mod.commands:register(Run.VERB, function() return nil end)
  -- For the driver and the debug tab (pull request 9): the game's side of
  -- the scenes, and the run's state in the save.
  exports.runEnv = env
  exports.runState = function() return R.state(store()) end

  -- A run left by any other way than the hallway's receptionist or a lost
  -- room counts as quit when the lobby is entered.
  mod.events:on("map.entered", function()
    local w = world()
    if w and w.map and w.map.id == Run.LOBBY and R.active(store()) and not state.vm then
      R.finish(store(), "quit")
    end
  end)

  -- No bag in a run's battle without it, and in the tower's field pack the
  -- Escape Rope never and nothing in a run without the bag.
  local okS, BattleState = pcall(require, "src.ui.gen2.BattleState")
  if okS and type(BattleState) == "table" and BattleState.openPack then
    Patch.wrap(BattleState, "openPack", "gleaming_frontier.run", function(original, self, ...)
      if state.battle and state.noItems and self.refuseMenu then return self:refuseMenu(Run.L.locked) end
      return original(self, ...)
    end)
  end
  local okP, PackMenu = pcall(require, "src.ui.gen2.PackMenu")
  if okP and type(PackMenu) == "table" and PackMenu.useSelected then
    Patch.wrap(PackMenu, "useSelected", "gleaming_frontier.run", function(original, self, ...)
      local w = world()
      local mapId = w and w.map and w.map.id
      local row = self.rows and self.rows[self.index]
      local fight = self.inBattle and self:inBattle()
      if row and not self.give and not fight and Run.isInside(mapId) then
        local running = Run.isRun(mapId) and R.active(store())
        if R.itemRefused(row.id, running, R.state(store()).bag) then
          return self:showMessage(Run.L.locked)
        end
      end
      return original(self, ...)
    end)
  end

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
  local Arcade = require(src .. "annex.Arcade")
  local ArcadeBoard = require(src .. "annex.ArcadeBoard")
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
  local annexPool = { key = nil }
  local function sets()
    local on = movesetOn()
    if annexPool.key ~= on or not annexPool.sets then
      annexPool.key, annexPool.sets, annexPool.byType = on, Pool.sets(game and game.data and game.data.pokemon, on), nil
    end
    return annexPool.sets
  end
  local function byType()
    local list = sets()
    if not annexPool.byType then
      local pokemon = game and game.data and game.data.pokemon or {}
      annexPool.byType = Hall.byType(list, function(species)
        local def = pokemon[species]
        return def and def.types
      end)
    end
    return annexPool.byType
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
    Arcade = Arcade, ArcadeBoard = ArcadeBoard,
    hasHail = function() return exportsOf("gleaming_moveset") ~= nil end,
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
  mod.content.screens:register(ArcadeBoard.ID, {
    new = function(g, opts) return ArcadeBoard.new(g, opts) end,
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
    Arcade = Arcade, ArcadeBoard = ArcadeBoard, kit = deps.kit,
    movesetOn = movesetOn, sets = sets, byType = byType, types = types,
    state = function() return Hall.state(store() and store():get(Scenes.KEY)) end,
    arcadeState = function() return Arcade.state(store() and store():get("arcade")) end,
  }

  -- ------------------------------------------------------------ the weekly cup
  -- The steward in the Indigo Plateau's Pokemon Center, from the Hall of
  -- Fame on (src/cup/, docs/dev/casual-cup-shiny-plan.md part 1).
  exports.Cup = require(src .. "cup.Install").install(mod, {
    game = function() return game end,
    store = store, exportsOf = exportsOf, Patch = Patch, warn = warn, S = S, Mon = Mon,
    Points = Points, Copy = Copy, sets = sets, R = R,
  })

  -- ------------------------------------------------------------ RECORDS, AGENDA, DEBUG
  -- What Gleaming Records (src/Records.lua), the AGENDA (src/Agenda.lua) and
  -- the debug tab (src/Debug.lua) read and change, when those mods are
  -- installed (pull requests 8 and 9).
  local function kept(key, State)
    local st = store()
    return State(st and st:get(key))
  end
  local links = {
    R = R, Bosses = require(src .. "Bosses"), Hall = Hall, Arcade = Arcade,
    MAX_BP = Points.MAX, MAX_ARCADE = Arcade.MAX_STREAK,
    LOBBY = Run.LOBBY, HALL = Run.HALL, AT = Run.AT,
    count = count,
    setCount = function(n) return Points.set(store(), n) end,
    run = function()
      local st = store()
      return st and R.state(st) or R.state({})
    end,
    hall = function() return kept(Scenes.KEY, Hall.state) end,
    arcade = function() return kept("arcade", Arcade.state) end,
    saveHall = function(s) if store() then store():set(Scenes.KEY, s) end end,
    saveArcade = function(s) if store() then store():set("arcade", s) end end,
    types = types,
    hasKris = function() return env.hasKris() end,
    rivalLooks = function() return env.rivalLooks() end,
    canSail = function() return badgeCount() >= Isle.BADGES end,
    cup = exports.Cup,
    warp = function(map, x, y)
      local w = world()
      if not (w and w.warpToMapId) then return end
      if game.stack and game.stack.clear then game.stack:clear() end
      local okF, FieldMoves = pcall(require, "src.world.gen2.FieldMoves")
      if okF and w.applyPlayerState and FieldMoves.PLAYER_NORMAL then w:applyPlayerState(FieldMoves.PLAYER_NORMAL) end
      w:warpToMapId(map, x, y, "up")
    end,
  }
  exports.links = links
  exports.Agenda = require(src .. "Agenda")
  mod.events:on("game.ready", function()
    local records = exportsOf("gleaming_records")
    if records then require(src .. "Records").register(records, links) end
    local agenda = exportsOf("gleaming_agenda")
    if agenda then require(src .. "Agenda").register(agenda, links) end
    local debug = exportsOf("gleaming_debug")
    if debug and debug.addPage then require(src .. "Debug").register(debug, links) end
  end)
end
