-- Gleaming Records PR 1 in the real game: Crystal from the player's own
-- ROM, the mod loaded by gen1recomp's loader.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_records" \
--     tools/driver.sh mods/gleaming_records/tests/drivers/counters.lua
--
-- Checks, each against Crystal's own battles and walking: a shiny wild
-- Rattata knocked out counts one wild knock-out and one shiny met; a wild
-- Sentret caught with a Master Ball counts one catch and no knock-out; a
-- trainer battle won counts one trainer win; each cell walked on Route 29
-- counts one step.  No screen changes in this pull request, so no shots.
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")

return function(game)
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[records] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[records] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")))
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_records
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.error and (": " .. tostring(entry.error)) or "")
  local ex = loader.exports and loader.exports.gleaming_records
  local world, data, save = game.world, game.data, game.save
  if not ok(ex ~= nil and world and data and save, "the Crystal world booted with the exports") then
    return finish()
  end

  local lead = Mon.new(data, "TYPHLOSION", 100, { dvs = { attack = 15, defense = 15, speed = 15, special = 15 } })
  Mon.stampOT(save, lead)
  lead.moves = { { id = "FLAMETHROWER", pp = 15, maxPp = 15 } }
  lead.hp = lead.maxHp
  save.party = { lead }
  save.inventory = save.inventory or {}
  save.inventory.MASTER_BALL = 5
  world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(120)
  local overworld = game.stack:top()

  local function screenUp()
    for _ = 1, 600 do
      U.wait(1)
      local top = game.stack:top()
      if top and top.battle then return top end
    end
    return nil
  end
  local function toMenu(screen)
    for _ = 1, 900 do
      if screen.phase == "menu" then return true end
      U.tap(game, "a")
      U.wait(2)
    end
    return false
  end
  -- Flamethrower until the battle is over, every line tapped through.
  local function fightOut(screen)
    for _ = 1, 12 do
      if game.stack:top() ~= screen then break end
      if toMenu(screen) then
        lead.moves[1].pp = 15
        screen:submit({ kind = "move", move = "FLAMETHROWER", index = 1 })
      end
      for _ = 1, 600 do
        if game.stack:top() ~= screen or screen.phase == "menu" then break end
        U.tap(game, "a")
        U.wait(3)
      end
    end
    for _ = 1, 300 do
      if game.stack:top() == overworld then break end
      U.tap(game, "b")
      U.wait(4)
    end
    U.wait(30)
  end
  local function counts()
    return ex.get("wildKOs"), ex.get("trainerWins"), ex.get("caught"), ex.get("shiniesMet")
  end

  -- A shiny wild Rattata, knocked out.
  local ko0, tw0, c0, sh0 = counts()
  local shinyDvs = { attack = 10, defense = 10, speed = 10, special = 10 }
  local rattata = Mon.new(data, "RATTATA", 5, { wild = true, dvs = shinyDvs })
  rattata.shiny = true
  ok(world:startBattle({ wild = rattata }), "a shiny wild Rattata battle starts")
  local screen = screenUp()
  if ok(screen ~= nil, "the battle screen is up") then fightOut(screen) end
  local ko, tw, c, sh = counts()
  ok(ko == ko0 + 1, "one wild knock-out (%d -> %d)", ko0, ko)
  ok(sh == sh0 + 1, "one shiny met (%d -> %d)", sh0, sh)
  ok(tw == tw0 and c == c0, "no trainer win, no catch")

  -- A wild Sentret, caught.
  local sentret = Mon.new(data, "SENTRET", 5, { wild = true })
  ok(world:startBattle({ wild = sentret }), "a wild Sentret battle starts")
  screen = screenUp()
  if ok(screen ~= nil and toMenu(screen), "the Sentret battle's menu") then
    U.wait(30)
    screen:useItem("MASTER_BALL")
    for _ = 1, 1500 do
      if game.stack:top() == overworld then break end
      U.tap(game, "b")
      U.wait(4)
    end
    U.wait(30)
  end
  local ko2, _, c2 = counts()
  ok(c2 == c + 1, "one catch (%d -> %d)", c, c2)
  ok(ko2 == ko, "a catch is no knock-out (%d)", ko2)

  -- A trainer battle, won.
  local trainer = {
    class = 1, classId = "YOUNGSTER", memberId = "JOEY",
    name = "YOUNGSTER JOEY", trainerName = "JOEY", className = "YOUNGSTER",
    party = { Mon.new(data, "RATTATA", 4) },
    baseMoney = 12,
  }
  ok(world:startBattle({ trainer = trainer }), "a trainer battle starts")
  screen = screenUp()
  if ok(screen ~= nil, "the trainer battle screen is up") then fightOut(screen) end
  local _, tw3 = counts()
  ok(tw3 == tw + 1, "one trainer win (%d -> %d)", tw, tw3)

  -- Steps west on Route 29: the counter grows by the cells the player
  -- actually moved (a held button can carry one step more than asked).
  local function cellX()
    local p = world.player
    return p and p.cellX or 0
  end
  local steps0, x0 = ex.get("steps"), cellX()
  for _ = 1, 5 do
    U.hold(game, "left", 18)
    U.wait(4)
  end
  U.wait(30)
  local steps, moved = ex.get("steps"), math.abs(cellX() - x0)
  ok(moved >= 5, "the player walked at least five cells (%d)", moved)
  ok(steps - steps0 == moved, "each cell walked counts one (%d -> %d, %d cells)", steps0, steps, moved)

  for _, row in ipairs(ex.rows()) do print(("[records] row %-10s %s"):format(row.label, row.value)) end
  finish()
end
