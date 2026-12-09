-- Gleaming Abilities PR 4 (wave 1) in the real game, with every mod of the
-- repository installed (Gleaming Moveset's own wraps of the same engine
-- functions included).
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_abilities/tests/drivers/numbers.lua
--
-- Checks: a wild battle against a much faster Electrode; Murkrow's
-- Prankster Leer goes first (turn order through the battle.turn_order
-- chain), and the turn ends without an error.  Then, on the same live
-- battle: Scyther's Technician hits half again as hard as its Swarm twin;
-- Geodude's Sturdy keeps 1 HP from a full-HP knockout and says so; a Rock
-- Head Geodude's Double-Edge has no recoil.
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")

return function(game)
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[numbers] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[numbers] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")))
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader.mods.gleaming_abilities
  if not ok(entry and entry.state == "loaded", "the mod loaded") then return finish() end
  local ab = loader.exports.gleaming_abilities
  local data, save, world = game.data, game.save, game.world
  local function mk(sp, lv, slot, moves)
    local m = Mon.new(data, sp, lv)
    Mon.stampOT(save, m)
    m.hp = m.maxHp
    m.abilitySlot = slot
    if moves then
      m.moves = {}
      for i, id in ipairs(moves) do m.moves[i] = { id = id, pp = 20 } end
    end
    return m
  end
  save.party = { mk("MURKROW", 20, 3, { "LEER" }), mk("GEODUDE", 30, 2) }
  ok(ab.active(nil, save.party[1]) == "PRANKSTER", "Murkrow: Prankster")
  world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(200)

  local wild = Mon.new(data, "ELECTRODE", 50, { wild = true })
  wild.moves = { { id = "TACKLE", pp = 35 } }
  ok(world:startBattle({ wild = wild }), "a wild battle starts")
  local screen
  for _ = 1, 900 do
    local top = game.stack:top()
    if top and top.battle then screen = top break end
    U.wait(1)
  end
  if not ok(screen ~= nil, "the battle screen is up") then return finish() end
  for f = 1, 2000 do
    if screen.phase == "menu" then break end
    if f % 40 == 0 then U.tap(game, "a") end
    U.wait(1)
  end
  local b = screen.battle
  ok(b:effectiveSpeed(b.enemy) > b:effectiveSpeed(b.player), "Electrode is faster (%d > %d)",
    b:effectiveSpeed(b.enemy), b:effectiveSpeed(b.player))

  -- One turn: A on FIGHT, A on Leer, B through the text.
  local turn = b.turn
  for _ = 1, 3000 do
    if b.turn ~= turn and screen.phase == "menu" then break end
    local phase = screen.phase
    U.tap(game, (phase == "menu" or phase == "moves") and "a" or "b")
    U.wait(2)
    if b.over then break end
  end
  ok(b.turn ~= turn, "the turn ended (turn %s)", tostring(b.turn))
  ok(b.firstMover == "player", "Prankster Leer went first (%s)", tostring(b.firstMover))
  ok((b.stages.enemy.defense or 0) == -1, "Electrode's Defense fell (%s)", tostring(b.stages.enemy.defense))

  -- Damage on the live battle, rolls fixed (no critical, top damage roll).
  local random = b.random
  b.random = function(n) return (n or 1) > 1 and n - 1 or 0 end
  local function hit(user, moveId)
    return (b:hitOnce(user, b.enemy, b:moveDef(moveId), { moveId = moveId, calculateOnly = true }))
  end
  local swarm, tech = mk("SCYTHER", 30, 1), mk("SCYTHER", 30, 2)
  local a, c = hit(swarm, "QUICK_ATTACK"), hit(tech, "QUICK_ATTACK")
  ok(c > a and math.abs(c - a * 1.5) <= math.max(2, a * 0.08), "Technician Quick Attack x1.5 (%d vs %d)", c, a)

  local geo = save.party[2]
  ok(ab.active(b, geo) == "STURDY", "Geodude: Sturdy")
  b:takeEvents()
  b:dealDamage(b.enemy, geo, 9999, {})
  local said = false
  for _, e in ipairs(b:takeEvents()) do
    if e.text and e.text:find("Sturdy!", 1, true) then said = true end
  end
  ok(geo.hp == 1 and said, "Sturdy: on 1 HP, and said (%d)", geo.hp)
  geo.hp = geo.maxHp

  local rock = mk("GEODUDE", 30, 1, { "DOUBLE_EDGE" })
  ok(ab.active(b, rock) == "ROCK_HEAD", "a Geodude with Rock Head")
  local enemyHp = b.enemy.hp
  b:useMove(rock, b.enemy, "DOUBLE_EDGE")
  b:takeEvents()
  ok(b.enemy.hp < enemyHp and rock.hp == rock.maxHp, "Rock Head: Double-Edge hit, no recoil (%d/%d)",
    rock.hp, rock.maxHp)
  b.enemy.hp = enemyHp
  b.random = random
  finish()
end
