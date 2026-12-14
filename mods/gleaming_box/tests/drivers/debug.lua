-- Gleaming Box PR 4 in the real game: the debug menu's Boxes tab, with
-- gleaming_debug installed beside the mod.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_debug gleaming_ui gleaming_box" \
--     tools/driver.sh mods/gleaming_box/tests/drivers/debug.lua
--
-- With the pad: START, DEBUG, Mods, the Boxes tab.  Sample boxes (three
-- boxes filled), Open boxes (this mod's screen on the current box), Open on
-- party (the cursor on the party), Colours (every box green again).  Shots
-- in SHOT_DIR (box-debug-*.png).
local U = require("tests.drivers.util")

return function(game)
  -- Gleaming Debug is for Crystal only: on Gold and Silver there is nothing to
  -- check (GLEAMING_DRIVER_VERSION: tools/driver.sh).
  if (os.getenv("GLEAMING_DRIVER_VERSION") or "crystal") ~= "crystal" then
    print("[box-debug] SKIP Gleaming Debug is for Crystal only")
    love.event.quit(0)
    return
  end
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[box-debug] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    local verdict = fails == 0 and "PASS all claims" or (fails .. " claims failed")
    print("[box-debug] " .. verdict .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local function top() return game.stack:top() end
  local function labels(page)
    local t = {}
    for i, r in ipairs(page and page.rows or {}) do t[i] = tostring(r.label) end
    return table.concat(t, ", ")
  end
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
  local function shot(name) ok(U.shot(game, out .. "/" .. name), "shot %s", name) end
  local function goTo(label)
    -- Back from a mod's page on the Mods page's cards: B to the root first.
    if top() and top().cards then tapWait("b", 10) end
    local page = top()
    local want
    for i, r in ipairs(page.rows or {}) do if r.label == label then want = i end end
    if not want then return false end
    for _ = 1, 400 do
      if page.index == want then return true end
      if page.index < want then tapWait("down", 1) else tapWait("up", 1) end
    end
    return page.index == want
  end
  local function press(label)
    if not ok(goTo(label), "row %s", label) then return false end
    tapWait("a", 20)
    return true
  end

  U.wait(60)
  local loader = game.mods
  for _, id in ipairs({ "gleaming_debug", "gleaming_box" }) do
    local entry = loader and loader.mods and loader.mods[id]
    ok(entry ~= nil and entry.state == "loaded", "%s loaded (%s)", id, tostring(entry and entry.state))
  end
  local exports = loader.exports.gleaming_box
  local save = game.save
  local Mon = require("src.battle.gen2.Mon")
  local starter = Mon.new(game.data, "TYPHLOSION", 40)
  Mon.stampOT(save, starter)
  save.party = { starter }
  local Debug = loader.exports.gleaming_debug.Debug
  ok(Debug.warp(game, "ROUTE_29"), "warped to Route 29")
  U.wait(60)

  local page
  local function openTab()
    for _ = 1, 30 do
      if top() and top().items then break end
      tapWait("start", 10)
    end
    toDebugRow()
    tapWait("a", 10)
    if not (top() and top().screenId == "GleamingDebugList") then return nil end
    goTo("Mods")
    tapWait("a", 10)
    local p = top()
    return openCard(p, "Boxes")
  end
  local function backTo(limit)
    for _ = 1, limit or 20 do
      if top() == page then return true end
      tapWait("b", 10)
    end
    return top() == page
  end

  page = openTab()
  if not ok(page ~= nil, "the Boxes tab is open") then return finish() end
  ok(labels(page):find("Sample boxes, Open boxes, Open on party, Colours", 1, true) ~= nil,
    "the rows: %s", labels(page))
  shot("box-debug-1-tab.png")

  if press("Sample boxes") then
    local b = save.boxes or {}
    ok(#(b[1] or {}) == 17 and #(b[2] or {}) == 20 and #(b[3] or {}) == 1,
      "boxes 1, 2, 3: %d, %d, %d", #(b[1] or {}), #(b[2] or {}), #(b[3] or {}))
    ok(b[1] and b[1][1].shiny == true and b[1][2].isEgg == true, "a shiny first, an Egg second")
  end
  save.currentBox = 1
  local before = exports.drawn()
  if press("Open boxes") then
    U.wait(20)
    local v = exports.last() and exports.last().view
    ok(top() ~= page and exports.drawn() > before, "the boxes, this mod's screen")
    ok(v and v.boxCount == 17 and v.cursor and v.cursor.area == "box", "on box 1, the cursor in the box")
    shot("box-debug-2-open.png")
    ok(backTo(), "B: back to the tab")
  end
  if press("Open on party") then
    U.wait(20)
    local v = exports.last() and exports.last().view
    ok(v and v.cursor and v.cursor.area == "party", "the cursor on the party")
    shot("box-debug-3-party.png")
    ok(backTo(), "B: back to the tab")
  end
  loader.modSave.gleaming_box = loader.modSave.gleaming_box or {}
  loader.modSave.gleaming_box.colours = { ["2"] = 7 }
  if press("Colours") then
    local now = loader.modSave.gleaming_box
    ok(now == nil or now.colours == nil, "every box green again")
  end
  finish()
end
