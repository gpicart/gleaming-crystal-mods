-- Gleaming House PR 4 (docs/dev/house-plan.md) in the real game: decorating
-- the room.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS=gleaming_house \
--     tools/driver.sh mods/gleaming_house/tests/drivers/decor.lua
--
-- The table's DECORATE opens the mode; Crystal's decorations (the bedroom's
-- Town Map poster among them, which leaves the bedroom) and Nora's
-- furniture are set up (dolls on the tables too, the book beside them), a
-- piece moved, the bed's cover changed; the room
-- is entered again and holds it all; the PC's DECORATION row opens the
-- same mode.  Shots in SHOT_DIR (decor-<k>-<what>.png).
local U = require("tests.drivers.util")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[decor] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[decor] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local shots = 0
  local function shot(what)
    shots = shots + 1
    U.still(game, ("%s/decor-%d-%s.png"):format(out, shots, what))
  end

  U.wait(60)
  local ex = game.mods and game.mods.exports and game.mods.exports.gleaming_house
  if not ok(ex and ex.decor, "the mod is loaded") then return finish() end
  if not game.save then U.newGame(game) U.wait(60) end
  local world = game.world
  local Room, Town, Decor = ex.Room, ex.Town, ex.Decor
  local D = require("src.core.gen2.Decorations")
  -- Crystal's: the Snorlax and Pikachu dolls, the blue carpet, the Jumbo
  -- plant, the N64, the Pikachu poster; the bedroom's Town Map poster is
  -- owned from the start.  Nora's: the TV, the dining table, the flowers.
  for _, id in ipairs({ 26, 30, 31, 32, 8, 14, 23, 16, 3 }) do D.give(world.events, id) end
  ex.setOwned(true)
  -- The room as pull request 4 left it: the trophy case (pull request 11)
  -- put away, so its wall slot is free for the TV.
  local fresh = Decor.default()
  for i = #fresh.pieces, 1, -1 do
    if fresh.pieces[i].key == "house:case" then table.remove(fresh.pieces, i) end
  end
  ex.store():set("decor", fresh)
  for _, id in ipairs({ "tv", "dining", "flowers", "kitchen" }) do
    local okB, why = ex.decor.give(id)
    if not okB then print("[decor] give " .. id .. ": " .. tostring(why)) end
  end
  ok(ex.decor.owns("furn:tv"), "Nora's TV is owned")
  local state = D.state(game.save)
  ok(state.poster == 16, "the bedroom shows the Town Map (%s)", tostring(state.poster))

  world:warpToMapId(Town.MAP, Town.OUTSIDE.x, Town.OUTSIDE.y, "up") U.wait(60)
  U.hold(game, "up", 20) U.wait(150)
  ok(world.map.id == Room.ID, "in the room")
  ok(world.map.def.tileset == "TILESET_GLEAMING_HOUSE", "on the house's own tiles (%s)", world.map.def.tileset)
  local book
  for _, o in ipairs(world.map.def.objects or {}) do
    if o.gleamingHouse == Room.BOOK_TAG then book = o end
  end
  ok(book and book.x == 4 and book.y == 4 and book.scriptKey == Room.SCRIPT_TABLE,
    "the book lies on the table, read for its menu")
  -- The table, from below: DECORATE.
  world:warpToMapId(Room.ID, 4, 6, "up") U.wait(60)
  U.tap(game, "a") U.wait(40)
  local mode
  for _ = 1, 40 do
    local top = game.stack:top()
    if top and top.screenId == "GleamingHouseDecor" then mode = top break end
    U.tap(game, "a") U.wait(10)
  end
  if not ok(mode ~= nil, "the table's DECORATE opens the mode") then return finish() end
  shot("mode")
  local function press(...)
    for _, k in ipairs({ ... }) do mode:press(k) U.wait(4) end
  end
  local function to(x, y) mode.x, mode.y = x, y U.wait(4) end
  -- Pick `label` from the menu on screen.
  local function pick(label)
    local m = mode.menu
    if not m then return false end
    for i, l in ipairs(m.labels) do
      if l == label then
        m.index = i
        mode:press("a")
        U.wait(4)
        return true
      end
    end
    print("[decor] no " .. label .. " in " .. table.concat(m.labels, "|"))
    return false
  end
  local function setUp(x, y, category, label, picture)
    to(x, y)
    press("a")
    if picture then shot(picture) end
    local okC = pick(category) and pick(label)
    local said = mode.message
    if not okC then mode.menu = nil end
    if said then print("[decor]   " .. said:gsub("\n", " ")) end
    press("a")
    return okC and said ~= nil and said:find("Set up", 1, true) ~= nil, said
  end
  local n = D.name
  local layout = mode.env.layout
  ok(setUp(8, 5, "BIG DOLL", n(26), "menu"), "the big Snorlax doll")
  ok(setUp(3, 5, "DOLL", n(30)), "the Pikachu doll")
  ok(setUp(6, 6, "CARPET", n(8)), "the blue carpet")
  ok(setUp(0, 4, "PLANT", n(14)), "the Jumbo plant")
  ok(setUp(0, 0, "POSTER", n(16)), "the Town Map poster on the wall")
  ok(D.state(game.save).poster == 0, "it left the bedroom")
  to(8, 0)
  press("a")
  ok(mode.menu and mode.menu.labels[1] == "MOVE", "the TV shelf is a piece: MOVE, PUT AWAY")
  press("b")
  ok(setUp(4, 0, "FURNITURE", "TV"), "Nora's TV")
  ok(setUp(6, 2, "FURNITURE", "DINING TABLE"), "the dining table")
  local _, said = setUp(10, 6, "FURNITURE", "FLOWER BOX")
  ok(said and said:find("Set up", 1, true), "the flower box (%s)", tostring(said))
  -- Tops (as the Gleaming cartridge): a doll on the room's table beside
  -- the book, one on the dining table; the table is not moved with it,
  -- and goes away with it.
  ok(setUp(5, 4, "DOLL", n(31)), "a doll on the room's table, beside the book")
  -- On the dining table the cursor is on the table: its menu offers SET UP.
  to(7, 2)
  press("a")
  ok(pick("SET UP") and pick("DOLL") and pick(n(32)), "the dining table's top offers SET UP")
  ok(mode.message and mode.message:find("Set up", 1, true), "a doll on the dining table (%s)", tostring(mode.message))
  shot("tops")
  press("a")
  mode.menu, mode.message = nil, nil
  local Mode = require("mods.gleaming_house.src.DecorMode")
  to(6, 2)
  press("a")
  pick("MOVE")
  ok(mode.message == Mode.TEXT.riders and not mode.moving, "the dining table won't move with a doll on it (%s)",
    tostring(mode.message))
  press("a")
  mode.menu, mode.message = nil, nil
  ok(Decor.placed(layout, "furn:dining") ~= nil and Decor.placed(layout, "deco:32") ~= nil, "both stay")
  -- The way: nothing in front of the PC.
  to(2, 2)
  press("a")
  pick("CONSOLE")
  pick(n(23))
  local blocked = mode.message
  press("a")
  ok(blocked == require("mods.gleaming_house.src.DecorMode").WHY.blocked,
    "nothing goes in front of the PC (%s)", tostring(blocked))
  mode.menu, mode.message = nil, nil
  -- Move the Pikachu doll one right.
  to(3, 5)
  press("a")
  pick("MOVE")
  to(3, 6)
  shot("moving")
  press("a", "a")
  ok(Decor.at(layout, mode.env.reg, 3, 6) ~= nil, "the doll moved")
  -- The bed's cover.
  local bed = layout.pieces[Decor.placed(layout, "bed")]
  to(bed.x * 2 + 1, bed.y * 2)
  press("a")
  pick("COVER")
  pick(n(3))
  press("a")
  ok(layout.cover == 3, "the bed wears the pink cover")
  shot("decorated-mode")
  press("b")
  U.wait(60)
  ok(game.stack:top() == game.overworld or not world:scriptRunning(), "B leaves")
  for _ = 1, 40 do
    if not world:scriptRunning() then break end
    U.tap(game, "a") U.wait(10)
  end
  -- Out and in again: everything stands.
  world:warpToMapId(Town.MAP, Town.OUTSIDE.x, Town.OUTSIDE.y, "up") U.wait(60)
  world:warpToMapId(Room.ID, 6, 4, "down") U.wait(120)
  local objs, tops = 0, 0
  for _, o in ipairs(world.map.def.objects or {}) do
    if o.gleamingHouse == Room.TAG then objs = objs + 1 end
    if o.gleamingHouse == Room.TAG and o.gleamingOnTop then tops = tops + 1 end
  end
  ok(objs == 4, "the four dolls stand (%d)", objs)
  ok(tops == 2, "two of them on tables (%d)", tops)
  shot("room")
  -- The bed still heals where it is: read it.
  local def = world.map.def
  local bedEvent
  for _, e in ipairs(def.bgEvents) do if e.scriptKey == Room.SCRIPT_BED then bedEvent = e break end end
  ok(bedEvent and bedEvent.x == bed.x * 2 and bedEvent.y == bed.y * 2, "the bed reads where it stands")
  -- The PC's DECORATION row: the same mode.
  world:warpToMapId(Room.ID, Room.PC.x, Room.PC.y + 1, "up") U.wait(60)
  U.tap(game, "a") U.wait(60)
  local pcMenu
  for _ = 1, 40 do
    local top = game.stack:top()
    if top and top ~= game.overworld and top.entries then pcMenu = top break end
    U.tap(game, "a") U.wait(10)
  end
  if ok(pcMenu ~= nil, "the PC opens") then
    for _ = 1, 40 do
      if not pcMenu.message then break end
      U.tap(game, "a") U.wait(10)
    end
    for i, e in ipairs(pcMenu.entries) do if e.id == "decoration" then pcMenu.index = i end end
    U.wait(10)
    shot("pc")
    U.tap(game, "a") U.wait(30)
    local top = game.stack:top()
    ok(top and top.screenId == "GleamingHouseDecor", "DECORATION opens the house's mode (%s)",
      tostring(top and (top.screenId or top.id)))
    shot("pc-mode")
    if top and top.press then top:press("b") end
    U.wait(30)
    for _ = 1, 40 do
      if not world:scriptRunning() and game.stack:top() == game.overworld then break end
      U.tap(game, "b") U.wait(10)
    end
  end
  finish()
end
