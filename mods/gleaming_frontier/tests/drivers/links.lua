-- Gleaming Frontier PRs 8 and 9 in the real game: the rows on Gleaming
-- Records' RECORDS page, the AGENDA's rows, GUIDE entries and call, and the
-- Frontier tab of the debug menu.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> \
--   DRIVER_MODS="gleaming_frontier gleaming_records gleaming_debug gleaming_agenda gleaming_ui gleaming_pokegear" \
--     tools/driver.sh mods/gleaming_frontier/tests/drivers/links.lua
--
-- Checks: RECORDS has Tower floor, Hall best and Arcade best with the
-- mod's records; the AGENDA's You page has the BP and the records, its
-- Today page a saved run; the GUIDE has the four entries; the call waits on
-- the fourth badge; the debug menu's Frontier tab by the pad, its rows read
-- and change the run (a boss picked sends the player to its floor's
-- hallway, the hallway's door leads to the boss picked).  Shots in
-- SHOT_DIR (frontier-links-*.png).
local U = require("tests.drivers.util")
local TrainerCard = require("src.ui.gen2.TrainerCard")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  os.execute(("mkdir -p %q"):format(out))
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[frontier-links] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    local verdict = fails == 0 and "PASS all claims" or (fails .. " claims failed")
    print("[frontier-links] " .. verdict .. " -- shots in " .. out)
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
  local loader = game.mods
  for _, id in ipairs({ "gleaming_frontier", "gleaming_records", "gleaming_debug", "gleaming_agenda" }) do
    local entry = loader and loader.mods and loader.mods[id]
    ok(entry ~= nil and entry.state == "loaded", "%s loaded (%s)", id, tostring(entry and entry.state))
  end
  local ex, records, agenda = loader.exports.gleaming_frontier, loader.exports.gleaming_records,
    loader.exports.gleaming_agenda
  if not ok(ex and ex.links and records and agenda and game.save, "a game is up") then return finish() end
  local d, world, save = ex.links, game.world, game.save
  local Run, R = ex.Run, ex.Run.R

  -- Some records.
  d.setCount(345)
  local s = d.run()
  s.best, s.wins, s.runs = 10, 2, 5
  local h = d.hall()
  h.streak, h.record = 3, 17
  d.saveHall(h)
  local a = d.arcade()
  a.streak, a.record = 0, 9
  d.saveArcade(a)

  -- RECORDS.
  local byKey = {}
  for _, r in ipairs(records.rows()) do byKey[r.key] = r end
  ok(byKey["gleaming_frontier.towerBest"] and byKey["gleaming_frontier.towerBest"].value == "10",
    "RECORDS: Tower floor 10")
  ok(byKey["gleaming_frontier.hallBest"] and byKey["gleaming_frontier.hallBest"].value == "17",
    "RECORDS: Hall best 17")
  ok(byKey["gleaming_frontier.arcadeBest"] and byKey["gleaming_frontier.arcadeBest"].value == "9",
    "RECORDS: Arcade best 9")
  world:warpToMapId("OLIVINE_CITY", 13, 22, "down")
  settle()
  local card = TrainerCard.new(game, { onClose = function() end })
  game.stack:push(card)
  U.wait(30)
  local crystal = (save.player and next(save.player.kantoBadges or {}) ~= nil) and 3 or 2
  card.page = crystal
  U.wait(10)
  tapWait("right", 30)
  for _ = 1, 4 do tapWait("down", 8) end
  U.wait(30)
  ok(U.still(game, out .. "/frontier-links-1-records.png"), "shot frontier-links-1-records.png")
  while top() == card do game.stack:pop() end
  settle()

  -- The AGENDA.
  local function rowOf(page, title)
    for _, r in ipairs(agenda.rows(page)) do if r.title == title then return r end end
  end
  local bp = rowOf("you", "Battle Points")
  ok(bp and bp.count == 345, "You: Battle Points 345 (%s)", bp and tostring(bp.count) or "none")
  ok((rowOf("you", "Tower floor") or {}).count == 10, "You: Tower floor 10")
  ok((rowOf("you", "Hall streak") or {}).count == 17, "You: Hall streak 17")
  ok((rowOf("you", "Arcade streak") or {}).count == 9, "You: Arcade streak 9")
  ok(rowOf("today", "Trial Isle run") == nil, "Today: no run saved")
  do
    local run = d.run()
    run.active, run.floor, run.bp, run.bag, run.seed = true, 6, 18, false, 777
    run.doors = R.rollDoors(777, 6)
  end
  local runRow = rowOf("today", "Trial Isle run")
  ok(runRow and runRow.detail == "Floor 6 - 18 BP", "Today: the saved run (%s)",
    runRow and tostring(runRow.detail) or "none")
  local guide = {}
  for _, g in ipairs(agenda.guide()) do guide[g.title] = true end
  local n = 0
  for _, g in ipairs(ex.Agenda and ex.Agenda.GUIDE or {}) do
    if guide[g[1]] then n = n + 1 end
  end
  ok(n == 4, "the four GUIDE entries (%d)", n)
  ok(not d.canSail(), "no fourth badge: the isle's call waits")
  for _, b in ipairs({ "ZEPHYR", "HIVE", "PLAIN", "FOG" }) do save.player.badges[b] = true end
  local EngineFlags = require("src.core.gen2.EngineFlags")
  for _, b in ipairs({ "ZEPHYR", "HIVE", "PLAIN", "FOG" }) do
    world:setEngineFlag(EngineFlags.id("ENGINE_" .. b .. "BADGE"), true)
  end
  ok(d.canSail(), "four badges: the call is due")

  -- The You page drawn.
  for _, f in ipairs({ "ENGINE_POKEGEAR", "ENGINE_RADIO_CARD", "ENGINE_MAP_CARD", "ENGINE_PHONE_CARD" }) do
    world:setEngineFlag(EngineFlags.id(f), true)
  end
  settle()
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
    U.wait(20)
    ok(U.still(game, out .. "/frontier-links-2-agenda-today.png"), "shot frontier-links-2-agenda-today.png")
    tapWait("right", 10)
    U.wait(20)
    ok(U.still(game, out .. "/frontier-links-3-agenda-you.png"), "shot frontier-links-3-agenda-you.png")
    for _ = 1, 6 do
      if not (top() and top().screenId == "Gen2Pokegear") then break end
      tapWait("b", 8)
    end
  end
  settle()

  -- The debug tab, by the pad (the START cursor on its first row: UP
  -- wraps to DEBUG, the last).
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
  page = openCard(page, "Frontier") or page
  ok(page.title == "Frontier", "the Frontier tab")
  local want = "BP, To Trial Isle, Run floor, Doors, ??? holds, Boss, Tower records, Hall rank, Hall streak, "
    .. "Arcade streak"
  ok(labels(page):find(want, 1, true) ~= nil, "the Frontier rows (%s)", labels(page))
  ok(rowValue(page, "BP") == "345", "BP 345 (%s)", tostring(rowValue(page, "BP")))
  ok(rowValue(page, "Run floor") == "6  18 BP  no PACK", "Run floor (%s)", tostring(rowValue(page, "Run floor")))
  goTo("Boss")
  U.wait(10)
  ok(U.still(game, out .. "/frontier-links-4-debug.png"), "shot frontier-links-4-debug.png")
  tapWait("a", 10)
  local list = top()
  ok(list and list.title == "Boss", "the Boss list (%s)", list and tostring(list.title) or "none")
  goTo("CLAIR  F5")
  U.wait(10)
  ok(U.still(game, out .. "/frontier-links-5-boss.png"), "shot frontier-links-5-boss.png")
  tapWait("a", 10)
  settle()
  ok(world.map and world.map.id == Run.HALL, "to the hallway (%s)", world.map and tostring(world.map.id))
  ok(d.run().floor == 5 and d.run().debugBoss == "CLAIR", "floor 5, Clair picked")
  local boss = Run.bossOf(ex.runEnv, d.run())
  ok(boss and boss.key == "CLAIR", "the hallway's boss is Clair (%s)", boss and boss.key or "none")
  ok(U.still(game, out .. "/frontier-links-6-hallway.png"), "shot frontier-links-6-hallway.png")
  finish()
end
