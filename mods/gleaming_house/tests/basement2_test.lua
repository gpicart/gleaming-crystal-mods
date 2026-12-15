-- Gleaming House PR 9 (docs/dev/house-plan.md): the basement's second part.
-- The Day-Care's stairs and map (src/Basement.lua, src/DayCareMap.lua), its
-- rules (src/DayCare.lua), the TM counter (src/TmCounter.lua), the Tutor
-- Master and the trainer (src/Trainer.lua) and the EFFORT editor
-- (src/EffortView.lua).  Pure Lua, no ROM; the real basement is the
-- driver's (tests/drivers/basement2.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Basement = require("mods.gleaming_house.src.Basement")
local DayCareMap = require("mods.gleaming_house.src.DayCareMap")
local DayCare = require("mods.gleaming_house.src.DayCare")
local TmCounter = require("mods.gleaming_house.src.TmCounter")
local Trainer = require("mods.gleaming_house.src.Trainer")
local EffortView = require("mods.gleaming_house.src.EffortView")

local function tileset()
  local ts = { blocks = {}, collision = {} }
  for id = 0, 127 do
    local tiles = {}
    for i = 1, 16 do tiles[i] = id * 16 + i end
    ts.blocks[id + 1] = tiles
    ts.collision[id + 1] = { 0, 0, 7, 7 }
  end
  return ts
end
local function fake()
  local maps = {
    [Basement.ID] = Basement.record(), [DayCareMap.ID] = DayCareMap.record(),
    PLAYERS_HOUSE_1F = { tileset = Basement.TILESET, tilesetId = Basement.TILESET_ID },
    CHERRYGROVE_GYM_SPEECH_HOUSE = { music = 38, palette = "PALETTE_DAY", environment = "INDOOR",
      environmentId = 4, landmark = 3 },
  }
  return { gen2Maps = maps, gen2Tilesets = { [Basement.TILESET] = tileset() } }
end
local function at(def, x, y) return def.blocks[y * def.width + x + 1] end
local function hasOf(list)
  local set = {}
  for _, k in ipairs(list) do set[k] = true end
  return function(k) return set[k] == true end
end

