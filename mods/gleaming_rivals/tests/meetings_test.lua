-- Gleaming Rivals PR 4 (docs/dev/rivals-plan.md): Kris's meetings 2 to 8 (PR 4 and 5)
-- (src/Meetings.lua).  Pure Lua, no ROM; the real meetings are the
-- driver's (tests/drivers/meet.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Meetings = require("mods.gleaming_rivals.src.Meetings")
local Lab = require("mods.gleaming_rivals.src.Lab")

-- One meeting at a time.
do
  local holding, doneSet = {}, {}
  local function holds(n) return holding[n] == true end
  local function done(n) return doneSet[n] == true end
  T.eq(Meetings.dueOn("ROUTE_32", holds, done), nil, "no badge: nothing")
  holding[2] = true
  T.eq(Meetings.dueOn("ROUTE_32", holds, done), 2, "Zephyr: Route 32")
  T.eq(Meetings.dueOn("ROUTE_34", holds, done), nil, "not Route 34 yet")
  holding[3] = true
  T.eq(Meetings.dueOn("ROUTE_32", holds, done), nil, "Hive: Route 32 is missed")
  T.eq(Meetings.dueOn("ROUTE_34", holds, done), 3, "Route 34 is due")
  doneSet[3] = true
  T.eq(Meetings.dueOn("ROUTE_34", holds, done), nil, "done: not again")
  holding[4], holding[5] = true, true
  T.eq(Meetings.dueOn("ECRUTEAK_CITY", holds, done), nil, "past the lake: Ecruteak missed")
  T.eq(Meetings.dueOn("ROUTE_43", holds, done), 5, "Route 43 due")
  holding[6] = true
  T.eq(Meetings.dueOn("ROUTE_43", holds, done), nil, "eight badges: missed")
  T.eq(Meetings.dueOn("ROUTE_27", holds, done), 6, "eight badges: Route 27, out of Tohjo Falls")
  holding[7] = true
  T.eq(Meetings.dueOn("ROUTE_27", holds, done), nil, "champion: Route 27 is missed")
  T.eq(Meetings.dueOn("ROUTE_25", holds, done), 7, "champion: Route 25")
  holding[8] = true
  T.eq(Meetings.dueOn("ROUTE_25", holds, done), nil, "Mt. Silver open: Route 25 missed")
  T.eq(Meetings.dueOn("SILVER_CAVE_OUTSIDE", holds, done), 8, "Mt. Silver due, nothing after it")
  doneSet[8] = true
  T.eq(Meetings.dueOn("SILVER_CAVE_OUTSIDE", holds, done), nil, "the last one, done")
end

