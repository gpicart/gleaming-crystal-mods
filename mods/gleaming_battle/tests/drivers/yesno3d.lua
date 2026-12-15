-- Gleaming Battle in the real game: the battle's YES/NO questions in the 3D
-- battle of Gmarc's Gen 2 Voxel Mod (another author's mod, unpacked from its
-- own Release, never committed here).
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> \
--     tools/driver.sh mods/gleaming_battle/tests/drivers/yesno3d.lua <voxel mod folder>
--
-- Crystal draws YES/NO in the battle's bottom, at the right above the
-- message, where this mod's player card sits in 3D: the card hid it.  A
-- Cyndaquil with four moves grows and asks "Delete an older move?" (NO),
-- then "Stop learning ...?" (YES); a caught Pokemon asks for a nickname
-- (NO).  Each question: the YES/NO is drawn over the cards.  Shots in
-- SHOT_DIR (yesno3d-<n>-<what>.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Pipelines = require("src.render.Pipelines")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[yesno3d] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[yesno3d] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local voxel = loader and loader.mods and loader.mods.gmarcs_gen2_voxel_mod
  if not ok(voxel ~= nil and voxel.state == "loaded", "the voxel mod is installed (%s)",
    tostring(voxel and voxel.state)) then
    return finish()
  end
  local exports = loader.exports.gleaming_battle
  if not ok(exports ~= nil, "the mod loaded") then return finish() end
  local Hud3d = require("mods.gleaming_battle.src.Hud3d")
  local world, data, save = game.world, game.data, game.save
  world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(100)
  Pipelines.setLevel("voxel", 1)
  U.wait(60)

  local n = 0
  local function shoot(name)
    n = n + 1
    U.shot(game, ("%s/yesno3d-%d-%s.png"):format(out, n, name))
  end

  -- Waits on `screen` for `phase` with its YES/NO up (A taps the messages
  -- before it and the question's own text); answers whether it came.
  local function reach(screen, phase)
    for frame = 1, 8000 do
      if game.stack:top() ~= screen then return false end
      if screen.phase == phase and (screen.messageTimer or 0) <= 0 then
        U.wait(20)
        return true
      end
      if frame % 400 == 0 then
        print(("[yesno3d] waiting for %s: %s, timer %s"):format(phase, tostring(screen.phase),
          tostring(screen.messageTimer)))
      end
      -- The question holds its text till A (or B) and only then shows YES/NO.
      if frame % 8 == 0 then U.tap(game, "a") end
      U.wait(1)
    end
    return false
  end
  local function asked(what)
    local before = Hud3d.yesNoDrawn or 0
    U.wait(10)
    return ok((Hud3d.yesNoDrawn or 0) > before, "%s: YES/NO drawn over the cards (%d frames)", what,
      (Hud3d.yesNoDrawn or 0) - before)
  end
  local function battle(wild)
    ok(world:startBattle({ wild = wild }), "a wild battle starts")
    local screen
    for _ = 1, 600 do
      U.wait(1)
      local top = game.stack:top()
      if top and top.battle then screen = top break end
    end
    if not screen then return nil end
    for _ = 1, 600 do
      if screen.phase == "menu" then break end
      U.tap(game, "a")
      U.wait(2)
    end
    ok(screen:bgMode() == "voxel", "the battle is in 3D (%s)", tostring(screen:bgMode()))
    return screen
  end
  local function leave(screen)
    for _ = 1, 3000 do
      if game.stack:top() ~= screen then return end
      U.tap(game, "b")
      U.wait(4)
    end
  end

  -- 1. Learning: a Cyndaquil one point short of its next new move's level.
  local known = { "TACKLE", "LEER", "SMOKESCREEN", "QUICK_ATTACK" }
  local isKnown = {}
  for _, id in ipairs(known) do isKnown[id] = true end
  local at = 12
  for _, entry in ipairs(data.pokemon.CYNDAQUIL.levelMoves or {}) do
    if entry.level > 5 and not isKnown[entry.move] then at = entry.level break end
  end
  local cynda = Mon.new(data, "CYNDAQUIL", at - 1)
  Mon.stampOT(save, cynda)
  cynda.hp = cynda.maxHp
  cynda.moves = {}
  for i, id in ipairs(known) do
    cynda.moves[i] = { id = id, pp = data.moves[id].pp, maxPp = data.moves[id].pp }
  end
  local growth = Mon.growthFor(data, data.pokemon.CYNDAQUIL.growthRate)
  cynda.experience = Mon.experienceForLevel(growth, at) - 1
  save.party = { cynda }
  local foe = Mon.new(data, "RATTATA", 5, { wild = true })
  foe.hp = 1
  local screen = battle(foe)
  if not ok(screen ~= nil, "the battle opened") then return finish() end
  screen:submit({ kind = "move", move = "TACKLE", index = 1 })
  if ok(reach(screen, "ask-forget"), "\"Delete an older move?\" came up") then
    asked("delete a move")
    shoot("borrar")
    U.tap(game, "b")
    U.wait(10)
  end
  if ok(reach(screen, "stop-learning"), "\"Stop learning?\" came up") then
    asked("stop learning")
    U.tap(game, "down")
    U.wait(10)
    shoot("dejar-de-aprender")
    U.tap(game, "up")
    U.wait(10)
    U.tap(game, "a")
    U.wait(10)
  end
  leave(screen)
  U.wait(60)

  -- 2. A catch: the nickname question.
  local pidgey = Mon.new(data, "PIDGEY", 4, { wild = true })
  pidgey.hp = 1
  local Bag = require("src.inventory.Bag")
  pcall(Bag.add, save, "MASTER_BALL", 1, data)
  screen = battle(pidgey)
  if screen then
    local okUse = pcall(screen.useItem, screen, "MASTER_BALL")
    if ok(okUse and reach(screen, "ask-nickname"), "\"Give a nickname?\" came up") then
      asked("nickname")
      shoot("apodo")
      U.tap(game, "b")
    end
    leave(screen)
  end
  finish()
end
