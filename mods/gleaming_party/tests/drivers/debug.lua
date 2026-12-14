-- Gleaming Party PR 5 in the real game: the debug menu's Party tab, with
-- gleaming_debug installed beside the mod.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_debug gleaming_ui gleaming_party" \
--     tools/driver.sh mods/gleaming_party/tests/drivers/debug.lua
--
-- With the pad: START, DEBUG, Mods, the Party tab.  Sample party (six
-- Pokemon, an Egg last), Party menu (this mod's list), Summary (this mod's
-- page), Learn a move (the forget list in this mod's look), Move Deleter
-- and PP pick (both in this mod's look).  Shots in SHOT_DIR
-- (party-debug-*.png).
local U = require("tests.drivers.util")

return function(game)
  -- Gleaming Debug is for Crystal only: on Gold and Silver there is nothing to
  -- check (GLEAMING_DRIVER_VERSION: tools/driver.sh).
  if (os.getenv("GLEAMING_DRIVER_VERSION") or "crystal") ~= "crystal" then
    print("[party-debug] SKIP Gleaming Debug is for Crystal only")
    love.event.quit(0)
    return
  end
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[party-debug] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    local verdict = fails == 0 and "PASS all claims" or (fails .. " claims failed")
    print("[party-debug] " .. verdict .. " -- shots in " .. out)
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
  for _, id in ipairs({ "gleaming_debug", "gleaming_party" }) do
    local entry = loader and loader.mods and loader.mods[id]
    ok(entry ~= nil and entry.state == "loaded", "%s loaded (%s)", id, tostring(entry and entry.state))
  end
  local exports = loader.exports.gleaming_party
  local world, save = game.world, game.save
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
    return openCard(p, "Party")
  end
  -- Back to the tab from a screen opened over it.
  local function backTo(limit)
    for _ = 1, limit or 20 do
      if top() == page then return true end
      tapWait("b", 10)
    end
    return top() == page
  end

  page = openTab()
  if not ok(page ~= nil, "the Party tab is open") then return finish() end
  ok(labels(page):find("Sample party, Party menu, Summary, Learn a move, Move Deleter, PP pick", 1, true) ~= nil,
    "the rows: %s", labels(page))
  shot("party-debug-1-tab.png")

  if press("Sample party") then
    ok(#save.party == 6 and save.party[6].isEgg == true and save.party[3].shiny == true,
      "six Pokemon, a shiny third, an Egg last")
  end
  local before = exports.drawn and exports.drawn() or 0
  if press("Party menu") then
    U.wait(20)
    ok(top() ~= page and (not exports.drawn or exports.drawn() > before), "the party list, this mod's")
    shot("party-debug-2-party.png")
    ok(backTo(), "B: back to the tab")
  end
  before = exports.summaryDrawn()
  if press("Summary") then
    U.wait(20)
    ok(exports.summaryDrawn() > before, "the summary, this mod's")
    shot("party-debug-3-summary.png")
    ok(backTo(), "B: back to the tab")
  end
  before = exports.movesDrawn()
  if press("Learn a move") then
    local list
    for _ = 1, 40 do
      local t = top()
      if t and t.list and t.row then list = t break end
      tapWait("a", 20)
    end
    ok(list ~= nil and list.gleamingMode == "learn" and exports.movesDrawn() > before, "the forget list, this mod's")
    shot("party-debug-4-learn.png")
    -- B on the list asks "Stop learning?": YES, then the line.
    tapWait("b", 20)
    for _ = 1, 20 do
      if top() == page then break end
      tapWait("a", 20)
    end
    ok(top() == page, "B, then YES: back to the tab")
  end
  before = exports.movesDrawn()
  if press("Move Deleter") then
    ok(top().gleamingMode == "deleter" and exports.movesDrawn() > before, "the Move Deleter's list")
    shot("party-debug-5-deleter.png")
    ok(backTo(), "B: back to the tab")
  end
  before = exports.movesDrawn()
  if press("PP pick") then
    ok(top().gleamingMode == "pp" and exports.movesDrawn() > before, "an Ether's list")
    ok(backTo(), "B: back to the tab")
  end
  ok(world ~= nil, "the world is still there")
  finish()
end
