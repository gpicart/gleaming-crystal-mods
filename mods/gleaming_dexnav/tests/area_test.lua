-- Gleaming DexNav PR 2: the area screen's view (src/AreaView.lua), its
-- screen (src/Area.lua) stepped with typed input, the way tiles
-- (src/Icons.lua) and START's DEXNAV row (main.lua's hook).
--
-- gleaming_ui's kit is a small stand-in here: a mod's tests only use its
-- own folder and the engine.  The real kit is the driver's.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Icons = require("mods.gleaming_dexnav.src.Icons")
local AreaView = require("mods.gleaming_dexnav.src.AreaView")
local Area = require("mods.gleaming_dexnav.src.Area")

local function c(n) return { n, n, n } end
local kit = {
  Palette = { COL = { paper = c(255), ink = c(24), grey = c(120), rule = c(200), white = c(248), panel = c(236),
    picked = { 255, 232, 160 }, pickedOutline = { 248, 128, 16 }, bar = { 32, 36, 56 }, barRule = c(72) } },
  SmallFont = { width = function(text) return #tostring(text) * 4 end },
  Draw = { fit = function(text, max)
    text = tostring(text)
    if #text * 4 <= max then return text end
    return text:sub(1, math.floor(max / 4) - 2) .. ".."
  end },
}
local function find(list, pred)
  for _, d in ipairs(list) do if pred(d) then return d end end
  return nil
end
local function texts(list)
  local out = {}
  for _, d in ipairs(list) do
    if d.small then out[#out + 1] = d.small end
    if d.call == "text" then out[#out + 1] = d.text end
  end
  return table.concat(out, "|")
end

-- ------------------------------------------------------------ the tiles

for _, id in ipairs({ "grass", "cave", "floor", "surf", "old", "good", "super", "headbutt", "rocksmash" }) do
  T.check(Icons.pixels(id) ~= nil and #Icons.pixels(id) > 20, id .. ": a full 12x12 drawing in its colours")
  T.check(Icons.WAYS[id].tile and Icons.WAYS[id].edge and Icons.WAYS[id].name, id .. ": a tile, an edge, a name")
end
for name, ball in pairs({ BALL = Icons.BALL, BALL_SMALL = Icons.BALL_SMALL }) do
  local ok = true
  for _, row in ipairs(ball.rows) do
    if #row ~= #ball.rows then ok = false end
    for ch in row:gmatch("[^.]") do if not ball.ink[ch] then ok = false end end
  end
  T.check(ok, name .. ": square, every colour known")
end
T.eq(Icons.forWay({ way = "land", cave = true }), "cave", "a cave's floor wears the cave")
T.eq(Icons.forWay({ way = "land" }), "grass", "the land is grass")
T.eq(Icons.forWay({ way = "land", land = "floor" }), "floor", "a tower's floor")
T.eq(Icons.forWay({ way = "good" }), "good", "each rod its own")

-- ------------------------------------------------------------ the view

T.eq(AreaView.mixedCase("ROUTE 29"), "Route 29", "the place in mixed case")
T.eq(AreaView.mixedCase("RUINS OF ALPH"), "Ruins Of Alph", "every word")
T.eq(AreaView.mixedCase("Pidgey"), "Pidgey", "a name with lower case is left alone")
T.eq(AreaView.percent(0.004), "<1%", "a tiny share")
T.eq(AreaView.percent(0.5), "50%", "a half")
T.eq(AreaView.levels({ min = 2, max = 3 }), "Lv 2-3", "levels")
T.eq(AreaView.levels({ min = 3, max = 3 }), "Lv 3", "one level")

local function R(species, share, seen, caught)
  return { species = species, share = share, min = 2, max = 3, seen = seen, caught = caught }
end
local ways = {
  { way = "land", daytime = "DAY", cave = false, rows = { R("PIDGEY", 0.5, true, true), R("SENTRET", 0.4, true),
    R("RATTATA", 0.05, true), R("HOPPIP", 0.05) } },
  { way = "headbutt", rows = { R("A", .2), R("B", .1), R("C", .1), R("D", .1), R("E", .1), R("F", .1), R("G", .1),
    R("H", .1), R("I", .1) } },
  { way = "surf", rows = { R("TENTACOOL", 1) } },
  { way = "good", item = "GOOD_ROD", daytime = "NITE", rows = { R("MAGIKARP", 1) } },
}
local lines = AreaView.lines(ways)
T.eq(#lines, 5, "nine species of trees take two lines")
T.check(lines[2].first and not lines[3].first and #lines[3].cells == 2, "the second line has no tile, the last two")
T.eq(AreaView.wayName(lines[1].way), "Grass, day", "the grass's name with its time")
T.eq(AreaView.wayName(lines[5].way), "Good Rod, night", "a rod's")
T.eq(AreaView.wayName(lines[4].way), "Surf", "the water has no time")

do
  local cur = { line = 1, cell = 1, scroll = 0 }
  cur = AreaView.move(lines, cur, "left")
  T.eq(cur.cell, 4, "left from the first cell wraps to the line's last")
  cur = AreaView.move(lines, cur, "down")
  T.eq(cur.line .. "/" .. cur.cell, "2/4", "down keeps the column")
  cur = AreaView.move(lines, cur, "down")
  T.eq(cur.line .. "/" .. cur.cell, "3/2", "on a shorter line, its last cell")
  cur = AreaView.move(lines, { line = 4, cell = 1, scroll = 0 }, "down")
  T.eq(cur.line .. "/" .. cur.scroll, "5/1", "the fifth line scrolls one")
  cur = AreaView.move(lines, cur, "down")
  T.eq(cur.line .. "/" .. cur.scroll, "1/0", "and wraps to the top")
end

do
  local state = { place = "ROUTE 29", daytime = "DAY", now = true, caught = 3, total = 9, ways = ways,
    cursor = { line = 1, cell = 1, scroll = 0 }, names = { PIDGEY = "PIDGEY", SENTRET = "SENTRET" } }
  local v = AreaView.view(state, kit)
  local t = texts(v)
  T.check(t:find("Route 29", 1, true), "the place in the game's font")
  T.check(t:find("Day", 1, true), "the time's pill")
  T.check(find(v, function(d) return d.rect == AreaView.NOW end), "yellow: it is now")
  T.check(t:find("3/9", 1, true), "the count")
  T.check(t:find("Pidgey", 1, true) and t:find("Lv 2-3", 1, true) and t:find("50%", 1, true),
    "the footer's name, levels, share")
  T.check(t:find("Caught. Grass, day", 1, true), "the state line")
  local balls = 0
  for _, d in ipairs(v) do if d.glyph == Icons.BALL_SMALL.rows then balls = balls + 1 end end
  T.eq(balls, 1, "one caught: one small ball")
  T.check(find(v, function(d) return d.glyph == Icons.BALL.rows end), "the bar's ball")
  local icons = 0
  for _, d in ipairs(v) do if d.call == "icon" then icons = icons + 1 end end
  T.eq(icons, 4 + 7 + 2 + 1, "four lines in view: 14 icons")
  T.check(find(v, function(d) return d.small == "v" end), "a mark: more lines below")
  local hoppip = find(v, function(d) return d.call == "icon" and d.species == "HOPPIP" end)
  T.eq(hoppip.seen, nil, "Hoppip unseen: drawn as a shape")
  state.cursor = { line = 1, cell = 4, scroll = 0 }
  t = texts(AreaView.view(state, kit))
  T.check(t:find("?????", 1, true) and t:find("Not seen yet", 1, true), "an unseen species keeps its name")
  state.now = false; state.daytime = "NITE"
  local night = AreaView.view(state, kit)
  T.check(texts(night):find("Night", 1, true) and find(night, function(d) return d.rect == AreaView.OTHER end),
    "another time: a grey pill")
  state.place = "A VERY LONG PLACE NAME HERE"
  T.check(find(AreaView.view(state, kit), function(d) return d.small and d.small:find("A Very") end),
    "a place too long for the game's font goes small")
  state.ways = { { way = "surf", rows = { R("TENTACOOL", 1) } } }
  T.check(not texts(AreaView.view(state, kit)):find("Night", 1, true), "only the water: no time pill")
  state.ways = {}
  T.check(texts(AreaView.view(state, kit)):find(AreaView.EMPTY, 1, true), "no wild Pokemon: says so")
  T.check(not texts(AreaView.view(state, kit)):find("SEL", 1, true), "and no SELECT in the keys")
end

-- ------------------------------------------------------------ the screen

do
  local asked = {}
  local game = { data = { pokemon = { PIDGEY = { name = "PIDGEY" } }, gen2Maps = { ROUTE_29 = { landmark = 2 } },
    gen2Landmarks = { order = { "LANDMARK_A", "LANDMARK_B", "LANDMARK_ROUTE_29" },
      landmarks = { LANDMARK_ROUTE_29 = { name = "ROUTE 29" } } } },
    world = { map = { id = "ROUTE_29" } } }
  local stack = { list = {} }
  function stack:push(s) self.list[#self.list + 1] = s end
  function stack:pop() self.list[#self.list] = nil end
  function stack:top() return self.list[#self.list] end
  game.stack = stack
  local screen = Area.new(game, { kit = kit, daytime = function() return "DARK" end,
    rows = function(mapId, opts)
      asked[#asked + 1] = mapId .. " " .. opts.daytime
      return { { way = "land", daytime = opts.daytime, rows = { R("PIDGEY", 1, true, true) } } }
    end,
    area = function() return {}, 9, 3 end })
  stack:push(screen)
  T.eq(screen.place, "ROUTE 29", "the landmark's name")
  T.eq(asked[1], "ROUTE_29 NITE", "where the player stands, at the time now (DARK reads NITE)")
  local function press(key) screen:step(function(k) return k == key end) end
  press("select")
  T.eq(asked[#asked], "ROUTE_29 MORN", "SELECT: the next time")
  T.eq(screen:state().now, false, "no longer now")
  press("select"); press("select")
  T.eq(screen.daytime, "NITE", "round to now again")
  T.check(screen:state().now, "now again")
  press("b")
  T.check(screen.done and stack:top() == nil, "B closes it")
end

-- ------------------------------------------------------------ START

do
  local hooks, handlers = {}, {}
  local mod = {
    path = "mods/gleaming_dexnav", exports = {},
    events = { on = function(_, name, fn) handlers[name] = fn end },
    hooks = { wrap = function(_, name, fn) hooks[name] = fn end },
    log = { warn = function() end },
    options = { define = function() end, get = function() return nil end },
    find = function(id) if id == "gleaming_ui" then return { exports = kit } end end,
  }
  dofile("mods/gleaming_dexnav/main.lua")(mod)
  local start = hooks["ui.start_menu.items"]
  T.check(start ~= nil, "the START hook")
  local function items(list) return start(function(_, it) return it end, {}, list) end
  local before = items({ { value = "pokemon" }, { value = "pack" } })
  T.eq(#before, 2, "before the kit is there, nothing")
  handlers["game.ready"]({ game = { data = {}, save = {} } })
  local without = items({ { value = "pokemon" }, { value = "pack" } })
  T.eq(#without, 2, "no Pokedex yet: no DEXNAV")
  local with = items({ { value = "pokedex" }, { value = "pokemon" } })
  T.eq(with[2].label, "DEXNAV", "DEXNAV right after POKeDEX")
  T.eq(with[2].icon, "dexnav", "with the phone's DexNav icon")
  T.check(type(with[2].onSelect) == "function" and with[2].value == nil, "a row that opens the screen")
end

T.finish("gleaming_dexnav area")
