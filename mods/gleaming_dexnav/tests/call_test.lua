-- Gleaming DexNav PR 4: the call (src/Call.lua) and the card's button
-- (src/Card.lua, src/CardView.lua), with a stand-in for the game.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Call = require("mods.gleaming_dexnav.src.Call")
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

-- ------------------------------------------------------------ refusal

local land = { way = "land", rows = { R("PIDGEY", 0.5) } }
local surf = { way = "surf", rows = { R("TENTACOOL", 1) } }
local rod = { way = "good", item = "GOOD_ROD", rows = { R("MAGIKARP", 1) } }
local tree = { way = "headbutt", rows = { R("SPEAROW", 0.5), R("AIPOM", 0.1) } }
local rock = { way = "rocksmash", rows = { R("KRABBY", 1) } }
local function ctx(t)
  t = t or {}
  if t.canFight == nil then t.canFight = true end
  if t.nowShare == nil then t.nowShare = 0.5 end
  return t
end
T.eq(Call.refusal(land, land.rows[1], ctx()), nil, "on foot: the land")
T.eq(Call.refusal(land, land.rows[1], ctx({ canFight = false })), "party", "nobody to fight")
T.eq(Call.refusal(land, land.rows[1], ctx({ surfing = true })), "page", "the land while surfing")
T.eq(Call.refusal(land, land.rows[1], ctx({ nowShare = 0 })), "hour", "not at this hour")
T.eq(Call.refusal(surf, surf.rows[1], ctx()), "page", "the water on foot")
T.eq(Call.refusal(surf, surf.rows[1], ctx({ surfing = true })), nil, "the water surfing")
T.eq(Call.refusal(rod, rod.rows[1], ctx()), "water", "a rod away from water")
T.eq(Call.refusal(rod, rod.rows[1], ctx({ facingWater = true })), nil, "a rod facing water")
T.eq(Call.refusal(rod, rod.rows[1], ctx({ surfing = true })), nil, "a rod surfing")
T.eq(Call.refusal(tree, tree.rows[1], ctx()), "tree", "Headbutt: no tree")
T.eq(Call.refusal(tree, tree.rows[1], ctx({ facingTree = true })), "headbutt", "Headbutt: nobody knows it")
local lists = Call.treeLists({ common = { { species = "SPEAROW" } }, rare = { { species = "AIPOM" } } })
T.check(lists.common.SPEAROW and lists.rare.AIPOM and not lists.common.AIPOM, "the tree set's two lists")
local onTree = ctx({ facingTree = true, headbutt = true, treeList = "common", lists = lists })
T.eq(Call.refusal(tree, tree.rows[1], onTree), nil, "a common one on a common tree")
T.eq(Call.refusal(tree, tree.rows[2], onTree), "nottree", "a rare one on a common tree")
onTree.treeList = "rare"
T.eq(Call.refusal(tree, tree.rows[2], onTree), nil, "a rare one on a rare tree")
T.eq(Call.refusal(rock, rock.rows[1], ctx()), "rock", "Rock Smash: no rock")
T.eq(Call.refusal(rock, rock.rows[1], ctx({ facingRock = true })), "rocksmash", "Rock Smash: nobody knows it")
T.eq(Call.refusal(rock, rock.rows[1], ctx({ facingRock = true, rockSmash = true })), nil, "a rock")
for why in pairs({ page = 1, hour = 1, water = 1, tree = 1, rock = 1, headbutt = 1, rocksmash = 1, nottree = 1,
  party = 1, unown = 1, nothing = 1 }) do
  T.check(Call.REFUSALS[why] and #Call.REFUSALS[why] * 4 + 10 <= 80, "a short reason: " .. why)
end
T.eq(Call.button(nil).label, "A Call", "the button")
T.check(Call.button(nil).ok, "lit")
T.eq(Call.button("tree").label, "Face a tree!", "the reason")
T.check(not Call.button("tree").ok, "grey")
local lv = {}
for i = 0, 2 do lv[#lv + 1] = Call.level({ min = 4, max = 6 }, function() return i end) end
T.eq(table.concat(lv, ","), "4,5,6", "a level of the range")
T.eq(Call.level({ min = 7, max = 7 }), 7, "one level")

-- ------------------------------------------------------------ the view

local function viewWith(button, more)
  return texts(CardView.view({ place = "ROUTE 29", way = land, row = R("PIDGEY", 0.5, true), name = "PIDGEY",
    types = { "NORMAL" }, where = {}, more = more, button = button }, kit))
end
local on = viewWith({ label = "A Call", ok = true }, true)
T.check(on:find("A Call", 1, true) and on:find(CardView.HINT_SHORT, 1, true), "the button and the short keys")
local off = viewWith(nil, true)
T.check(not off:find("A Call", 1, true) and off:find(CardView.HINT_NEXT, 1, true), "no button with CALL off")
local list = CardView.view({ place = "ROUTE 29", way = land, row = R("PIDGEY", 0.5, true), types = {}, where = {},
  more = true, button = { label = "Not on this tree!", ok = false } }, kit)
for _, d in ipairs(list) do
  if d.small then
    T.check(d.x >= 0 and d.x + kit.SmallFont.width(d.small) <= CardView.W, "inside the card: " .. d.small)
  end
end

-- ------------------------------------------------------------ the card

do
  local game = { data = { pokemon = { PIDGEY = { name = "PIDGEY", types = { "NORMAL", "FLYING" } },
    HOOTHOOT = { name = "HOOTHOOT", types = { "NORMAL", "FLYING" } } },
    gen2Maps = { ROUTE_29 = { landmark = 0 } }, gen2Landmarks = { order = { "LANDMARK_ROUTE_29" },
      landmarks = { LANDMARK_ROUTE_29 = { name = "ROUTE 29" } } } },
    world = { map = { id = "ROUTE_29" } } }
  local stack = { list = {} }
  function stack:push(s) self.list[#self.list + 1] = s end
  function stack:pop() self.list[#self.list] = nil end
  function stack:top() return self.list[#self.list] end
  game.stack = stack
  local function rows(_, opts)
    local got = { R("PIDGEY", 0.5, true) }
    got[1].min, got[1].max = opts.daytime == "DAY" and 3 or 9, opts.daytime == "DAY" and 3 or 9
    if opts.daytime == "NITE" then got = { R("HOOTHOOT", 0.5, true) } end
    return { { way = "land", rows = got } }
  end
  local started, front, callOn = {}, { canFight = true }, true
  local screen = Area.new(game, { kit = kit, daytime = function() return "DAY" end, rows = rows,
    area = function() return {}, 2, 0 end,
    call = { on = function() return callOn end, front = function() return front end,
      start = function(_, species, level)
        started[#started + 1] = species .. " " .. level
        return true
      end } })
  stack:push(screen)
  screen.daytime = "MORN"
  screen:refresh()
  local card = screen:openCard()
  T.eq(card:button().label, "A Call", "Pidgey now: A Call")
  card:step(function(k) return k == "a" end)
  T.eq(started[1], "PIDGEY 3", "the battle at the level of the time now (not the morning shown)")
  T.check(card.done, "the card is done")
  screen.daytime = "NITE"
  screen:refresh()
  local owl = screen:openCard()
  T.eq(owl:button().label, "Not this hour!", "Hoothoot by day: not this hour")
  owl:step(function(k) return k == "a" end)
  T.eq(#started, 1, "no battle")
  T.eq(owl:button().label, "Not this hour!", "the reason stays")
  T.check(owl.message ~= nil, "shown for a while")
  owl.game.input = { wasPressed = function() return false end }
  for _ = 1, 61 do owl:update(1 / 60) end
  T.eq(owl.message, nil, "then it goes")
  front.surfing = true
  screen.daytime = "DAY"
  screen:refresh()
  local wet = screen:openCard()
  T.eq(wet:button().label, "Can't call here!", "the land while surfing")
  callOn = false
  local plain = screen:openCard()
  T.eq(plain:button(), nil, "CALL off: no button")
  T.eq(plain:call(), false, "and A does nothing")
end

-- ------------------------------------------------------------ closing

do
  local world = { isWorld = true }
  local stack = { list = { world, { name = "start" }, { name = "area" }, { name = "card" } } }
  function stack:pop() self.list[#self.list] = nil end
  function stack:top() return self.list[#self.list] end
  T.eq(Call.closeMenus({ stack = stack, world = world }), world, "down to the overworld")
  T.eq(#stack.list, 1, "START and the DexNav popped")
end

-- Gleaming Unlocks' NAV ANTENNA: false keeps the call back, first of all.
T.eq(Call.refusal(land, land.rows[1], ctx({ antenna = false })), "antenna", "no NAV ANTENNA")
T.eq(Call.refusal(land, land.rows[1], ctx({ antenna = true })), nil, "with the NAV ANTENNA")
T.eq(Call.button("antenna").label, "Need Antenna!", "the button says so")

T.finish("gleaming_dexnav call")
