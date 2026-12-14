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
-- Option (this mod's page under START > MODS): CELEBI EVENT, ON by default.
-- Off, the receptionist stays silent as in Crystal and the shrine never
-- sends anyone back.
--
-- exports: enabled(), gsBallOpen([save]), tripOpen([save]), GsBall, Trip,
-- PastRoute, past ({ id, group, map } when the map is registered)
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local GsBall = require(src .. "GsBall")
  local Patch = require(src .. "Patch")
  local Trip = require(src .. "Trip")
  local PastRoute = require(src .. "PastRoute")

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
    local okE, ids = pcall(FlagIds.events, constants())
    return okE and ids and ids[name] or nil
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
    local okApply, err = pcall(PastRoute.apply, data, {
      special = special, sfx = sfx("Sfx_Tackle"), warpSfx = sfx("Sfx_WarpTo"), tab = tabOn(), kris = kris(),
      original = original,
      music = { rocket = song("Music_LookRocket"), rival = song("Music_LookRival") },
      home = { group = forest.group, map = forest.map, x = bg.x, y = bg.y + 1 },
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
    end)
    mod.commands:register(PastRoute.KRIS, function(ctx)
      local vm = ctx and ctx.vm
      local events = game and game.world and game.world.events
      if vm then vm.scriptVar = (events and not events:get(PastRoute.FLAG.kris)) and 1 or 0 end
    end)
  end

  -- Giovanni's black suit (Crystal has no sprite of him).
  local okP, Palettes = pcall(require, "src.world.gen2.Palettes")
  if okP and type(Palettes) == "table" and type(Palettes.spritePalette) == "function" then
    Patch.wrap(Palettes, "spritePalette", "gleaming_celebi.giovanni", function(original, pdata, time, sprite, objDef,
        ...)
      local colors = original(pdata, time, sprite, objDef, ...)
      local who = type(objDef) == "table" and objDef.gleamingCelebi
      if who then return PastRoute.colors(who, colors) end
      return colors
    end)
  end

  mod.events:on("game.ready", function(payload)
    game = payload and payload.game or game
    -- Specials.ALL is rebuilt when an engine module merges more specials;
    -- the wrapper refuses to stack, so this only puts it back if it was lost.
    wrapSpecial()
    placePast()
  end)
end
