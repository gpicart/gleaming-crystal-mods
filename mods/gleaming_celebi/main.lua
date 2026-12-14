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
-- exports: enabled(), gsBallOpen([save]), GsBall
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local GsBall = require(src .. "GsBall")
  local Patch = require(src .. "Patch")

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

  mod.events:on("game.ready", function(payload)
    game = payload and payload.game or game
    -- Specials.ALL is rebuilt when an engine module merges more specials;
    -- the wrapper refuses to stack, so this only puts it back if it was lost.
    wrapSpecial()
  end)
end
