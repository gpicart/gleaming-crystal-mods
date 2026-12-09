-- Gleaming DexNav PR 3: the species card's view (src/CardView.lua) and its
-- screen (src/Card.lua) opened from the area with A, stepped with typed
-- input.
--
-- gleaming_ui's kit is a small stand-in here: a mod's tests only use its
-- own folder and the engine.  The real kit is the driver's.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local CardView = require("mods.gleaming_dexnav.src.CardView")
local Area = require("mods.gleaming_dexnav.src.Area")

local function c(n) return { n, n, n } end
local kit = {
  Palette = { COL = { paper = c(255), ink = c(24), grey = c(120), rule = c(200), white = c(248), panel = c(236),
    picked = { 255, 232, 160 }, pickedOutline = { 248, 128, 16 }, bar = { 32, 36, 56 }, barRule = c(72) } },
  SmallFont = { width = function(text) return #tostring(text) * 4 end },
  Draw = {
    PILL_H = 11,
    fit = function(text, max)
      text = tostring(text)
      if #text * 4 <= max then return text end
      return text:sub(1, math.floor(max / 4) - 2) .. ".."
    end,
    typeName = function(t) return t == "UNKNOWN_T" and "???" or t end,
    pillWidth = function(label) return #label * 4 + 8 end,
    typePill = function(out, t, x, y) out[#out + 1] = { pill = t, x = x, y = y } end,
  },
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
    if d.pill then out[#out + 1] = d.pill end
  end
  return table.concat(out, "|")
end
local function R(species, share, seen, caught, bases)
  return { species = species, share = share, min = 2, max = 3, seen = seen, caught = caught, bases = bases }
end

-- ------------------------------------------------------------ pieces

local land = { way = "land", daytime = "DAY", rows = { R("PIDGEY", 0.5, true, true) } }
T.check(CardView.timeMatters(land), "the land's time matters")
T.check(CardView.timeMatters({ way = "good", item = "GOOD_ROD" }), "a rod's too")
T.check(not CardView.timeMatters({ way = "headbutt" }), "Headbutt's does not")
T.eq(CardView.wayLabel({ way = "good", item = "GOOD_ROD" }), "Good Rod", "the rod's name")
T.eq(CardView.wayLabel({ way = "land", cave = true, land = "cave" }), "Cave", "a cave")
T.eq(CardView.scaledFrom(R("PIDGEOTTO", 1, true, false, { "PIDGEY" })), "PIDGEY", "raised from Pidgey")
T.eq(CardView.scaledFrom(R("PIDGEY", 1, true, false, { "PIDGEY" })), nil, "its own: not scaled")
T.eq(CardView.scaledFrom(R("PIDGEY", 1)), nil, "no bases: not scaled")
T.eq(CardView.stateLine(R("A", 1, true, true)), "Caught", "caught")
T.eq(CardView.stateLine(R("A", 1, true)), "Seen, not caught", "seen")
T.eq(CardView.stateLine(R("A", 1)), "Not seen yet", "never seen")

local byTime = {
  MORN = { { way = "land", rows = { R("PIDGEY", 0.5), R("HOPPIP", 0.05) } } },
  DAY = { { way = "land", rows = { R("PIDGEY", 0.4) } }, { way = "surf", rows = { R("PIDGEY", 1) } } },
  NITE = { { way = "surf", rows = { R("PIDGEY", 1) } } },
}
local where = CardView.where(land, land.rows[1], byTime, "DAY")
T.eq(#where, 3, "three times")
T.eq(where[1].label .. where[2].label .. where[3].label, "MornDayNight", "in order")
T.eq(where[1].share, 0.5, "morning's share")
T.eq(where[2].share, 0.4, "day's share")
T.eq(where[3].share, 0, "not on the land at night (the surf does not count)")
T.check(where[2].now and not where[1].now, "the clock's time marked")
local all = CardView.where({ way = "headbutt" }, R("SPINARAK", 0.114), nil, "DAY")
T.eq(#all, 1, "one row where time does not matter")
T.eq(all[1].label, "All", "All")
T.eq(all[1].share, 0.114, "the row's own share")

-- ------------------------------------------------------------ the view

local function state(row, extra)
  local s = { place = "ROUTE 29", way = land, row = row, name = "PIDGEOTTO", types = { "NORMAL", "FLYING" },
    where = CardView.where(land, R("PIDGEY", 0.5), byTime, "DAY"), more = true }
  for k, v in pairs(extra or {}) do s[k] = v end
  return s
end
local seenRow = R("PIDGEOTTO", 0.5, true, false, { "PIDGEY" })
local list = CardView.view(state(seenRow, { scaledFrom = "PIDGEY" }), kit)
local all1 = texts(list)
T.check(all1:find("Route 29", 1, true), "the place in mixed case")
T.check(all1:find("Grass", 1, true), "the way's pill")
T.check(all1:find("Pidgeotto", 1, true), "the name in mixed case")
T.check(all1:find("NORMAL|FLYING", 1, true), "both types")
T.check(all1:find("Lv 2-3", 1, true), "the levels")
T.check(all1:find("Seen, not caught", 1, true), "the state")
T.check(all1:find("Scaled from Pidgey", 1, true), "scaled from")
T.check(all1:find("50%", 1, true) and all1:find("40%", 1, true) and all1:find("Night|-", 1, true), "the shares")
T.check(all1:find(CardView.HINT_NEXT, 1, true), "LEFT/RIGHT with more species")
local pic = find(list, function(d) return d.call == "pic" end)
T.check(pic and pic.species == "PIDGEOTTO" and pic.seen, "the picture, seen")
local scaled = find(list, function(d) return d.small and d.small:find("Scaled") end)
T.check(scaled.x + kit.SmallFont.width(scaled.small) <= CardView.RIGHT, "the scaled line fits the card")
for _, d in ipairs(list) do
  if d.small then
    T.check(d.x >= 0 and d.x + kit.SmallFont.width(d.small) <= CardView.W, "inside the card: " .. d.small)
  end
end

local unseen = texts(CardView.view(state(R("HOPPIP", 0.05), { scaledFrom = "SKIPLOOM", more = false }), kit))
T.check(unseen:find("?????", 1, true) and not unseen:find("Pidgeotto", 1, true), "never seen: no name")
T.check(unseen:find("???", 1, true) and not unseen:find("NORMAL", 1, true), "never seen: ??? for the types")
T.check(not unseen:find("Scaled", 1, true), "never seen: nothing scaled told")
T.check(unseen:find("Not seen yet", 1, true), "never seen: the state")
T.check(not unseen:find(CardView.HINT_NEXT, 1, true), "one species: no LEFT/RIGHT")
local caught = CardView.view(state(R("PIDGEY", 0.5, true, true)), kit)
local line = find(caught, function(d) return d.small == "Caught" end)
T.eq(line.colour, CardView.CAUGHT, "caught in green")

-- ------------------------------------------------------------ the screen

do
  local game = { data = { pokemon = { PIDGEY = { name = "PIDGEY", types = { "NORMAL", "FLYING" } },
    RATTATA = { name = "RATTATA", types = { "NORMAL", "NORMAL" } } },
    gen2Maps = { ROUTE_29 = { landmark = 0 } }, gen2Landmarks = { order = { "LANDMARK_ROUTE_29" },
      landmarks = { LANDMARK_ROUTE_29 = { name = "ROUTE 29" } } } },
    world = { map = { id = "ROUTE_29" } } }
  local stack = { list = {} }
  function stack:push(s) self.list[#self.list + 1] = s end
  function stack:pop() self.list[#self.list] = nil end
  function stack:top() return self.list[#self.list] end
  game.stack = stack
  local asked = {}
  local rowsOf = {}
  for i = 1, 9 do rowsOf[i] = R(i % 2 == 0 and "PIDGEY" or "RATTATA", 0.1, true) end
  local screen = Area.new(game, { kit = kit, daytime = function() return "DAY" end,
    rows = function(mapId, opts)
      asked[#asked + 1] = mapId .. " " .. opts.daytime
      return { { way = "land", daytime = opts.daytime, rows = rowsOf } }
    end,
    area = function() return {}, 9, 3 end })
  stack:push(screen)
  local function press(s, key) s:step(function(k) return k == key end) end
  press(screen, "right")
  press(screen, "a")
  local card = stack:top()
  T.check(card ~= screen and card.screenId == "GleamingDexNavCard", "A opens the card")
  T.eq(card.index, 2, "on the picked species")
  T.eq(asked[#asked], "ROUTE_29 NITE", "the card read the three times")
  local st = card:state()
  T.eq(st.name, "PIDGEY", "its name")
  T.eq(#st.types, 2, "two types")
  T.eq(#st.where, 3, "three times")
  press(card, "left"); press(card, "left")
  T.eq(card.index, 9, "LEFT wraps round to the way's last")
  T.eq(#card:state().types, 1, "Rattata: one type, not Normal twice")
  press(card, "b")
  T.check(stack:top() == screen, "B goes back to the area")
  T.eq(screen.cursor.line, 2, "the area's cursor on the card's species: second line")
  T.eq(screen.cursor.cell, 2, "its second cell")
  press(screen, "b")
  T.check(stack:top() == nil, "B closes the area")
end

T.finish("gleaming_dexnav card")
