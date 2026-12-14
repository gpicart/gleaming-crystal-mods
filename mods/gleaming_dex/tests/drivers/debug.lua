-- Gleaming Dex PR 5 in the real game: the debug menu's Dex tab, with
-- gleaming_debug installed beside the mod.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_debug gleaming_ui gleaming_dex" \
--     tools/driver.sh mods/gleaming_dex/tests/drivers/debug.lua
--
-- With the pad: START, DEBUG, Mods, the Dex tab.  Only seen (every species
-- seen, none caught), Some caught, Fill the dex, Unown dex (26 letters),
-- Pokedex (this mod's list), New entry (this mod's Info with "New"), Evolve
-- lead (Chikorita becomes Bayleef, whose new entry opens), Empty dex.  Shots in SHOT_DIR (dex-debug-*.png).
local U = require("tests.drivers.util")

return function(game)
  -- Gleaming Debug is for Crystal only: on Gold and Silver there is nothing to
  -- check (GLEAMING_DRIVER_VERSION: tools/driver.sh).
  if (os.getenv("GLEAMING_DRIVER_VERSION") or "crystal") ~= "crystal" then
    print("[dex-debug] SKIP Gleaming Debug is for Crystal only")
    love.event.quit(0)
    return
  end
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[dex-debug] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    local verdict = fails == 0 and "PASS all claims" or (fails .. " claims failed")
    print("[dex-debug] " .. verdict .. " -- shots in " .. out)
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
  local function count(t)
    local n = 0
    for _ in pairs(t or {}) do n = n + 1 end
    return n
  end

  U.wait(60)
  local loader = game.mods
  for _, id in ipairs({ "gleaming_debug", "gleaming_dex" }) do
    local entry = loader and loader.mods and loader.mods[id]
    ok(entry ~= nil and entry.state == "loaded", "%s loaded (%s)", id, tostring(entry and entry.state))
  end
  local exports = loader.exports.gleaming_dex
  local save = game.save
  save.party = {}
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
    return openCard(p, "Dex")
  end
  local function backTo(limit)
    for _ = 1, limit or 20 do
      if top() == page then return true end
      tapWait("b", 15)
    end
    return top() == page
  end

  page = openTab()
  if not ok(page ~= nil, "the Dex tab is open") then return finish() end
  local rows = "Fill the dex, Only seen, Some caught, Empty dex, Unown dex, Pokedex, New entry, Evolve lead"
  ok(labels(page):find(rows, 1, true) ~= nil, "the rows: %s", labels(page))
  shot("dex-debug-1-tab.png")

  if press("Only seen") then
    ok(count(save.pokedex.seen) == 251 and count(save.pokedex.caught) == 0, "251 seen, none caught (%d)",
      count(save.pokedex.seen))
  end
  if press("Some caught") then
    ok(count(save.pokedex.caught) == 84, "one in three caught (%d)", count(save.pokedex.caught))
  end
  if press("Fill the dex") then
    ok(count(save.pokedex.caught) == 251, "all 251 caught (%d)", count(save.pokedex.caught))
  end
  if press("Unown dex") then
    ok(#save.unownDex == 26, "26 Unown letters")
  end
  local before = exports.drawn()
  if press("Pokedex") then
    U.wait(30)
    ok(exports.drawn() > before, "the Pokedex, this mod's list")
    shot("dex-debug-2-pokedex.png")
    ok(backTo(), "B: back to the tab")
  end
  before = exports.entryDrawn()
  if press("New entry") then
    U.wait(30)
    local v = exports.last() and exports.last().view
    ok(exports.entryDrawn() > before and v and v.newEntry and v.name == "Chikorita", "the new entry: Chikorita")
    shot("dex-debug-3-new.png")
    tapWait("a", 20)
    tapWait("a", 80)
    ok(top() == page, "A twice: back to the tab")
  end
  -- Evolve lead: Chikorita becomes Bayleef and Bayleef's new entry opens.
  local Mon = require("src.battle.gen2.Mon")
  local chik = Mon.new(game.data, "CHIKORITA", 16)
  Mon.stampOT(save, chik)
  save.party = { chik }
  save.pokedexReceived = true
  local evolutions = exports.afterEvolution()
  if press("Evolve lead") then
    for _ = 1, 60 do
      if top() == page then break end
      tapWait("a", 15)
    end
    ok(top() == page, "the evolution ended: back to the tab")
    ok(save.party[1].species == "BAYLEEF", "the lead evolved (%s)", tostring(save.party[1].species))
    ok(exports.afterEvolution() == evolutions + 1, "Bayleef's new entry opened")
  end
  if press("Empty dex") then
    ok(count(save.pokedex.seen) == 0, "nothing seen")
  end
  finish()
end
