-- Gleaming DexNav PR 5: the chain (src/Chain.lua), its marks on the area
-- and the card, and the debug tab's pieces (src/Debug.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Chain = require("mods.gleaming_dexnav.src.Chain")
local CardView = require("mods.gleaming_dexnav.src.CardView")
local AreaView = require("mods.gleaming_dexnav.src.AreaView")
local Icons = require("mods.gleaming_dexnav.src.Icons")
local Debug = require("mods.gleaming_dexnav.src.Debug")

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

local function seq(values)
  local i = 0
  return function(n)
    i = i + 1
    local v = values[i] or 0
    return math.min(v, n - 1)
  end
end

-- ------------------------------------------------------------ counting

local c1 = Chain.afterBattle(nil, "PIDGEY", "win", "ROUTE_29")
T.eq(c1.count, 1, "a first knock-out starts it")
local c2 = Chain.afterBattle(c1, "PIDGEY", "caught", "ROUTE_29")
T.eq(c2.count, 2, "a catch adds one")
T.eq(Chain.afterBattle(c2, "SENTRET", "win", "ROUTE_29").species, "SENTRET", "another species: a new chain")
T.eq(Chain.afterBattle(c2, "SENTRET", "win", "ROUTE_29").count, 1, "at 1")
for _, r in ipairs({ "run", "fled", "lose", "draw" }) do
  T.eq(Chain.afterBattle(c2, "PIDGEY", r, "ROUTE_29"), nil, r .. " ends it")
end
T.eq(Chain.afterBattle({ species = "PIDGEY", count = 999 }, "PIDGEY", "win").count, 999, "held at 999")
T.eq(Chain.afterMap(c2, "ROUTE_29"), c2, "the same map keeps it")
T.eq(Chain.afterMap(c2, "ROUTE_30"), nil, "another map ends it")
T.eq(Chain.valid({ species = "PIDGEY", count = 0 }), nil, "a count of 0 is none")

-- ------------------------------------------------------------ bonuses

local b4, b5, b10, b20, b99 = Chain.bonuses(4), Chain.bonuses(5), Chain.bonuses(10), Chain.bonuses(20),
  Chain.bonuses(99)
T.eq(b4.perfect, 0, "4: nothing yet")
T.eq(b5.perfect, 1, "5: one DV")
T.eq(b10.perfect, 2, "10: two")
T.check(b20.perfect == 3 and b20.eggMove, "20: three and an egg move")
T.check(not b10.eggMove, "no egg move before 20")
T.eq(b4.shinyTries, 1, "one shiny try below 10")
T.eq(b20.shinyTries, 3, "20: three tries")
T.eq(b99.shinyTries, 8, "at most eight")

T.check(Chain.isShiny({ attack = 15, defense = 10, speed = 10, special = 10 }), "Crystal's shiny DVs")
T.check(not Chain.isShiny({ attack = 1, defense = 10, speed = 10, special = 10 }), "Attack 1 is not")
local dvs = { attack = 3, defense = 4, speed = 5, special = 6 }
T.eq(Chain.raiseDVs(dvs, 2, seq({ 0, 0 })), 2, "two raised")
T.check(dvs.attack == 15 and dvs.defense == 15 and dvs.speed == 5, "the picked ones at 15")
local shiny = Chain.makeShiny({}, seq({ 7 }))
T.check(Chain.isShiny(shiny) and shiny.attack == 15, "makeShiny: shiny DVs")
local locked = { attack = 2, defense = 10, speed = 10, special = 10 }
T.eq(Chain.raiseDVs(locked, 3, seq({ 0, 0, 0 })), 1, "a shiny: only its Attack")
T.check(Chain.isShiny(locked) and locked.attack == 15, "still shiny, Attack 15")

local mon = { species = "PIDGEY", moves = { { id = "TACKLE" }, { id = "SAND_ATTACK" } } }
T.eq(Chain.addEggMove(mon, { "TACKLE", "PURSUIT" }, { PURSUIT = { pp = 20 } }, seq({ 0 })), "PURSUIT",
  "an egg move it does not know")
T.check(mon.moves[3].id == "PURSUIT" and mon.moves[3].pp == 20, "after its last move, with its PP")
local full = { moves = { { id = "A" }, { id = "B" }, { id = "C" }, { id = "D" } } }
Chain.addEggMove(full, { "E" }, nil, seq({ 0 }))
T.eq(full.moves[4].id, "E", "in place of the fourth")
T.eq(Chain.addEggMove({ moves = { { id = "A" } } }, { "A" }, nil, seq({ 0 })), nil, "none left")

