-- Gleaming Battle PR 4 in the real game: the level-up box as a card.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_battle/tests/drivers/levelup.lua <voxel mod folder>
--
-- Checks, in 3D and on the flat screen: a Cyndaquil one point short of its
-- next level beats a foe; after "grew to level" the card shows each stat as
-- it was with its gain, A turns it to the new stats, A again closes it.
-- BATTLE HUD CRYSTAL gives Crystal's box back.  Shots in SHOT_DIR
-- (levelup-<n>-<what>.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[levelup] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[levelup] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local exports = loader and loader.exports and loader.exports.gleaming_battle
  if not ok(exports ~= nil, "the mod loaded") then return finish() end
  ok(exports.levelUpInstalled == true, "the level-up card is in place")
  local world, data, save = game.world, game.data, game.save
  if not ok(world and world.map and data, "the Crystal world booted") then return finish() end
  local Pipelines = require("src.render.Pipelines")
  local voxel = loader.mods and loader.mods.gmarcs_gen2_voxel_mod
  local has3d = voxel ~= nil and voxel.state == "loaded"
  local function setHud(value)
    loader.modOptions.gleaming_battle = loader.modOptions.gleaming_battle or {}
    loader.modOptions.gleaming_battle.hud = value
  end

  local n = 0
  local function shoot(name)
    n = n + 1
    U.wait(10)
    U.shot(game, ("%s/levelup-%d-%s.png"):format(out, n, name))
  end

  world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(200)

  -- One battle to the stats box; `look` "gleaming" or "crystal".
  local function run(where, look)
    setHud(look)
    local cynda = Mon.new(data, "CYNDAQUIL", 14)
    Mon.stampOT(save, cynda)
    local growth = Mon.growthFor(data, data.pokemon.CYNDAQUIL.growthRate)
    cynda.experience = Mon.experienceForLevel(growth, 15) - 1
    cynda.hp = cynda.maxHp
    cynda.moves = { { id = "TACKLE", pp = 35, maxPp = 35 } }
    save.party = { cynda }
    local foe = Mon.new(data, "PIDGEY", 7, { wild = true })
    foe.hp = 1
    ok(world:startBattle({ wild = foe }), "%s: a wild battle starts", where)
    local screen
    for _ = 1, 900 do
      U.wait(1)
      local top = game.stack:top()
      if top and top.battle then screen = top break end
    end
    if not ok(screen ~= nil, "%s: the battle opened", where) then return end
    for _ = 1, 1500 do
      if screen.phase == "menu" then break end
      U.tap(game, "a")
      U.wait(2)
    end
    U.wait(30)
    screen:submit({ kind = "move", move = "TACKLE", index = 1 })
    local seen = false
    for frame = 1, 8000 do
      if game.stack:top() ~= screen then break end
      if screen.phase == "stats-box" then seen = true break end
      if frame % 8 == 0 then U.tap(game, "a") end
      U.wait(1)
    end
    if ok(seen, "%s: the stats box came up", where) then
      local before = exports.levelUpDrawn()
      shoot(where .. "-" .. look .. "-gains")
      local box = exports.levelUpBox(screen)
      if look == "gleaming" then
        ok(exports.levelUpDrawn() > before, "%s: the card is drawn", where)
        ok(box and box.page == "diff", "%s: the first page has the gains", where)
        local gained = 0
        for _, row in ipairs(box and box.rows or {}) do gained = gained + row.gain end
        ok(gained > 0, "%s: it gained %d points over the six stats", where, gained)
        U.tap(game, "a")
        U.wait(10)
        ok(screen.phase == "stats-box" and box.page == "totals", "%s: A turns to the new stats", where)
        shoot(where .. "-totals")
        U.tap(game, "a")
        U.wait(10)
        ok(screen.phase ~= "stats-box", "%s: A again closes it", where)
      else
        ok(exports.levelUpDrawn() == before, "%s: CRYSTAL keeps Crystal's box", where)
        U.tap(game, "a")
        U.wait(10)
        ok(screen.phase ~= "stats-box", "%s: one press closes Crystal's box", where)
      end
    end
    for _ = 1, 3000 do
      if game.stack:top() ~= screen then break end
      U.tap(game, "a")
      U.wait(4)
    end
    U.wait(30)
  end

  if has3d then
    Pipelines.setLevel("voxel", 1)
    U.wait(60)
    run("3d", "gleaming")
    Pipelines.setLevel("voxel", 0)
    U.wait(30)
  end
  run("flat", "gleaming")
  run("flat", "crystal")
  setHud("gleaming")
  finish()
end
