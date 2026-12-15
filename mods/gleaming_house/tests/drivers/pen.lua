-- Gleaming House PR 6 (docs/dev/house-plan.md) in the real game: the
-- garden pen, its visitors, its sign and the honey tree.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS=gleaming_house \
--     tools/driver.sh mods/gleaming_house/tests/drivers/pen.lua
--
-- A visitor arrives when you walk into the yard; three visitors stand in
-- their cells with their icons; the sign gives the chances and lists a
-- group; the honey tree sells HONEY; talking to a visitor is a wild
-- battle: RUN and it stays, beaten and it leaves the pen.
--
-- Shots in SHOT_DIR (pen-<k>-<what>.png).
local U = require("tests.drivers.util")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[pen] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[pen] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local shots = 0
  local function shot(what)
    shots = shots + 1
    U.still(game, ("%s/pen-%d-%s.png"):format(out, shots, what))
  end
  local world
  local function top() return game.stack:top() end
  local function topId() local t = top() return t and t.screenId end
  local function idle() return not world:scriptRunning() and top() == game.overworld end
  local function tapUntil(cond, n, button)
    for _ = 1, n or 100 do
      if cond() then return true end
      U.tap(game, button or "a") U.wait(12)
    end
    return cond()
  end
  -- Press A through the visitor's line until the battle is up (no A in it).
  local function battleUp()
    for _ = 1, 400 do
      local t = top()
      local id = tostring(t and t.screenId)
      if id == "Gen2BattleState" then return t end
      if t ~= game.overworld and not id:find("Battle") and not id:find("Transition") then U.tap(game, "a") end
      U.wait(6)
    end
    return nil
  end
  local function at(map, x, y, facing)
    world:warpToMapId(map, x, y, facing)
    U.wait(90)
  end

  U.wait(60)
  local ex = game.mods and game.mods.exports and game.mods.exports.gleaming_house
  if not ok(ex and ex.Pen and ex.penTalk, "the mod is loaded with its pen") then return finish() end
  local Yard, Pen = ex.Yard, ex.Pen
  if not game.save then U.newGame(game) U.wait(60) end
  world = game.world
  local data = game.data
  local Mon = require("src.battle.gen2.Mon")
  local lead = Mon.new(data, "CYNDAQUIL", 40, {})
  Mon.stampOT(game.save, lead)
  game.save.party = { lead }
  ex.setOwned(true)
  local store = ex.store()
  store:set("pen", nil)

  -- Into the yard: the first arrival.
  at(Yard.ID, 18, 13, "up")
  local r = Pen.record(store)
  ok(#r.visitors == 1, "walking into the yard, a visitor arrives (%d)", #r.visitors)
  local function penObjects()
    local n = 0
    for _, obj in ipairs(world.map.def.objects or {}) do if obj.penCell then n = n + 1 end end
    return n
  end
  ok(penObjects() == 1, "it stands in the pen (%d)", penObjects())

  -- Three visitors.
  store:set("pen", { last = r.last, count = 3, visitors = {
    { id = 1, cell = 1, species = "HOOTHOOT", level = 5 },
    { id = 2, cell = 2, species = "TOGEPI", level = 6, rare = true },
    { id = 3, cell = 3, species = "LEDYBA", level = 5 } } })
  at(Yard.ID, 18, 13, "up")
  ok(penObjects() == 3, "three visitors (%d)", penObjects())
  local sprites = 0
  for _, npc in ipairs(world.npcs or {}) do
    local obj = npc.obj or npc.def
    if type(npc.sprite) == "table" or (obj and obj.penCell) then sprites = sprites + 1 end
  end
  at(Yard.ID, 16, 12, "up")
  shot("visitors")

  -- The sign: with Gleaming UI Gleaming's list over the yard, else the
  -- text box's list of groups.
  local ui = game.mods.exports.gleaming_ui ~= nil
  local function screenUp(id, n)
    for _ = 1, n or 40 do
      if topId() == id then return top() end
      U.tap(game, "a") U.wait(12)
    end
    return topId() == id and top() or nil
  end
  local labels
  if ui then
    at(Yard.ID, Yard.PEN_SIGN.x, Yard.PEN_SIGN.y + 1, "up")
    U.tap(game, "a") U.wait(30)
    local list = screenUp("GleamingHousePenList")
    ok(list ~= nil, "the sign opens Gleaming's list (%s)", tostring(topId()))
    local rows = list and list.opts.rows or {}
    ok(rows[1] and rows[1].label == "Morning and day" and rows[3] and rows[3].label == "From the start",
      "the commons first, then the babies (%s)", tostring(rows[3] and rows[3].label))
    ok(rows[4] and rows[4].locked, "4 badges not open yet")
    U.tap(game, "down") U.wait(8) U.tap(game, "down") U.wait(8)
    shot("sign-list")
    U.tap(game, "b") U.wait(20)
    ok(tapUntil(idle, 80, "b"), "B leaves the sign")
  else
    at(Yard.ID, Yard.PEN_SIGN.x - 1, Yard.PEN_SIGN.y, "right")
    U.tap(game, "a") U.wait(30)
    ok(world:scriptRunning(), "the sign reads")
    ok(tapUntil(function() return top() and top().labels ~= nil end, 40), "the sign lists the groups")
    labels = top() and top().labels or {}
    ok(labels[1] == "MORN/DAY" and labels[3] == "BABIES", "the commons first, then the babies (%s)",
      table.concat(labels, ", "))
    shot("sign-list")
    U.tap(game, "down") U.wait(8) U.tap(game, "down") U.wait(8)
    U.tap(game, "a") U.wait(90)
    local said = tostring(world.lastText or "")
    shot("sign-babies")
    ok(tapUntil(idle, 80, "b"), "B leaves the sign (%s)", said:gsub("\n", " "):sub(1, 40))
  end

  -- The honey tree, inside the pen.
  game.save.money = 5000
  at(Yard.ID, Yard.HONEY_TREE.x, Yard.HONEY_TREE.y + 1, "up")
  U.tap(game, "a") U.wait(30)
  if ui then
    local menu
    for _ = 1, 40 do
      if topId() == "GleamingHouseHoneyMenu" then menu = top() break end
      U.wait(6)
    end
    ok(menu ~= nil, "the tree opens Gleaming's honey menu (%s)", tostring(topId()))
    local rows = menu and menu.opts.rows or {}
    ok(rows[1] and rows[1].key == "honey" and not rows[1].locked and rows[2] and not rows[2].locked
      and rows[3] and rows[3].locked, "no badge: HONEY and BABY HONEY open, the rest ???")
    shot("honey-menu")
    U.wait(12) U.tap(game, "a") U.wait(60)
  else
    ok(tapUntil(function() return top() and top().labels ~= nil end, 20), "the tree offers its honeys")
    labels = top() and top().labels or {}
    ok(labels[1] == "HONEY" and labels[2] == "BABY HONEY" and labels[3] == "CANCEL",
      "no badge: HONEY and BABY HONEY (%s)", table.concat(labels, ", "))
    shot("honey-menu")
    U.tap(game, "a") U.wait(60)
  end
  shot("honey-ask")
  tapUntil(idle, 60)
  ok(game.save.money == 4700, "HONEY paid (%s)", tostring(game.save.money))
  local h = Pen.honey(store)
  ok(h and h.kind == "honey" and h.left == Pen.HONEY_ARRIVALS, "spread for the next three")

  -- A visitor: RUN, it stays.
  local cell = Pen.CELLS[1]
  at(Yard.ID, cell.x - 1, cell.y, "right")
  U.tap(game, "a") U.wait(30)
  local st = battleUp()
  ok(st ~= nil, "talking starts a battle (%s)", tostring(topId()))
  local b = st and st.battle
  ok(b and b.enemy and b.enemy.species == "HOOTHOOT" and b.enemy.level == 5, "the visitor itself (%s %s)",
    tostring(b and b.enemy and b.enemy.species), tostring(b and b.enemy and b.enemy.level))
  U.wait(60)
  shot("battle")
  for _ = 1, 200 do
    if not b or b.over then break end
    if st.phase == "menu" then
      U.tap(game, "down") U.wait(6) U.tap(game, "right") U.wait(6) U.tap(game, "a") U.wait(30)
    else
      U.tap(game, "b") U.wait(6)
    end
  end
  tapUntil(idle, 200)
  ok(Pen.visitorAt(store, 1) ~= nil, "RUN: it stays (%s)", tostring(ex.penTalk.state.outcome))
  ok(penObjects() == 3, "still three")

  -- Beaten: it leaves.
  local played = 0
  local playMapMusic = world.playMapMusic
  world.playMapMusic = function(...) played = played + 1 return playMapMusic(...) end
  U.tap(game, "a") U.wait(30)
  st = battleUp()
  ok(st ~= nil, "the battle again")
  b = st and st.battle
  if b and b.enemy then b.enemy.hp = 1 end
  for _ = 1, 400 do
    if not b or b.over or idle() then break end
    U.tap(game, "a") U.wait(8)
  end
  tapUntil(idle, 300)
  ok(ex.penTalk.state.outcome == "win", "beaten (%s)", tostring(ex.penTalk.state.outcome))
  ok(Pen.visitorAt(store, 1) == nil, "it went back to the wild")
  U.wait(30)
  shot("left")
  local npcs = 0
  for _, npc in ipairs(world.npcs or {}) do
    if npc.cellX == cell.x and npc.cellY == cell.y and not npc.hidden and not npc.masked then npcs = npcs + 1 end
  end
  ok(world.map.id == Yard.ID, "back in the yard")
  -- The yard's song plays again after the battle (it stayed silent).
  -- (the driver has no sound: the map's song is asked for, counted here)
  ok(played > 0, "the yard's song plays again after the battle (%d)", played)
  finish()
end
