-- Gleaming House PR 3 (docs/dev/house-plan.md): Nora, the advisor, the
-- upgrades and the desk (src/Upgrades.lua, src/Agent.lua, src/Desk.lua,
-- src/ListBox.lua's layout).  Pure Lua, no ROM.  The desk drawn and the
-- talks in the game are the driver's (tests/drivers/nora.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Upgrades = require("mods.gleaming_house.src.Upgrades")
local Agent = require("mods.gleaming_house.src.Agent")
local Desk = require("mods.gleaming_house.src.Desk")
local ListBox = require("mods.gleaming_house.src.ListBox")

local function store(t)
  t = t or {}
  return { get = function(_, k) return t[k] end, set = function(_, k, v) t[k] = v end, raw = t }
end
local function mods(list)
  local set = {}
  for _, id in ipairs(list or {}) do set[id] = true end
  return function(id) return set[id] == true end
end
local function progress(badges, hof, installed)
  return { badges = badges, hof = hof or false, installed = mods(installed) }
end

-- ------------------------------------------------------------ the table
local rows, total = Upgrades.table()
T.eq(#rows, 13, "thirteen upgrades (CANDY left out)")
T.eq(total, 139500, "the house and every upgrade: ¥139,500, as the plan says")
for _, key in ipairs(Upgrades.ORDER) do
  T.check(Upgrades.LIST[key] ~= nil, key .. " is in the list")
end
T.eq(Upgrades.LIST.candy, nil, "no CANDY: Crystal has no Exp. Candies")

-- ------------------------------------------------------------ the rules
T.check(Upgrades.qualifies("record", progress(0)), "RECORD PLAYER from the house")
T.check(not Upgrades.qualifies("dummy", progress(2)), "DUMMY not at 2 badges")
T.check(Upgrades.qualifies("dummy", progress(3)), "DUMMY at 3")
T.check(not Upgrades.qualifies("tutor", progress(16, true)), "no TUTOR MASTER without Gleaming Moveset")
T.check(Upgrades.qualifies("tutor", progress(4, false, { "gleaming_moveset" })), "TUTOR MASTER at 4 with it")
T.check(Upgrades.qualifies("trainer", progress(16, true, { "gleaming_natures" })),
  "TRAINER with Gleaming Natures alone")
T.check(not Upgrades.qualifies("trainer", progress(16, false, { "gleaming_evs" })), "TRAINER needs the Hall of Fame")
T.check(not Upgrades.qualifies("trainer", progress(16, true)), "TRAINER needs Gleaming EVs or the IVs mod")
T.check(Upgrades.qualifies("trainer", progress(8, true, { "gleaming_ivs" })), "TRAINER with the IVs mod")
T.check(Upgrades.qualifies("trainer", progress(8, true, { "gleaming_evs" })), "TRAINER with Gleaming EVs")
T.check(Upgrades.qualifies("shop", progress(6)), "CATALOGUE at 6")
T.check(Upgrades.qualifies("dummy", progress(9)), "Kanto's badges count too")

local s = store({ owned = true })
local open, later = Upgrades.offers(s, progress(4))
T.eq(table.concat(open, ","), "record,dummy,daycare,tms,pen1", "at 4 badges: record, dummy, day care, TMs, pen 1")
T.eq(later, "garden", "next: GARDEN at 5")
open, later = Upgrades.offers(s, progress(6))
T.eq(table.concat(open, ","), "record,dummy,daycare,tms,garden,gardener,shop,pen1",
  "at 6: BOUTIQUE waits for the CATALOGUE")
T.eq(later, nil, "nothing later without the trainer's mods")
later = select(2, Upgrades.offers(s, progress(6, false, { "gleaming_evs" })))
T.eq(later, "trainer", "with Gleaming EVs the TRAINER is later")

local money = 50000
local env = { money = function() return money end, spend = function(n) money = money - n end }
T.eq(select(2, Upgrades.buy(store(), "record", progress(4), env)), "house", "no house, no upgrade")
T.eq(Upgrades.buy(s, "boutique", progress(6), env), false, "BOUTIQUE before the CATALOGUE: no")
T.eq(Upgrades.buy(s, "shop", progress(6), env), true, "the CATALOGUE bought")
T.eq(money, 40000, "¥10,000 spent")
T.check(Upgrades.has(s, "shop"), "the CATALOGUE is in the save")
T.check(Upgrades.opensMore(s, "shop", progress(6)), "it opens BOUTIQUE")
T.eq(select(2, Upgrades.buy(s, "shop", progress(6), env)), "bought", "never twice")
T.eq(select(2, Upgrades.buy(s, "garden", progress(4), env)), "early", "GARDEN at 4: early")
money = 100
T.eq(select(2, Upgrades.buy(s, "dummy", progress(4), env)), "poor", "¥100 is not ¥5,000")
env.cheap = true
T.eq(Upgrades.price("trainer", true), 100, "CHEAP IMPROVEMENTS: ¥100 each")
T.eq(Upgrades.buy(s, "dummy", progress(4), env), true, "with CHEAP IMPROVEMENTS ¥100 buys DUMMY")
T.eq(money, 0, "¥100 spent")
T.check(Upgrades.mark(s, "dummy", false), "the debug tab can take one back")
T.check(not Upgrades.has(s, "dummy"), "taken back")
s.raw.upgrades = "junk"
T.eq(next(Upgrades.bought(s)), nil, "a broken record reads empty")

-- Nora's presence.
T.check(not Upgrades.noraHere(true, store(), 3), "not at 3 badges")
T.check(Upgrades.noraHere(true, store(), 4), "there at 4")
T.check(not Upgrades.noraHere(false, store(), 8), "HOUSE OFF: not there")
T.check(Upgrades.noraHere(true, store({ owned = true }), 0), "a house bought keeps her there")

-- ------------------------------------------------------------ the words
local function glyphs(line) local _, n = line:gsub("[^\128-\191]", "") return n end
local function fits(text, what)
  for line in (text .. "\n"):gmatch("([^\n\v\f]*)[\n\v\f]") do
    if glyphs(line) > Agent.WIDTH then T.check(false, what .. ": too wide: " .. line) return end
  end
  T.check(true, what .. " fits")
end
for k, v in pairs(Agent.TEXT) do fits(Agent.fill(v, { PRICE = "10,000", N = 5 }), "Nora's " .. k) end
for k, v in pairs(Agent.ADVISOR) do fits(v, "advisor's " .. k) end
for k, v in pairs(Agent.ABOUT) do fits(v, "about " .. k) end
for _, key in ipairs(Upgrades.ORDER) do fits(Agent.confirmText(key, 25000), "confirm " .. key) end
for _, list in ipairs({ {}, { "gleaming_evs" }, { "gleaming_ivs" }, { "gleaming_evs", "gleaming_ivs" },
  { "gleaming_natures" }, { "gleaming_evs", "gleaming_ivs", "gleaming_natures" } }) do
  fits(Agent.lines(Agent.trainerAbout(mods(list))), "trainer with " .. #list .. " mods")
end
T.eq(Agent.lines("a / b / c // d"), "a\nb\vc\fd", "the plan's shape into the text box's")
T.eq(Agent.thousands(139500), "139,500", "thousands")
T.eq(Agent.confirmText("garden", 5000), "Four more plots\nin the garden:\v¥5,000. Shall I?", "a question")

-- ------------------------------------------------------------ the talks
local function vm()
  local v = { said = {} }
  function v:showRaw(text) self.said[#self.said + 1] = text end
  return v
end
local function talkEnv(t)
  local e = {
    store = t.store, cheap = t.cheap,
    badges = function() return t.badges end,
    progress = function() return progress(t.badges, t.hof, t.mods) end,
    installed = mods(t.mods),
    money = function() return t.money end,
    spend = function(n) t.money = t.money - n end,
    yesNo = function() return t.yes end,
    menu = function(_, labels) t.labels = labels return t.pick or 0 end,
    setOwned = function() t.store:set("owned", true) end,
    sfx = function(name) t.sfx = name end,
  }
  return e
end

local t = { store = store(), badges = 3, money = 20000, yes = true }
T.eq(Agent.nora(vm(), talkEnv(t)), "early", "three badges: come back later")
t.badges = 4
t.yes = false
T.eq(Agent.nora(vm(), talkEnv(t)), "no", "said no")
T.eq(t.money, 20000, "nothing spent")
t.yes, t.money = true, 9999
T.eq(Agent.nora(vm(), talkEnv(t)), "poor", "¥9,999: poor")
t.money = 10000
local v = vm()
T.eq(Agent.nora(v, talkEnv(t)), "sold", "sold")
T.eq(t.money, 0, "¥10,000 spent")
T.check(Upgrades.owned(t.store), "the house is the player's")
T.eq(t.sfx, "Sfx_Transaction", "the till")
T.check(v.said[#v.said]:find("key") ~= nil, "here's the key")

t.money, t.pick = 3000, 1
T.eq(Agent.nora(vm(), talkEnv(t)), "bought:record", "owned: the upgrades; RECORD PLAYER bought")
T.eq(t.labels[#t.labels], "CANCEL", "the list ends in CANCEL")
T.eq(t.money, 1000, "¥2,000")
t.pick = 0
T.eq(Agent.nora(vm(), talkEnv(t)), "cancel", "B: no rush")
t.pick = 1
T.eq(Agent.nora(vm(), talkEnv(t)), "poor", "DUMMY's ¥5,000 with ¥1,000: poor")
t.cheap = true
T.eq(Agent.nora(vm(), talkEnv(t)), "bought:dummy", "cheap: bought")
-- Buy the rest of what four badges reach.
t.money = 1000000
t.cheap = false
for _ = 1, 5 do Agent.nora(vm(), talkEnv(t)) end
v = vm()
T.eq(Agent.nora(v, talkEnv(t)), "later", "all bought at 4: later")
T.check(v.said[1]:find("5 badges") ~= nil, "with 5 badges")
t.badges, t.hof = 16, true
for _ = 1, 2 do Agent.nora(vm(), talkEnv(t)) end
t.pick = 1
v = vm()
T.eq(Agent.nora(v, talkEnv(t)), "bought:shop", "the CATALOGUE")
T.eq(v.said[#v.said], Agent.TEXT.opens, "it opens something new")
T.eq(Agent.nora(vm(), talkEnv(t)), "bought:boutique", "then BOUTIQUE")
v = vm()
T.eq(Agent.nora(v, talkEnv(t)), "later", "everything bought")
T.eq(v.said[1], Agent.TEXT.none, "the house line")

-- Nora's furniture (pull request 4): a row before CANCEL while she has
-- pieces, also when no upgrade is open.
do
  local Catalogue = require("mods.gleaming_house.src.Catalogue")
  for _, p in ipairs(Catalogue.PIECES) do
    fits(Agent.lines(Agent.fill(Agent.SOURCE.furnitureAsk, { WHAT = p.label, PRICE = Agent.thousands(p.price) })),
      "furniture " .. p.id)
    T.check(#p.label <= 12, p.id .. "'s label fits the list")
  end
  local f = { store = store(), badges = 4, money = 100000, yes = true, pick = 1 }
  f.store:set("owned", true)
  for _ = 1, 20 do
    if not tostring(Agent.nora(vm(), talkEnv(f))):find("^bought:") then break end
  end
  local e = talkEnv(f)
  e.furniture = true
  local lists = {}
  e.menu = function(_, labels) lists[#lists + 1] = labels f.labels = labels return f.pick or 0 end
  local fv = vm()
  T.eq(Agent.nora(fv, e), "furniture:tv", "all four-badge upgrades bought: FURNITURE, the TV")
  T.same(lists[1], { "FURNITURE", "CANCEL" }, "her list holds FURNITURE alone")
  T.eq(lists[2][1], "TV", "then the pieces, the TV first")
  T.eq(fv.said[#fv.said], Agent.TEXT.delivered, "delivered")
  T.check(Catalogue.owns(f.store, "tv"), "the TV is owned")
  f.pick = 0
  fv = vm()
  T.eq(Agent.nora(fv, e), "later", "B with no upgrade open: her later line")
  f.money, f.pick = 0, 1
  T.eq(Agent.nora(vm(), e), "furniture:poor", "no money")
  f.money = 1000000
  for _ = 1, #Catalogue.PIECES - 1 do Agent.nora(vm(), e) end
  T.eq(#Catalogue.forSale(f.store), 0, "everything bought")
  T.eq(Agent.nora(vm(), e), "later", "then no FURNITURE row")
end

-- The advisor.
local a = { store = store(), badges = 4, money = 0, pick = 0 }
T.eq(Agent.advisor(vm(), talkEnv(a)), "nohouse", "no house: buy it first")
a.store:set("owned", true)
a.store:set("upgrades", { record = true, pen1 = true })
local arows = Agent.advisorRows(a.store, progress(4))
local labels = {}
for i, r in ipairs(arows) do labels[i] = r.label .. ":" .. r.state end
T.eq(table.concat(labels, ","), "RECORD PLAYER:bought,DUMMY:open,DAY CARE:open,TM COUNTER:open,GARDEN PEN:open",
  "at 4: four rows and the pen's one row")
arows = Agent.advisorRows(a.store, progress(6))
for _, r in ipairs(arows) do
  if r.key == "boutique" then T.eq(r.state, "waiting", "BOUTIQUE waits for the CATALOGUE") end
end
local seq = { 2, 0 }
local e = talkEnv(a)
e.menu = function() return table.remove(seq, 1) end
v = vm()
local what, seen = Agent.advisor(v, e)
T.eq(what, "bye", "bye")
T.eq(seen[1], "dummy", "she explained DUMMY")
T.eq(v.said[#v.said], Agent.ADVISOR.bye, "enjoy your home")
T.check(Agent.lines(Agent.trainerAbout(mods({ "gleaming_evs" }))):find("effort") ~= nil, "EFFORT with Gleaming EVs")

-- ------------------------------------------------------------ the desk
local ts = { blocks = {}, collision = {} }
for i = 1, 128 do ts.blocks[i] = { 1 } ts.collision[i] = { 0, 0, 0, 0 } end
local ids = Desk.register(ts)
T.eq(table.concat(ids, ","), "128,129,130", "three blocks past the tileset's own")
T.eq(Desk.register(ts), ids, "registered once")
T.eq(#ts.blocks, 131, "only three")
for i, b in ipairs(Desk.BLOCKS) do
  T.eq(#b.tiles, 16, "block " .. i .. " has 16 tiles")
  T.eq(ts.collision[ids[i] + 1][1], b.collision[1], "block " .. i .. "'s collision")
end
local def = { width = 8, height = 4, blocks = {} }
for i = 1, 32 do def.blocks[i] = 0x04 end
T.eq(Desk.paint(def, ids, true), 3, "the desk into three floor blocks")
T.check(Desk.painted(def, ids), "painted")
T.eq(def.blocks[1 * 8 + 7 + 1], 128, "(7, 1)")
T.eq(def.blocks[3 * 8 + 7 + 1], 130, "(7, 3)")
T.eq(Desk.paint(def, ids, true), 0, "twice changes nothing")
T.eq(Desk.paint(def, ids, false), 3, "the floor back")
def.blocks[2 * 8 + 7 + 1] = 0x25
T.eq(Desk.paint(def, ids, true), 2, "a block another mod changed is left alone")
-- Talking across the bar: the cells between the player and each person
-- are counter.
T.eq(Desk.BLOCKS[2].collision[1], 0x90, "the bar is a counter")
T.eq(Desk.BLOCKS[2].collision[2], 0x00, "Nora's floor")

-- ------------------------------------------------------------ the list
local box = ListBox.layout({ "RECORD PLAYER", "DUMMY", "DAY CARE", "TM COUNTER", "TUTOR MASTER", "GARDEN", "CANCEL" })
T.eq(box.rows, 4, "four rows show")
T.eq(box.x + box.w, 20, "on the right edge")
T.eq(box.y + box.h, 12, "above the text box")
T.check(box.y >= 3, "below the money box")

-- Its scrolling menu is Gleaming UI's kit.ListBox when that mod is there
-- (docs/dev/screens-rest-plan.md, decision 5), its own copy when not.
do
  local Own = require("mods.gleaming_house.src.ListBox")
  local saved = Own.kit
  local made = nil
  local Kit = { new = function(_, o) made = o return { kit = true } end }
  Own.kit = function() return Kit end
  local made_box = Own.new(nil, { labels = { "CANCEL" } })
  T.check(made_box.kit == true and made and made.labels[1] == "CANCEL", "kit.ListBox draws it with Gleaming UI")
  Own.kit = function() return nil end
  local own_box = Own.new(nil, { labels = { "CANCEL" } })
  T.check(rawget(own_box, "kit") == nil and own_box.list ~= nil, "its own copy without it")
  Own.kit = saved
end

-- ------------------------------------------------------------ CASUAL
do
  local Catalogue = require("mods.gleaming_house.src.Catalogue")
  local half = function(n) return math.floor(n / 2) end
  local st = store()
  T.eq(Upgrades.offer(st, 4, 0, true), "gift", "CASUAL: the house is given")
  T.eq(Upgrades.offer(st, 3, 0, true), "early", "still from four badges")
  T.eq(Upgrades.offer(st, 4, 0, false), "poor", "without it, money")
  T.eq(Upgrades.price("garden", false, half), 2500, "CASUAL halves an upgrade")
  T.eq(Upgrades.price("garden", true, half), 100, "CHEAP IMPROVEMENTS still wins")
  local first = Catalogue.PIECES and Catalogue.PIECES[1]
  if first then
    T.eq(Catalogue.price(first.id, half), half(first.price), "and the furniture")
  end
  T.check(not Upgrades.casualTrainer(st, mods({ "gleaming_evs" })), "no trainer without the house")
  st:set("owned", true)
  T.check(not Upgrades.casualTrainer(st, mods({})), "no trainer without his mods")
  T.check(Upgrades.casualTrainer(st, mods({ "gleaming_ivs" })), "the trainer comes free")
  T.check(Upgrades.has(st, "trainer"), "and is the house's")
  T.check(not Upgrades.casualTrainer(st, mods({ "gleaming_ivs" })), "once")
  for _, k in ipairs({ "gift", "casualTrainer" }) do T.check(Agent.TEXT[k] ~= nil, k .. " line") end
end

T.finish("gleaming_house nora")
