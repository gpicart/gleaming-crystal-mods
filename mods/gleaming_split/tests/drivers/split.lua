-- Gleaming Split in the real game (plan, PR 6): Crystal from the player's
-- own ROM, the mod loaded by gen1recomp's loader, a real wild battle.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_split/tests/drivers/split.lua [<voxel mod>]
--
-- Checks: the mod loaded and its exports answer; the battle's own damage
-- call (hitOnce, calculateOnly) uses Attack for Crunch and Special Attack
-- for Shadow Ball; Counter answers a Crunch on the real battle; the AI's
-- view counts Crunch as physical.  Screenshots of the move box with the
-- cursor on a physical, a special and a status move (move-*.png in
-- SHOT_DIR), the last one with SPLIT's mark gone on a disabled move.
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[split] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[split] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_split
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.error and (": " .. tostring(entry.error)) or "")
  local exports = loader and loader.exports and loader.exports.gleaming_split
  ok(exports and exports.enabled and exports.enabled() == true, "SPLIT is on by default")
  if not exports then return finish() end
  local voxel = loader.mods.gmarcs_gen2_voxel_mod
  print("[split] voxel mod: " .. tostring(voxel and voxel.state))

  local world, data = game.world, game.data
  ok(world and world.map, "the Crystal world booted")
  local types = data.type_chart.types
  ok(exports.categoryOf("CRUNCH", data.moves.CRUNCH.type, types) == "physical", "Crunch is physical")
  ok(exports.categoryOf("SHADOW_BALL", data.moves.SHADOW_BALL.type, types) == "special", "Shadow Ball is special")
  ok(data.moves.CRUNCH.type == "DARK" and data.moves.SHADOW_BALL.type == "GHOST",
    "the ROM's types are the table's (%s, %s)", tostring(data.moves.CRUNCH.type), tostring(data.moves.SHADOW_BALL.type))

  local lead = Mon.new(data, "SNEASEL", 50)
  lead.moves = {
    { id = "CRUNCH", pp = 15, maxPp = 15 },
    { id = "SHADOW_BALL", pp = 15, maxPp = 15 },
    { id = "LEER", pp = 30, maxPp = 30 },
    { id = "COUNTER", pp = 20, maxPp = 20 },
  }
  game.save.party = { lead }
  local wild = Mon.new(data, "RHYDON", 50, { wild = true })
  ok(world:startBattle({ wild = wild }), "a wild battle starts")
  local screen
  for _ = 1, 600 do
    U.wait(1)
    local top = game.stack:top()
    if top and top.battle then screen = top break end
  end
  if not ok(screen ~= nil, "the battle screen is up") then return finish() end
  for _ = 1, 900 do
    if screen.phase == "menu" then break end
    U.tap(game, "a")
    U.wait(2)
  end
  ok(screen.phase == "menu", "reached the battle menu")
  local battle = screen.battle

  -- The battle's own damage call, lopsided stats: Attack 250, Sp. Atk 10.
  local player, enemy = battle.player, battle.enemy
  player.stats.attack, player.stats.specialAttack = 250, 10
  local function hit(id)
    local damage, info = battle:hitOnce(player, enemy, data.moves[id], { calculateOnly = true, moveId = id })
    return damage, info
  end
  local dCrunch, iCrunch = hit("CRUNCH")
  local dBall, iBall = hit("SHADOW_BALL")
  ok(iCrunch and iCrunch.physical == true, "Crunch hits as physical in the battle (%s)", tostring(dCrunch))
  ok(iBall and iBall.physical == false, "Shadow Ball hits as special in the battle (%s)", tostring(dBall))
  ok((dCrunch or 0) > (dBall or 0) * 3, "Attack 250 beats Special Attack 10: %s vs %s", tostring(dCrunch),
    tostring(dBall))

  -- The move box, cursor on each move.
  U.tap(game, "a")
  for _ = 1, 60 do
    if screen.phase == "moves" then break end
    U.wait(1)
  end
  ok(screen.phase == "moves", "the move list is open")
  U.wait(20)
  for i, name in ipairs({ "physical", "special", "status" }) do
    for _ = 1, 10 do
      if screen.moveIndex == i then break end
      U.tap(game, "down")
      U.wait(4)
    end
    U.wait(10)
    ok(screen.moveIndex == i, "cursor on move %d", i)
    ok(U.shot(game, out .. "/move-" .. i .. "-" .. name .. ".png"), "shot move-%d-%s.png", i, name)
  end
  U.tap(game, "b")
  U.wait(20)

  -- Counter on the real battle: the wild Rhydon's Crunch is answered.
  local enemyState = battle:volatile(enemy)
  enemyState.lastMove = "CRUNCH"
  battle.turn, battle.moveRuleFirstSide = (battle.turn or 0) + 1, "enemy"
  local hpBefore = enemy.hp
  battle:dealDamage(enemy, player, 20, { move = data.moves.CRUNCH, moveId = "CRUNCH", kind = "special" })
  ok(battle:volatile(player).tookKind == "physical", "Crunch's hit is recorded as physical")
  battle:useMove(player, enemy, "COUNTER")
  ok(hpBefore - enemy.hp == 40, "Counter returns Crunch at double: %d", hpBefore - enemy.hp)

  -- What the AI reads.
  local playerState = battle:volatile(player)
  playerState.usedMoves = { "CRUNCH" }
  playerState.lastMove = "CRUNCH"
  local st = battle:smartAiState()
  ok(st.playerPhysicalMoves == 1 and (st.playerSpecialMoves or 0) == 0, "the AI counts Crunch as physical")

  finish()
end
