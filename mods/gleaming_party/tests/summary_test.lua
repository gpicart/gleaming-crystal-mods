-- Gleaming Party PR 2 (docs/dev/ui-plan.md): the summary's view read off
-- the engine's SummaryMenu (Crystal's DVs, stat experience or Gleaming EVs'
-- EVs, Hidden Power, the met line), its draw list (the tabs, Info, Stats,
-- the egg), and the patches (the page order, Moves left to Crystal,
-- SUMMARY CRYSTAL).
--
-- gleaming_ui's kit is a small fake (tests/FakeKit.lua); the real screen
-- is the driver's (tests/drivers/summary.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local kit = require("mods.gleaming_party.tests.FakeKit")
local Summary = require("mods.gleaming_party.src.Summary")
local SummaryView = require("mods.gleaming_party.src.SummaryView")
local SummaryScreen = require("mods.gleaming_party.src.SummaryScreen")
local Patch = require("mods.gleaming_party.src.Patch")

local function find(list, pred)
  for _, d in ipairs(list) do if pred(d) then return d end end
  return nil
end

-- ------------------------------------------------------------ Crystal's numbers

do
  local dvs = { attack = 13, defense = 10, speed = 7, special = 4 }
  T.eq(Summary.hpDv(dvs), 8 + 0 + 2 + 0, "the HP DV from the others' low bits")
  local six = Summary.dvs(dvs)
  T.eq(six.specialAttack .. "/" .. six.specialDefense, "4/4", "Special for both specials")
  T.eq(Summary.hiddenPower({ attack = 15, defense = 15 }), "DARK", "Hidden Power: Atk 15 / Def 15 is Dark")
  T.eq(Summary.hiddenPower({ attack = 12, defense = 12 }), "FIGHTING", "Hidden Power: Atk 12 / Def 12 is Fighting")
  T.eq(Summary.hiddenPower({ attack = 14, defense = 13 }), "WATER", "Hidden Power: 4*2+1 is Water")
  local exp = Summary.statExp({ hp = 100, attack = 2, defense = 3, speed = 4, special = 500 })
  T.eq(exp.specialAttack .. "/" .. exp.specialDefense .. "/" .. exp.hp, "500/500/100", "stat experience as six")
end

do
  local function name(byte) return byte == 4 and "ROUTE 30" or nil end
  local met = Summary.met({ caughtTime = 1, caughtLevel = 5, caughtLocation = 4 }, name)
  T.eq(met.time .. "/" .. met.level .. "/" .. met.place, "morning/5/Route 30", "met: time, level, place")
  T.eq(table.concat(SummaryView.metLines(met), "|"), "Met in the morning at Lv5,|Route 30.", "the met lines")
  T.eq(Summary.met({ caughtTime = 0, caughtLevel = 0, caughtLocation = 0 }, name), nil, "nothing recorded: no line")
  local egg = Summary.met({ caughtTime = 2, caughtLevel = 1, caughtLocation = 4 }, name)
  T.eq(SummaryView.metLines(egg)[1], "Hatched in the day,", "a hatched one")
  local trade = Summary.met({ caughtTime = 2, caughtLevel = 9, caughtLocation = 0x7e }, name)
  T.eq(table.concat(SummaryView.metLines(trade), "|"), "Came by trade.", "a traded one")
  T.eq(SummaryView.metLines(Summary.met({ caughtLevel = 15 }, name))[1], "Met at Lv15.", "a level alone")
end

-- ------------------------------------------------------------ the view

local function menu(mon, extra)
  local m = {
    mon = mon, page = 1, items = { LEFTOVERS = { name = "LEFTOVERS", description = "Restores HP." } },
    speciesDef = function() return { name = "GYARADOS", dex = 130, types = { "WATER", "FLYING" } } end,
    otName = function() return "CHRIS" end, otId = function() return 4321 end,
    expToNext = function() return 99 end,
    romLines = function() return { "It's making sounds", "inside." } end,
  }
  for k, v in pairs(extra or {}) do m[k] = v end
  return m
end

