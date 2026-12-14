-- Gleaming Party in the real game: the battle's forget list in the 3D
-- battle of Gmarc's Gen 2 Voxel Mod (another author's mod, unpacked from
-- its own Release, never committed here).
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> \
--     tools/driver.sh mods/gleaming_party/tests/drivers/moves3d.lua <voxel mod folder>
--
-- The voxel mod lays the battle's bottom on glass and cuts its white out:
-- the list was see-through, the cards and the 3D picture over it.  A
-- Cyndaquil that grows in a 3D battle learns its next move: the list is
-- drawn over the whole frame, A forgets the second move.  Shot in SHOT_DIR
-- (moves3d-1-forget.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Pipelines = require("src.render.Pipelines")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[moves3d] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[moves3d] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local voxel = loader and loader.mods and loader.mods.gmarcs_gen2_voxel_mod
  if not ok(voxel ~= nil and voxel.state == "loaded", "the voxel mod is installed (%s)",
    tostring(voxel and voxel.state)) then
    return finish()
  end
  local exports = loader.exports.gleaming_party
  if not ok(exports ~= nil and exports.installed(), "the mod is in place") then return finish() end
  local MovesScreen = require("mods.gleaming_party.src.MovesScreen")
  local world, data, save = game.world, game.data, game.save
  world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(100)
  Pipelines.setLevel("voxel", 1)
  U.wait(60)

  -- A Cyndaquil one point short of its next new move's level.
  local known = { "TACKLE", "LEER", "SMOKESCREEN", "QUICK_ATTACK" }
  local isKnown = {}
  for _, id in ipairs(known) do isKnown[id] = true end
  local at, newMove = 12, "EMBER"
  for _, entry in ipairs(data.pokemon.CYNDAQUIL.levelMoves or {}) do
    if entry.level > 5 and not isKnown[entry.move] then at, newMove = entry.level, entry.move break end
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
  ok(world:startBattle({ wild = foe }), "a wild battle starts")
  local screen
  for _ = 1, 600 do
    U.wait(1)
    local top = game.stack:top()
    if top and top.battle then screen = top break end
  end
  if not ok(screen ~= nil, "the battle opened") then return finish() end
  for _ = 1, 600 do
    if screen.phase == "menu" then break end
    U.tap(game, "a")
    U.wait(2)
  end
  ok(screen:bgMode() == "voxel", "the battle is in 3D (%s)", tostring(screen:bgMode()))
  screen:submit({ kind = "move", move = "TACKLE", index = 1 })
  local seen = false
  for frame = 1, 8000 do
    if game.stack:top() ~= screen then break end
    if screen.phase == "choose-forget" then
      seen = true
      -- The question prints first and the list takes no input till then.
      for _ = 1, 60 do
        if screen.forgetIndex == 2 then break end
        U.tap(game, "down")
        U.wait(5)
      end
      local before = MovesScreen.drawn3d
      U.wait(20)
      ok(MovesScreen.drawn3d > before, "the list is drawn over the 3D frame (%d frames)",
        MovesScreen.drawn3d - before)
      local view = exports.movesLast()
      ok(view and view.newMove and view.newMove.id == newMove, "the new move as a fifth row (%s)", newMove)
      ok(view and view.cursor == 2, "the cursor on the second move")
      U.shot(game, out .. "/moves3d-1-forget.png")
      U.tap(game, "a")
      U.wait(10)
      break
    end
    if frame % 8 == 0 then U.tap(game, "a") end
    U.wait(1)
  end
  ok(seen, "the forget list came up")
  for _ = 1, 3000 do
    if game.stack:top() ~= screen then break end
    U.tap(game, "a")
    U.wait(4)
  end
  ok(cynda.moves[2] and cynda.moves[2].id == newMove, "A: Leer forgotten, %s learned (%s)", newMove,
    tostring(cynda.moves[2] and cynda.moves[2].id))
  finish()
end
