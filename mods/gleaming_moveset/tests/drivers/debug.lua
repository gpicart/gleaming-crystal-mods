-- Gleaming Moveset's rows in the debug menu in the real game (the debug
-- plan's pull request 4): Crystal from the player's own ROM, with
-- gleaming_debug installed beside the moveset, the menu driven with the pad.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_moveset/tests/drivers/debug.lua
--
-- Checks: the Mods page has a Moveset tab with MOVESETS and the three rows;
-- Dazzling Gleam is taught to the lead's empty fourth slot from the new
-- moves' list; the 55 new TMs reach the bag; the Fairy test is a wild
-- Clefable at the lead's level knowing Moonblast, Play Rough and Dazzling
-- Gleam.  Screenshots of every page (moveset-debug-*.png in SHOT_DIR).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[moveset-debug] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    local verdict = fails == 0 and "PASS all claims" or (fails .. " claims failed")
    print("[moveset-debug] " .. verdict .. " -- shots in " .. out)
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
    for _ = 1, 300 do
      if page.index == want then return true end
      if page.index < want then tapWait("down", 2) else tapWait("up", 2) end
    end
    return page.index == want
  end

  U.wait(60)
  local loader = game.mods
  for _, id in ipairs({ "gleaming_debug", "gleaming_split", "gleaming_moveset" }) do
    local entry = loader and loader.mods and loader.mods[id]
    ok(entry ~= nil and entry.state == "loaded", "%s loaded (%s)", id, tostring(entry and entry.state))
  end
  local world, data, save = game.world, game.data, game.save
  if not ok(world and world.map, "the Crystal world booted") then return finish() end

  local a = Mon.new(data, "CYNDAQUIL", 24, { moves = {
    { id = "TACKLE", pp = 35, maxPp = 35 }, { id = "LEER", pp = 30, maxPp = 30 },
    { id = "EMBER", pp = 25, maxPp = 25 } } })
  Mon.stampOT(save, a)
  save.party = { a }
  for id in pairs(save.inventory or {}) do
    if id:match("^TM_") then save.inventory[id] = nil end
  end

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
  page = openCard(page, "Moveset") or page
  ok(labels(page) == "MOVESETS, Teach a new move, Give the new TMs, Mechanic tests, Egg-move tutor",
    "the Moveset rows (%s)",
    labels(page))
  shot("moveset-debug-1-tab.png")

  -- Teach Dazzling Gleam.
  goTo("Teach a new move")
  tapWait("a", 10)
  local list = top()
  ok(list.title == "New moves" and #(list.tabs or {}) == 3, "the new moves' list, three tabs")
  ok(goTo("Dazzlingleam"), "Dazzling Gleam is in A-F (%s)", labels(list))
  shot("moveset-debug-2-moves.png")
  tapWait("a", 10)
  local slots = top()
  ok(labels(slots) == "Cyndaquil  1, Cyndaquil  2, Cyndaquil  3, Cyndaquil  4", "the slots (%s)", labels(slots))
  goTo("Cyndaquil  4")
  tapWait("a", 10)
  ok(a.moves[4] and a.moves[4].id == "DAZZLINGLEAM", "Dazzling Gleam is the fourth move (%s)",
    tostring(a.moves[4] and a.moves[4].id))
  shot("moveset-debug-3-slots.png")
  tapWait("b", 10)
  tapWait("b", 10)

  -- The new TMs.
  goTo("Give the new TMs")
  tapWait("a", 10)
  local n = 0
  for _, move in ipairs(loader.exports.gleaming_moveset.Machines.NEW) do
    if (save.inventory["TM_" .. move] or 0) > 0 then n = n + 1 end
  end
  ok(n == 55, "the 55 new TMs are in the bag (%d)", n)
  shot("moveset-debug-4-tms.png")

  -- The mechanic tests, Fairy first.
  goTo("Mechanic tests")
  tapWait("a", 10)
  print("[moveset-debug] tests: " .. labels(top()))
  ok(#(top().rows or {}) == 12, "twelve tests")
  shot("moveset-debug-5-tests.png")
  tapWait("a", 10)
  local screen
  for _ = 1, 900 do
    U.wait(1)
    local t = top()
    if t and t.battle then screen = t break end
  end
  if not ok(screen ~= nil, "the battle is up") then return finish() end
  for _ = 1, 900 do
    if screen.phase == "menu" then break end
    U.tap(game, "a")
    U.wait(2)
  end
  local wild = screen.battle.enemy
  ok(wild.species == "CLEFABLE" and wild.level == 24, "a wild Clefable Lv 24 (%s Lv %s)",
    tostring(wild.species), tostring(wild.level))
  local ids = {}
  for i, m in ipairs(wild.moves) do ids[i] = m.id end
  ok(table.concat(ids, ",") == "MOONBLAST,PLAY_ROUGH,DAZZLINGLEAM", "its moves (%s)", table.concat(ids, ","))
  shot("moveset-debug-6-battle.png")
  screen.battle.outcome = "run"
  screen:finishBattle()
  for _ = 1, 900 do
    U.wait(1)
    if not (top() and top().battle) and not game.world.battleActive then break end
  end
  finish()
end
