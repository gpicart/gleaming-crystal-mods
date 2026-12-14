-- Gleaming Celebi: Celebi's event for Pokemon Crystal, with HeartGold and
-- SoulSilver's trip to the past (docs/dev/celebi-plan.md).
--
-- PR 1: the mod and the GS Ball.  After the Hall of Fame, `special
-- BattleTowerAction` answers BATTLETOWERACTION_GSBALL with
-- GS_BALL_AVAILABLE (src/GsBall.lua), so Crystal's own event runs: the
-- receptionist in Goldenrod's Pokemon Center gives the GS Ball, Kurt keeps
-- it a day, and the Ilex Forest shrine wakes Celebi.  Nothing else of the
-- receptionist, Kurt or Azalea is touched.
--
-- PR 3: Route 22, three years ago.  With Crystal's shrine event done and a
-- Celebi leading the party, the shrine sends the player to a map of the
-- mod's own (src/PastRoute.lua): Giovanni leaves Team Rocket in front of
-- young Silver, and Celebi brings the player back (src/Trip.lua decides).
--
-- PR 4: the cave under Tohjo Falls.  From the past's Route 22 Celebi takes
-- the player on to a small cave room of the mod's own (src/Cave.lua), where
-- Giovanni listens to his executives on a radio (Crystal's bedroom radio,
-- its tiles copied from the player's ROM pictures), then battles
-- (src/Giovanni.lua, a trainer class of its own).  Won or lost, Celebi takes
-- the player back to the shrine; the outcome goes to the mod's save "trip".
--
-- PR 2: Celebi comes down.  Crystal's `special CelebiShrineEvent` is played
-- in full before the battle (src/Show.lua, src/Descent.lua): Celebi enters
-- from above, circles down in a narrowing spiral and hovers by the player,
-- 320 frames, in 2D and over the 3D view.  Celebi's drawing is Crystal's own
-- (src/Art.lua), read from the player's ROM imported on this mod's page.
--
-- PR 5: hints (src/Hints.lua), each only when its mod is installed: two
-- GUIDE entries and two calls of Kris through Gleaming Agenda, a CELEBI
-- mark on Gleaming Records' RECORDS 2 and Celebi counted in its Pokedex
-- mark and COMPLETION while the option is on; a Celebi tab in Gleaming
-- Debug (src/Debug.lua).
--
-- Option (this mod's page under START > MODS): CELEBI EVENT, ON by default.
-- Off, the receptionist stays silent as in Crystal and the shrine never
-- sends anyone back.
--
-- exports: enabled(), gsBallOpen([save]), tripOpen([save]), stage([save]),
-- trip(), setTrip(value), facts([save]), debugJump(stage), descent(), store(),
-- GsBall, Trip, PastRoute, past ({ id, group, map } when the map is
-- registered), Cave, Giovanni, cave (the same for the cave), Progress, Hints,
-- Debug
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local GsBall = require(src .. "GsBall")
  local Patch = require(src .. "Patch")
  local Trip = require(src .. "Trip")
  local PastRoute = require(src .. "PastRoute")
  local Art = require(src .. "Art")
  local Show = require(src .. "Show")
  local Progress = require(src .. "Progress")
  local Hints = require(src .. "Hints")
  local Debug = require(src .. "Debug")
  local Cave = require(src .. "Cave")
  local Giovanni = require(src .. "Giovanni")

  mod.options:define({
    { key = "celebi", type = "toggle", label = "CELEBI EVENT", default = true },
  })
  local function log(fmt, ...) mod.log:info(fmt, ...) end
  local function enabled() return mod.options:get("celebi") ~= false end

  local function hallOfFame(save)
    if type(save) ~= "table" then return false end
    local ok, HallOfFame = pcall(require, "src.core.gen2.HallOfFame")
    return ok and HallOfFame.hasEntered(save) and true or false
  end

  -- gen1recomp's own numbers for the action and the answer, when it has them.
  local numbers = { ACTION = GsBall.ACTION, AVAILABLE = GsBall.AVAILABLE }
  local okTower, BattleTower = pcall(require, "src.core.gen2.BattleTower")
  if okTower and type(BattleTower) == "table" then
    numbers.ACTION = BattleTower.ACTIONS and BattleTower.ACTIONS.GSBALL or numbers.ACTION
    numbers.AVAILABLE = BattleTower.GS_BALL_AVAILABLE or numbers.AVAILABLE
  end

  local game
  local exports = mod.exports or {}
  mod.exports = exports
  exports.GsBall = GsBall
  exports.enabled = enabled
  -- Whether the receptionist offers the ball now (the ball already given is
  -- Crystal's own flag; this says only that the gate is open).
  exports.gsBallOpen = function(save)
    save = save or (game and game.save)
    return GsBall.answer(numbers.ACTION, {
      on = enabled(), hallOfFame = hallOfFame(save),
      ACTION = numbers.ACTION, AVAILABLE = numbers.AVAILABLE,
    }) ~= nil
  end

  exports.Progress, exports.Hints, exports.Debug = Progress, Hints, Debug

  -- The trip's outcome, kept in the mod's save (src/Progress.lua TRIP_KEY):
  -- nil, "lost" or "won".  Pull request 4 writes it.
  exports.trip = function()
    local v = mod.save and mod.save:get(Progress.TRIP_KEY)
    return (v == "lost" or v == "won") and v or nil
  end
  exports.setTrip = function(value)
    if mod.save then mod.save:set(Progress.TRIP_KEY, value) end
  end

  -- Crystal's flags by name, live from the world when there is one.
  local function ids()
    local data = game and game.data
    local constants = data and data.gen2Constants
    if not constants then return nil end
    local FlagIds = require("src.core.gen2.FlagIds")
    local okE, events = pcall(FlagIds.events, constants)
    local okG, engine = pcall(FlagIds.engine, constants)
    return okE and events or {}, okG and engine or {}
  end
  local function eventSet(name)
    local events = ids()
    local id = events and events[name]
    local live = game and game.world and game.world.events
    if id == nil or not live then return false end
    return live:get(id) == true
  end
  local function engineSet(name)
    local _, engine = ids()
    local id = engine and engine[name]
    local world = game and game.world
    if id == nil or not world then return false end
    return world:engineFlag(id) == true
  end

  -- The facts src/Progress.lua reads.
  local function facts(save)
    save = save or (game and game.save) or {}
    local dex = type(save.pokedex) == "table" and save.pokedex or {}
    local seen = type(dex.seen) == "table" and dex.seen or {}
    local caught = type(dex.caught) == "table" and dex.caught or {}
    local crystal = type(save.crystal) == "table" and save.crystal or {}
    local bag = type(save.inventory) == "table" and save.inventory or {}
    return {
      on = enabled(), hof = hallOfFame(save),
      gotBall = eventSet(Progress.EVENT_GOT_BALL),
      ballInBag = (tonumber(bag[Progress.ITEM]) or 0) > 0,
      restless = engineSet(Progress.ENGINE_RESTLESS),
      seen = seen[Progress.SPECIES] and true or false,
      caught = (caught[Progress.SPECIES] or crystal.celebiCaught) and true or false,
      trip = exports.trip(),
    }
  end
  exports.facts = facts
  exports.stage = function(save) return Progress.stage(facts(save)) end

  -- A Celebi caught at the shrine: the Pokedex, Crystal's record, one in
  -- the party (first, if there is room).
  local function giveCelebi(save, data)
    save.pokedex = save.pokedex or {}
    save.pokedex.seen = save.pokedex.seen or {}
    save.pokedex.caught = save.pokedex.caught or {}
    save.pokedex.seen[Progress.SPECIES] = true
    save.pokedex.caught[Progress.SPECIES] = true
    require("src.core.gen2.Save").crystalState(save).celebiCaught = true
    save.party = save.party or {}
    local has = false
    for _, m in ipairs(save.party) do if m.species == Progress.SPECIES then has = true end end
    if not has and #save.party < 6 then
      local Mon = require("src.battle.gen2.Mon")
      local mon = Mon.new(data, Progress.SPECIES, 30)
      Mon.stampOT(save, mon)
      mon.hp = mon.maxHp
      table.insert(save.party, 1, mon)
    end
  end

  -- The debug menu's jumps (src/Debug.lua Debug.jump).
  local function apply(plan)
    local world, save, data = game and game.world, game and game.save, game and game.data
    if not (world and save and data) then return nil, "No game" end
    local events, engine = ids()
    for name, v in pairs(plan.events) do
      if events[name] ~= nil then world.events:set(events[name], v) end
    end
    for name, v in pairs(plan.engine) do
      if engine[name] ~= nil then world:setEngineFlag(engine[name], v) end
    end
    save.inventory = save.inventory or {}
    save.inventory[Progress.ITEM] = plan.ball and 1 or nil
    if plan.hof then
      local HallOfFame = require("src.core.gen2.HallOfFame")
      local rec = HallOfFame.record(save)
      if not HallOfFame.hasEntered(save) then
        rec.entered, rec.count = true, math.max(1, tonumber(rec.count) or 0)
      end
    end
    if plan.celebi then giveCelebi(save, data) end
    exports.setTrip(plan.trip)
    return true
  end

  -- Sets the save as the event stands at `stage` (src/Debug.lua JUMPS), as
  -- the debug menu's Jump to does; for drivers.  True, or nil and why.
  exports.debugJump = function(stage) return apply(Debug.jump(stage)) end

  -- The debug menu's places: where each step happens.
  local function warp(map, x, y, facing)
    local world = game and game.world
    if not (world and x and y) then return nil, "No game" end
    if game.stack and game.stack.clear then game.stack:clear() end
    world:warpToMapId(map, x, y, facing)
    return true
  end
  local function mapDef(id)
    local maps = game and game.data and game.data.gen2Maps
    maps = maps and (maps.maps or maps)
    return maps and maps[id]
  end
  local function warpTo(from, to)
    for _, w in ipairs((mapDef(from) or {}).warps or {}) do
      if w.destMap == to then return w end
    end
  end
  local places = {
    { label = "Receptionist", go = function()
      -- A step from the door mat: stepping down onto it starts her scene.
      local mat = warpTo("GOLDENROD_POKECENTER_1F", "GOLDENROD_CITY")
      return warp("GOLDENROD_POKECENTER_1F", mat and mat.x, mat and mat.y - 1, "down")
    end },
    { label = "Kurt's door", go = function()
      local door = warpTo("AZALEA_TOWN", "KURTS_HOUSE")
      return warp("AZALEA_TOWN", door and door.x, door and door.y + 1, "up")
    end },
    { label = "Tohjo cave", go = function()
      if not exports.cave then return nil, "No cave" end
      return warp(Cave.ID, Cave.PLAYER.x, Cave.PLAYER.y, "up")
    end },
    { label = "Ilex shrine", go = function()
      for _, b in ipairs((mapDef("ILEX_FOREST") or {}).bgEvents or {}) do
        if b.kind == 1 then return warp("ILEX_FOREST", b.x, b.y + 1, "up") end
      end
      return nil, "No shrine"
    end },
  }

  -- The other mods, once every one has run.
  local hooked = {}
  local function other(id)
    local m = mod.find and mod.find(id)
    return m and m.exports
  end
  local deps = {
    stage = function() return exports.stage() end,
    trip = function() return exports.trip() end,
    enabled = enabled,
  }
  local function hookOthers()
    local agenda = other("gleaming_agenda")
    if agenda and not hooked.agenda then hooked.agenda = Hints.agenda(agenda, deps) > 0 end
    local records = other("gleaming_records")
    if records and not hooked.records then hooked.records = Hints.records(records, deps) > 0 end
    local debug = other("gleaming_debug")
    if debug and debug.addPage and not hooked.debug then
      hooked.debug = true
      Debug.register(debug, {
        stage = deps.stage, trip = deps.trip, setTrip = exports.setTrip, apply = apply, places = places,
        calls = { { label = "The receptionist", id = Hints.ID .. ".call_ball" },
          { label = "The shrine again", id = Hints.ID .. ".call_again" } },
        ring = function(id)
          local a = other("gleaming_agenda")
          if not (a and a.ringNow) then return nil, "No Gleaming Agenda" end
          return a.ringNow(id)
        end,
      })
    end
  end

  -- The special's table is the one the script VM dispatches on
  -- (src/script/gen2/Vm.lua Vm.SPECIALS = Specials.ALL).  No public hook
  -- reaches a special, so the one action is wrapped (engine_internals).
  local told = false
  local function wrapSpecial()
    local okS, Specials = pcall(require, "src.script.gen2.Specials")
    if not (okS and type(Specials) == "table" and type(Specials.ALL) == "table") then
      log("celebi: no gen2 specials table; the GS Ball stays locked")
      return false
    end
    local S = Specials.shared
    return Patch.wrap(Specials.ALL, "BattleTowerAction", "gleaming_celebi.gsball", function(original, vm, ...)
      local save = S and S.save and S.save(vm)
      local value = GsBall.answer(vm and vm.scriptVar, {
        on = enabled(), hallOfFame = hallOfFame(save),
        ACTION = numbers.ACTION, AVAILABLE = numbers.AVAILABLE,
      })
      if value == nil then return original(vm, ...) end
      vm.scriptVar = value
      if not told then log("celebi: the GS Ball is offered") end
      told = true
    end)
  end
  wrapSpecial()

  -- ------------------------------------------------------------ the past
  exports.Trip, exports.PastRoute = Trip, PastRoute
  exports.past = nil
  if mod.content and mod.content.maps then
    local okMap, err = pcall(function() mod.content.maps:register(PastRoute.ID, PastRoute.record()) end)
    if okMap then
      exports.past = { id = PastRoute.ID, group = PastRoute.GROUP, map = PastRoute.MAP }
    else
      log("celebi: no Route 22 of the past: %s", tostring(err))
    end
  end

  exports.Cave, exports.Giovanni = Cave, Giovanni
  -- The cave and Giovanni's class: only with the past's Route 22 there.
  local function registerCave()
    if not (exports.past and mod.content.maps and mod.content.trainers) then return nil end
    local okCave, err = pcall(function() mod.content.maps:register(Cave.ID, Cave.record()) end)
    if not okCave then
      log("celebi: no cave under Tohjo Falls: %s", tostring(err))
      return nil
    end
    local okT, errT = pcall(Giovanni.register, mod.content.trainers)
    if not okT then
      log("celebi: no Giovanni to battle: %s", tostring(errT))
      return nil
    end
    return { id = Cave.ID, group = Cave.GROUP, map = Cave.MAP }
  end
  exports.cave = registerCave()
  -- The radio's sheet, made from the player's own bedroom tiles the first
  -- time the engine draws it.
  local okAssets, Assets = pcall(require, "src.render.Assets")
  if okAssets and type(Assets) == "table" and Assets.compose then
    Assets.compose(Cave.RADIO.image, function()
      local ts = game and game.data and game.data.gen2Tilesets and game.data.gen2Tilesets[Cave.RADIO.tileset]
      local tiles = ts and ts.image and Assets.imageData(ts.image)
      if not tiles then return love.image.newImageData(16, 16) end
      return Cave.radioSheet(tiles, love.image.newImageData, ts.tilesPerRow)
    end)
  end

  local function store(k) return mod.save and mod.save:get(k) end
  -- The mod's save, for the drivers and the debug tab.
  function exports.store() return mod.save end
  local function party(save) return save and save.party end
  local function celebiCaught(save)
    local okS, Save = pcall(require, "src.core.gen2.Save")
    if not (okS and type(save) == "table" and type(Save.crystalState) == "function") then return false end
    local okC, crystal = pcall(Save.crystalState, save)
    return okC and type(crystal) == "table" and crystal.celebiCaught == true
  end
  -- Whether the shrine sends the player to the past now.
  exports.tripOpen = function(save)
    save = save or (game and game.save)
    if not exports.past then return false end
    return Trip.open({ on = enabled(), party = party(save), placed = store(Trip.PLACED) == true,
      celebiCaught = celebiCaught(save), trip = store(Trip.TRIP) })
  end

  local function orderIndex(list, name)
    for i, n in ipairs(list or {}) do if n == name then return i - 1 end end
    return nil
  end
  local function constants() return game and game.data and game.data.gen2Constants or {} end
  local function special(name) return orderIndex(constants().specialOrder, name) end
  local function song(name)
    local audio = game and game.data and game.data.audio
    return orderIndex(audio and audio.musicOrder, name) or orderIndex(constants().musicOrder, name)
  end
  local function sfx(name)
    local audio = game and game.data and game.data.audio
    return orderIndex(audio and audio.sfxOrder, name)
  end
  local function eventId(name)
    local okF, FlagIds = pcall(require, "src.core.gen2.FlagIds")
    if not okF then return nil end
    local okE, events = pcall(FlagIds.events, constants())
    return okE and events and events[name] or nil
  end
  local function itemId(name)
    local items = game and game.data and game.data.items
    return items and items[name] and items[name].index or nil
  end
  local function rivals()
    local m = mod.find and mod.find("gleaming_rivals")
    return m and m.exports or nil
  end
  local function kris()
    local r = rivals()
    if not (r and r.Kris and r.Kris.who) then return nil end
    local save = game and game.save
    local gender = save and save.player and save.player.gender
    local ok, who = pcall(r.Kris.who, gender)
    return ok and who or nil
  end
  local function tabOn()
    local ui = mod.find and mod.find("gleaming_ui")
    local fn = ui and ui.exports and ui.exports.tabOn
    local ok, on = pcall(function() return fn and fn() end)
    return ok and on or false
  end

  local placedAt = { slot = nil }
  local function placePast()
    local data = game and game.data
    if not (data and exports.past) then return end
    local okHook, bg, original, forest = pcall(PastRoute.hookShrine, data,
      { restless = eventId("EVENT_FOREST_IS_RESTLESS"), gsBall = itemId("GS_BALL") })
    if not okHook then log("celebi: the shrine is not hooked: %s", tostring(bg)) return end
    if not bg then log("celebi: no shrine found in Ilex Forest; the trip stays shut") return end
    local maps = data.gen2Maps
    local sprites = data.gen2Sprites or {}
    local look = PastRoute.LOOK.giovanni
    local own = sprites[look.sprite] and sprites[look.sprite].paletteId
    placedAt.slot = PastRoute.slotFor(maps, look.sprite, own)
    local shrineCell = { group = forest.group, map = forest.map, x = bg.x, y = bg.y + 1 }
    -- The cave, when it is there: Route 22 goes on to it, and it goes home.
    local caveOk = false
    if exports.cave then
      local radio = Cave.radioRecord(data.gen2Sprites)
      if radio then data.gen2Sprites[Cave.RADIO.name] = radio end
      local okCave, errCave = pcall(Cave.apply, data, {
        special = special, music = song("Music_LakeOfRageRocketRadio"), silence = song("Music_Nothing"),
        warpSfx = sfx("Sfx_WarpTo"), tab = tabOn(), kris = kris(), home = shrineCell, slot = placedAt.slot,
        radio = radio and Cave.RADIO.name or nil,
      })
      caveOk = okCave
      if not okCave then log("celebi: the cave is not laid out: %s", tostring(errCave)) end
    end
    local okApply, err = pcall(PastRoute.apply, data, {
      special = special, sfx = sfx("Sfx_Tackle"), warpSfx = sfx("Sfx_WarpTo"), tab = tabOn(), kris = kris(),
      original = original,
      music = { rocket = song("Music_LookRocket"), rival = song("Music_LookRival") },
      home = caveOk and { group = Cave.GROUP, map = Cave.MAP, x = Cave.PLAYER.x, y = Cave.PLAYER.y } or shrineCell,
      after = caveOk and Cave.key("arrive") or nil,
      slot = placedAt.slot,
    })
    if not okApply then log("celebi: the past is not laid out: %s", tostring(err)) end
  end
  exports.placePast = placePast

  if mod.commands then
    mod.commands:register(PastRoute.OPEN, function(ctx)
      local vm = ctx and ctx.vm
      if vm then vm.scriptVar = exports.tripOpen() and 1 or 0 end
    end)
    mod.commands:register(PastRoute.PLACED, function()
      if mod.save then mod.save:set(Trip.PLACED, true) end
    end)
    -- Before the warp: the speaker tab and Kris as they are now, and the
    -- three objects standing again (a trip made before left them gone).
    mod.commands:register(PastRoute.PREP, function()
      placePast()
      local events = game and game.world and game.world.events
      if not events then return end
      events:set(PastRoute.FLAG.giovanni, false)
      events:set(PastRoute.FLAG.silver, false)
      events:set(PastRoute.FLAG.kris, kris() == nil)
      events:set(Cave.FLAG.giovanni, false)
      events:set(Cave.FLAG.kris, kris() == nil)
    end)
    -- The cave's battle: Giovanni's one member.
    mod.commands:register(Cave.BATTLE, function(ctx)
      local vm = ctx and ctx.vm
      if not (vm and vm.lookupTrainer) then return nil end
      local m = Giovanni.member()
      vm.trainer = vm:lookupTrainer(m.class, m.member)
      return nil
    end)
    -- startbattle leaves 0 for a win: the save's "trip" written (a loss
    -- keeps the trip open), read again after the map is back.
    mod.commands:register(Cave.RESULT, function(ctx)
      local vm = ctx and ctx.vm
      if not vm then return nil end
      local won = (vm.scriptVar or 0) == 0
      exports.setTrip(won and Trip.WON or "lost")
      log("celebi: Giovanni %s", won and "beaten" or "won")
      vm.scriptVar = won and 1 or 0
      return nil
    end)
    mod.commands:register(Cave.WON, function(ctx)
      local vm = ctx and ctx.vm
      if vm then vm.scriptVar = exports.trip() == Trip.WON and 1 or 0 end
    end)
    mod.commands:register(Cave.KRIS, function(ctx)
      local vm = ctx and ctx.vm
      local events = game and game.world and game.world.events
      if vm then vm.scriptVar = (events and not events:get(Cave.FLAG.kris)) and 1 or 0 end
    end)
    mod.commands:register(PastRoute.KRIS, function(ctx)
      local vm = ctx and ctx.vm
      local events = game and game.world and game.world.events
      if vm then vm.scriptVar = (events and not events:get(PastRoute.FLAG.kris)) and 1 or 0 end
    end)
  end

  -- Giovanni's black suit (Crystal has no sprite of him).
  local okPal, PalettesG = pcall(require, "src.world.gen2.Palettes")
  if okPal and type(PalettesG) == "table" and type(PalettesG.spritePalette) == "function" then
    Patch.wrap(PalettesG, "spritePalette", "gleaming_celebi.giovanni", function(original, pdata, time, sprite, objDef,
        ...)
      local colors = original(pdata, time, sprite, objDef, ...)
      local who = type(objDef) == "table" and objDef.gleamingCelebi
      if who then return PastRoute.colors(who, colors) end
      return colors
    end)
  end
  -- ------------------------------------------------------------ the descent

  -- Celebi's 4 drawings from the imported ROM, read once.
  local art
  local function loadArt()
    if art ~= nil then return art or nil end
    art = false
    local imports = mod.imports
    if not (imports and imports.info) then return nil end
    local info = imports:info(Art.IMPORT)
    if not info then return nil end
    local at = Art.OFFSETS[info.md5 and info.md5:lower() or ""]
    if not at then
      log("celebi: the imported ROM (%s) is not a Crystal this mod knows", tostring(info.md5))
      return nil
    end
    local bytes = imports:read(Art.IMPORT, at, Art.BYTES)
    local frames = Art.decode(bytes)
    if not Art.valid(frames) then
      log("celebi: no Celebi drawing at $%x of the imported ROM", at)
      return nil
    end
    art = frames
    log("celebi: Crystal's own Celebi for the descent")
    return art
  end

  local function colors(world)
    local okP, Palettes = pcall(require, "src.world.gen2.Palettes")
    if not (okP and world) then return nil end
    local daytime = world.daytime or (Palettes.daytimeFor and world.hour and
      Palettes.daytimeFor(world.map and world.map.def, world:hour(), world.flashUsed)) or "DAY"
    local set = Palettes.spritePalette(world.palettes, daytime, { palette = "PAL_OW_GREEN" })
    if type(set) ~= "table" then return nil end
    return { set[1] or { 255, 255, 255 }, set[2], set[3], set[4] or { 0, 0, 0 } }
  end

  local show = Show.new({ art = loadArt, enabled = enabled, colors = colors })
  exports.descent = function() return show end

  local function wrapShrine()
    local okS, Specials = pcall(require, "src.script.gen2.Specials")
    if not (okS and type(Specials) == "table" and type(Specials.ALL) == "table"
        and type(Specials.ALL.CelebiShrineEvent) == "function") then
      log("celebi: no CelebiShrineEvent special; Celebi does not come down")
      return false
    end
    return Patch.wrap(Specials.ALL, "CelebiShrineEvent", "gleaming_celebi.descent", function(original, vm, ...)
      return show:special(original)(vm, ...)
    end)
  end
  wrapShrine()

  -- The clock: the frame the map-name sign keeps, 60 a second, which runs
  -- while a script holds the world (Game2:update; engine_internals).
  local okSign, MapNameSign = pcall(require, "src.world.gen2.MapNameSign")
  if okSign and type(MapNameSign) == "table" and type(MapNameSign.frame) == "function" then
    Patch.wrap(MapNameSign, "frame", "gleaming_celebi.clock", function(original, world, ...)
      if show:active() then show:tick() end
      return original(world, ...)
    end)
  end

  -- Over the finished frame, in 2D and in 3D alike.
  mod.hooks:wrap("render.hud", function(nextFn, g, vp)
    local r = nextFn(g, vp)
    if show:active() and rawget(_G, "love") then
      local ok, err = pcall(show.draw, show, love.graphics, vp, g and g.world)
      if not ok then log("celebi: draw failed: %s", tostring(err)) end
    end
    return r
  end)

  mod.events:on("game.ready", function(payload)
    game = payload and payload.game or game
    -- Specials.ALL is rebuilt when an engine module merges more specials;
    -- the wrapper refuses to stack, so this only puts it back if it was lost.
    wrapSpecial()
    if exports.cave then
      local okG, errG = pcall(Giovanni.ready, game and game.data, mod.find)
      if not okG then log("celebi: Giovanni's class not dressed: %s", tostring(errG)) end
    end
    placePast()
    wrapShrine()
    hookOthers()
  end)
end
