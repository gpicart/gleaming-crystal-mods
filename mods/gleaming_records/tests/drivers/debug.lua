-- Gleaming Records PR 5 in the real game: the AGENDA's rows and the debug
-- tab, with gleaming_agenda (and the Pokegear) and gleaming_debug beside it.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> \
--   DRIVER_MODS="gleaming_records gleaming_debug gleaming_agenda gleaming_ui gleaming_pokegear" \
--     tools/driver.sh mods/gleaming_records/tests/drivers/debug.lua
--
-- Checks: the You page has "Completion" (n/100) and "Next prize" (the
-- counter closest to its tier); the GUIDE has "Records"; the AGENDA's You
-- page drawn in the Pokegear; the debug menu's Records tab by the pad: its
-- five rows, a counter set from the Counters list, Red flipped.  Shots in
-- SHOT_DIR (records-debug-*.png).
local U = require("tests.drivers.util")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[records-debug] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    local verdict = fails == 0 and "PASS all claims" or (fails .. " claims failed")
    print("[records-debug] " .. verdict .. " -- shots in " .. out)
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

  U.wait(60)
  local loader = game.mods
  for _, id in ipairs({ "gleaming_records", "gleaming_debug", "gleaming_agenda" }) do
    local entry = loader and loader.mods and loader.mods[id]
    ok(entry ~= nil and entry.state == "loaded", "%s loaded (%s)", id, tostring(entry and entry.state))
  end
  local ex, agenda = loader.exports.gleaming_records, loader.exports.gleaming_agenda
  if not ok(ex and agenda and game.save, "a game is up") then return finish() end
  local save, world = game.save, game.world

  -- A save a bit into the game.
  for _, b in ipairs({ "ZEPHYR", "HIVE", "PLAIN" }) do save.player.badges[b] = true end
  local store = { get = function(_, k) return loader.modSave.gleaming_records[k] end,
    set = function(_, k, v) loader.modSave.gleaming_records[k] = v end }
  loader.modSave.gleaming_records = loader.modSave.gleaming_records or {}
  ex.Counters.set(store, "caught", 8)
  ex.Counters.set(store, "steps", 400)
  ex.Achievements.markPaid(store, "trainerWins", 1)
  ex.Counters.set(store, "trainerWins", 12)

  local function youRow(title)
    for _, r in ipairs(agenda.rows("you")) do if r.title == title then return r end end
  end
  local comp = youRow("Completion")
  ok(comp and comp.progress[1] == ex.completion().total and comp.progress[2] == 100,
    "You: Completion %s/100", comp and tostring(comp.progress[1]) or "none")
  local prize = youRow("Next prize")
  ok(prize and prize.detail == "Caught" and prize.progress[1] == 8 and prize.progress[2] == 10,
    "You: Next prize Caught 8/10 (%s %s)", prize and tostring(prize.detail) or "none",
    prize and (prize.progress[1] .. "/" .. prize.progress[2]) or "")
  local guide
  for _, g in ipairs(agenda.guide()) do if g.title == "Records" then guide = g end end
  ok(guide and #guide.pages == 3, "the GUIDE entry Records (%d pages)", guide and #guide.pages or 0)

  -- The You page drawn.
  local EngineFlags = require("src.core.gen2.EngineFlags")
  world:warpToMapId("VIOLET_CITY", 18, 20, "down")
  for _, n in ipairs({ "ENGINE_POKEGEAR", "ENGINE_RADIO_CARD", "ENGINE_MAP_CARD", "ENGINE_PHONE_CARD" }) do
    world:setEngineFlag(EngineFlags.id(n), true)
  end
  for _ = 1, 600 do
    if not top() and world:acceptsMenuInput() then break end
    U.wait(1)
  end
  game:openStartMenuItem("pokegear")
  local gear
  for _ = 1, 180 do
    if top() and top().screenId == "Gen2Pokegear" then gear = top() break end
    U.wait(1)
  end
  if ok(gear ~= nil, "the Pokegear opened") then
    U.wait(20)
    for _ = 1, 3 do tapWait("right") end
    tapWait("a", 10)
    tapWait("right", 10)
    local Card = agenda.Card
    ok(Card.last and Card.last.page == "you", "the AGENDA's You page")
    U.wait(20)
    ok(U.still(game, out .. "/records-debug-1-agenda-you.png"), "shot records-debug-1-agenda-you.png")
    for _ = 1, 6 do
      if not (top() and top().screenId == "Gen2Pokegear") then break end
      tapWait("b", 8)
    end
  end

  -- The debug tab.
  U.wait(30)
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
  page = openCard(page, "Records") or page
  ok(labels(page) == "Counters, Prizes paid, Red beaten, Marks, Completion", "the Records rows (%s)", labels(page))
  ok(rowValue(page, "Prizes paid") == "1 / 25", "Prizes paid 1 / 25 (%s)", tostring(rowValue(page, "Prizes paid")))
  goTo("Red beaten")
  tapWait("a", 10)
  ok(store:get(ex.Counters.RED_KEY) == true, "A on Red beaten: marked")
  goTo("Completion")
  ok(U.still(game, out .. "/records-debug-2-tab.png"), "shot records-debug-2-tab.png")
  goTo("Counters")
  tapWait("a", 10)
  local list = top()
  ok(list.title == "Counters" and #(list.rows or {}) == 5, "the Counters list (%s)", labels(list))
  ok(rowValue(list, "Caught") == "8 / 10", "Caught 8 / 10 (%s)", tostring(rowValue(list, "Caught")))
  ok(U.still(game, out .. "/records-debug-3-counters.png"), "shot records-debug-3-counters.png")
  goTo("Caught")
  tapWait("a", 10)
  tapWait("up", 4)
  tapWait("up", 4)
  tapWait("a", 10)
  ok(ex.get("caught") == 10, "Caught set to 10 from the number page (%d)", ex.get("caught"))
  finish()
end
