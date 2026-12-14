-- Gleaming Rockets PR 5 in the real game: the AGENDA's entries and the
-- debug tab.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> \
--     DRIVER_MODS="gleaming_ui gleaming_pokegear gleaming_agenda gleaming_debug gleaming_rockets" \
--     tools/driver.sh mods/gleaming_rockets/tests/drivers/closing.lua
--
-- Checks: before the Radio Tower is free, no Team Rocket row, mark, news
-- or call; once it is free and the heist is moved to the Radio Tower, the
-- AGENDA's Today page has the "Team Rocket" row (the place, the days left),
-- A on it opens the map on Goldenrod with the rocket mark, the news line
-- and the call are due, the GUIDE has its entry; the debug menu's Rockets
-- tab shows the heist and the squad, moves it with "Move heist", fights a
-- member as a test battle (nothing marked), and a squad driven out turns
-- the row into a tick.  Shots in SHOT_DIR (rockets-closing-*.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local EngineFlags = require("src.core.gen2.EngineFlags")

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
  local function press(btn, n)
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
      press(row < wantRow and "down" or row > wantRow and "up" or cards.index < want and "right" or "left", 2)
    end
    press("a", 10)
    local page = game.stack:top()
    return page ~= cards and page.title == name and page or nil
  end
  -- START's cursor to DEBUG, its last row: up wraps there on the plain
  -- list; on Gleaming Menus' phone grid it steps right, else down.
  local function toDebugRow()
    local menu = game.stack:top()
    if not (menu and menu.items) then return end
    if not menu.list then return press("up", 8) end
    for _ = 1, 20 do
      if menu.list.index == #menu.items then return end
      local was = menu.list.index
      press("right", 4)
      if menu.list.index == was then press("down", 4) end
    end
  end
  local n = 0
  local function shot(what)
    n = n + 1
    U.wait(6)
    U.still(game, ("%s/rockets-closing-%d-%s.png"):format(out, n, what))
  end
  local function labels(page)
    local t = {}
    for i, r in ipairs(page and page.rows or {}) do t[i] = tostring(r.label) end
    return table.concat(t, ", ")
  end
  local function rowValue(page, label)
    for _, r in ipairs(page.rows or {}) do
      if r.label == label then
        local v = r.value
        if type(v) == "function" then v = v() end
        return v
      end
    end
  end
  local function goTo(label)
    -- Back from a mod's page on the Mods page's cards: B to the root first.
    if top() and top().cards then press("b", 10) end
    local page = top()
    local want
    for i, r in ipairs(page.rows or {}) do if r.label == label then want = i end end
    if not want then return false end
    for _ = 1, 300 do
      if page.index == want then return true end
      press(page.index < want and "down" or "up", 2)
    end
    return page.index == want
  end

  U.wait(60)
  local loader = game.mods
  for _, id in ipairs({ "gleaming_agenda", "gleaming_debug", "gleaming_rockets" }) do
    local entry = loader and loader.mods and loader.mods[id]
    ok(entry ~= nil and entry.state == "loaded", "%s loaded (%s%s)", id, tostring(entry and entry.state),
      entry and entry.error and (": " .. tostring(entry.error)) or "")
  end
  local world, data, save = game.world, game.data, game.save
  if not ok(world and world.map, "the Crystal world booted") then return finish() end
  local ex, agenda = loader.exports.gleaming_rockets, loader.exports.gleaming_agenda
  local ids = {}
  for i, name in ipairs(data.gen2Constants.eventFlagOrder) do ids[name] = i - 1 end

  local function rocketRow()
    for _, r in ipairs(agenda.rows("today")) do if r.title == "Team Rocket" then return r end end
  end
  local function rocketMark()
    for _, m in ipairs(agenda.marks()) do if m.icon == "rocket" then return m end end
  end
  local function news()
    for _, line in ipairs(agenda.news()) do
      if tostring(type(line) == "table" and line.text or line):find("Team Rocket") then return line end
    end
  end
  local function call()
    for _, c in ipairs(agenda.calls({})) do if c.id == "gleaming_rockets.call" then return c end end
  end
  local guide
  for _, g in ipairs(agenda.guide()) do if g.title == "Team Rocket" then guide = g end end
  ok(guide ~= nil, "the GUIDE entry Team Rocket")

  world:warpToMapId("GOLDENROD_CITY", 12, 20, "down")
  U.wait(30)
  ok(rocketRow() == nil and rocketMark() == nil and news() == nil and call() == nil,
    "before the Radio Tower is free: no row, mark, news or call")

  -- The Radio Tower free; the heist moved there.
  world.events:set(ids.EVENT_CLEARED_RADIO_TOWER, true)
  for _, f in ipairs({ "ENGINE_POKEGEAR", "ENGINE_RADIO_CARD", "ENGINE_MAP_CARD", "ENGINE_PHONE_CARD" }) do
    world:setEngineFlag(EngineFlags.id(f), true)
  end
  ok(ex.force("radio_tower"), "the heist moved to the Radio Tower")
  local r = rocketRow()
  ok(r and r.detail and r.detail:find("^Radio Tower %- ") and r.map == "RADIO_TOWER_1F", "the Today row: %s",
    r and tostring(r.detail) or "none")
  ok(rocketMark() and rocketMark().map == "RADIO_TOWER_1F", "the map's mark at the Radio Tower")
  ok(news() ~= nil, "the news line")
  ok(call() ~= nil, "the neighbour's call is due")

  -- The AGENDA card in the Pokegear.
  local Card = agenda.Card
  game:openStartMenuItem("pokegear")
  local gear
  for _ = 1, 180 do
    local t = top()
    if t and t.screenId == "Gen2Pokegear" then gear = t break end
    U.wait(1)
  end
  if ok(gear ~= nil, "the Pokegear opened") then
    U.wait(20)
    for _ = 1, 3 do press("right") end
    press("a", 10)
    local st = Card.state(gear)
    local idx
    for i, row in ipairs(Card.last and Card.last.rows or {}) do if row.title == "Team Rocket" then idx = i end end
    ok(idx ~= nil, "the AGENDA's Today page lists Team Rocket")
    if idx then st.page, st.cursor, st.top = "today", idx, 1 end
    U.wait(8)
    shot("agenda-today")
    press("a", 12)
    ok(gear:card() and gear:card().id == "map" and Card.opened == "RADIO_TOWER_1F",
      "A on the row: the map there (%s)", tostring(Card.opened))
    U.wait(10)
    shot("map-mark")
    for _ = 1, 10 do
      if not (top() and top().screenId == "Gen2Pokegear") then break end
      press("b", 8)
    end
  end

  -- The debug menu's Rockets tab.
  save.party = { Mon.new(data, "MEWTWO", 100, { moves = { { id = "THUNDERBOLT", pp = 60, maxPp = 60 } } }) }
  Mon.stampOT(save, save.party[1])
  for _ = 1, 600 do
    if not top() and world:acceptsMenuInput() then break end
    U.wait(1)
  end
  for _ = 1, 30 do
    if top() and top().items then break end
    press("start", 10)
  end
  toDebugRow()
  press("a", 10)
  if not ok(top() and top().screenId == "GleamingDebugList", "the debug menu is open") then return finish() end
  goTo("Mods")
  press("a", 10)
  local page = top()
  page = openCard(page, "Rockets") or page
  ok(labels(page) == "ROCKET HEISTS, ROCKET TEAMS, Heist now, Squad, Prize, Move heist, Fresh squad, "
    .. "Fight a member, Story teams", "the Rockets rows (%s)", labels(page))
  ok(tostring(rowValue(page, "Heist now")):find("^Radio Tower %dd$") ~= nil, "Heist now: %s",
    tostring(rowValue(page, "Heist now")))
  ok(rowValue(page, "Squad") == "g g g e", "Squad: %s", tostring(rowValue(page, "Squad")))
  goTo("Heist now")
  shot("debug-tab")

  goTo("Move heist")
  press("a", 10)
  local list = top()
  ok(list.title == "Move heist" and #(list.rows or {}) == 8, "the places list (%s)", labels(list))
  goTo("Union Cave")
  press("a", 10)
  ok(ex.today() and ex.today().place.id == "union_cave", "moved to Union Cave")
  press("b", 10)

  goTo("Fight a member")
  press("a", 10)
  goTo("Executive")
  press("a", 10)
  local screen
  for _ = 1, 900 do
    U.wait(1)
    local t = top()
    if t and t.battle then screen = t break end
  end
  if ok(screen ~= nil, "the test battle against the executive is up") then
    for _ = 1, 600 do
      if screen.phase == "menu" then break end
      press("a", 2)
    end
    shot("debug-battle")
    screen.battle.outcome = "run"
    screen:finishBattle()
    U.wait(60)
  end
  ok(ex.today() and not ex.today().record.beaten[4], "a test battle marks nothing")

  -- Driven out: the row's tick, no mark, no news.
  for slot = 1, 4 do ex.beat(slot) end
  r = rocketRow()
  ok(r and r.done and r.detail == "Driven out of Union Cave", "driven out: %s", r and tostring(r.detail) or "none")
  ok(rocketMark() == nil and news() == nil, "no mark and no news once they are gone")
  finish()
end