local refreshed = 0
local wild = { species = "PIDGEY", dvs = { attack = 1, defense = 1, speed = 1, special = 1 }, moves = {} }
local done = Chain.bless(wild, Chain.bonuses(20), { random = seq({ 5, 5, 0, 0, 0, 0 }),
  eggMoves = { "PURSUIT" }, refresh = function() refreshed = refreshed + 1 end })
T.check(not done.shiny and done.raised == 3 and done.eggMove == "PURSUIT", "20: three DVs and the egg move")
T.eq(refreshed, 1, "the stats again")
local lucky = { species = "PIDGEY", dvs = { attack = 1, defense = 1, speed = 1, special = 1 } }
local got = Chain.bless(lucky, Chain.bonuses(10), { random = seq({ 0, 7, 0 }) })
T.check(got.shiny and lucky.shiny and Chain.isShiny(lucky.dvs), "an extra try came up shiny")
local other = { species = "PIDGEY", dvs = { attack = 1, defense = 1, speed = 1, special = 1 } }
local asked = 0
Chain.bless(other, Chain.bonuses(30), { random = seq({ 9, 9, 9, 9, 9 }), extraShiny = function()
  asked = asked + 1
  return false
end })
T.eq(asked, 3, "Gleaming Shiny's roll once more each extra try (30: four tries)")
local unown = { species = "UNOWN", dvs = { attack = 1, defense = 1, speed = 1, special = 1 } }
Chain.bless(unown, Chain.bonuses(20), { random = seq({ 0, 0, 0 }) })
T.eq(unown.dvs.attack, 1, "Unown's letter is its DVs: left alone")

-- With Gleaming IVs: a stand-in for its exports (a test only uses its own mod).
do
  local function standIn()
    local x = { MAX = 31, ORDER = { "hp", "attack", "defense", "speed", "specialAttack", "specialDefense" } }
    x.isIvs = function(t) return type(t) == "table" and t.ivs ~= nil end
    x.get = function(m) local out = {} for k, v in pairs(m.dvs.ivs) do out[k] = v end return out end
    x.set = function(m, ivs) m.dvs.ivs = ivs end
    x.isShiny = function(m) return m.dvs.shinyMark == true end
    x.setShiny = function(m, yes) m.dvs.shinyMark = yes m.shiny = yes end
    return x
  end
  local function onIvs(species)
    return { species = species, moves = {}, dvs = { attack = 1, defense = 1, speed = 1, special = 1,
      ivs = { hp = 3, attack = 31, defense = 3, speed = 3, specialAttack = 3, specialDefense = 3 } } }
  end
  local x = standIn()
  local m = onIvs("PIDGEY")
  local r = Chain.bless(m, Chain.bonuses(20), { random = seq({ 5, 5, 0, 0, 0, 0, 0 }), ivs = x })
  local n = 0
  for _, k in ipairs(x.ORDER) do if m.dvs.ivs[k] == 31 then n = n + 1 end end
  T.check(r.raised == 3 and n == 4, "on IVs: three more IVs at 31 (it had one), any of the six")
  T.eq(m.dvs.attack .. m.dvs.defense .. m.dvs.speed .. m.dvs.special, "1111", "and its DVs keys are not written")
  local lucky2 = onIvs("PIDGEY")
  local g = Chain.bless(lucky2, Chain.bonuses(10), { random = seq({ 0, 7, 0 }), ivs = x })
  T.check(g.shiny and lucky2.shiny and x.isShiny(lucky2) and not Chain.isShiny(lucky2.dvs),
    "on IVs a shiny is the mark (setShiny), not Crystal's DVs")
  local u = onIvs("UNOWN")
  local ur = Chain.bless(u, Chain.bonuses(20), { random = seq({ 9, 9, 0, 0, 0 }), ivs = x })
  T.eq(ur.raised, 3, "on IVs Unown takes part too (its letter is kept apart)")
  local crystal = { species = "PIDGEY", dvs = { attack = 1, defense = 1, speed = 1, special = 1 } }
  Chain.bless(crystal, Chain.bonuses(5), { random = seq({ 9, 9, 0 }), ivs = x })
  T.check(crystal.dvs.attack == 15 or crystal.dvs.defense == 15 or crystal.dvs.speed == 15
    or crystal.dvs.special == 15, "a Pokemon still on Crystal's DVs gets a DV at 15, as before")
end

-- ------------------------------------------------------------ the events