-- Kris's walk to the player.
do
  local m = Meetings.LIST[2]
  local p = Meetings.path(m, 10, 75)
  T.eq(p.start.x * 100 + p.start.y, 1080, "Route 32 under the player: from (10,80)")
  T.eq(p.moves[1][3], 4, "four up, to just under the player")
  T.eq(p.kris, "up", "facing up")
  T.eq(p.player, "down", "the player turns down")
  p = Meetings.path(m, 7, 75)
  T.eq(p.moves[1][3], 5, "to the left of the corridor: up to the player's row")
  T.eq(p.moves[2][2] .. p.moves[2][3], "left2", "then left, stopping beside them")
  T.eq(p.kris, "left", "facing left")
  p = Meetings.path(m, 13, 75)
  T.eq(p.start.x, 11, "right of the corridor: the right lane")
  T.eq(p.moves[2][2] .. p.moves[2][3], "right1", "one right")
  p = Meetings.path(Meetings.LIST[3], 17, 34)
  T.eq(p.start.x * 100 + p.start.y, 1437, "Route 34: out of Ilex's gate (14,37)")
  T.eq(p.moves[1][2] .. p.moves[1][3], "up2", "up to the row under the player")
  T.eq(p.moves[2][2] .. p.moves[2][3], "right3", "then under them")
  T.eq(p.kris, "up", "facing up")
  p = Meetings.path(Meetings.LIST[4], 5, 7)
  T.eq(p.moves[1][2] .. p.moves[1][3], "down1", "Ecruteak: one down out of the tower")
  T.eq(p.player, "up", "the player turns up")
  p = Meetings.path(Meetings.LIST[6], 24, 8)
  T.eq(p.start.x * 100 + p.start.y, 2605, "Route 27: out of Tohjo Falls' west door (26,5)")
  T.eq(p.moves[1][2] .. p.moves[1][3] .. p.moves[2][2] .. p.moves[2][3], "down3left1",
    "down to the player's row, then beside")
  T.eq(p.kris, "left", "facing left")
  p = Meetings.path(Meetings.LIST[6], 24, 6)
  T.eq(p.moves[1][2] .. p.moves[1][3] .. p.moves[2][2] .. p.moves[2][3], "down1left1",
    "the top cell: one down, one left")
  p = Meetings.path(Meetings.LIST[7], 47, 6)
  T.eq(#p.moves, 1, "Route 25 under the door: Kris only turns")
  T.eq(p.kris, "down", "facing down from Bill's door")
  p = Meetings.path(Meetings.LIST[7], 47, 7)
  T.eq(p.moves[1][2] .. p.moves[1][3], "down1", "one step out of Bill's house")
  p = Meetings.path(Meetings.LIST[8], 16, 13)
  T.eq(p.moves[1][2] .. p.moves[1][3] .. p.moves[2][2] .. p.moves[2][3], "down1left2", "out of the cave, then left")
  T.eq(p.player, "up", "the player turns up")
  local back = Meetings.back(Meetings.path(m, 7, 75).moves)
  T.eq(back[1][2] .. back[1][3] .. back[2][2] .. back[2][3], "right2down5", "the way back")
end

-- Every trigger cell has a script and a walk; one object per meeting.
do
  local maps = {}
  for _, n in ipairs(Meetings.ORDER) do maps[Meetings.LIST[n].map] = { objects = { { index = 1 }, { index = 2 } } } end
  local data = { gen2Maps = maps, gen2Scripts = {}, gen2Text = {} }
  local numbers = Meetings.apply(data, { name = "CHRIS", sprite = "SPRITE_CHRIS" }, { music = 17 })
  Meetings.apply(data, { name = "CHRIS", sprite = "SPRITE_CHRIS" }, { music = 17 })
  for _, n in ipairs(Meetings.ORDER) do
    local m = Meetings.LIST[n]
    T.eq(numbers[n], 4, ("meeting %d: Kris is object 4"):format(n))
    T.eq(#maps[m.map].objects, 3, ("meeting %d: applied twice, one object"):format(n))
    T.eq(maps[m.map].objects[3].eventFlag, Meetings.hiddenFlag(n), "hidden by its own flag")
    for _, t in ipairs(m.triggers) do
      local key = Meetings.scriptAt(n, t.x, t.y)
      local rows = data.gen2Scripts[key]
      T.check(rows ~= nil and Lab.has(rows, { op = "modcommand", verb = Meetings.battleVerb(n) }) ~= nil,
        ("meeting %d (%d,%d): a battle"):format(n, t.x, t.y))
      T.check(Lab.has(rows, { op = "verbosegiveitem", item = m.present.item, quantity = m.present.quantity }) ~= nil,
        "and the present")
      T.check(Lab.has(rows, { op = "playmusic", id = 17 }) ~= nil, "to Kris's song")
    end
    T.eq(Meetings.scriptAt(n, 0, 0), nil, "elsewhere: nothing")
    T.check(Meetings.hasTeam(n), "Kris has a team for it")
  end
  local long = {}
  for key, body in pairs(data.gen2Text) do
    for line in (body .. "\n"):gmatch("(.-)[\n\v\f]") do
      local width = #(line:gsub("{PLAYER}", "ABCDEFG"):gsub("\195\169", "e"))
      if width > 18 then long[#long + 1] = key .. ": " .. line end
    end
  end
  T.eq(#long, 0, "every line fits (" .. table.concat(long, "; ") .. ")")
end

T.finish("gleaming_rivals meetings")
