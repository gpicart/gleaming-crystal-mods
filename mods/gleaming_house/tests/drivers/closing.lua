-- Gleaming House PR 12 (docs/dev/house-plan.md) in the real game: the
-- House tab of the debug menu, and the 3D report's pictures.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> \
--   DRIVER_MODS="gleaming_ui gleaming_debug gleaming_house" \
--     tools/driver.sh mods/gleaming_house/tests/drivers/closing.lua [<Voxel Mod folder>]
--
-- The tab by the pad: its rows; House owns the house, Upgrades buys DAY
-- CARE, Pen sends a visitor, Visitor sets Mom for today, To the house goes
-- in.  With Gmarc's Gen 2 Voxel Mod given as an extra mod folder (the
-- Release zip, unpacked; never committed), each of the house's maps is shot
-- in 2D and in 3D (closing-3d-<map>.png): the report's pictures.
local U = require("tests.drivers.util")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[closing] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[closing] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local function top() return game.stack:top() end
  local function tapWait(btn, n)
    U.tap(game, btn)
    U.wait(n or 6)
  end
  -- The debug menu's Mods page is a card a mod: the pad to the card `name`,
  -- A, and the mod's page (nil when there is no such card).
  local function openCard(cards, name)
    if not (cards and cards.cards) then return nil end
    local want
    for i, c in ipairs(cards.cards) do if c.label == name then want = i end end
    if not want then return nil end
    for _ = 1, 60 do
      if cards.index == want then break end
      local row, wantRow = math.floor((cards.index - 1) / 2), math.floor((want - 1) / 2)
      tapWait(row < wantRow and "down" or row > wantRow and "up" or cards.index < want and "right" or "left", 2)
    end
    tapWait("a", 10)
    local page = game.stack:top()
    return page ~= cards and page.title == name and page or nil
  end
  -- START's cursor to DEBUG, its last row: up wraps there on the plain
  -- list; on Gleaming Menus' phone grid it steps right, else down.
  local function toDebugRow()
    local menu = game.stack:top()
    if not (menu and menu.items) then return end
    if not menu.list then return tapWait("up", 8) end
    for _ = 1, 20 do
      if menu.list.index == #menu.items then return end
      local was = menu.list.index
      tapWait("right", 4)
      if menu.list.index == was then tapWait("down", 4) end
    end
  end
  local function labels(page)
    local t = {}
    for i, r in ipairs(page and page.rows or {}) do t[i] = tostring(r.label) end
    return table.concat(t, ", ")
  end
  local function goTo(label)
    -- Back from a mod's page on the Mods page's cards: B to the root first.
    if top() and top().cards then tapWait("b", 10) end
    local page = top()
    local want
    for i, r in ipairs(page.rows or {}) do if r.label == label then want = i end end
    if not want then return false end
    for _ = 1, 300 do
      if page.index == want then return true end
      if page.index < want then tapWait("down", 2) else tapWait("up", 2) end
    end
    return page.index == want
  end
  local function rowValue(page, label)
    for _, r in ipairs(page.rows or {}) do if r.label == label then return r.value end end
  end
  local function settle()
    U.wait(30)
    for _ = 1, 600 do
      if not top() and game.world:acceptsMenuInput() then break end
      U.wait(1)
    end
    U.wait(20)
  end

  U.wait(60)
  local ex = game.mods and game.mods.exports and game.mods.exports.gleaming_house
  if not ok(ex and ex.links, "the mod is loaded with its debug links") then return finish() end
  if not game.save then U.newGame(game) U.wait(60) end
  local world = game.world
  local Room = ex.Room
  game.save.player.badges = {}
  for i = 1, 8 do game.save.player.badges[i] = true end
  ex.setOwned(false)
  world:warpToMapId("CHERRYGROVE_CITY", 35, 5, "up")
  settle()

  -- The tab, by the pad.
  game.startMenuIndex = 1
  for _ = 1, 30 do
    if top() and top().items then break end
    tapWait("start", 10)
  end
  toDebugRow()
  tapWait("a", 10)
  if not ok(top() and top().screenId == "GleamingDebugList", "the debug menu is open") then return finish() end
  goTo("Mods")
  tapWait("a", 10)
  local page = top()
  page = openCard(page, "House") or page
  ok(page.title == "House", "the House tab")
  local ours = "House, To the house, Upgrades, Pen, Visitor, Day-Care"
  local all = labels(page)
  ok(all:sub(-#ours) == ours, "its rows, after the options' (%s)", all)
  ok(rowValue(page, "House") == "for sale", "for sale (%s)", tostring(rowValue(page, "House")))
  goTo("House")
  tapWait("a", 10)
  ok(ex.owned(), "A owns the house")
  ok(rowValue(page, "House") == "owned", "the row says so (%s)", tostring(rowValue(page, "House")))
  U.wait(10)
  U.still(game, out .. "/closing-1-tab.png")
  -- Upgrades: DAY CARE.
  goTo("Upgrades")
  tapWait("a", 10)
  local list = top()
  ok(list and list.title == "Upgrades", "the upgrades' list (%s)", list and tostring(list.title))
  goTo("DAY CARE")
  tapWait("a", 10)
  ok(ex.has("daycare"), "DAY CARE bought")
  U.still(game, out .. "/closing-2-upgrades.png")
  tapWait("b", 10)
  -- Pen: one more.
  local before = ex.links.penCount()
  goTo("Pen")
  tapWait("a", 10)
  ok(ex.links.penCount() == before + 1, "a pen visitor arrived (%d)", ex.links.penCount())
  -- Visitor: Mom.
  goTo("Visitor")
  tapWait("a", 10)
  list = top()
  ok(list and list.title == "Today's visitor", "the visitors' list (%s)", list and tostring(list.title))
  local momLabel = ex.guests.nameOf("mom")
  ok(goTo(momLabel), "Mom in it (%s)", labels(list))
  tapWait("a", 10)
  local v = ex.guests.visit()
  ok(v and v.key == "mom", "Mom comes today (%s)", tostring(v and v.key))
  tapWait("b", 10)
  -- Day-Care: steps for nobody.
  goTo("Day-Care")
  ok(rowValue(page, "Day-Care") == "empty", "the Day-Care is empty (%s)", tostring(rowValue(page, "Day-Care")))
  -- To the house.
  goTo("To the house")
  tapWait("a", 10)
  settle()
  ok(world.map and world.map.id == Room.ID, "into the room (%s)", world.map and tostring(world.map.id))
  U.still(game, out .. "/closing-3-room.png")

  -- The 3D report's pictures, when the Voxel Mod is installed.
  local vox = game.mods.exports.gmarcs_gen2_voxel_mod
  if not vox then
    print("[closing] no Voxel Mod: no 3D pictures")
    return finish()
  end
  for _, k in ipairs({ "record", "shop", "dummy", "daycare", "tms", "trainer" }) do ex.markUpgrade(k, true) end
  local Pipelines = require("src.render.Pipelines")
  local spots = {
    { "town", "CHERRYGROVE_CITY", 35, 6, "up" },
    { "room", Room.ID, 5, 5, "up" },
    { "basement", ex.Basement.ID, 5, 4, "up" },
    { "daycare", ex.DayCareMap.ID, 5, 4, "up" },
    { "yard", ex.Yard.ID, 13, 9, "up" },
    { "nora", "GOLDENROD_DEPT_STORE_1F", 12, 5, "right" },
  }
  for _, s in ipairs(spots) do
    world:warpToMapId(s[2], s[3], s[4], s[5])
    settle()
    Pipelines.setLevel("voxel", 0)
    U.wait(20)
    U.still(game, ("%s/closing-2d-%s.png"):format(out, s[1]))
    Pipelines.setLevel("voxel", 1)
    U.wait(60)
    U.still(game, ("%s/closing-3d-%s.png"):format(out, s[1]))
    ok(world.map.id == s[2], "3D shot of %s", s[1])
  end
  Pipelines.setLevel("voxel", 0)
  finish()
end
