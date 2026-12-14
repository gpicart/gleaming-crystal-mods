-- Gleaming Rematch PR 3 in the real game: Crystal from the player's own
-- ROM, with gleaming_debug and gleaming_agenda installed beside the mod.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_rematch gleaming_debug gleaming_agenda gleaming_ui" \
--     tools/driver.sh mods/gleaming_rematch/tests/drivers/debug.lua
--
-- Checks: the agenda's entries (no "Gym leaders" row and no call before
-- Red; the GUIDE entry); the debug menu by the pad: the Mods page's Rematch
-- tab with the two options and four rows, "Red beaten" flipped with A, the
-- agenda's row and call then; the Leaders list, and a test battle against
-- Falkner's second team from it.  Screenshots in SHOT_DIR
-- (rematch-debug-*.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[rematch-debug] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    local verdict = fails == 0 and "PASS all claims" or (fails .. " claims failed")
    print("[rematch-debug] " .. verdict .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local function top() return game.stack:top() end
  local function labels(page)
    local t = {}
    for i, r in ipairs(page and page.rows or {}) do t[i] = tostring(r.label) end
    return table.concat(t, ", ")
  end
  local function values(page)
    local t = {}
    for i, r in ipairs(page and page.rows or {}) do t[i] = tostring(r.value) end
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
  local function rowValue(page, label)
    for _, r in ipairs(page.rows or {}) do if r.label == label then return r.value end end
  end

  U.wait(60)
  local loader = game.mods
  for _, id in ipairs({ "gleaming_rematch", "gleaming_debug", "gleaming_agenda" }) do
    local entry = loader and loader.mods and loader.mods[id]
    ok(entry ~= nil and entry.state == "loaded", "%s loaded (%s)", id, tostring(entry and entry.state))
  end
  local data, save = game.data, game.save
  if not ok(game.world and game.world.map and data.trainers, "the Crystal world booted") then return finish() end
  local ex, agenda = loader.exports.gleaming_rematch, loader.exports.gleaming_agenda
  ex.setRedBeaten(false)

  local function leadersRow()
    for _, r in ipairs(agenda.rows("you")) do if r.title == "Gym leaders" then return r end end
  end
  local function call()
    for _, c in ipairs(agenda.calls({})) do if c.id == "gleaming_rematch.call" then return c end end
  end
  local guide
  for _, g in ipairs(agenda.guide()) do if g.title == "Rematches" then guide = g end end
  ok(guide and #guide.pages == 3, "the GUIDE entry Rematches (%d pages)", guide and #guide.pages or 0)
  ok(leadersRow() == nil and call() == nil, "before Red: no Gym leaders row, no call")

  save.party = { Mon.new(data, "MEWTWO", 100, { moves = { { id = "THUNDERBOLT", pp = 60, maxPp = 60 } } }) }
  Mon.stampOT(save, save.party[1])
  local Debug = loader.exports.gleaming_debug.Debug
  ok(Debug.warp(game, "VIOLET_CITY"), "warped to Violet City")
  U.wait(60)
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
  page = openCard(page, "Rematch") or page
  ok(labels(page) == "REMATCH, GYM REMATCHES, Gym rematches, Red beaten, Teams, Today, Leaders, Reset today",
    "the Rematch rows (%s)", labels(page))
  print("[rematch-debug] values: " .. values(page))
  ok(rowValue(page, "Gym rematches") == "After Red", "closed before Red (%s)",
    tostring(rowValue(page, "Gym rematches")))
  goTo("Red beaten")
  tapWait("a", 10)
  U.wait(10)
  ok(ex.redBeaten(), "A on Red beaten: marked")
  ok(rowValue(page, "Gym rematches") == "Open", "open now (%s)", tostring(rowValue(page, "Gym rematches")))
  local r = leadersRow()
  ok(r and r.names and #r.names == 16 and r.progress[2] == 16, "the agenda's Gym leaders row: 16 ready (%s)",
    r and table.concat(r.names or {}, ", ") or "none")
  ok(call() ~= nil, "the call is due")
  goTo("Leaders")
  shot("rematch-debug-1-tab.png")

  tapWait("a", 10)
  local list = top()
  ok(list.title == "Leaders" and #(list.rows or {}) == 16, "the Leaders list (%s)", labels(list))
  print("[rematch-debug] leaders: " .. values(list))
  shot("rematch-debug-2-leaders.png")
  goTo("Falkner")
  tapWait("a", 10)
  local screen
  for _ = 1, 900 do
    U.wait(1)
    local t = top()
    if t and t.battle then screen = t break end
  end
  if ok(screen ~= nil, "the test battle is up") then
    local names = {}
    for _, m in ipairs(screen.battle.enemyParty or {}) do names[#names + 1] = m.species .. " " .. m.level end
    ok(#names == 6 and names[1] == "SKARMORY 72", "against Falkner's second team (%s)", table.concat(names, ", "))
    for _ = 1, 600 do
      if screen.phase == "menu" then break end
      tapWait("a", 2)
    end
    shot("rematch-debug-3-battle.png")
    screen.battle.outcome = "run"
    screen:finishBattle()
    U.wait(60)
  end
  ok(ex.leaderDays().FALKNER == nil, "a test battle marks nothing")
  finish()
end
