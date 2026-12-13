-- Gleaming Daily PR 7 in the real game: the daily missions.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_daily/tests/drivers/missions.lua
--
-- Checks: the cork board hangs on the top wall of every Pokemon Center
-- (two objects, the Indigo Plateau's too); before the Pokegear the board
-- says so and there are no missions; with it, three; reading the board
-- shows them with their progress; a trainer battle won, a wild Pokemon
-- knocked out, a catch and a step move the counters; a mission done pays
-- its item and the money at the next quiet moment, once; MISSIONS OFF
-- takes the board away.
local U = require("tests.drivers.util")
local Runtime = require("src.mods.Runtime")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  os.execute(("mkdir -p %q"):format(out))
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[missions] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    local verdict = fails == 0 and "PASS all claims" or (fails .. " claims failed")
    print("[missions] " .. verdict .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local exports = loader and loader.exports and loader.exports.gleaming_daily
  if not ok(exports ~= nil and game.save ~= nil, "the mod and a save are there") then return finish() end
  local world, data, save = game.world, game.data, game.save
  local M = exports.Missions

  local Mon = require("src.battle.gen2.Mon")
  local lead = Mon.new(data, "TYPHLOSION", 40, {})
  Mon.stampOT(save, lead)
  lead.hp = lead.maxHp
  save.party = { lead }

  local function settle()
    U.wait(60)
    for _ = 1, 600 do
      if not game.stack:top() and world:acceptsMenuInput() then break end
      U.tap(game, "b")
      U.wait(2)
    end
    U.wait(40)
  end
  local function boards()
    local list = {}
    for _, n in ipairs(world.npcs or {}) do
      if n.def and n.def.gleamingDaily == "board" then list[#list + 1] = n end
    end
    table.sort(list, function(a, b) return a.cellX < b.cellX end)
    return list
  end
  local function goTo(map, x, y, facing)
    world:warpToMapId(map, x, y, facing or "up")
    settle()
  end

  -- Every Center has its board.
  local missing = {}
  for id in pairs(data.gen2Maps) do
    if type(id) == "string" and id:match("POKECENTER_1F$") then
      world:warpToMapId(id, 3, 5, "up")
      U.wait(4)
      local b = boards()
      if #b ~= 2 or b[1].cellY ~= 0 or b[2].cellX ~= b[1].cellX + 1 then missing[#missing + 1] = id end
    end
  end
  ok(#missing == 0, "a board of two cells on the top wall of every Pokemon Center: missing %s",
    table.concat(missing, ", "))

  local EngineFlags = require("src.core.gen2.EngineFlags")
  local gear = EngineFlags.id("ENGINE_POKEGEAR")
  world:setEngineFlag(gear, false)
  goTo("CHERRYGROVE_POKECENTER_1F", 6, 1, "up")
  local b = boards()
  ok(#b == 2 and b[1].cellX == 6, "Cherrygrove's board at (6,0)-(7,0) (%s)", b[1] and b[1].cellX or "none")
  U.still(game, out .. "/missions-board.png")
  ok(exports.missions() == nil, "no missions before the Pokegear")

  -- The words of a text box on the stack, whatever its shape.
  local function flat(v, acc, depth)
    if type(v) == "string" then acc[#acc + 1] = v
    elseif type(v) == "table" and depth < 3 then
      for _, x in ipairs(v) do flat(x, acc, depth + 1) end
      if type(v.text) == "string" then acc[#acc + 1] = v.text end
    end
    return acc
  end
  local function textOf(top)
    local acc = flat(top.pages or top.text or top.message, {}, 0)
    return #acc > 0 and table.concat(acc, "|") or nil
  end

  -- Reads the board from below; the pages shown.
  local function read(shot)
    local pl = world.player
    pl.cellX, pl.cellY, pl.px, pl.py, pl.facing = 6, 1, 6 * 16, 16, "up"
    U.wait(4)
    U.tap(game, "a")
    local pages, last = {}, nil
    for i = 1, 400 do
      U.wait(2)
      local top = game.stack:top()
      local text = top and textOf(top)
      if text and text ~= last then
        pages[#pages + 1] = tostring(text)
        last = text
        if shot and #pages == 2 then U.wait(70) U.still(game, out .. "/missions-read.png") end
      end
      if i % 15 == 0 then U.tap(game, "a") end
      if i > 30 and not top and world:acceptsMenuInput() then break end
    end
    settle()
    return pages
  end
  local pages = read(false)
  ok(#pages > 0 and table.concat(pages, " "):find("No missions yet", 1, true) ~= nil,
    "the board says no missions before the Pokegear: %s", table.concat(pages, " / "))

  world:setEngineFlag(gear, true)
  local rec = exports.missions()
  if not ok(rec ~= nil and #rec.rows == 3, "with the Pokegear, three missions: %s", rec and #rec.rows or "none") then
    return finish()
  end
  local lines = {}
  for _, row in ipairs(rec.rows) do lines[#lines + 1] = M.line(row) .. " -> " .. row.item end
  print("[missions] today: " .. table.concat(lines, "; "))
  local again = exports.missions()
  ok(again.rows[1].kind == rec.rows[1].kind and again.rows[1].item == rec.rows[1].item,
    "the same draw when asked again")
  pages = read(true)
  ok(#pages >= 1 and table.concat(pages, " "):find(M.line(rec.rows[1]), 1, true) ~= nil,
    "the board lists them: %s", table.concat(pages, " / "))

  -- The counters move.
  local counts = exports.missionCounts()
  local before = { trainers = counts.trainers or 0, wild = counts.wild or 0, catch = counts.catch or 0,
    steps = counts.steps or 0 }
  local fakeTrainer = { trainer = { classId = "YOUNGSTER" } }
  Runtime.emit("battle.ended", { battle = fakeTrainer, result = "win" })
  Runtime.emit("battle.ended", { battle = fakeTrainer, result = "win" })
  local wildMon = { species = "RATTATA" }
  local wildBattle = { wild = true, enemy = wildMon }
  Runtime.emit("battle.fainted", { battle = wildBattle, battler = wildMon })
  local caught = Mon.new(data, "POLIWAG", 10, {})
  Runtime.emit("pokemon.caught", { battle = { battleType = 4 }, mon = caught, species = "POLIWAG" })
  Runtime.emit("pokemon.caught", { battle = { battleType = 4 }, mon = caught, species = "POLIWAG" })
  goTo("CHERRYGROVE_CITY", 15, 9, "down")
  local pl = world.player
  local stepsBefore = counts.steps or 0
  for _ = 1, 3 do
    U.hold(game, "left", 18)
    U.wait(6)
  end
  ok((counts.trainers or 0) == before.trainers + 1, "a trainer win counts once (%d)", counts.trainers or 0)
  ok((counts.wild or 0) == before.wild + 1, "a wild knock-out counts")
  ok((counts.catch or 0) == before.catch + 1 and (counts.fish or 0) >= 1 and (counts.types.WATER or 0) >= 1,
    "a catch counts once, as a fishing catch and as a WATER one")
  ok((counts.steps or 0) > stepsBefore, "steps count (%d -> %d, at %d,%d)", stepsBefore, counts.steps or 0,
    pl.cellX, pl.cellY)

  -- A mission done: its prize at the next quiet moment, once.
  local row = rec.rows[1]
  M.bump(counts, row.kind, row.n, row.type)
  local items = save.inventory[row.item] or 0
  local pcItems = 0
  local money = world:money(0)
  -- With Gleaming Frontier installed (DRIVER_MODS) the mission pays BP.
  local fr = game.mods.exports.gleaming_frontier
  local bp0 = fr and fr.count() or 0
  goTo("CHERRYGROVE_POKECENTER_1F", 4, 4, "up")
  ok(not row.paid, "not paid over the warp")
  U.hold(game, "down", 18)
  local boxes, last, shot = {}, nil, false
  for i = 1, 900 do
    U.wait(2)
    local top = game.stack:top()
    local text = top and textOf(top)
    if text and text ~= last then
      boxes[#boxes + 1] = text
      last = text
    end
    if text and text:find("got", 1, true) and not shot then
      U.wait(60)
      U.still(game, out .. "/missions-complete.png")
      U.tap(game, "a")
      U.wait(80)
      U.still(game, out .. "/missions-prize.png")
      U.tap(game, "a")
      U.wait(80)
      U.tap(game, "a")
      U.wait(80)
      U.still(game, out .. "/missions-money.png")
      shot = true
    end
    if i % 20 == 0 then U.tap(game, "a") end
    if i > 200 and not top and world:acceptsMenuInput() then break end
  end
  settle()
  local said = table.concat(boxes, " / ")
  ok(said:find("Mission complete!", 1, true) ~= nil and said:find(fr and "3 BP" or "1000", 1, true) ~= nil,
    "\"Mission complete!\" and the prize: %s", said)
  for _, r in ipairs(save.pcItems or {}) do if r.id == row.item then pcItems = pcItems + (r.qty or 0) end end
  ok(row.done and row.paid, "the mission is done and paid")
  ok((save.inventory[row.item] or 0) == items + 1 or pcItems > 0, "%s in the bag (%d -> %d)", row.item, items,
    save.inventory[row.item] or 0)
  local paid = fr and money or math.min(999999, money + M.MONEY)
  ok(world:money(0) == paid, "and the money (%d -> %d)", money, world:money(0))
  if fr then ok(fr.count() == bp0 + M.BP, "Gleaming Frontier: 3 BP (%d -> %d)", bp0, fr.count()) end
  goTo("CHERRYGROVE_CITY", 15, 9, "down")
  ok(world:money(0) == paid, "paid only once")
  if fr then ok(fr.count() == bp0 + M.BP, "BP paid only once") end

  -- MISSIONS OFF.
  loader.modOptions = loader.modOptions or {}
  loader.modOptions.gleaming_daily = loader.modOptions.gleaming_daily or {}
  loader.modOptions.gleaming_daily.missions = false
  goTo("CHERRYGROVE_POKECENTER_1F", 4, 4, "up")
  ok(#boards() == 0 and exports.missions() == nil, "MISSIONS OFF: no board, no missions")
  finish()
end
