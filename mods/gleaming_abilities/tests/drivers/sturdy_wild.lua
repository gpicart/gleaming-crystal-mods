-- Wild Geodude and Sturdy, through the real battle menu: a strong Surf at
-- full HP leaves a Sturdy Geodude on 1 HP (and a Rock Head one faints);
-- Fissure does not touch a Sturdy one.  Also counts the slots wild Geodude
-- roll when the battle starts (1/20 hidden, else half and half).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")

return function(game)
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[sturdy] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[sturdy] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")))
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader.mods.gleaming_abilities
  if not ok(entry and entry.state == "loaded", "the mod loaded") then return finish() end
  local ab = loader.exports.gleaming_abilities
  local data, save, world = game.data, game.save, game.world
  local function mk(sp, lv, moves)
    local m = Mon.new(data, sp, lv)
    Mon.stampOT(save, m)
    m.hp = m.maxHp
    m.abilitySlot = 1
    m.moves = {}
    for i, id in ipairs(moves) do m.moves[i] = { id = id, pp = 30 } end
    return m
  end
  world:warpToMapId("ROUTE_46", 8, 10, "down")
  U.wait(200)

  -- One wild battle: one turn through the menu with the first move.
  local function fight(moveId, slot, level)
    save.party = { mk("FERALIGATR", 50, { moveId }) }
    local wild = Mon.new(data, "GEODUDE", level or 5, { wild = true })
    wild.abilitySlot = slot
    if not world:startBattle({ wild = wild }) then return nil end
    local screen
    for _ = 1, 900 do
      local top = game.stack:top()
      if top and top.battle then screen = top break end
      U.wait(1)
    end
    if not screen then return nil end
    for f = 1, 2000 do
      if screen.phase == "menu" then break end
      if f % 40 == 0 then U.tap(game, "a") end
      U.wait(1)
    end
    local b = screen.battle
    local ability, full = ab.active(b, b.enemy), b.enemy.hp == b.enemy.maxHp
    local said = false
    local turn = b.turn
    for _ = 1, 3000 do
      if b.over or (b.turn ~= turn and screen.phase == "menu") then break end
      local phase = screen.phase
      U.tap(game, (phase == "menu" or phase == "moves") and "a" or "b")
      U.wait(2)
    end
    local r = { ability = ability, full = full, hp = b.enemy.hp, max = b.enemy.maxHp,
      over = b.over and true or false, slot = b.enemy.abilitySlot }
    if not b.over then b:endBattle("run") end
    for _ = 1, 900 do
      if game.stack:top() ~= screen then break end
      U.tap(game, "a")
      U.wait(5)
    end
    U.wait(60)
    return r
  end

  local r = fight("SURF", 2)
  ok(r and r.ability == "STURDY" and r.full, "forced Sturdy Geodude at full HP (%s)", r and r.ability or "?")
  ok(r and r.hp == 1 and not r.over, "Surf from Lv50 Feraligatr leaves it on 1 HP (%s/%s)", r and r.hp, r and r.max)

  r = fight("SURF", 1)
  ok(r and r.ability == "ROCK_HEAD" and r.hp == 0, "Rock Head Geodude faints to the same Surf (%s, %s HP)",
    r and r.ability or "?", r and r.hp)

  r = fight("FISSURE", 2, 20)
  ok(r and r.hp == r.max, "Fissure does nothing to a Sturdy Geodude (%s/%s)", r and r.hp, r and r.max)

  -- Natural rolls: no slot set, the mod rolls it at battle start.
  local counts, survived = {}, 0
  for i = 1, 12 do
    r = fight("SURF", nil)
    if r then
      counts[r.ability or "?"] = (counts[r.ability or "?"] or 0) + 1
      if r.ability == "STURDY" and r.hp == 1 then survived = survived + 1 end
      print(("[sturdy] wild %d: %s slot %s -> %s/%s HP"):format(i, tostring(r.ability), tostring(r.slot), r.hp, r.max))
    end
  end
  ok((counts.STURDY or 0) == survived, "every natural Sturdy Geodude survived (%d of %d)", survived, counts.STURDY or 0)
  local parts = {}
  for k, v in pairs(counts) do parts[#parts + 1] = k .. "=" .. v end
  print("[sturdy] rolls: " .. table.concat(parts, " "))
  finish()
end
