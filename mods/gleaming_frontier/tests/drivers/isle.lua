-- Gleaming Frontier PR 3 (docs/dev/frontier-plan.md): the proof that a mod
-- can add a map.  Trial Isle is registered through mod.content.maps; the
-- sailor in Olivine's port sails there (the script command `warp`, by the
-- island's group and number), a save made on the island comes back on it,
-- and the island's sailor sails back.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS=gleaming_frontier \
--     ISLE_PHASE=1 tools/driver.sh mods/gleaming_frontier/tests/drivers/isle.lua
--   ... then ISLE_PHASE=2 (a new boot: continues on the island, sails back)
--
-- Shots in SHOT_DIR (isle<phase>-<k>-<what>.png).
local U = require("tests.drivers.util")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local phase = tonumber(os.getenv("ISLE_PHASE") or "1") or 1
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[isle] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[isle] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local shots = 0
  local function shot(what)
    shots = shots + 1
    U.shot(game, ("%s/isle%d-%d-%s.png"):format(out, phase, shots, what))
  end
  -- Talk to whoever the player faces, take YES, until the map is `want`.
  local function talkUntil(world, want)
    U.tap(game, "a")
    for _ = 1, 600 do
      if world.map and world.map.id == want and not world:scriptRunning() then return true end
      U.tap(game, "a")
      U.wait(4)
    end
    return false
  end

  U.wait(60)
  local ex = game.mods.exports.gleaming_frontier
  if not ok(ex and ex.Isle, "the mod is loaded") then return finish() end
  local Isle = ex.Isle
  local world, data = game.world, game.data
  local def = data.gen2Maps[Isle.ID]
  ok(def ~= nil, "%s is one of the game's maps (registered by the mod)", Isle.ID)
  ok(def and def.width == Isle.W and def.height == Isle.H, "with its size")
  ok(world:mapIdByGroupMap(Isle.GROUP, Isle.MAP) == Isle.ID, "and found by its group and number")

  if phase == 1 then
    local lm = data.gen2Landmarks and data.gen2Landmarks.landmarks
    local olivine
    for k, v in pairs(lm or {}) do
      if type(v) == "table" and (v.index == 27) then olivine = v end
      if type(v) == "table" and v.index == Isle.LANDMARK_INDEX then
        print("[isle] landmark", k, v.name, v.x, v.y)
      end
    end
    print("[isle] olivine landmark", olivine and olivine.name, olivine and olivine.x, olivine and olivine.y)
    local Mon = require("src.battle.gen2.Mon")
    local lead = Mon.new(data, "CYNDAQUIL", 20, {})
    Mon.stampOT(game.save, lead)
    game.save.party = { lead }
    -- No badge: the sailor does not sail.
    world:warpToMapId(Isle.PORT, Isle.PORT_ARRIVE.x, Isle.PORT_ARRIVE.y, "right")
    U.wait(120)
    for _ = 1, 300 do
      U.tap(game, "a") U.wait(6)
      if not world:scriptRunning() and game.stack:top() == game.overworld then break end
    end
    U.wait(30)
    ok(world.map.id == Isle.PORT, "with no badge the sailor stays in port")
    -- Four badges.
    game.save.player.badges = game.save.player.badges or {}
    for _, b in ipairs({ "ZEPHYR", "HIVE", "PLAIN", "FOG" }) do game.save.player.badges[b] = true end
    shot("port")
    ok(talkUntil(world, Isle.ID), "with four badges the port's sailor sails to the island")
    U.wait(150)
    shot("island")
    ok(world.player.cellX == Isle.ARRIVE.x and world.player.cellY == Isle.ARRIVE.y,
      "the player lands at (%d,%d)", world.player.cellX, world.player.cellY)
    ok(world:landmarkName() == Isle.NAME, "the map sign says %s", tostring(world:landmarkName()))
    -- Up the sand to the sign, read it, then into the tower.
    world:warpToMapId(Isle.ID, Isle.SIGN.x, Isle.SIGN.y + 1, "up")
    U.wait(60)
    U.tap(game, "a")
    U.wait(30)
    ok(world:scriptRunning(), "the sign reads")
    shot("sign")
    for _ = 1, 300 do
      U.tap(game, "a") U.wait(6)
      if not world:scriptRunning() and game.stack:top() == game.overworld then break end
    end
    U.wait(30)
    world:warpToMapId(Isle.ID, Isle.DOOR.x, Isle.DOOR.y + 1, "up")
    U.wait(60)
    U.hold(game, "up", 20)
    U.wait(120)
    ok(world.map.id == Isle.LOBBY, "the tower's door leads to the lobby (%s)", tostring(world.map.id))
    local nurse
    for _, npc in ipairs(world.npcs or {}) do
      if npc.def and npc.def.sprite == "SPRITE_NURSE" then nurse = npc end
    end
    ok(nurse ~= nil, "a nurse in the lobby")
    shot("lobby")
    if nurse then
      game.save.party[1].hp = 1
      world:warpToMapId(Isle.LOBBY, nurse.cellX, nurse.cellY + 1, "up")
      U.wait(60)
      U.tap(game, "a")
      for _ = 1, 400 do
        U.tap(game, "a") U.wait(6)
        if not world:scriptRunning() and game.stack:top() == game.overworld then break end
      end
      ok(game.save.party[1].hp == game.save.party[1].maxHp, "she heals the party (%s/%s)",
        tostring(game.save.party[1].hp), tostring(game.save.party[1].maxHp))
    end
    local door = data.gen2Maps[Isle.LOBBY].warps[1]
    world:warpToMapId(Isle.LOBBY, door.x, door.y - 1, "down")
    U.wait(60)
    U.hold(game, "down", 20)
    U.wait(120)
    ok(world.map.id == Isle.ID and world.player.cellX == Isle.DOOR.x,
      "the lobby's door leads out of the tower (%s %s,%s)", tostring(world.map.id),
      tostring(world.player.cellX), tostring(world.player.cellY))
    world:warpToMapId(Isle.ID, Isle.ARRIVE.x, Isle.ARRIVE.y, "right")
    U.wait(60)
    ok(game:writeSave() == true, "a save written on the island")
    local Save = require("src.core.gen2.Save")
    local loaded = Save.load and Save.load()
    local pos = loaded and loaded.position
    ok(pos and pos.map == Isle.ID, "the save keeps the island (%s)", tostring(pos and pos.map))
  else
    -- The title's CONTINUE, from the save on disk.
    game:showMainMenu()
    U.wait(60)
    U.tap(game, "a")
    U.wait(40)
    U.tap(game, "a")
    U.wait(240)
    world = game.world
    ok(world.map and world.map.id == Isle.ID, "a new boot continues on the island (%s)",
      tostring(world.map and world.map.id))
    U.wait(120)
    shot("continued")
    -- The annex is closed until pull request 6: its door takes nowhere.
    world:warpToMapId(Isle.ID, Isle.ANNEX_DOOR.x, Isle.ANNEX_DOOR.y + 1, "up")
    U.wait(60)
    U.hold(game, "up", 20)
    U.wait(90)
    ok(world.map.id == Isle.ID, "the annex's door is shut for now (at %d,%d)", world.player.cellX, world.player.cellY)
    shot("annex")
    world:warpToMapId(Isle.ID, Isle.ARRIVE.x, Isle.ARRIVE.y, "right")
    U.wait(60)
    ok(talkUntil(world, Isle.PORT), "the island's sailor sails back to the port")
    U.wait(120)
    shot("back")
    ok(world.player.cellX == Isle.PORT_ARRIVE.x and world.player.cellY == Isle.PORT_ARRIVE.y,
      "back at the port's pier (%d,%d)", world.player.cellX, world.player.cellY)
  end
  finish()
end
