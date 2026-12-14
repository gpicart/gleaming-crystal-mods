-- Gleaming Rivals PR 6 in the real game: the Rivals tab of gleaming_debug.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_rivals gleaming_debug gleaming_ui" \
--     tools/driver.sh mods/gleaming_rivals/tests/drivers/debug.lua
--
-- Checks: the tab's rows by the pad; the Meetings list (seven, each with
-- its state); A on meeting 6 goes to Route 27 and Kris's meeting runs to
-- the end (present given, marked done) whatever the story says; "Meetings
-- again" clears it; the Teams list (eight) and a test battle against the
-- Mt. Silver team.  Cap and Laser (pull request 9): the Rival battles list
-- (eleven, Cap 1 due), the Scenes list (five), the Ending's stage.
-- Screenshots in SHOT_DIR (rivals-debug-*.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[rivals-debug] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    local verdict = fails == 0 and "PASS all claims" or (fails .. " claims failed")
    print("[rivals-debug] " .. verdict .. " -- shots in " .. out)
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
  local function openTab()
    -- Crystal's START menu keeps its cursor: from the top, up is the last row.
    require("src.ui.gen2.StartMenu").lastIndex = 1
    for _ = 1, 30 do
      if top() and top().items then break end
      tapWait("start", 10)
    end
    toDebugRow()
    tapWait("a", 10)
    if not (top() and top().screenId == "GleamingDebugList") then return nil end
    goTo("Mods")
    tapWait("a", 10)
    local page = top()
    page = openCard(page, "Rivals") or page
    return page
  end

  local run = function()
    U.wait(60)
    local loader = game.mods
    local ex = loader.exports.gleaming_rivals
    if not ok(ex and ex.Meetings and loader.exports.gleaming_debug, "both mods loaded") then return finish() end
    local data, save, world = game.data, game.save, game.world
    local ids = require("src.core.gen2.FlagIds").events(data.gen2Constants)
    for _, id in ipairs({ ids.EVENT_GOT_A_POKEMON_FROM_ELM, ids.EVENT_GOT_CYNDAQUIL_FROM_ELM,
        ex.Lab.FLAG_MET, ex.Lab.FLAG_DONE }) do
      world.events:set(id, true)
    end
    save.player.badges = save.player.badges or {}
    save.player.badges.ZEPHYR = true
    save.party = { Mon.new(data, "TYPHLOSION", 100, { moves = { { id = "FLAMETHROWER", pp = 60, maxPp = 60 } } }) }
    Mon.stampOT(save, save.party[1])
    ok(loader.exports.gleaming_debug.Debug.warp(game, "VIOLET_CITY"), "warped to Violet City")
    U.wait(60)

    local page = openTab()
    if not ok(page and page.title == "Rivals", "the Rivals tab is open") then return finish() end
    ok(labels(page):find("Kris, Number, Lab, Next meeting, Meetings, Teams, Meetings again", 1, true) ~= nil,
      "the rows (%s)", labels(page))
    print("[rivals-debug] values: " .. values(page))
    goTo("Next meeting")
    U.wait(10)
    shot("rivals-debug-1-tab.png")

    goTo("Meetings")
    tapWait("a", 10)
    local list = top()
    ok(list.title == "Meetings" and #(list.rows or {}) == 7, "the Meetings list (%s)", labels(list))
    print("[rivals-debug] meetings: " .. values(list))
    ok(list.rows[1].value == "due" and list.rows[2].value == "later", "2 due, 3 later (%s, %s)",
      tostring(list.rows[1].value), tostring(list.rows[2].value))
    goTo("6 ROUTE_27")
    U.wait(10)
    shot("rivals-debug-2-meetings.png")
    local itemId
    for id, item in pairs(data.items) do
      if type(item) == "table" and item.index == ex.Meetings.LIST[6].present.item then itemId = id end
    end
    local before = (save.inventory and save.inventory[itemId]) or 0
    tapWait("a", 30)
    U.wait(60)
    ok(world.map and (world.map.def and world.map.def.id or world.map.id) == "ROUTE_27", "on Route 27")
    ok(world:scriptRunning(), "the meeting runs")
    U.wait(150)
    shot("rivals-debug-3-meeting.png")
    for _ = 1, 3000 do
      U.tap(game, "a")
      U.wait(6)
      if world.events:get(ex.Meetings.doneFlag(6)) and not world:scriptRunning()
          and game.stack:top() == game.overworld then break end
    end
    ok(world.events:get(ex.Meetings.doneFlag(6)), "meeting 6 done")
    local now = (save.inventory and save.inventory[itemId]) or 0
    ok(now == before + 2, "the present (%d -> %d)", before, now)

    page = openTab()
    print(("[rivals-debug] reopened: %s tab %s"):format(tostring(top() and top().screenId),
      tostring(page and page.title)))
    goTo("Meetings again")
    tapWait("a", 10)
    ok(not world.events:get(ex.Meetings.doneFlag(6)), "Meetings again: 6 not done")
    -- Cap and Laser.
    ok(labels(page):find("Cap & Laser, Rival battles, Rival teams, Scenes, Scenes again, Ending", 1, true) ~= nil,
      "Cap and Laser's rows")
    goTo("Rival battles")
    tapWait("a", 10)
    list = top()
    ok(list.title == "Rival battles" and #(list.rows or {}) == 11, "eleven story battles (%d)", #(list.rows or {}))
    ok(list.rows[1].label == "Cap 1 ROUTE_31_VIOLET_GATE" and list.rows[1].value == "due",
      "Cap 1 due (%s %s)", tostring(list.rows[1].label), tostring(list.rows[1].value))
    print("[rivals-debug] battles: " .. values(list))
    U.wait(10)
    shot("rivals-debug-5-rival-battles.png")
    tapWait("b", 10)
    goTo("Scenes")
    tapWait("a", 10)
    list = top()
    ok(list.title == "Scenes" and #(list.rows or {}) == 5, "five scenes (%d)", #(list.rows or {}))
    print("[rivals-debug] scenes: " .. values(list))
    U.wait(10)
    shot("rivals-debug-6-scenes.png")
    tapWait("b", 10)
    page = top()
    local stage
    for _, row in ipairs(page.rows or {}) do if row.label == "Ending" then stage = row.value end end
    ok(stage == "none", "the ending: none yet (%s)", tostring(stage))
    goTo("Teams")
    tapWait("a", 10)
    list = top()
    ok(list.title == "Teams" and #(list.rows or {}) == 8, "the Teams list (%s)", labels(list))
    goTo("8 SILVER_CAVE_OUTSIDE")
    tapWait("a", 30)
    local battle
    for _ = 1, 200 do
      local t = top()
      if t and t.battle then battle = t.battle break end
      U.wait(5)
    end
    ok(battle ~= nil and battle.enemyParty and #battle.enemyParty == 6, "a test battle with the Mt. Silver team (%s)",
      tostring(battle and battle.enemyParty and #battle.enemyParty))
    U.wait(120)
    shot("rivals-debug-4-battle.png")
    finish()
  end
  local okRun, err = xpcall(run, debug.traceback)
  if not okRun then
    print("[rivals-debug] FAIL error: " .. tostring(err))
    love.event.quit(1)
  end
end