do
  local mon = { species = "GYARADOS", nickname = "GYARADOS", level = 30, hp = 0, maxHp = 100, shiny = true,
    gender = "female", item = "LEFTOVERS", pokerus = 0x10,
    dvs = { attack = 15, defense = 15, speed = 15, special = 15 },
    statExp = { hp = 1, attack = 2, defense = 3, speed = 4, special = 5 }, stats = { attack = 80 } }
  local view = Summary.view(menu(mon))
  T.eq(view.speciesName, "Gyarados", "the species in mixed case")
  T.eq(#view.types, 2, "both types")
  T.eq(view.pokerus, "immune", "Pokerus over: immune")
  T.eq(view.itemName .. "|" .. view.itemDesc, "Leftovers|Restores HP.", "the item and its description")
  T.eq(view.extraMode, "statExp", "without Gleaming EVs: stat experience")
  T.eq(view.dvs.hp, 15, "the HP DV")
  local withEvs = Summary.view(menu(mon), { evs = function()
    return { hp = 252, attack = 252, defense = 6, specialAttack = 0, specialDefense = 0, speed = 0 } end })
  T.eq(withEvs.extraMode .. "/" .. withEvs.evTotal, "evs/510", "with Gleaming EVs: its EVs and the total")
  T.eq(view.hiddenPower, "DARK", "Hidden Power from Crystal's DVs when nothing else answers")
  local asked = Summary.view(menu(mon), { hiddenPower = function() return "ICE" end })
  T.eq(asked.hiddenPower, "ICE", "Hidden Power as the battle's rule answers it (Gleaming IVs)")
  local unasked = Summary.view(menu(mon), { hiddenPower = function() return nil end })
  T.eq(unasked.hiddenPower, "DARK", "no answer from the battle: Crystal's DVs")
  T.eq(SummaryScreen.hiddenPower(mon), "DARK", "the screen asks the engine's Battle:hiddenPower")
  T.eq(withEvs.dvMode, "dvs", "without Gleaming IVs: the DVs")
  local withIvs = Summary.view(menu(mon), { ivs = function()
    return { hp = 25, attack = 31, defense = 10, specialAttack = 30, specialDefense = 18, speed = 31 }
  end })
  T.eq(withIvs.dvMode .. "/" .. withIvs.dvs.attack, "ivs/31", "with Gleaming IVs: its IVs in the DV column")
  T.eq(view.dexHint, false, "no START Dex without Gleaming Dex")
  T.eq(Summary.view(menu(mon), { dexHint = function() return true end }).dexHint, true,
    "START Dex when Gleaming Dex answers yes")
  T.eq(Summary.view(menu(mon, { moveDetail = true }), { dexHint = function() return true end }).dexHint, false,
    "not on the move cursor")
  local egg = Summary.view(menu({ isEgg = true, eggSteps = 3 }))
  T.check(egg.egg and egg.eggText:find("sounds"), "an Egg: its hatch line")
end

-- ------------------------------------------------------------ the draw list

do
  local tabs = SummaryView.tabs(3)
  T.eq(tabs[1].tab.label .. "," .. tabs[2].tab.label .. "," .. tabs[3].tab.label, "Info,Stats,Moves", "the tabs' order")
  T.check(tabs[2].open and tabs[2].w == SummaryView.OPEN_W and not tabs[1].open, "Stats open on page 3")

  local view = { page = 1, nickname = "QUILAVA", speciesName = "Quilava", dex = 156, level = 18, gender = "male",
    shiny = true, hp = 10, maxHp = 50, status = "psn", pokerus = "infected", types = { "FIRE" }, ot = "CHRIS",
    id = 4321, met = { time = "day", level = 5 }, experience = 3998, expToNext = 577, nextLevel = 19,
    expFraction = 0.5, stats = { attack = 32 }, dvs = { hp = 15, attack = 3 }, extra = { hp = 0, attack = 12 },
    extraMode = "statExp", hiddenPower = "DARK", itemName = "Leftovers", itemDesc = "Restores HP during battle." }
  local info = SummaryView.layout(kit, view)
  T.check(find(info, function(d) return d.small == "Info" end), "Info's tab label")
  T.check(find(info, function(d) return d.small == "No.156" end), "the dex number")
  T.check(find(info, function(d) return d.small == "04321" end), "the ID in five digits")
  T.check(find(info, function(d) return d.badge == "PSN" end) and find(info, function(d) return d.badge == "PKRS" end),
    "the status and Pokerus badges")
  T.check(find(info, function(d) return d.small == "577 to Lv19" end), "what is left to the next level")
  local bar = find(info, function(d) return d.rect == kit.Palette.COL.exp end)
  T.eq(bar and bar.w, 40, "the experience bar half full")

  view.page = 3
  local stats = SummaryView.layout(kit, view)
  T.check(find(stats, function(d) return d.small == "Exp" end), "without EVs the last column is Exp")
  local dv = find(stats, function(d) return d.small == "15" end)
  T.eq(dv and dv.colour, kit.Palette.COL.gold, "a DV of 15 in gold")
  T.check(find(stats, function(d) return d.small == "10/50" end), "HP as now/max")
  T.check(find(stats, function(d) return d.pill == "DARK" end), "Hidden Power's pill")
  T.check(find(stats, function(d) return d.small == "Leftovers" end), "the held item")
  T.check(not find(stats, function(d) return d.small and d.small:find("EV total") end), "no EV total without EVs")
  view.extraMode, view.evTotal = "evs", 310
  stats = SummaryView.layout(kit, view)
  T.check(find(stats, function(d) return d.small == "EV" end)
    and find(stats, function(d) return d.small == "EV total 310/510" end),
    "with EVs: the EV column and the total")
  view.dvMode, view.dvs = "ivs", { hp = 15, attack = 31 }
  stats = SummaryView.layout(kit, view)
  T.check(find(stats, function(d) return d.small == "IV" end)
    and not find(stats, function(d) return d.small == "DV" end), "with IVs: the column is IV")
  T.eq(find(stats, function(d) return d.small == "15" end).colour, kit.Palette.COL.grey, "an IV of 15 is not gold")
  T.eq(find(stats, function(d) return d.small == "31" end).colour, kit.Palette.COL.gold, "an IV of 31 in gold")
  view.itemName = nil
  stats = SummaryView.layout(kit, view)
  T.check(find(stats, function(d) return d.small == "No item" end), "no item")

  -- Gleaming Dex's START: the hint at the foot of Info and Stats.
  T.check(not find(stats, function(d) return d.small == "START Dex" end), "no hint without Gleaming Dex")
  view.dexHint = true
  stats = SummaryView.layout(kit, view)
  local hint = find(stats, function(d) return d.small == "START Dex" end)
  T.check(hint and hint.y == SummaryView.HINT_Y and hint.x + kit.SmallFont.width("START Dex") == SummaryView.RIGHT,
    "Stats: START Dex at the foot's right")
  view.page = 1
  info = SummaryView.layout(kit, view)
  T.check(find(info, function(d) return d.small == "START Dex" end), "Info: START Dex")
  local toLv = find(info, function(d) return d.small == "577 to Lv19" end)
  T.eq(toLv and toLv.y, 126 - SummaryView.HINT_LIFT, "Info: the experience goes up for the hint")
  view.page = 2
  local moves = SummaryView.layout(kit, view)
  T.check(not find(moves, function(d) return d.small == "START Dex" end), "Moves keeps A Choose, no hint")
  view.itemName, view.itemDesc, view.page = "Leftovers", ("word "):rep(60), 3
  stats = SummaryView.layout(kit, view)
  local last = 0
  for _, d in ipairs(stats) do
    if d.small and d.small:find("word") then last = math.max(last, d.y) end
  end
  T.eq(last, 124, "with the hint the item's description keeps two lines")

  local egg = SummaryView.layout(kit, { egg = true, eggText = "Wonder what's inside?" })
  T.check(not find(egg, function(d) return d.tab end), "an Egg: no tabs")
  T.check(find(egg, function(d) return d.small == "?????" end), "an Egg: OT unknown")
  T.eq(#SummaryView.lines(kit, ("word "):rep(60), 40, 3), 3, "a long description cut to three lines")
end

-- ------------------------------------------------------------ Moves

do
  T.eq(Summary.describe("A powerful<NEXT>attack."), "A powerful attack.", "a description on one line")
  local defs = {
    TACKLE = { name = "TACKLE", type = "NORMAL", power = 35, accuracy = 95, description = "A full-body<NEXT>charge." },
    SWIFT = { name = "SWIFT", type = "NORMAL", power = 60, accuracy = 100, effect = "EFFECT_ALWAYS_HIT" },
  }
  local m = menu({ species = "GYARADOS", level = 30, moves = {} }, {
    moveList = function() return { { id = "TACKLE", pp = 0 }, { id = "SWIFT", pp = 20 } } end,
    moveDef = function(_, id) return defs[id] end,
    moveDetail = true, moveIndex = 2, swapFrom = 1, page = 2,
  })
  local view = Summary.view(m, { maxPp = function(e) return e.id == "TACKLE" and 35 or 20 end })
  T.eq(#view.moves, 4, "four slots")
  T.eq(view.moves[3], false, "an empty slot")
  T.eq(view.moves[1].maxPp .. "/" .. view.moves[1].desc, "35/A full-body charge.", "max PP and description")
  T.eq(view.moves[2].accuracy, nil, "a move that never misses: no accuracy")
  T.eq(view.moves[1].category, nil, "no Gleaming Split: no category")
  T.eq(tostring(view.picking) .. "/" .. view.cursor .. "/" .. view.swap, "true/2/1", "the cursor and the held move")
  T.eq(SummaryView.powAcc(view.moves[2]), "Pow 60  Acc --", "power and accuracy")
  T.eq(SummaryView.powAcc({ power = 1, accuracy = 100 }), "Pow --  Acc 100", "power 1: none")
  local list = SummaryView.layout(kit, view)
  T.check(find(list, function(d) return d.call == "text" and d.text == "Swift" end), "the name in the game's font")
  T.check(find(list, function(d) return d.small == "PP 0/35" end), "the PP")
  T.check(find(list, function(d) return d.row == 2 end), "the cursor's row lit")
  T.check(find(list, function(d) return d.held == 1 end), "the held move outlined")
  T.check(find(list, function(d) return d.small == "A Swap" end), "the swap hint")
  T.check(not find(list, function(d) return d.category end), "no category mark without Gleaming Split")
  local mark = { rows = { "##" }, inks = {} }
  m.moveDetail = false
  view = Summary.view(m, { split = function() return "physical", mark end })
  list = SummaryView.layout(kit, view)
  T.check(find(list, function(d) return d.category == "physical" end), "the category mark with Gleaming Split")
  T.check(not find(list, function(d) return d.row end), "no cursor until A")
  T.check(find(list, function(d) return d.small == "A Choose" end), "the hint to open the cursor")
  T.check(find(list, function(d) return d.small == "A full-body" or (d.small or ""):find("full%-body") end),
    "the first move's description")
end

-- ------------------------------------------------------------ the patches

do
  T.eq(SummaryScreen.nextPage(1, 1), 3, "right from Info: Stats")
  T.eq(SummaryScreen.nextPage(3, 1), 2, "right from Stats: Moves")
  T.eq(SummaryScreen.nextPage(2, 1), 1, "right from Moves: Info")
  T.eq(SummaryScreen.nextPage(1, -1), 2, "left from Info: Moves")

  local SummaryMenu = setmetatable({}, { __index = require("src.ui.gen2.SummaryMenu") })
  local engine = 0
  SummaryMenu.drawPanel = function() engine = engine + 1 end
  SummaryMenu.turnPage = require("src.ui.gen2.SummaryMenu").turnPage
  local on, drew = true, 0
  local draw = SummaryScreen.draw
  SummaryScreen.draw = function() drew = drew + 1 end
  SummaryScreen.install(Patch, SummaryMenu, kit, function() return on end, function() return nil end)
  local m = setmetatable({ page = 1, mon = {} }, { __index = SummaryMenu })
  m:drawPanel()
  T.eq(drew .. "/" .. engine, "1/0", "GLEAMING: Info drawn by the mod")
  m:turnPage(1)
  T.eq(m.page, 3, "GLEAMING: right goes to Stats")
  m:turnPage(1)
  m:drawPanel()
  T.eq(drew .. "/" .. engine, "2/0", "Moves: drawn by the mod")
  m.moveDetail = true
  m:drawPanel()
  T.eq(drew .. "/" .. engine, "3/0", "the move screen: drawn by the mod")
  m.moveDetail = nil
  m.mon = { isEgg = true }
  m:drawPanel()
  T.eq(drew, 4, "an Egg: the mod's page")
  -- A on Moves opens the move screen; on another page it is Crystal's.
  local pressed = {}
  local input = { wasPressed = function(_, b) return pressed[b] == true end }
  local updates = 0
  SummaryMenu.update = function() updates = updates + 1 end
  Patch.wrap(SummaryMenu, "update", "test.reset", function(original, self, ...) return original(self, ...) end)
  SummaryScreen.install(Patch, SummaryMenu, kit, function() return on end, function() return nil end)
  local u = setmetatable({ page = 2, mon = {}, game = { input = input } }, { __index = SummaryMenu })
  pressed.a = true
  u:update(0)
  T.eq(tostring(u.moveDetail) .. "/" .. u.moveIndex .. "/" .. updates, "true/1/0", "A on Moves: the cursor")
  u:update(0)
  T.eq(updates, 1, "A with the cursor: the engine's move screen")
  u.moveDetail, u.page = false, 3
  u:update(0)
  T.eq(tostring(u.moveDetail) .. "/" .. updates, "false/2", "A on Stats: Crystal's")
  pressed.a, pressed.select, u.page = nil, true, 2
  u:update(0)
  T.check(u.moveDetail == true, "SELECT on Moves: the cursor")
  on = false
  m.mon = {}
  m.page = 1
  m:turnPage(1)
  T.eq(m.page, 2, "CRYSTAL: Crystal's order")
  m:drawPanel()
  T.eq(engine, 1, "CRYSTAL: Crystal's screen")
  u.moveDetail, updates = false, 0
  u:update(0)
  T.eq(tostring(u.moveDetail) .. "/" .. updates, "false/1", "CRYSTAL: SELECT is Crystal's")
  on = true
  SummaryScreen.draw = function() error("boom") end
  m.mon, m.page = {}, 1
  m:drawPanel()
  T.eq(engine, 2, "an error falls back to Crystal's screen")
  SummaryScreen.draw = draw
end

-- Gleaming Unlocks: without STAT SCOPE the stats alone, without TYPE PRISM
-- Hidden Power's type reads ???.
do
  local mon = { species = "GYARADOS", nickname = "GYARADOS", level = 30, hp = 10, maxHp = 50,
    dvs = { attack = 15, defense = 15, speed = 15, special = 15 }, stats = { attack = 80 } }
  local none = Summary.view(menu(mon), { has = function() return false end,
    evs = function() return { hp = 4 } end })
  T.eq(tostring(none.statsHidden) .. "/" .. tostring(none.hiddenPowerHidden), "true/true", "both kept back")
  local open = Summary.view(menu(mon))
  T.eq(tostring(open.statsHidden) .. "/" .. tostring(open.hiddenPowerHidden), "false/false",
    "without Gleaming Unlocks: everything")
  none.page = 3
  local list = SummaryView.layout(kit, none)
  T.check(not find(list, function(d) return d.small == "EV" or d.small == "DV" end), "no DV and EV columns")
  T.check(not find(list, function(d) return d.small and d.small:find("EV total") end), "no EV total")
  local stat = find(list, function(d) return d.small == "Stat" end)
  T.eq(stat and stat.x + kit.SmallFont.width("Stat"), SummaryView.RIGHT, "Stat at the right edge")
  T.check(find(list, function(d) return d.pill == SummaryView.UNKNOWN_TYPE end), "Hidden Power: ???")
  T.check(not find(list, function(d) return d.pill == "DARK" end), "and not its type")
end

-- ------------------------------------------------------------ Gleaming Natures

do
  local mon = { species = "GYARADOS", level = 30, dvs = { attack = 9, defense = 8, speed = 8, special = 8 },
    stats = { attack = 90, defense = 60, speed = 70, specialAttack = 50, specialDefense = 80 } }
  local m = menu(mon)
  T.eq(Summary.view(m).nature, nil, "without Gleaming Natures: no nature")
  local seen
  local view = Summary.view(m, { nature = function(x) seen = x return { name = "Adamant", up = "attack",
    down = "specialAttack" } end })
  T.check(seen == mon and view.nature and view.nature.name == "Adamant", "opts.nature gives the view its nature")
  T.eq(Summary.view(menu({ isEgg = true, species = "TOGEPI" }), { nature = function() return { name = "Bold" } end })
    .nature, nil, "an Egg: none")

  -- The getter reads Gleaming Natures' exports.
  local keep = SummaryScreen.natures
  SummaryScreen.natures = function()
    return { get = function(x) return x.name end,
      effect = function(name) if name == "Jolly" then return "speed", "specialAttack" end return nil, nil end }
  end
  local jolly = SummaryScreen.natureOf({ name = "Jolly" })
  T.eq(jolly and (jolly.name .. "/" .. jolly.up .. "/" .. jolly.down), "Jolly/speed/specialAttack",
    "natureOf: name, up, down")
  local hardy = SummaryScreen.natureOf({ name = "Hardy" })
  T.check(hardy and hardy.name == "Hardy" and hardy.up == nil and hardy.down == nil, "natureOf: a neutral one")
  T.eq(SummaryScreen.natureOf({}), nil, "natureOf: a Pokemon without one")
  SummaryScreen.natures = function() return nil end
  T.eq(SummaryScreen.natureOf({ name = "Jolly" }), nil, "natureOf without the mod: nil")
  SummaryScreen.natures = keep

  view = { page = 1, nickname = "GYARADOS", speciesName = "Gyarados", dex = 130, level = 30, types = { "WATER" },
    ot = "CHRIS", id = 1, hp = 1, maxHp = 1, stats = mon.stats, dvs = {}, extra = {}, extraMode = "statExp",
    nature = { name = "Adamant", up = "attack", down = "specialAttack" } }
  local info = SummaryView.layout(kit, view)
  local name = find(info, function(d) return d.small == "Adamant" end)
  local up = find(info, function(d) return d.small == "+Atk" end)
  local down = find(info, function(d) return d.small == "-SpA" end)
  T.check(name and up and down and name.y == SummaryView.INFO_Y_NATURE.nature and up.y == name.y and down.y == name.y,
    "Info: the nature's line under OT and ID")
  T.eq(up and up.colour, SummaryView.UP, "Info: the raised stat in red")
  T.eq(down and down.colour, SummaryView.DOWN, "Info: the lowered stat in blue")
  T.check(up and down and name.x < up.x and up.x < down.x and down.x + kit.SmallFont.width("-SpA") <= SummaryView.RIGHT,
    "Info: name, raised, lowered, inside the column")
  local ot = find(info, function(d) return d.small == "OT" end)
  T.eq(ot and ot.y, SummaryView.INFO_Y_NATURE.ot, "Info: OT goes up for the nature")
  view.nature.up, view.nature.down, view.nature.name = nil, nil, "Hardy"
  info = SummaryView.layout(kit, view)
  T.check(find(info, function(d) return d.small == "Hardy" end)
    and not find(info, function(d) return d.small and d.small:find("^[+-]") end),
    "Info: a neutral nature, the name alone")
  view.nature = nil
  info = SummaryView.layout(kit, view)
  ot = find(info, function(d) return d.small == "OT" end)
  T.eq(ot and ot.y, SummaryView.INFO_Y.ot, "Info: no nature, OT where it was")

  view.page, view.nature = 3, { name = "Adamant", up = "attack", down = "specialAttack" }
  local stats = SummaryView.layout(kit, view)
  T.eq(find(stats, function(d) return d.small == "90" end).colour, SummaryView.UP, "Stats: the raised value in red")
  T.eq(find(stats, function(d) return d.small == "50" end).colour, SummaryView.DOWN, "Stats: the lowered value in blue")
  T.eq(find(stats, function(d) return d.small == "60" end).colour, kit.Palette.COL.ink, "Stats: the rest in ink")
  view.statsHidden = true
  stats = SummaryView.layout(kit, view)
  T.eq(find(stats, function(d) return d.small == "90" end).colour, SummaryView.UP,
    "Stats: the colour stays without STAT SCOPE")
end

T.finish("gleaming_party summary")
