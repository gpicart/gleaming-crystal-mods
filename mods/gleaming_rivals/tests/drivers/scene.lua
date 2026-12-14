-- Gleaming Rivals: Cap and Laser's scenes together
-- (docs/dev/cap-laser-plan.md, pull request 4; src/Scenes.lua).
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_rivals" \
--     tools/driver.sh mods/gleaming_rivals/tests/drivers/scene.lua
--
-- SCENE=azalea|ecruteak|saffron|lavender (default azalea); Lavender's save
-- has the summit won (src/Finale.lua's record).  The save is put where
-- the scene stands (its `when` holding; for Saffron both last battles won),
-- the player warps beside its first trigger cell, or for Saffron to the
-- city's west gate, and steps on.  Both talk (both seen in the shots), and
-- walk off; the scene is seen for good and the objects are gone.
-- SCENE_TALK=1: the player talks to Cap instead.
-- Shots in SHOT_DIR (scene-<key>-<k>-<what>.png).
local U = require("tests.drivers.util")

local START = {
  -- Where the player stands first, and the way he steps.
  azalea = { 32, 11, "left" },
  ecruteak = { 9, 5, "left" },
  saffron = { 0, 24, "right" },
  lavender = { 9, 14, "right" },
}

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[scene] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[scene] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local key = os.getenv("SCENE") or "azalea"
  local talk = os.getenv("SCENE_TALK") == "1"
  local shots = 0
  local function shot(what)
    shots = shots + 1
    U.shot(game, ("%s/scene-%s-%d-%s.png"):format(out, key, shots, what))
  end

  local run = function()
    U.wait(60)
    local ex = game.mods.exports.gleaming_rivals
    if not ok(ex and ex.Scenes, "the scenes are in") then return finish() end
    local S, E = ex.Scenes, ex.Encounters
    local scene = S.byKey(key)
    if not ok(scene ~= nil, "a scene %s", key) then return finish() end
    local world, save, data = game.world, game.save, game.data
    local events = world.events
    local ids = require("src.core.gen2.FlagIds").events(data.gen2Constants)
    events:set(ids.EVENT_GOT_A_POKEMON_FROM_ELM, true)
    local function apply(cond)
      if not cond then return end
      if cond.event then
        ok(ids[cond.event] ~= nil, "%s is one of Crystal's events", cond.event)
        events:set(ids[cond.event], true)
      end
      if cond.won then
        local rival = E.byKey(cond.won)
        for m in ipairs(rival.battles) do events:set(E.wonFlag(rival.key, m), true) end
      end
      for _, c in ipairs(cond.all or {}) do apply(c) end
      if cond.finale == "won" then
        local ms = game.mods.modSave.gleaming_rivals
        local today = ex.Finale.today(game.mods.exports.gleaming_clock)
        ms.redBeaten = true
        ms.finale = { start = today - 3, beat = today - 2, phoned = today - 2, runs = 1, wins = 1, lastWin = today }
        for _, k in ipairs({ "cap", "laser" }) do
          local rival = E.byKey(k)
          for m in ipairs(rival.battles) do events:set(E.wonFlag(k, m), true) end
        end
      end
    end
    apply(scene.when)
    if scene.lapse and scene.lapse.event then
      ok(ids[scene.lapse.event] ~= nil, "%s is one of Crystal's", scene.lapse.event)
    end
    ok(S.active(scene, ex.rivalEnv()), "the scene stands")
    local Mon = require("src.battle.gen2.Mon")
    local m = Mon.new(data, "TYPHLOSION", 50, {})
    Mon.stampOT(save, m)
    save.party = { m }

    local function actor(who)
      for _, npc in ipairs(world.npcs or {}) do
        local tag = npc.def and npc.def.gleamingRivals
        if tag == ("%s:%s:%s"):format(S.KEY, key, who) then return npc end
      end
      return nil
    end
    local start = START[key]
    if talk then
      local a = scene.actors[1]
      world:warpToMapId(scene.map, a.at[1], a.at[2] + 1, "up")
    else
      world:warpToMapId(scene.map, start[1], start[2], start[3])
    end
    U.wait(60)
    local cap, laser = actor("cap"), actor("laser")
    ok(cap and laser and not cap.hidden and not laser.hidden, "both wait at their cells")
    shot("waits")
    if talk then U.tap(game, "a") else U.hold(game, start[3], 12) end
    U.wait(10)
    ok(world:scriptRunning(), "the scene starts")

    local seenBoth, boxes, near = false, 0, false
    for _ = 1, 3000 do
      local box = game.stack:top()
      cap, laser = actor("cap"), actor("laser")
      if cap and laser and not cap.hidden and not laser.hidden and not cap.moving and not laser.moving then
        local p = world.player
        local function seen(n) return math.abs(n.cellX - p.cellX) <= 6 and math.abs(n.cellY - p.cellY) <= 4 end
        if seen(cap) and seen(laser) then near = true end
        if not seenBoth and world:scriptRunning() and box ~= game.overworld then
          seenBoth = true
          U.wait(30)
          shot("talking")
        end
      end
      if box ~= game.overworld then boxes = boxes + 1 end
      if boxes == 400 then shot("later") end
      U.tap(game, "a")
      U.wait(6)
      if events:get(S.seenFlag(scene)) and not world:scriptRunning() and game.stack:top() == game.overworld then
        break
      end
    end
    ok(seenBoth, "both there while they talk")
    ok(near, "on screen with the player")
    ok(events:get(S.seenFlag(scene)), "seen")
    cap, laser = actor("cap"), actor("laser")
    ok((cap == nil or cap.hidden) and (laser == nil or laser.hidden), "both walked off")
    ok(not S.active(scene, ex.rivalEnv()), "seen for good")
    ok(S.state.playing == nil, "the scene is over")
    U.wait(30)
    shot("after")
    finish()
  end
  local okRun, err = xpcall(run, debug.traceback)
  if not okRun then
    print("[scene] FAIL error: " .. tostring(err))
    love.event.quit(1)
  end
end
