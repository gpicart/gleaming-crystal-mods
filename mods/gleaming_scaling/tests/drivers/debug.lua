-- Gleaming Scaling PR 4 in the real game: Crystal from the player's own ROM,
-- with gleaming_debug installed beside the mod.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_scaling/tests/drivers/debug.lua
--
-- Checks, the bags: with a party at 58, Pryce's battle (BOSSES, his team up
-- to 60) carries a Full Restore where Crystal gives him a Hyper Potion; with
-- LEVEL SCALING OFF it is Crystal's Hyper Potion again; a Pokefan's raised
-- Berry (ALL) is a Gold Berry.  The debug rows, driven with the pad: the
-- Mods page's Scaling tab with the three options and three rows; Preview a
-- team on the Bosses tab, Pryce's team and bag; Wild here on Route 29 and
-- a fight against its first slot as WILD SCALING rolls it.  Screenshots in
-- SHOT_DIR (scaling-debug-*.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Trainers = require("src.world.gen2.Trainers")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[scaling-debug] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    local verdict = fails == 0 and "PASS all claims" or (fails .. " claims failed")
    print("[scaling-debug] " .. verdict .. " -- shots in " .. out)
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

  U.wait(60)
  local loader = game.mods
  for _, id in ipairs({ "gleaming_debug", "gleaming_scaling" }) do
    local entry = loader and loader.mods and loader.mods[id]
    ok(entry ~= nil and entry.state == "loaded", "%s loaded (%s)", id, tostring(entry and entry.state))
  end
  local world, data, save = game.world, game.data, game.save
  if not ok(world and world.map and data.trainers, "the Crystal world booted") then return finish() end

  local function setOption(key, value)
    loader.modOptions = loader.modOptions or {}
    loader.modOptions.gleaming_scaling = loader.modOptions.gleaming_scaling or {}
    loader.modOptions.gleaming_scaling[key] = value
  end

  local function record(classId, test)
    local class = data.trainers.classes[classId]
    for i, row in ipairs(class and class.trainers or {}) do
      if not test or test(row) then return Trainers.lookup(data.trainers, class.index, i), row end
    end
  end

  -- Opens a trainer's battle, reads its bag and team, ends it.
  local function fight(rec)
    for _, mon in ipairs(save.party) do mon.hp = mon.maxHp end
    world:startScriptedBattle(rec, nil, function() end)
    local screen
    for _ = 1, 600 do
      U.wait(1)
      local t = top()
      if t and t.battle then screen = t break end
    end
    if not screen then return nil end
    local b = screen.battle
    local items = {}
    for i, id in ipairs(b.trainer and b.trainer.items or {}) do items[i] = id end
    local party = {}
    for i, mon in ipairs(b.enemyParty or {}) do
      party[i] = { species = mon.species, level = mon.level, item = mon.item }
    end
    for _ = 1, 2000 do
      if top() ~= screen then break end
      if screen.phase == "menu" then
        for _, m in ipairs(b.enemyParty or {}) do m.hp = 0 end
        b.enemy.hp = 0
      end
      tapWait("a", 2)
    end
    U.wait(20)
    return items, party
  end

  save.party = { Mon.new(data, "TYPHLOSION", 58), Mon.new(data, "PIDGEOT", 58), Mon.new(data, "GOLEM", 58) }
  for _, mon in ipairs(save.party) do Mon.stampOT(save, mon) end
  save.boxes = {}
  setOption("scaleFrom", "party")
  setOption("wildScaling", false)

  -- The bags.
  setOption("levelScaling", "bosses")
  local items, party = fight((record("PRYCE")))
  ok(items ~= nil, "Pryce's battle opened")
  if items then
    local lv = {}
    for i, m in ipairs(party) do lv[i] = m.species .. " " .. m.level end
    print("[scaling-debug] Pryce now: " .. table.concat(lv, ", ") .. "; bag: " .. table.concat(items, ","))
    ok(party[#party].level == 60, "BOSSES: Pryce's highest at 60 (%d)", party[#party].level)
    ok(items[1] == "FULL_RESTORE", "his Hyper Potion is a Full Restore (%s)", tostring(items[1]))
  end
  ok(data.trainers.classes.PRYCE.items[1] == "HYPER_POTION", "the class keeps Crystal's bag")
  setOption("levelScaling", "off")
  items = fight((record("PRYCE")))
  ok(items and items[1] == "HYPER_POTION", "OFF: Crystal's Hyper Potion (%s)", tostring(items and items[1]))

  setOption("levelScaling", "all")
  local fanRec, fanRow = record("POKEFANM", function(row)
    for _, m in ipairs(row.party or {}) do if m.item == "BERRY" then return true end end
    return false
  end)
  if ok(fanRec ~= nil, "a Pokefan with a Berry (%s)", tostring(fanRow and fanRow.id)) then
    local _, fan = fight(fanRec)
    local gold, berry = 0, 0
    for _, m in ipairs(fan or {}) do
      if m.item == "GOLD_BERRY" then gold = gold + 1 elseif m.item == "BERRY" then berry = berry + 1 end
    end
    ok(gold > 0 and berry == 0, "ALL: the raised Berries are Gold Berries (%d gold, %d plain)", gold, berry)
  end
  setOption("levelScaling", "bosses")

  -- The debug rows: on Route 29, by the pad.
  local Debug = loader.exports.gleaming_debug.Debug
  ok(Debug.warp(game, "ROUTE_29"), "warped to Route 29")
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
  page = openCard(page, "Scaling") or page
  ok(labels(page) == "LEVEL SCALING, WILD SCALING, SCALE FROM, Reference, Preview a team, Wild here",
    "the Scaling rows (%s)", labels(page))
  print("[scaling-debug] values: " .. values(page))
  ok(page.rows[4].value == "58  (box 58)", "the reference (%s)", tostring(page.rows[4].value))
  goTo("Preview a team")
  shot("scaling-debug-1-tab.png")

  tapWait("a", 10)
  local classes = top()
  ok(classes.title == "Preview a team", "the classes (%s)", tostring(classes.title))
  print("[scaling-debug] bosses: " .. labels(classes))
  ok(goTo("Pryce") or goTo("Leader Pryce"), "Pryce is on the Bosses tab")
  shot("scaling-debug-2-classes.png")
  tapWait("a", 10)
  local team = top()
  print("[scaling-debug] Pryce's preview: " .. labels(team) .. " / " .. values(team))
  local bagRow
  for _, r in ipairs(team.rows or {}) do if r.label == "Bag: Hyper Potion" then bagRow = r end end
  ok(bagRow and bagRow.value == "Full Restore", "the preview's bag (%s)", tostring(bagRow and bagRow.value))
  goTo("Fight")
  shot("scaling-debug-3-team.png")
  tapWait("b", 10)
  tapWait("b", 10)

  goTo("Wild here")
  ok(top().rows[6].value == "Route 29", "Wild here names the map (%s)", tostring(top().rows[6].value))
  tapWait("a", 10)
  local wild = top()
  for _ = 1, 4 do
    if wild.tabs and wild.tabs[wild.tab] == "Day" then break end
    tapWait("select")
  end
  print("[scaling-debug] Route 29 day: " .. labels(wild) .. " / " .. values(wild))
  ok(#(wild.rows or {}) == 7, "seven day slots (%d)", #(wild.rows or {}))
  local first = wild.rows[1] and wild.rows[1].value
  ok(first and first:match("48$") or first and first:match("4%d$"), "raised toward 48 (%s)", tostring(first))
  shot("scaling-debug-4-wild.png")
  tapWait("a", 10)
  local screen
  for _ = 1, 900 do
    U.wait(1)
    local t = top()
    if t and t.battle then screen = t break end
  end
  if ok(screen ~= nil, "the wild battle is up") then
    for _ = 1, 900 do
      if screen.phase == "menu" then break end
      tapWait("a", 2)
    end
    local e = screen.battle.enemy
    local name = data.pokemon[e.species] and data.pokemon[e.species].name or e.species
    ok(first and first:upper():gsub("%s+", " ") == (tostring(name):upper() .. " " .. e.level),
      "the wild Pokemon is the row's (%s Lv %d, row %s)", tostring(e.species), e.level, tostring(first))
    shot("scaling-debug-5-battle.png")
    screen.battle.outcome = "run"
    screen:finishBattle()
  end
  finish()
end