do
  local handlers = {}
  local mod = { events = { on = function(_, name, fn) handlers[name] = fn end } }
  local saved
  Chain.install(mod, { on = function() return true end, get = function() return saved end,
    set = function(v) saved = v end, game = function() return { world = { map = { id = "ROUTE_29" } }, data = {} } end,
    random = seq({}) })
  local core = { wild = true, enemy = { species = "PIDGEY" } }
  handlers["battle.ended"]({ battle = core, result = "win" })
  handlers["battle.ended"]({ battle = core, result = "win" })
  T.eq(saved and saved.count, 1, "a battle counts once")
  handlers["battle.ended"]({ battle = { wild = true, enemy = { species = "PIDGEY" } }, result = "caught" })
  T.eq(saved.count, 2, "the next one adds")
  handlers["battle.ended"]({ battle = { trainer = {}, enemy = { species = "PIDGEY" } }, result = "win" })
  T.eq(saved.count, 2, "a trainer's battle does not count")
  saved.count = 5
  local foe = { species = "PIDGEY", dvs = { attack = 1, defense = 1, speed = 1, special = 1 }, level = 3 }
  handlers["battle.started"]({ kind = "wild", battle = { enemy = foe, enemyParty = { foe } } })
  T.eq(Chain.last and Chain.last.raised, 1, "the next Pidgey gets a DV at 15")
  handlers["map.entered"]({ mapId = "ROUTE_30" })
  T.eq(saved, nil, "another map ends it")
end

-- ------------------------------------------------------------ the views

local row = Chain.row(12)
T.eq(row.text, "Chain x12", "the count")
T.check(row.pills[1].lit and row.pills[2].lit and not row.pills[3].lit and not row.pills[4].lit, "12: 1 DV, 2 DV lit")
T.eq(row.pills[1].label .. "|" .. row.pills[3].label .. "|" .. row.pills[4].label, "1 DV|3 DV|Egg", "Crystal's DVs")
T.eq(Chain.row(5, "IV").pills[2].label, "2 IV", "with Gleaming IVs the pills say IV")
local land = { way = "land", daytime = "DAY", rows = { R("PIDGEY", 0.5, true, true) } }
local cardList = CardView.view({ place = "ROUTE 29", way = land, row = land.rows[1], name = "PIDGEY",
  types = { "NORMAL" }, where = {}, more = true, chain = 12 }, kit)
local cardText = texts(cardList)
T.check(cardText:find("Chain x12", 1, true) and not cardText:find("Where", 1, true),
  "the card: Chain in place of Where")
T.check(cardText:find("1 DV|2 DV|3 DV|Egg", 1, true) or cardText:find("Egg|3 DV|2 DV|1 DV", 1, true), "four pills")
for _, d in ipairs(cardList) do
  if d.small then T.check(d.x >= 0 and d.x + #d.small * 4 <= CardView.W, "inside: " .. d.small) end
end
local plain = texts(CardView.view({ place = "ROUTE 29", way = land, row = land.rows[1], types = {}, where = {} }, kit))
T.check(plain:find("Where", 1, true) and not plain:find("Chain", 1, true), "no chain: Where")

local areaState = { place = "ROUTE 29", daytime = "DAY", now = true, caught = 1, total = 2, ways = { land },
  cursor = { line = 1, cell = 1, scroll = 0 }, names = { PIDGEY = "PIDGEY" },
  chain = { species = "PIDGEY", count = 12 } }
local areaList = AreaView.view(areaState, kit)
local mark
for _, d in ipairs(areaList) do if d.glyph == Icons.LINK.rows then mark = d end end
T.check(mark ~= nil, "the area: the chain's mark on its cell")
T.check(texts(areaList):find("Chain x12. Grass, day", 1, true), "the footer says the chain")
areaState.chain = nil
local none
for _, d in ipairs(AreaView.view(areaState, kit)) do if d.glyph == Icons.LINK.rows then none = d end end
T.eq(none, nil, "no chain: no mark")

-- ------------------------------------------------------------ debug

T.eq(Debug.nextCount(nil), 5, "Chain row: 5 first")
T.eq(Debug.nextCount(5), 10, "then 10")
T.eq(Debug.nextCount(20), 30, "then 30")
T.eq(Debug.nextCount(30), nil, "then none")
local maps = Debug.wildMaps({ grass = { ROUTE_29 = {}, ROUTE_30 = {} }, water = { ROUTE_30 = {} },
  rocks = { CIANWOOD_CITY = "X" } })
T.eq(table.concat(maps, " "), "CIANWOOD_CITY ROUTE_29 ROUTE_30", "every wild map once, sorted")

T.finish("gleaming_dexnav chain")
