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
-- Option (this mod's page under START > MODS): CELEBI EVENT, ON by default.
-- Off, the receptionist stays silent as in Crystal.
--
-- PR 2: Celebi comes down.  Crystal's `special CelebiShrineEvent` is played
-- in full before the battle (src/Show.lua, src/Descent.lua): Celebi enters
-- from above, circles down in a narrowing spiral and hovers by the player,
-- 320 frames, in 2D and over the 3D view.  Celebi's drawing is Crystal's own
-- (src/Art.lua), read from the player's ROM imported on this mod's page, or
-- without it the mod's own drawing.
--
-- exports: enabled(), gsBallOpen([save]), GsBall, descent(), drawing()
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local GsBall = require(src .. "GsBall")
  local Patch = require(src .. "Patch")
  local Art = require(src .. "Art")
  local Show = require(src .. "Show")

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

  -- ------------------------------------------------------------ the descent

  -- Celebi's 4 drawings from the imported ROM, or the mod's own.
  local function romArt()
    local imports = mod.imports
    if not (imports and imports.info) then return nil end
    local info = imports:info(Art.IMPORT)
    if not info then return nil end
    local at = Art.OFFSETS[info.md5 and info.md5:lower() or ""]
    if not at then
      log("celebi: the imported ROM (%s) is not a Crystal this mod knows", tostring(info.md5))
      return nil
    end
    local frames = Art.decode(imports:read(Art.IMPORT, at, Art.BYTES))
    if not Art.valid(frames) then
      log("celebi: no Celebi drawing at $%x of the imported ROM", at)
      return nil
    end
    return frames
  end
  -- Read at each descent (once a game, at most): an import made in the
  -- launcher after the game started counts.
  local artSource
  local function loadArt()
    local frames = romArt()
    if frames then
      artSource = "rom"
    else
      frames, artSource = Art.own(), "own"
    end
    log("celebi: %s Celebi for the descent", artSource == "rom" and "Crystal's own" or "the mod's own")
    return frames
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
  -- "rom" or "own": the drawing the last descent used (nil before one).
  exports.drawing = function() return artSource end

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
    wrapShrine()
  end)
end
