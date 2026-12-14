-- Gleaming Menus PR 7 in the real game: the debug menu's Menus tab, with
-- gleaming_debug installed beside the mod.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_debug gleaming_ui gleaming_menus" \
--     tools/driver.sh mods/gleaming_menus/tests/drivers/debug.lua
--
-- The tab is registered with its rows; each row's action runs and opens
-- its screen in this mod's look (the bag, the mart, OPTIONS, the save
-- screen, the title menu, the naming screen, the mail's keys), which B or the stand-in callbacks close.  Shots
-- in SHOT_DIR (menus-debug-<n>-<name>.png).
local U = require("tests.drivers.util")

return function(game)
  -- Gleaming Debug is for Crystal only: on Gold and Silver there is nothing to
  -- check (GLEAMING_DRIVER_VERSION: tools/driver.sh).
  if (os.getenv("GLEAMING_DRIVER_VERSION") or "crystal") ~= "crystal" then
    print("[menus-debug] SKIP Gleaming Debug is for Crystal only")
    love.event.quit(0)
    return
  end
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[menus-debug] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[menus-debug] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in "
      .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local n = 0
  local function shot(name)
    n = n + 1
    U.wait(20)
    U.shot(game, ("%s/menus-debug-%d-%s.png"):format(out, n, name))
  end

  U.wait(60)
  local loader = game.mods
  local Debug = loader.exports.gleaming_debug and loader.exports.gleaming_debug.Debug
  local page = Debug and Debug.pages and Debug.pages.gleaming_menus
  if not ok(page ~= nil, "the Menus tab is registered") then return finish() end
  local said
  local ctx = { game = game, say = function(t) said = t end, touch = function() end }
  local rows = page.rows(ctx)
  local labels = {}
  for i, r in ipairs(rows) do labels[i] = r.label end
  ok(table.concat(labels, ",")
    == "Sample bag,Bag,Bag view,Every item,Mix the bag,Mart,TM Corner,Options,Save screen,Title menu,"
      .. "Nickname,Box name,Mail keys,Item PC,Bank of Mom,Elevator",
    "its rows (%s)", table.concat(labels, ","))
  local byLabel = {}
  for _, r in ipairs(rows) do byLabel[r.label] = r end
  local menus = loader.exports.gleaming_menus
  ok(Debug.warp(game, "ROUTE_29"), "warped to Route 29")
  U.wait(120)
  local overworld = game.stack:top()
  local function closeAll()
    for _ = 1, 30 do
      if game.stack:top() == overworld then return true end
      U.tap(game, "b") U.wait(15)
    end
    return false
  end

  byLabel["Sample bag"].action(ctx)
  ok(said and said:match("^%d+ items added") and tonumber(said:match("^(%d+)")) >= 20, "Sample bag: %s", tostring(said))
  byLabel["Every item"].action(ctx)
  ok(said and tonumber(said:match("^(%d+)") or 0) > 20, "Every item: more than Crystal's 20 kinds (%s)", tostring(said))
  local first = game.save.bagOrder[1]
  byLabel["Mix the bag"].action(ctx)
  ok(game.save.bagOrder[1] ~= first, "Mix the bag turns the order round")
  local before = menus.bagsDrawn()
  byLabel.Bag.action(ctx)
  U.wait(30)
  ok(menus.bagsDrawn() > before, "Bag: the cards")
  shot("bag")
  local view = menus.bagView()
  byLabel["Bag view"].action(ctx)
  U.wait(10)
  ok(menus.bagView() ~= view, "Bag view switches (%s -> %s)", tostring(view), tostring(menus.bagView()))
  shot("bag-other-view")
  byLabel["Bag view"].action(ctx)
  ok(closeAll(), "B closes the bag")

  before = menus.martsDrawn()
  byLabel.Mart.action(ctx)
  U.wait(60)
  U.tap(game, "a") U.wait(40)
  ok(menus.martsDrawn() > before, "Mart: the buy list as cards")
  shot("mart")
  ok(closeAll(), "the mart closes")
  byLabel["TM Corner"].action(ctx)
  U.wait(60)
  U.tap(game, "a") U.wait(40)
  shot("tm-corner")
  ok(closeAll(), "the TM Corner closes")

  before = menus.optionsDrawn()
  byLabel.Options.action(ctx)
  U.wait(30)
  ok(menus.optionsDrawn() > before, "Options: Gleaming's list")
  shot("options")
  ok(closeAll(), "B leaves OPTIONS")

  before = menus.fileCardsDrawn().save
  byLabel["Save screen"].action(ctx)
  U.wait(60)
  ok(menus.fileCardsDrawn().save > before, "Save screen: the file card")
  shot("save")
  U.tap(game, "b")
  for _ = 1, 20 do
    if game.stack:top() == overworld then break end
    U.wait(10)
  end
  ok(game.stack:top() == overworld, "B Cancel closes it")

  before = menus.fileCardsDrawn().title
  byLabel["Title menu"].action(ctx)
  U.wait(40)
  ok(menus.fileCardsDrawn().title > before, "Title menu: the card")
  shot("title")
  U.tap(game, "a") U.wait(20)
  ok(game.stack:top() == overworld, "CONTINUE closes it, the game goes on")

  -- The naming screen and the mail's keyboard: START, then OK closes each.
  for _, label in ipairs({ "Nickname", "Box name", "Mail keys" }) do
    before = menus.namingsDrawn()
    byLabel[label].action(ctx)
    U.wait(40)
    ok(menus.namingsDrawn() > before, "%s: drawn by the mod", label)
    shot(label:lower():gsub(" ", "-"))
    U.tap(game, "start") U.wait(6)
    U.tap(game, "a") U.wait(20)
    ok(game.stack:top() == overworld, "%s: OK closes it", label)
  end

  -- The PC's screens (PC GLEAMING).
  local function close()
    for _ = 1, 40 do
      if game.stack:top() == overworld then return true end
      U.tap(game, "b") U.wait(12)
    end
    return false
  end
  for _, row in ipairs({ { "Item PC", "items" }, { "Bank of Mom", "bank" }, { "Elevator", "elevator" } }) do
    before = menus.pcDrawn()[row[2]] or 0
    byLabel[row[1]].action(ctx)
    U.wait(40)
    -- The item PC opens on its turn-on line and menu: WITHDRAW for the list.
    if row[2] == "items" then
      local pc = game.stack:top()
      for _ = 1, 4 do if pc.message then U.tap(game, "a") U.wait(20) end end
      U.tap(game, "a") U.wait(30)
    end
    ok((menus.pcDrawn()[row[2]] or 0) > before, "%s: Gleaming's screen", row[1])
    shot(row[2])
    ok(close(), "%s: B closes it", row[1])
  end
  finish()
end
