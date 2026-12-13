-- Gleaming Frontier PR 1 in the real game: the BP shop.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_frontier/tests/drivers/shop.lua
--   (DRIVER_MODS="gleaming_frontier" for Crystal's look,
--    DRIVER_MODS="gleaming_ui gleaming_menus gleaming_frontier" for Gleaming's)
--
-- Checks: the clerk stands in the Battle Tower's lobby; talking shows the
-- points and the shelves' menu; a shelf opens Crystal's buy list paid in
-- points; a row bought is in the bag and its points are gone; too few
-- points is refused; B brings the menu back and CANCEL ends the talk.
local U = require("tests.drivers.util")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local tag = os.getenv("SHOT_TAG") or ""
  os.execute(("mkdir -p %q"):format(out))
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[shop] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[shop] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local function shot(name) U.still(game, ("%s/%s%s.png"):format(out, tag, name)) end

  U.wait(60)
  if not game.save then U.newGame(game) U.wait(60) end
  local loader = game.mods
  local ex = loader and loader.exports and loader.exports.gleaming_frontier
  if not ok(ex ~= nil and game.save ~= nil, "the mod and a save are there") then return finish() end
  local world, save = game.world, game.save
  local C = ex.Clerk

  local function settle()
    U.wait(40)
    for _ = 1, 600 do
      if not game.stack:top() and world:acceptsMenuInput() then break end
      U.tap(game, "b")
      U.wait(2)
    end
    U.wait(30)
  end

  ex.set(120)
  ok(ex.count() == 120, "the count is set: %d", ex.count())
  world:warpToMapId(C.MAP, C.NPC.x, C.NPC.y + 1, "up")
  settle()
  local clerk
  for _, n in ipairs(world.npcs or {}) do
    if n.def and n.def.gleamingFrontier == "clerk" then clerk = n end
  end
  ok(clerk ~= nil and clerk.cellX == C.NPC.x and clerk.cellY == C.NPC.y, "the clerk stands in the lobby")
  shot("1-lobby")

  local pl = world.player
  pl.facing = "up"
  U.wait(4)
  U.tap(game, "a")
  local menu
  for _ = 1, 300 do
    U.wait(3)
    local top = game.stack:top()
    if top and top.header and top.items then menu = top break end
    U.tap(game, "a")
  end
  if not ok(menu ~= nil, "the shelves' menu opens") then return finish() end
  U.wait(30)
  shot("2-menu")

  -- TRAINING.
  U.tap(game, "a")
  local mart
  for _ = 1, 100 do
    U.wait(2)
    local top = game.stack:top()
    if top and top.gleamingBP then mart = top break end
  end
  if not ok(mart ~= nil and mart.phase == "buy", "TRAINING opens the buy list") then return finish() end
  U.wait(30)
  shot("3-training")
  ok(mart.entries[1] and mart.entries[1].id == "RARE_CANDY" and mart.entries[1].price == 16,
    "RARE CANDY first, 16 BP")
  local candy0 = save.inventory and save.inventory.RARE_CANDY or 0
  U.tap(game, "a") U.wait(10)
  U.tap(game, "up") U.wait(4) U.tap(game, "up") U.wait(10)
  shot("4-quantity")
  ok(mart.qty == 3, "three picked: %s", tostring(mart.qty))
  U.tap(game, "a")
  for _ = 1, 60 do U.wait(3) if mart.confirm then break end end
  for _ = 1, 60 do U.wait(5) if mart:yesNoVisible() then break end end
  U.wait(10)
  shot("5-confirm")
  U.tap(game, "a")
  for _ = 1, 120 do U.wait(3) if mart.message then break end end
  U.wait(60)
  local candy = save.inventory and save.inventory.RARE_CANDY or 0
  ok(candy == candy0 + 3 and ex.count() == 120 - 48, "bought: %d candies, %d BP left", candy, ex.count())
  shot("6-thanks")
  for _ = 1, 60 do if mart.phase == "buy" and not mart.message then break end U.tap(game, "a") U.wait(10) end
  U.wait(10)

  -- Too few points.
  ex.set(10)
  U.tap(game, "a") U.wait(10) U.tap(game, "a")
  for _ = 1, 120 do U.wait(3) if mart.confirm then break end end
  for _ = 1, 30 do
    U.wait(10)
    if mart.confirm and mart.confirm.page >= #mart.confirm.pages and mart:yesNoVisible() then break end
    if mart.confirm and mart.confirm.page < #mart.confirm.pages then U.tap(game, "a") end
  end
  U.tap(game, "a")
  local said
  for _ = 1, 120 do U.wait(3) if mart.message then said = mart.message break end end
  local flat = said and said.pages and said.pages[1] and table.concat(said.pages[1], " ") or ""
  ok(flat:find("enough BP", 1, true) ~= nil and ex.count() == 10, "too few points: %s", flat)
  for _ = 1, 60 do if not mart.message then break end U.tap(game, "a") U.wait(10) end
  ex.set(120)

  -- B: the menu again.
  U.tap(game, "b")
  menu = nil
  for _ = 1, 200 do
    U.wait(3)
    local top = game.stack:top()
    if top and top.header and top.items then menu = top break end
    U.tap(game, "a")
  end
  ok(menu ~= nil, "B brings the menu back")
  U.wait(20)
  shot("7-again")

  -- TMs.
  U.tap(game, "down") U.wait(4) U.tap(game, "down") U.wait(4) U.tap(game, "a")
  mart = nil
  for _ = 1, 100 do U.wait(2) local top = game.stack:top() if top and top.gleamingBP then mart = top break end end
  ok(mart ~= nil and #mart.entries >= 30, "TMs: %d rows", mart and #mart.entries or 0)
  U.wait(30)
  shot("8-tms")
  U.tap(game, "b")
  for _ = 1, 200 do
    U.wait(3)
    local top = game.stack:top()
    if top and top.header and top.items then break end
    U.tap(game, "a")
  end
  -- EVOLUTION.
  U.tap(game, "down") U.wait(4) U.tap(game, "a")
  mart = nil
  for _ = 1, 100 do U.wait(2) local top = game.stack:top() if top and top.gleamingBP then mart = top break end end
  ok(mart ~= nil and mart.entries[1] and mart.entries[1].id == "FIRE_STONE", "EVOLUTION: stones first")
  U.wait(30)
  shot("9-evolution")
  U.tap(game, "b")
  for _ = 1, 200 do
    U.wait(3)
    local top = game.stack:top()
    if top and top.header and top.items then break end
    U.tap(game, "a")
  end
  U.tap(game, "b")
  settle()
  ok(world:acceptsMenuInput(), "CANCEL ends the talk")
  finish()
end