-- The first basement: the stairs down only with DAY CARE.
do
  local data = fake()
  local def = data.gen2Maps[Basement.ID]
  Basement.apply(data, { has = hasOf({}), daycare = DayCareMap.ID })
  T.eq(at(def, 0, 0), Basement.B.WALL, "no DAY CARE: a wall")
  T.eq(#def.warps, 1, "one warp")
  Basement.apply(data, { has = hasOf({ "daycare" }), daycare = DayCareMap.ID })
  T.eq(at(def, 0, 0), Basement.B.DOWN, "DAY CARE: Crystal's stairs down")
  local w = def.warps[Basement.DOWN_WARP]
  T.check(w and w.x == 0 and w.y == 0 and w.destMap == DayCareMap.ID and w.destWarp == 1, "down to the Day-Care")
  Basement.apply(data, { has = hasOf({ "daycare" }) })
  T.eq(at(def, 0, 0), Basement.B.WALL, "no Day-Care map: a wall")
end

-- The people: TM man beside the clerk, the tutor in his sprite.
do
  local data = fake()
  local def = data.gen2Maps[Basement.ID]
  Basement.apply(data, { has = hasOf({ "shop", "tms", "dummy", "tutor", "trainer" }),
    sprites = { tutor = "SPRITE_GLEAMING_MOVE_TUTOR" } })
  T.eq(#def.objects, 5, "five people")
  local by = {}
  for _, o in ipairs(def.objects) do by[o.gleamingHouse] = o end
  T.eq(by.tms.x .. "," .. by.tms.y, "9,2", "the TM man beside the clerk")
  T.eq(by.tutor.sprite, "SPRITE_GLEAMING_MOVE_TUTOR", "the tutor in the tutors' sprite")
  T.eq(by.trainer.x .. "," .. by.trainer.y, "9,5", "the trainer")
  T.eq(by.tms.scriptKey, Basement.SCRIPT_TMS, "his script")
  Basement.apply(data, { has = hasOf({ "tutor" }) })
  T.eq(def.objects[1].sprite, "SPRITE_SCIENTIST", "without moveset's sprite, a scientist")
end

-- The Day-Care's map.
do
  local r = DayCareMap.record()
  T.eq(r.group .. "/" .. r.map, "26/113", "Cherrygrove's group, 113")
  T.eq(#r.blocks, r.width * r.height, "a whole grid")
  local data = fake()
  local def = data.gen2Maps[DayCareMap.ID]
  T.check(DayCareMap.apply(data, { basement = Basement.ID, basementWarp = 2, mons = { [2] = { id = "x" } },
    scripts = { k = { { op = "end" } } } }), "set")
  T.eq(at(def, 0, 0), DayCareMap.B.UP, "the stairs up, north-west")
  T.check(def.warps[1].destMap == Basement.ID and def.warps[1].destWarp == 2, "up to the basement's stairs")
  T.eq(#def.objects, 2, "the lady and one Pokemon")
  T.eq(def.objects[1].sprite, "SPRITE_GRANNY", "the lady")
  T.eq(def.objects[2].dayCarePlace, 2, "the lady's place")
  T.eq(def.objects[2].radius.x, 1, "it walks about")
  T.eq(def.music, 38, "the house's song")
end

-- The Day-Care's rules.
do
  local store = {}
  local save = { party = { 1 }, player = { money = 100 } }
  local stand = DayCare.stand(save, store)
  T.check(stand.dayCare == store.daycare, "the stand-in's Day-Care is the house's")
  T.eq(stand.player.money, 100, "the rest is the save's")
  stand.money2 = 5
  T.eq(save.money2, 5, "and written through")
  T.check(save.dayCare == nil, "Route 34's untouched")
  store.daycare.man = { mon = { species = "PIKACHU" } }
  local name = function(mon) return mon.species end
  local labels = DayCare.labels(store, name)
  T.eq(table.concat(labels, ","), "PIKACHU,EMPTY,CANCEL", "the places")
  T.eq(#DayCare.mons(store), 1, "one left")
  T.eq(DayCare.bondLine(70), "The two get along\nvery well!", "high")
  T.eq(DayCare.bondLine(20), "The two don't get\nalong very well.", "low")
  T.check(DayCare.bondLine(0):find("won't") ~= nil, "none")
  -- The lady.
  local said, opened = {}, nil
  local env = { store = store, name = name, say = function(t) said[#said + 1] = t end,
    menu = function() return 2 end, open = function(side) opened = side end }
  T.eq(DayCare.scene(env), "lady", "the lady's place")
  T.eq(opened, "lady", "its talk")
  store.daycare.hasEgg = true
  T.eq(DayCare.scene(env), "egg", "an egg first")
  T.eq(opened, "outside", "the egg's talk")
  local text = DayCare.text({ labels = { _DayCareManIntroText = "rom" }, other = 1 })
  T.eq(text.labels._DayCareManIntroText, DayCare.INTRO_KEY, "her intro")
  T.eq(text.other, 1, "the rest read through")
  T.eq(#DayCare.agenda(store, name, function() return 3 end), 2, "a row and the egg")
end

-- The TM counter.
do
  local items = {
    TM_A = { tmNumber = 1, teaches = "A", price = 3000 },
    TM_B = { tmNumber = 2, teaches = "B", price = 3000 },
    TM_C = { tmLabel = "TM51", teaches = "C", price = 2000 },
    TM_D = { tmNumber = 3, teaches = "D" },
    HM_E = { tmNumber = 51, teaches = "E" },
    POTION = { price = 300 },
  }
  local lists = {}
  lists[10] = { "TM_A" }        -- mart 9: Goldenrod 5F, 2 badges
  lists[26] = { "TM_A", "TM_C" } -- mart 25: Celadon 3F, 8 badges
  local power = { A = 75, B = 120, C = 0, D = 0 }
  local rows = TmCounter.rows(items, lists, function(m) return power[m] end)
  T.eq(#rows, 4, "every TM, no HM")
  T.eq(rows[1].id .. rows[2].id .. rows[3].id .. rows[4].id, "TM_ATM_BTM_DTM_C", "in number order")
  T.check(rows[1].sold and rows[1].badges == 2 and rows[1].price == 3000, "sold: the first mart's badges, its price")
  T.check(rows[2].badges == 16 and rows[2].price == 50000, "power 120: the last tier")
  T.check(rows[3].badges == 8 and rows[3].price == 20000, "a status move: the second tier")
  T.check(rows[4].badges == 8 and rows[4].price == 2000, "moveset's TM sold at Celadon")
  local ids, prices = TmCounter.stock(rows, 8)
  T.eq(#ids, 3, "three at 8 badges")
  T.eq(prices.TM_D, 20000, "at their prices")
end

-- The Tutor Master and the trainer.
do
  -- The Tutor Master opens a move with its tutor's Johto badges.
  local tutors = { { move = "M1", badges = 4 }, { move = "M2", badges = 6 }, { move = "M1", badges = 4 },
    { move = "M3", badges = 8 } }
  local open = Trainer.openTutors(tutors, 6)
  T.check(open.M1 and open.M2 and not open.M3, "open by badges")
  T.check(next(Trainer.openTutors(tutors, 3)) == nil, "none below 4")
  -- gleaming_moveset's masterMoves rows carry `open` themselves.
  local rows = { { move = "M1", open = true }, { move = "M2", open = false }, { move = "M3", open = true, badges = 8 } }
  local byRow = Trainer.openTutors(rows, 0)
  T.check(byRow.M1 and not byRow.M2 and byRow.M3, "open as the rows say, badges aside")
  local learns = { M1 = true, M2 = true, M3 = true }
  local function can(m) return learns[m] == true end
  local mon = { species = "X", moves = { { id = "M1" } } }
  local moves, why = Trainer.tutorFor(tutors, 6, mon, can)
  T.eq(#moves, 1, "the open one it doesn't know")
  T.eq(moves[1], "M2", "M2")
  T.eq(why, nil, "a list")
  why = select(2, Trainer.tutorFor(tutors, 4, mon, can))
  T.eq(why, "later", "more with more badges")
  why = select(2, Trainer.tutorFor(tutors, 8, { moves = { { id = "M1" }, { id = "M2" }, { id = "M3" } } }, can))
  T.eq(why, "all", "knows every open one")
  why = select(2, Trainer.tutorFor(tutors, 8, { moves = {} }, function() return false end))
  T.eq(why, "none", "learns none")
  why = select(2, Trainer.tutorFor(tutors, 8, { isEgg = true }, can))
  T.eq(why, "egg", "an egg")
  T.eq(table.concat(Trainer.TUTOR_MENU, ","), "TUTOR MOVE,EGG MOVE,QUIT", "Gleaming's menu")
  for k, v in pairs(Trainer.TEXT) do
    if k:find("^tutor") then
      for line in (v .. "\n"):gmatch("([^\n\v\f]*)[\n\v\f]") do
        local filled = line:gsub("{NAME}", "NNNNNNNNNN")
        T.check(#(filled:gsub("\195\169", "e")) <= 18, k .. " fits: " .. line)
      end
    end
  end
  local has = hasOf({ "gleaming_evs", "gleaming_ui", "gleaming_ivs" })
  T.eq(table.concat(Trainer.rows(has), ","), "EFFORT,HYPER TRAIN,NICKNAME", "every row")
  T.eq(table.concat(Trainer.rows(hasOf({ "gleaming_evs" })), ","), "NICKNAME", "EFFORT needs the UI")
  T.eq(table.concat(Trainer.rows(hasOf({ "gleaming_natures" })), ","), "MINT TEA,NICKNAME", "MINT TEA with natures")
  T.eq(table.concat(Trainer.rows(hasOf({ "gleaming_evs", "gleaming_ui", "gleaming_ivs", "gleaming_natures" })), ","),
    "EFFORT,HYPER TRAIN,MINT TEA,NICKNAME", "every row, natures too")
  for k, v in pairs(Trainer.TEA_LINES) do
    for line in (v .. "\n"):gmatch("([^\n\v\f]*)[\n\v\f]") do
      local filled = line:gsub("{NAME}", "NNNNNNNNNN"):gsub("{NATURE}", "NNNNNNN"):gsub("{PRICE}", "500")
      local width = #(filled:gsub("\195\169", "e"))
      T.check(width <= 18, "MINT TEA " .. k .. " fits: " .. line)
    end
  end
  local ivs = { hp = 31, attack = 10, defense = 31, specialAttack = 31, specialDefense = 31, speed = 31 }
  T.eq(Trainer.hyper(ivs, "attack", 31).attack, 31, "one stat")
  T.eq(Trainer.hyper(ivs, "hp", 31), nil, "already at its best")
  local all = Trainer.hyper(ivs, nil, 31)
  T.check(all and all.attack == 31 and all.hp == 31, "all six")
  T.check(Trainer.traded({ ot = "X" }, { name = "Y" }), "a traded mon")
  T.check(not Trainer.traded({}, { name = "Y" }), "your own")
  T.eq(Trainer.line("effort", { PRICE = "500" }):find("¥500", 1, true) ~= nil, true, "the price filled in")
end

-- The EFFORT editor.
do
  local evs = { hp = 0, attack = 252, defense = 0, specialAttack = 0, specialDefense = 0, speed = 252 }
  T.eq(EffortView.change(evs, 1, "right").hp, 4, "right adds 4")
  T.eq(EffortView.change(evs, 2, "right").attack, 252, "never past 252")
  local full = { hp = 6, attack = 252, defense = 0, specialAttack = 0, specialDefense = 0, speed = 252 }
  T.eq(EffortView.change(full, 3, "right").defense, 0, "never past 510")
  T.eq(EffortView.change(evs, 2, "select").attack, 0, "SELECT to 0")
  T.eq(EffortView.change(evs, 2, "left").attack, 248, "left takes 4")
  T.eq(EffortView.move(1, "up"), 6, "wraps up")
  T.eq(EffortView.move(6, "down"), 1, "wraps down")
  T.check(EffortView.differs(evs, full), "differs")
  T.check(not EffortView.differs(evs, EffortView.copy(evs)), "the same")
  local kit = {
    Palette = { COL = setmetatable({}, { __index = function() return { 0, 0, 0 } end }) },
    SmallFont = { width = function(s) return #s * 4 end },
    Draw = { bar = function(out) out[#out + 1] = { bar = true } end, card = function() end },
  }
  local list = EffortView.view({ name = "X", level = 5, evs = evs, stats = { hp = 20 }, base = { hp = 19 },
    cursor = 2 }, kit)
  local gain
  for _, e in ipairs(list) do if e.small == "+1" then gain = e end end
  T.check(gain ~= nil, "a stat's gain shown")
end

T.finish("gleaming_house basement2")
