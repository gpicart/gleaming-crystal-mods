-- Gleaming Split's rows in the debug menu in the real game (the debug
-- plan's pull request 4): Crystal from the player's own ROM, with
-- gleaming_debug installed beside the split, the menu driven with the pad.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_split/tests/drivers/debug.lua
--
-- Checks: the Mods page has a Split tab with SPLIT and the five rows; the
-- category list opens with its four tabs and the changed moves first
-- (Shadow Ball among them); Mirror Coat's battle is a wild Wobbuffet at the
-- lead's level knowing Mirror Coat alone, and the party is as before after
-- it.  Screenshots of every page (split-debug-*.png in SHOT_DIR).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[split-debug] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    local verdict = fails == 0 and "PASS all claims" or (fails .. " claims failed")
    print("[split-debug] " .. verdict .. " -- shots in " .. out)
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
  for _, id in ipairs({ "gleaming_debug", "gleaming_split" }) do
    local entry = loader and loader.mods and loader.mods[id]
    ok(entry ~= nil and entry.state == "loaded", "%s loaded (%s)", id, tostring(entry and entry.state))
  end
  local world, data, save = game.world, game.data, game.save
  if not ok(world and world.map, "the Crystal world booted") then return finish() end

  local a = Mon.new(data, "CYNDAQUIL", 27)
  Mon.stampOT(save, a)
  save.party = { a }

  -- START, DEBUG (the last row: up from the first), Mods.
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
  local cards = {}
  for i, c in ipairs(page.cards or {}) do cards[i] = c.label end
  cards = table.concat(cards, ",")
  ok(cards:find("Split", 1, true), "a Split card (%s)", cards)
  page = openCard(page, "Split") or page
  ok(labels(page) == "SPLIT, Move categories, Physical wall, Special wall, Counter, Mirror Coat",
    "the Split rows (%s)", labels(page))
  print("[split-debug] categories row: " .. tostring(page.rows[2] and page.rows[2].value))
  ok(tostring(page.rows[2] and page.rows[2].value):match("^%d+ changed$"), "the changed count")
  shot("split-debug-1-tab.png")

  -- The category list.
  goTo("Move categories")
  tapWait("a", 10)
  local list = top()
  ok(list.title == "Categories" and #(list.tabs or {}) == 4, "the category list, four tabs")
  ok(labels(list):find("Shadow Ball", 1, true), "Shadow Ball is a changed move")
  shot("split-debug-2-changed.png")
  for i = 2, 4 do
    tapWait("select")
    print(("[split-debug] tab %s: %d moves"):format(tostring(list.tabs[list.tab]), #(list.rows or {})))
    ok(#(list.rows or {}) > 0, "tab %d has moves", i)
    shot(("split-debug-%d-%s.png"):format(i + 1, tostring(list.tabs[list.tab]):lower()))
  end
  tapWait("b", 10)

  -- Mirror Coat's battle.
  goTo("Mirror Coat")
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
  ok(wild.species == "WOBBUFFET" and wild.level == 27, "a wild Wobbuffet Lv 27 (%s Lv %s)",
    tostring(wild.species), tostring(wild.level))
  ok(#wild.moves == 1 and wild.moves[1].id == "MIRROR_COAT", "it knows Mirror Coat alone (%s)",
    tostring(wild.moves[1] and wild.moves[1].id))
  shot("split-debug-6-battle.png")
  a.hp = 1
  screen.battle.outcome = "run"
  screen:finishBattle()
  for _ = 1, 900 do
    U.wait(1)
    if not (top() and top().battle) and not game.world.battleActive then break end
  end
  U.wait(30)
  ok(save.party[1].hp == save.party[1].maxHp or save.party[1].hp > 1, "the party is as before (hp %s)",
    tostring(save.party[1].hp))
  finish()
end
