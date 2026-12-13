-- Gleaming House PR 7 (docs/dev/house-plan.md, decision 7): the lot's
-- rules (src/Lot.lua), played without the game.  The real lot is the
-- driver's (tests/drivers/lot.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Lot = require("mods.gleaming_house.src.Lot")
local Yard = require("mods.gleaming_house.src.Yard")
local Pen = require("mods.gleaming_house.src.Pen")

local function store(t)
  local data = t or {}
  local function deep(v)
    if type(v) ~= "table" then return v end
    local o = {}
    for k, x in pairs(v) do o[k] = deep(x) end
    return o
  end
  return {
    data = data,
    get = function(_, k) return deep(data[k]) end,
    set = function(_, k, v) data[k] = deep(v) end,
  }
end

local function mon(species, atk, happiness)
  return { species = species, dvs = { attack = atk or 5, defense = 5, speed = 5, special = 5 }, otId = 777,
    happiness = happiness or 100 }
end

local function save(n)
  local box = {}
  for i = 1, n do box[i] = mon("PIKACHU", i % 16) end
  return { boxes = { box, { mon("EEVEE", 9) } }, player = { id = 777 } }
end

-- Who: four of the boxes, never an Egg, the same all day.
do
  local sv = save(6)
  sv.boxes[1][7] = { species = "TOGEPI", isEgg = true }
  T.eq(#Lot.candidates(sv), 7, "six and an Eevee, not the Egg")
  local s = store()
  local a = Lot.cells(s, sv, 100, 777)
  local b = Lot.cells(s, sv, 100, 777)
  for i = 1, Lot.COUNT do T.eq(a[i].id, b[i].id, "cell " .. i .. " the same all day") end
  local c = Lot.cells(store(), sv, 101, 777)
  local same = 0
  for i = 1, Lot.COUNT do if c[i].id == a[i].id then same = same + 1 end end
  T.check(same < Lot.COUNT, "another day, others")
  T.eq(#Lot.cells(store(), save(2), 100, 777), 3, "three in the boxes: three cells")
  local none = Lot.cells(store(), { boxes = {} }, 100, 777)
  T.check(next(none) == nil, "empty boxes: nobody")
end

-- Withdrawn: the next takes its cell, the others stay.
do
  local sv, s = save(8), store()
  local a = Lot.cells(s, sv, 50, 777)
  table.remove(sv.boxes[a[2].box], a[2].slot)
  local b = Lot.cells(s, sv, 50, 777)
  T.check(b[2] and b[2].id ~= a[2].id, "a new one in cell 2")
  for _, i in ipairs({ 1, 3, 4 }) do T.eq(b[i].id, a[i].id, "cell " .. i .. " kept") end
end

-- Talking: happiness once a day, the find once a day.
do
  local sv, s = save(6), store()
  local said = {}
  local vm = { showRaw = function(_, t) said[#said + 1] = t end }
  local given = {}
  local env = { store = s, save = sv, today = 9, tid = 777, player = "GOLD", period = "MORN",
    name = function(m) return m.species end, itemName = function(id) return id end,
    give = function(id) given[#given + 1] = id return "bag" end }
  local finder = Lot.finder(Lot.COUNT, 9, 777)
  local cells = Lot.cells(s, sv, 9, 777)
  local results = {}
  for i = 1, Lot.COUNT do
    local h0 = cells[i].mon.happiness
    results[i] = Lot.scene(vm, env, i)
    T.eq(cells[i].mon.happiness, h0 + 1, "happiness up for cell " .. i)
  end
  T.check(results[finder]:find("^found:") ~= nil, "the finder finds (" .. results[finder] .. ")")
  T.eq(#given, 1, "one thing")
  T.eq(Lot.scene(vm, env, finder), "talked", "again: nothing more")
  T.eq(#given, 1, "still one")
  env.today = 10
  Lot.scene(vm, env, 1)
  T.check(Lot.daily(s, 10).talked ~= nil, "a new day starts again")
  T.eq(Lot.scene(vm, { store = store(), save = { boxes = {} }, today = 1, tid = 1 }, 1), "gone", "nobody there")
end

-- The lines and the finds.
do
  T.eq(Lot.line(10, "DAY"), Lot.TEXT.unhappy, "under 50: warily")
  T.eq(Lot.line(200, "NITE"), Lot.TEXT.happy, "150 and up: happy")
  T.eq(Lot.line(100, "NITE"), Lot.TEXT.NITE, "the middle by the part of the day")
  local berries, items = 0, 0
  local isBerry = {}
  for _, b in ipairs(Lot.BERRIES) do isBerry[b] = true end
  for d = 1, 400 do
    if isBerry[Lot.find(d, 5)] then berries = berries + 1 else items = items + 1 end
  end
  T.check(berries > 250 and items > 60, ("three days in four a Berry (%d / %d)"):format(berries, items))
  local function fits(name, body)
    for line in (body .. "\n"):gmatch("(.-)[\n\v\f]") do
      local plain = line:gsub("%%s", "SNORLAX", 1):gsub("%%s", "TINYMUSHROOM")
      T.check(#plain <= 18, name .. ": '" .. line .. "' fits")
    end
  end
  for name, body in pairs(Lot.TEXT) do fits(name, body) end
end

-- The cells: inside the yard's fence, off the doors, the pen, the gate,
-- the plots and the cells the plots are read from.
do
  local taken = {}
  local function mark(x, y, what) taken[x .. "," .. y] = what end
  mark(Yard.DOOR.x, Yard.DOOR.y, "door")
  mark(Yard.DOOR.x, Yard.DOOR.y + 1, "door's front")
  mark(Yard.PEN_GATE.x, Yard.PEN_GATE.y, "gate")
  mark(Yard.PEN_GATE.x, Yard.PEN_GATE.y + 1, "gate's front")
  mark(Yard.GARDENER.x, Yard.GARDENER.y, "gardener")
  for _, p in ipairs(Yard.PLOTS) do
    mark(p.x, p.y, "plot")
    mark(p.x, p.y + (p.y == 12 and -1 or 1), "plot's reading cell")
  end
  for _, c in ipairs(Pen.CELLS) do mark(c.x, c.y, "pen") end
  for i, c in ipairs(Lot.CELLS) do
    local I = Yard.INSIDE
    T.check(c.x >= I.x1 and c.x <= I.x2 and c.y >= I.y1 and c.y <= I.y2, "cell " .. i .. " inside the fence")
    T.check(taken[c.x .. "," .. c.y] == nil, ("cell %d (%d,%d) is free (%s)"):format(i, c.x, c.y,
      tostring(taken[c.x .. "," .. c.y])))
    local P = Yard.PEN
    T.check(not (c.x >= P.x1 and c.x <= P.x2 and c.y >= P.y1 and c.y <= P.y2), "cell " .. i .. " not in the pen")
  end
end

T.finish("gleaming_house lot")
