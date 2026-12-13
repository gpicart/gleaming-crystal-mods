-- Gleaming Rivals PR 3 (docs/dev/rivals-plan.md): Kris in Elm's lab
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_ui gleaming_rivals" \
--     tools/driver.sh mods/gleaming_rivals/tests/drivers/lab.lua
--
-- NB_GENDER=female plays as the girl (Kris is then Chris).  LAB_LOSE=1
-- loses the battle (Elm heals); LAB_BALL=1..3 picks Cyndaquil, Totodile or
-- Chikorita (default 1).
-- A new game walks into Elm's lab: after Elm's "choose", Kris walks in and
-- stands at the table; the player picks, Kris takes the ball weak against
-- it and waits by the door; at the door, after the aide's Potion, Kris
-- battles (meeting 1's team), then gives the number and a Potion and
-- leaves; at home next door afterwards.
-- Shots in SHOT_DIR (lab-<n>-<what>.png).
local U = require("tests.drivers.util")
local Phone = require("src.core.gen2.Phone")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[lab] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[lab] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local n = 0
  local function shot(what)
    n = n + 1
    U.shot(game, ("%s/lab-%d-%s.png"):format(out, n, what))
  end

  local run = function()
    local wantGender = os.getenv("NB_GENDER")
    if wantGender then game.save.player = game.save.player or {} game.save.player.gender = wantGender end
    -- A girl named as Crystal's girl, so the shots don't read "CHRIS ... CHRIS".
    if wantGender == "female" then game.save.player.name = "KRIS" end
    local lose = os.getenv("LAB_LOSE") == "1"
    local ballIndex = tonumber(os.getenv("LAB_BALL") or "1") or 1
    U.wait(60)
    local ex = game.mods.exports.gleaming_rivals
    if not ok(ex and ex.Lab, "the lab scene is in") then return finish() end
    local Lab, Kris = ex.Lab, ex.Kris
    local world = game.world
    local events = world.events
    local who = Kris.who(game.save.player and game.save.player.gender)
    local ball = Lab.BALLS[ballIndex]
    local krisStarter = ex.KrisTeams.krisStarter(ball.species)
    local function krisNpc()
      for _, npc in ipairs(world.npcs or {}) do
        if npc.def and npc.def.gleamingRivals == Lab.TAG then return npc end
      end
      return nil
    end

    world:warpToMapId("NEW_BARK_TOWN", 6, 4, "up")
    U.wait(40)
    ok(events:get(Kris.FLAG_AWAY), "before the lab, Kris is not at home")
    world:warpToMapId("ELMS_LAB", 4, 11, "up")
    U.wait(30)
    ok(krisNpc() == nil or krisNpc().hidden, "Kris is not in the lab before Elm's intro")

    -- Elm's intro (yes to his errand); Kris walks in after "choose".
    local greeted = false
    for _ = 1, 600 do
      U.tap(game, "a")
      U.wait(6)
      local k = krisNpc()
      if not greeted and k and k.cellX == Lab.TABLE.x and k.cellY == Lab.TABLE.y and world:scriptRunning() then
        greeted = true
        U.wait(100)
        shot("walks-in")
      end
      if (world.mapScenes.ELMS_LAB or 0) == 1 and not world:scriptRunning() then break end
    end
    U.wait(20)
    local k = krisNpc()
    ok(events:get(Lab.FLAG_MET), "Kris walked in")
    ok(k and k.cellX == Lab.TABLE.x and k.cellY == Lab.TABLE.y, "%s waits at the table (%s,%s)", who.name,
      k and k.cellX, k and k.cellY)
    ok(k and k.def.sprite == who.sprite, "with %s's sprite", who.name)
    shot("waits")

    -- The player picks the ball at LAB_BALL: from (4,4) right to the ball.
    for _ = 1, ball.x - world.player.cellX do U.hold(game, "right", 10) U.wait(10) end
    U.tap(game, "up")
    U.wait(10)
    local mine = "EVENT_GOT_" .. ball.species .. "_FROM_ELM"
    local ids = require("src.core.gen2.FlagIds").events(game.data.gen2Constants)
    for _ = 1, 120 do
      U.tap(game, "a")
      U.wait(10)
      if events:get(ids[mine]) then break end
    end
    ok(events:get(ids[mine]), "the player took %s", ball.species)
    -- B says no to the nickname and runs the rest of the texts.
    local took, took2 = false, nil
    for _ = 1, 600 do
      U.tap(game, "b")
      U.wait(6)
      k = krisNpc()
      if not took and k and k.cellY == 4 then
        took = true
        U.wait(100)
        shot("takes")
      end
      if took and not took2 and k and k.cellX == Lab.WAIT.x and k.cellY == Lab.WAIT.y then took2 = true end
      if (world.mapScenes.ELMS_LAB or 0) == 5 and not world:scriptRunning() then break end
    end
    local krisBall = Lab.BALLS[Lab.ballFor(krisStarter)]
    ok(took, "%s walked to the %s ball", who.name, krisStarter)
    k = krisNpc()
    ok(k and k.cellX == Lab.WAIT.x and k.cellY == Lab.WAIT.y, "and waits by the door (%s,%s)",
      k and k.cellX, k and k.cellY)
    local ballLeft = 0
    for _, npc in ipairs(world.npcs or {}) do
      if npc.def and npc.def.sprite == "SPRITE_POKE_BALL" and not npc.hidden then ballLeft = ballLeft + 1 end
    end
    ok(ballLeft == 1, "one ball left on the table (%d)", ballLeft)
    ok(krisBall.x ~= ball.x, "not the player's")

    -- Strong or weak for the battle.
    local Mon = require("src.battle.gen2.Mon")
    if lose then
      game.save.party[1].hp = 1
    else
      local lead = Mon.new(game.data, "TYPHLOSION", 40, { moves = { { id = "FLAMETHROWER", pp = 15, maxPp = 15 } } })
      Mon.stampOT(game.save, lead)
      game.save.party = { lead }
    end
    local potions = (game.save.inventory and game.save.inventory.POTION) or 0

    -- Down the corridor to the door: the aide, then Kris.
    U.hold(game, "down", 10) U.wait(8)
    for _ = 1, 6 do
      if world.player.cellY >= 8 or world:scriptRunning() then break end
      U.hold(game, "down", 10) U.wait(8)
    end
    local challenged, inBattle = false, false
    for _ = 1, 900 do
      local top = game.stack:top()
      local battle = top and top.battle
      if battle and not inBattle then
        inBattle = true
        U.wait(120)
        shot("battle")
        local foe = battle.enemyParty and battle.enemyParty[1] or (battle.enemy and battle.enemy.mon)
        if foe then
          ok(foe.species == krisStarter, "Kris fights with %s (%s)", krisStarter, tostring(foe.species))
          ok(foe.level == 5, "at 5 (%s)", tostring(foe.level))
        end
      end
      k = krisNpc()
      if not challenged and not inBattle and k and k.cellY == 8 and world:scriptRunning() then
        challenged = true
        U.wait(100)
        shot("challenge")
      end
      U.tap(game, "a")
      U.wait(6)
      if events:get(Lab.FLAG_DONE) and not world:scriptRunning() and game.stack:top() == game.overworld then break end
      if inBattle and Phone.hasContact(game.save, Kris.PHONE_INDEX) and not ex.shotNumber then
        ex.shotNumber = true
        U.wait(60)
        shot("number")
      end
    end
    ok(challenged, "Kris stopped the player at the door")
    ok(inBattle, "and they battled")
    ok(events:get(Lab.FLAG_DONE), "the lab is done")
    ok(Phone.hasContact(game.save, Kris.PHONE_INDEX), "the number is registered")
    local now = (game.save.inventory and game.save.inventory.POTION) or 0
    ok(now == potions + 2, "two Potions: the aide's and Kris's (%d -> %d)", potions, now)
    k = krisNpc()
    ok(k == nil or k.hidden, "Kris left")
    if lose then
      local p = game.save.party[1]
      ok(p and p.hp == p.maxHp, "lost: Elm healed the party (%s/%s)", p and p.hp, p and p.maxHp)
      ok(world.map.id == "ELMS_LAB", "and the player is still in the lab")
    end
    print(("[lab] after: map %s player (%s,%s)"):format(world.map.id, world.player.cellX, world.player.cellY))
    shot("after")

    -- At home next door.
    world:warpToMapId("NEW_BARK_TOWN", 13, 6, "down")
    U.wait(40)
    world:warpToMapId("PLAYERS_NEIGHBORS_HOUSE", 5, 5, "up")
    U.wait(60)
    ok(not events:get(Kris.FLAG_AWAY), "Kris is at home now")
    local home = false
    for _, npc in ipairs(world.npcs or {}) do
      if npc.def and npc.def.gleamingAgenda and not npc.hidden then home = true end
    end
    ok(home, "standing by the stools")
    ok(ex.krisState() == 1, "with the first line (%d)", ex.krisState())
    finish()
  end
  local okRun, err = xpcall(run, debug.traceback)
  if not okRun then
    print("[lab] FAIL error: " .. tostring(err))
    love.event.quit(1)
  end
end
