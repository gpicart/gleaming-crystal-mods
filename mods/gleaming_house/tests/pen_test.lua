-- Gleaming House PR 6 (docs/dev/house-plan.md, decisions 5 and 6): the
-- pen's rules (src/Pen.lua) and the words of its talks (src/PenTalk.lua),
-- played without the game.  The real pen is the driver's
-- (tests/drivers/pen.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Pen = require("mods.gleaming_house.src.Pen")
local PenTalk = require("mods.gleaming_house.src.PenTalk")
local Upgrades = require("mods.gleaming_house.src.Upgrades")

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

-- The levels follow the PEN LVL upgrades, bought in order.
do
  T.eq(Pen.level(function() return false end), 1, "no upgrade: the base")
  local bought = { pen1 = true, pen2 = true }
  T.eq(Pen.level(function(k) return bought[k] end), 3, "PEN LVL 2")
  T.eq(Pen.level(function(k) return k == "pen2" end), 1, "PEN LVL 2 alone counts for nothing")
  for i = 2, #Pen.LEVELS do
    T.check(Upgrades.LIST[Pen.LEVELS[i].key] ~= nil, Pen.LEVELS[i].key .. " is one of Nora's upgrades")
  end
  T.eq(Pen.rareChance(Pen.LEVELS[1], nil), 10, "one in ten")
  T.eq(Pen.rareChance(Pen.LEVELS[1], "honey"), 20, "honey doubles it")
  T.eq(Pen.rareChance(Pen.LEVELS[4], "honey"), Pen.RARE_MAX, "never past the cap")
end

-- The parts of the day: the small hours belong to the night before.
do
  T.eq(Pen.periodOf(5), "MORN", "5 is morning")
  T.eq(Pen.periodOf(12), "DAY", "noon is day")
  T.eq(Pen.periodOf(20), "NITE", "20 is night")
  T.eq(Pen.periodIndex(10, 2), Pen.periodIndex(9, 23), "2 AM is the night before's")
  T.eq(Pen.periodIndex(10, 5) - Pen.periodIndex(9, 20), 1, "the morning follows the night")
end

-- The groups open with the story; the starters are the two not chosen.
do
  local r = Pen.reached({ badges = 0 })
  T.check(r.babies and not r.johto4 and not r.starters, "the babies from the start")
  r = Pen.reached({ badges = 12, hof = true })
  T.check(r.johto8 and r.kanto4 and r.starters and not r.kanto8 and not r.red, "12 badges and the Hall of Fame")
  local starters = Pen.groupList(Pen.GROUP_BY_KEY.starters, "CYNDAQUIL")
  T.eq(#starters, 2, "two starters")
  for _, e in ipairs(starters) do T.check(e.species ~= "CYNDAQUIL", "not the one you chose") end
  local pool = Pen.rarePool(Pen.reached({ badges = 4 }), nil)
  T.eq(#pool, #Pen.GROUP_BY_KEY.babies.list + #Pen.GROUP_BY_KEY.johto4.list, "babies and 4 badges")
  local only = Pen.rarePool(Pen.reached({ badges = 4 }), nil, { "johto4" })
  T.eq(#only, #Pen.GROUP_BY_KEY.johto4.list, "a group's honey: its group alone")
  for _, e in ipairs(Pen.rarePool(Pen.reached({ red = true }), nil, { "red" })) do
    T.check(e.hidden, e.species .. ": Red's group has the hidden ability")
  end
end

-- The draw: the same part of the day and trainer, the same visitor.
do
  local env = { tid = 12345, odds = Pen.LEVELS[1], reached = Pen.reached({ badges = 8 }), badges = 8 }
  local a, b = Pen.draw(300, env), Pen.draw(300, env)
  T.eq(a.species, b.species, "a draw is stable")
  local rare, shiny, levels = 0, 0, {}
  for i = 1, 3000 do
    local v = Pen.draw(i, env)
    if v.rare then rare = rare + 1 end
    if v.shiny then shiny = shiny + 1 end
    levels[v.level] = true
  end
  T.check(rare > 200 and rare < 400, ("about one in ten rare (%d of 3000)"):format(rare))
  T.check(shiny < 30, ("shiny is rare (%d of 3000)"):format(shiny))
  for l in pairs(levels) do T.check(l >= 33 and l <= 35, "8 badges: level 33 to 35 (" .. l .. ")") end
  -- A night's commons are the night's.
  local night = {}
  for _, id in ipairs(Pen.COMMON.NITE) do night[id] = true end
  for i = 0, 300 do
    local index = i * 3 + 2
    local v = Pen.draw(index, env)
    if not v.rare then T.check(night[v.species], v.species .. " comes at night") end
  end
  -- PEN LVL 3: many more shiny ones.
  local many = 0
  local lvl3 = { tid = 12345, odds = Pen.LEVELS[4], reached = env.reached, badges = 8 }
  for i = 1, 600 do if Pen.draw(i, lvl3).shiny then many = many + 1 end end
  T.check(many > 50 and many < 160, ("PEN LVL 3: one in six shiny (%d of 600)"):format(many))
  -- A species the game lacks never comes.
  local env2 = { tid = 1, odds = Pen.LEVELS[1], reached = env.reached,
    known = function(s) return s == "PINECO" end }
  for i = 1, 60 do
    local v = Pen.draw(i, env2)
    T.check(v == nil or v.species == "PINECO", "only what the game knows")
  end
end

-- Arrivals: one each part of the day, three at most, the oldest leaves.
do
  local s = store()
  local env = { tid = 7, odds = Pen.LEVELS[1], reached = Pen.reached({}), badges = 0 }
  T.eq(Pen.update(s, 100, env), 1, "the first time: one arrives")
  T.eq(Pen.update(s, 100, env), 0, "the same part of the day: no one more")
  T.eq(Pen.update(s, 101, env), 1, "the next: one more")
  T.eq(Pen.update(s, 120, env), 3, "a long time away: the last three")
  local r = Pen.record(s)
  T.eq(#r.visitors, 3, "three in the pen")
  local cells = {}
  for _, v in ipairs(r.visitors) do cells[v.cell] = true end
  T.check(cells[1] and cells[2] and cells[3], "each in its own cell")
  local first = Pen.visitorAt(s, 1)
  T.check(first ~= nil, "someone in cell 1")
  Pen.update(s, 121, env)
  r = Pen.record(s)
  T.eq(#r.visitors, 3, "still three")
  local ids = {}
  for _, v in ipairs(r.visitors) do ids[#ids + 1] = v.id end
  table.sort(ids)
  T.eq(ids[1], r.count - 2, "the oldest left")
  local left = Pen.leave(s, 2)
  T.check(left ~= nil and #Pen.record(s).visitors == 2, "caught or beaten: it leaves")
  T.check(Pen.visitorAt(s, 2) == nil, "its cell is free")
  Pen.update(s, 122, env)
  T.check(Pen.visitorAt(s, 2) ~= nil, "the next one takes the free cell")
end

-- Honey: three arrivals, a group's honey draws its group.
do
  local s = store()
  local env = { tid = 99, odds = Pen.LEVELS[4], reached = Pen.reached({ badges = 16, hof = true }), badges = 16 }
  Pen.spread(s, "amber")
  T.eq(Pen.honey(s).left, Pen.HONEY_ARRIVALS, "three arrivals")
  Pen.update(s, 10, env)
  T.eq(Pen.honey(s).left, 2, "one used")
  Pen.update(s, 12, env)
  T.check(Pen.honey(s) == nil, "used up")
  local amber = {}
  for _, id in ipairs(Pen.GROUP_BY_KEY.kanto8.list) do amber[id] = true end
  for i = 1, 400 do
    local v = Pen.draw(i, { tid = 99, odds = env.odds, reached = env.reached, honey = "amber" })
    if v.rare then T.check(amber[v.species], v.species .. ": AMBER HONEY's rare ones are its group") end
  end
  local open = Pen.honeysOpen(Pen.reached({ badges = 0 }))
  T.eq(#open, 2, "from the start: HONEY and BABY HONEY")
  T.eq(#Pen.honeysOpen(Pen.reached({ badges = 16, hof = true, red = true })), #Pen.HONEYS, "all at the end")
end

-- The words fit Crystal's text box (18 letters a line).
do
  local function fits(name, body)
    for line in (body .. "\n"):gmatch("(.-)[\n\v\f]") do
      local plain = line:gsub("%%s", "TOGEPI"):gsub("%%d", "3"):gsub("#MON", "POKeMON")
      T.check(#plain <= 18, name .. ": '" .. line .. "' fits")
    end
  end
  for name, body in pairs(PenTalk.TEXT) do
    if name ~= "sign" and name ~= "group" and name ~= "buy" and name ~= "still" then fits(name, body) end
  end
  for _, g in ipairs(Pen.GROUPS) do
    local names = {}
    for _, e in ipairs(Pen.groupList(g)) do names[#names + 1] = e.species end
    fits(g.key, PenTalk.lines(names))
  end
  for _, lvl in ipairs(Pen.LEVELS) do fits(lvl.key, Pen.oddsText(lvl, true)) end
  T.eq(PenTalk.yen(12345), "12,345", "money with a comma")
end

-- The screens' views (src/PenView.lua), Gleaming's list and honey menu.
do
  local PenView = require("mods.gleaming_house.src.PenView")
  local width = function(t) return #tostring(t) * 4 end
  local kit = {
    Palette = { COL = setmetatable({}, { __index = function() return { 0, 0, 0 } end }) },
    SmallFont = { width = width },
    Draw = {
      fit = function(t) return t end,
      bar = function(out, label, _, _, note)
        out[#out + 1] = { small = label, x = 0, y = 0 }
        out[#out + 1] = { small = note, x = 100, y = 0 }
      end,
    },
  }
  local function has(list, what)
    for _, d in ipairs(list) do if d.small == what then return d end end
    return nil
  end
  local function count(list, call)
    local n = 0
    for _, d in ipairs(list) do if d.call == call then n = n + 1 end end
    return n
  end
  local rows = {
    { label = "Morning and day", mons = { { species = "SPEAROW", seen = true }, { species = "AIPOM" } } },
    { label = "Night", mons = { { species = "HOOTHOOT", seen = true } } },
    { label = "From the start", rare = true, honey = true, mons = { { species = "TOGEPI", seen = true } } },
    { label = "4 badges", rare = true, locked = true, mons = {} },
    { label = "Red", rare = true, hidden = true, locked = true, mons = {} },
  }
  local out = PenView.list({ rows = rows, row = 1, col = 1, offset = 0, odds = "Rare 10%  Shiny 1/512",
    names = function(id) return id == "SPEAROW" and "Spearow" or id end }, kit)
  T.check(has(out, "Garden pen") and has(out, "3/4 seen"), "the bar: the seen count")
  T.eq(count(out, "icon"), 4, "four rows shown, their icons")
  T.check(has(out, "Spearow") and has(out, "Rare 10%  Shiny 1/512"), "the footer: the picked one, the chances")
  T.check(has(out, "Honey") and has(out, "Rare"), "the honeyed group's tags")
  T.check(has(out, "???"), "a locked group: ???")
  local r, c = PenView.step(1, 2, 0, rows, "down")
  T.eq(r .. "," .. c, "2,1", "down a row, the column held to the row's length")
  local _, _, off = PenView.step(4, 1, 0, rows, "down")
  T.eq(off, 1, "past the fourth row the list scrolls")
  out = PenView.list({ rows = rows, row = 2, col = 1, offset = 0 }, kit)
  local unseen = PenView.list({ rows = rows, row = 1, col = 2, offset = 0 }, kit)
  T.check(has(unseen, PenView.UNSEEN), "an unseen one has no name")
  T.check(out ~= nil, "the list")

  local menu = {
    { key = "honey", label = "Honey", colour = { 1, 2, 3 }, price = 300, draws = "Any rare visitor" },
    { key = "baby", label = "Baby Honey", colour = { 1, 2, 3 }, price = 500, left = 2, draws = "TOGEPI" },
    { key = "meadow", label = "Meadow Honey", locked = true, price = 1000 },
  }
  out = PenView.menu({ rows = menu, index = 1, money = 3000, rare = 20 }, kit)
  T.check(has(out, "Honey tree") and has(out, "¥3,000"), "the bar: your money")
  T.check(has(out, "¥300") and has(out, "On: 2 left"), "a price, the honey on the tree")
  T.check(has(out, "Any rare visitor") and has(out, "Rare 20%"), "the footer: who it draws, the chance")
  T.check(not has(out, "¥1,000") and has(out, "???"), "a locked honey: ??? and no price")
  T.eq(PenView.menuStep(1, 3, "up"), 3, "up from the top wraps")
  T.eq(PenView.menuStep(3, 3, "down"), 1, "down from the bottom wraps")
  T.eq(PenView.title("STARTER HONEY"), "Starter Honey", "names in mixed case")
end

-- After a battle the map's song plays again (it stayed silent); not after
-- a lost one (the player is warped away).
do
  local played = 0
  local w = { playMapMusic = function() played = played + 1 end }
  T.check(PenTalk.backToMap(w, "win") and played == 1, "won: the song again")
  T.check(PenTalk.backToMap(w, "run") and played == 2, "ran: the song again")
  T.check(not PenTalk.backToMap(w, "lose") and played == 2, "lost: nothing")
end

-- Red's group comes with its hidden ability.
T.check(Pen.GROUP_BY_KEY.red.hidden, "Red's group is the hidden-ability one")

T.finish("gleaming_house pen")
