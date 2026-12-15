-- Gleaming Voxel: whole-screen move effects in 3D (src/ScreenFx.lua,
-- docs/dev/voxel-anims-plan.md PR 2), with Gmarc's Gen 2 Voxel Mod (never
-- committed here: unpack its Release and pass the folder)
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_SPEED=1 \
--     xvfb-run -a -s "-screen 0 1280x960x24" \
--     tools/driver.sh mods/gleaming_voxel/tests/drivers/screenfx3d.lua <gmarcs_gen2_voxel_mod folder>
--
-- A wild battle on Route 29 in 3D (Mew against Mew); each move of the list
-- plays from the player's side.  On every frame where the move's
-- registers shake, flash, fade or wave the whole screen (ScreenFx.read
-- answers, the same frames 2D puts through them), this mod must draw the
-- 3D picture itself; for Tackle, which has none, it must not.  Then the
-- moves in BEFORE play again with BATTLE FX on CARDS ONLY (the voxel mod's
-- own look): no frame drawn.  Shots of the same frames both ways in
-- SHOT_DIR (screenfx-<move>-<frame>-<full|cards>.png).
--
-- SCREENFX_MOVES  the moves, a space list (default below)
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Pipelines = require("src.render.Pipelines")
local BattleAnimView = require("src.ui.gen2.BattleAnimView")
local Fx = require("mods.gleaming_voxel.src.ScreenFx")

local MOVES = "EARTHQUAKE THUNDER PSYCHIC_M WATER_PULSE CALM_MIND DISCHARGE CONFUSE_RAY TACKLE"
local PLAIN = { TACKLE = true }
local BEFORE = { EARTHQUAKE = true, THUNDER = true, PSYCHIC_M = true }
local SHOTS = 3

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[screenfx] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[screenfx] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  local run = function()
    U.wait(60)
    if not ok(Pipelines.get("voxel") ~= nil, "Gmarc's voxel mod is on") then return finish() end
    local loader = game.mods
    local mine = loader.exports.gleaming_voxel
    local st = mine and mine.screenFx and mine.screenFx()
    if not ok(st and st.installed, "the whole-screen effects are installed") then return finish() end
    local function setFx(value)
      loader.modOptions = loader.modOptions or {}
      loader.modOptions.gleaming_voxel = loader.modOptions.gleaming_voxel or {}
      loader.modOptions.gleaming_voxel.battleFx = value
      loader.events:emit("mod.options_changed", { mod = "gleaming_voxel", key = "battleFx", value = value })
    end

    if not (game.save and game.world) then U.newGame(game) end
    local data, world = game.data, game.world
    world:warpToMapId("ROUTE_29", 50, 8, "left")
    U.wait(100)
    Pipelines.setLevel("voxel", 1)
    U.wait(60)
    local lead = Mon.new(data, "MEW", 60)
    lead.moves = { { id = "SPLASH", pp = 10, maxPp = 10 } }
    game.save.party = { lead }
    local foe = Mon.new(data, "MEW", 60, { wild = true })
    foe.moves = { { id = "SPLASH", pp = 40, maxPp = 40 } }
    world:startBattle({ wild = foe })
    local screen
    for _ = 1, 600 do
      local t = game.stack:top()
      if t and t.battle then screen = t break end
      U.wait(1)
    end
    if not ok(screen ~= nil, "a battle") then return finish() end
    for _ = 1, 900 do
      if screen.phase == "menu" then break end
      U.tap(game, "a") U.wait(2)
    end
    U.wait(30)
    ok(screen:bgMode() == "voxel", "the battle is staged in 3D (%s)", tostring(screen:bgMode()))

    -- Plays `id`; returns the frames 2D would put through the registers,
    -- the frames this mod drew, and the frame numbers with an effect.
    -- `shootAt` (frame -> true) takes a still on those frames.
    local function play(id, mode, shootAt)
      local before = mine.screenFx().frames
      local expected, effectFrames = 0, {}
      if not screen:animForMove(id, "player", 0) then return nil end
      local runner, n = screen.anim, 0
      while runner and screen.anim == runner and n < 1500 do
        n = n + 1
        if Fx.read(runner, BattleAnimView.scanlines) then
          expected = expected + 1
          effectFrames[#effectFrames + 1] = n
        end
        if shootAt and shootAt[n] then
          U.still(game, ("%s/screenfx-%s-%03d-%s.png"):format(out, id:lower(), n, mode))
        end
        U.wait(1)
      end
      screen.pendingAfterAnim = nil
      for _ = 1, 600 do if screen.anim == nil then break end U.wait(1) end
      U.wait(5)
      return expected, mine.screenFx().frames - before, effectFrames
    end

    -- Which frames to shoot: SHOTS spread over the effect's frames.
    local function pick(frames)
      local at = {}
      if #frames == 0 then return at end
      for i = 1, SHOTS do
        at[frames[math.max(1, math.floor(#frames * i / (SHOTS + 1)))]] = true
      end
      return at
    end

    local list = {}
    for id in (os.getenv("SCREENFX_MOVES") or MOVES):gmatch("[%w_]+") do list[#list + 1] = id end
    local shotsFor = {}
    setFx("full")
    for _, id in ipairs(list) do
      -- A first run finds the effect's frames; the shots come from a second.
      local expected, drawn, frames = play(id, "full")
      if not ok(expected ~= nil, "%s plays", id) then break end
      print(("[screenfx] %s: %d frames with a whole-screen effect, %d drawn by this mod"):format(id, expected, drawn))
      if PLAIN[id] then
        ok(expected == 0 and drawn == 0, "%s has no whole-screen frame and the voxel mod draws it (%d, %d)",
          id, expected, drawn)
      else
        ok(expected > 0, "%s has whole-screen frames (%d)", id, expected)
        -- The read runs at draw time, one draw per logic frame at speed 1:
        -- allow a frame or two of difference at the edges.
        ok(drawn > 0 and math.abs(drawn - expected) <= 2,
          "%s: this mod drew the 3D picture on its effect frames (%d of %d)", id, drawn, expected)
      end
      shotsFor[id] = pick(frames)
      play(id, "full", shotsFor[id])
    end

    setFx("cards")
    for _, id in ipairs(list) do
      if BEFORE[id] then
        local _, drawn = play(id, "cards", shotsFor[id])
        ok(drawn == 0, "%s with CARDS ONLY: the voxel mod's own draw (%d)", id, drawn)
      end
    end
    setFx("full")
    finish()
  end
  local okRun, err = xpcall(run, debug.traceback)
  if not okRun then
    print("[screenfx] FAIL error: " .. tostring(err))
    love.event.quit(1)
  end
end
