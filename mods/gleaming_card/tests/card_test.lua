-- Gleaming Card PR 1 (docs/dev/card-plan.md): the model read off a save
-- (the stars, the badges' count, the colon), the licence's draw list (the
-- band's colour per rank, the stars, the lines, the buttons that are
-- shown) and moving between the buttons.
--
-- The real screen over the engine's TrainerCard is the driver's
-- (tests/drivers/card.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local kit = require("mods.gleaming_card.tests.FakeKit")
local Card = require("mods.gleaming_card.src.Card")
local CardView = require("mods.gleaming_card.src.CardView")

-- n badges: Johto's by position (the engine's bit order), Kanto's by name.
local function set(n, keyed)
  local t = {}
  for i = 1, n do t[keyed and Card.KANTO_BITS[i] or i] = true end
  return t
end

local function save(opts)
  opts = opts or {}
  local caught = {}
  for i = 1, opts.caught or 0 do caught[i] = true end
  for _, k in ipairs(opts.alsoCaught or {}) do caught[k] = true end
  return {
    player = { name = "GOLD", id = 31337, money = 48350, badges = set(opts.johto or 0),
      kantoBadges = set(opts.kanto or 0, true) },
    pokedex = { caught = caught },
    playTime = { hours = 31, minutes = 7 },
    hallOfFame = opts.hof and { count = 1 } or nil,
  }
end

-- ------------------------------------------------------------ the model

do
  local v = Card.view(save({ johto = 5, caught = 40 }), { frames = 0 })
  T.eq(v.name, "GOLD", "the player's name")
  T.eq(v.id, 31337, "the ID")
  T.eq(v.money, 48350, "the money")
  T.eq(v.dex, 40, "the Pokemon caught")
  T.eq(v.hours .. ":" .. v.minutes, "31:7", "the play time")
  T.eq(v.colon, true, "the colon on the first half second")
  T.eq(Card.view(save(), { frames = 32 }).colon, false, "and off on the next")
  T.eq(v.badges.won .. "/" .. v.badges.all, "5/8", "before Kanto: Johto's eight")
  T.eq(Card.view(save({ johto = 8, kanto = 3 })).badges.all, 16, "a Kanto badge: sixteen")
  T.eq(Card.view(save({ johto = 8, kanto = 3 })).badges.won, 11, "both regions counted")
  T.eq(table.concat(v.buttons, ","), "badges", "PR 1: only Badges has a card")
  T.eq(Card.view({ player = { badges = { ZEPHYR = true, HIVE = false } } }).badges.won, 1,
    "badges keyed by name; a false one does not count")
  T.eq(Card.view({ player = {} }, { name = "KRIS" }).name, "KRIS", "no name in the save: the default")
  T.eq(Card.view(nil).dex, 0, "no save: nothing breaks")
end

-- ------------------------------------------------------------ the stars

do
  local r = Card.view(save({ johto = 8, kanto = 7, caught = 100 })).rank
  T.eq(r.hof or r.badges or r.dex or r.completion, false, "no star yet")
  T.eq(Card.view(save({ hof = true })).rank.hof, true, "the Hall of Fame entered")
  T.eq(Card.view({ hallOfFame = { entered = true } }).rank.hof, true, "the engine's entered flag counts too")
  T.eq(Card.hof({ hallOfFame = { count = 0 } }), false, "an empty record is no star")
  local untouched = {}
  Card.hof(untouched)
  T.eq(untouched.hallOfFame, nil, "reading the Hall of Fame never writes the save")
  T.eq(Card.view(save({ johto = 8, kanto = 8 })).rank.badges, true, "sixteen badges")
  T.eq(Card.view(save({ caught = 250 })).rank.dex, true, "1-250 (Mew among them): 249 that count, the star")
  T.eq(Card.view(save({ caught = 249 })).rank.dex, false, "1-249: one short")
  local noMew = {}
  for i = 1, 250 do if i ~= 151 then noMew[#noMew + 1] = i end end
  local s = save()
  for _, i in ipairs(noMew) do s.pokedex.caught[i] = true end
  T.eq(Card.view(s).rank.dex, true, "every one but Mew")
  local short = save({ caught = 248, alsoCaught = { "MEW", "CELEBI" } })
  T.eq(Card.view(short).dex, 250, "Mew and Celebi show in the count")
  T.eq(Card.view(short).rank.dex, false, "but do not make up for the others")
  local function rec(t) return { records = { completion = function() return { rows = {}, total = t } end } } end
  T.eq(Card.view(save(), rec(100)).rank.completion, true,
    "COMPLETION at 100% from Gleaming Records")
  T.eq(Card.view(save(), rec(99)).rank.completion, false,
    "at 99% not yet")
  T.eq(Card.view(save(), { records = { completion = function() error("broken") end } }).rank.completion, false,
    "a failing export is no star")
  T.eq(Card.view(save()).rank.completion, false, "without Gleaming Records: no fourth star")
end

-- ------------------------------------------------------------ the licence

local function find(list, pred)
  local out = {}
  for _, d in ipairs(list) do if pred(d) then out[#out + 1] = d end end
  return out
end
local function smalls(list)
  local t = {}
  for _, d in ipairs(list) do if d.small then t[#t + 1] = d.small end end
  return table.concat(t, "|")
end
local function same(a, b) return a[1] == b[1] and a[2] == b[2] and a[3] == b[3] end

do
  local v = Card.view(save({ johto = 8, kanto = 3, caught = 187 }), { frames = 0 })
  v.pick = "badges"
  local list = CardView.layout(kit, v)
  local text = smalls(list)
  T.check(text:find("TRAINER CARD", 1, true) ~= nil, "the band's title")
  T.check(text:find("ID No. 31337", 1, true) ~= nil, "the ID")
  T.check(text:find("Money|¥48,350", 1, true) ~= nil, "the money with its thousands")
  T.check(text:find("Pokédex|187", 1, true) ~= nil, "the Pokedex")
  T.check(text:find("Play time|31:07", 1, true) ~= nil, "the play time")
  T.check(text:find("Badges|11/16", 1, true) ~= nil, "the Badges button and its number")
  T.check(text:find("Records", 1, true) == nil, "no Records button without its card")
  T.check(text:find("Stats", 1, true) == nil, "no Stats button without its card")
  T.check(text:find("A|Open|B|Close", 1, true) ~= nil, "the hints")
  T.eq(#find(list, function(d) return d.call == "portrait" end), 1, "the player's picture")
  local name = find(list, function(d) return d.call == "text" end)
  T.eq(name[1] and name[1].text, "GOLD", "the name in the game's font")
  local band = find(list, function(d) return d.rect and d.y == 3 and d.x == 1 end)[1]
  T.check(band and same(band.rect, CardView.COL.blue), "no star: a blue band")
  local stars = find(list, function(d) return d.glyph == CardView.STAR end)
  T.eq(#stars, 4, "four pale stars")
  local picked = find(list, function(d) return d.rect and same(d.rect, CardView.COL.picked) end)
  T.eq(#picked, 1, "the picked button's highlight")
  T.eq(picked[1] and picked[1].x, 1, "on the first place")
end

do
  local v = Card.view(save({ hof = true }))
  local list = CardView.layout(kit, v)
  local band = find(list, function(d) return d.rect and d.y == 3 and d.x == 1 end)[1]
  T.check(band and same(band.rect, CardView.BANDS[1]), "one star: bronze")
  T.eq(#find(list, function(d) return d.glyph == CardView.STAR end), 1 + 5 + 3, "one star with its outline")
  v.rank = { hof = true, badges = true, dex = true }
  band = find(CardView.layout(kit, v), function(d) return d.rect and d.y == 3 and d.x == 1 end)[1]
  T.check(band and same(band.rect, CardView.BANDS[3]), "three stars: gold")
  v.rank.completion = true
  list = CardView.layout(kit, v)
  T.eq(#find(list, function(d) return d.rect and d.w == 1 and d.y >= 3 and d.y < 12 end), 158,
    "four stars: the rainbow, a column a pixel")
  T.eq(#find(list, function(d) return d.small == "TRAINER CARD" end), 2, "the title with its shadow on it")
end

-- ------------------------------------------------------------ the buttons

do
  local v = { buttons = { "badges" } }
  T.eq(CardView.step(v, "badges", 1), "badges", "one button: right stays")
  v.buttons = { "badges", "stats" }
  T.eq(CardView.step(v, "badges", 1), "stats", "right skips the missing Records")
  T.eq(CardView.step(v, "stats", 1), "badges", "and wraps")
  T.eq(CardView.step(v, "badges", -1), "stats", "left wraps")
  v.buttons = { "badges", "records", "stats" }
  T.eq(CardView.step(v, "records", -1), "badges", "three buttons: left")
  T.eq(CardView.step({ buttons = {} }, "badges", 1), nil, "no buttons: nothing")
  -- A button keeps its place when one before it is missing.
  v = Card.view(save())
  v.buttons = { "stats" }
  v.stats = { total = 62 }
  v.pick = "stats"
  local list = CardView.layout(kit, v)
  local stats = find(list, function(d) return d.small == "Stats" end)[1]
  T.eq(stats and stats.x, 2 + 2 * 53 + 6, "Stats on the third place")
  T.check(smalls(list):find("62%", 1, true) ~= nil, "with its percentage")
end

-- ------------------------------------------------------------ Badges (PR 2)

local Badges = require("mods.gleaming_card.src.Badges")

do
  T.eq(#Badges.JOHTO .. "/" .. #Badges.KANTO, "8/8", "sixteen badges")
  for _, b in ipairs(Badges.KANTO) do
    T.eq(#b.rows, 16, b.key .. ": sixteen rows")
    local wide, inked = true, true
    for _, r in ipairs(b.rows) do
      if #r ~= 16 then wide = false end
      for ch in r:gmatch("[^%.]") do if not b.inks[ch] then inked = false end end
    end
    T.check(wide, b.key .. ": sixteen pixels wide")
    T.check(inked, b.key .. ": every letter has an ink")
    T.check(b.head and b.head[1] + 24 <= 56 and b.head[2] + 24 <= 56, b.key .. ": the head inside the picture")
  end
  local oams = {}
  for _, b in ipairs(Badges.JOHTO) do oams[b.oam] = true end
  local n = 0
  for _ in pairs(oams) do n = n + 1 end
  T.eq(n, 8, "each Johto badge its own OAM entry")
  T.eq(Badges.KANTO[8].type, nil, "Blue's gym has no type")
  T.eq(Badges.KANTO[7].town, "Seafoam Islands", "Blaine's gym on the Seafoam Islands")
end

do
  local v = Card.view(save({ johto = 5 }))
  local rows = v.badges.rows
  T.eq(#rows, 1, "no Kanto badge: Johto's row alone")
  T.eq(rows[1].won, 5, "Johto's count")
  -- set(5) keys by position, the engine's bit order: ZEPHYR HIVE PLAIN FOG MINERAL.
  T.eq(rows[1].slots[6].key .. tostring(rows[1].slots[6].won), "MINERALtrue", "bit 5 is Mineral, shown sixth")
  T.eq(rows[1].slots[5].key .. tostring(rows[1].slots[5].won), "STORMfalse", "Storm shown fifth")
  T.eq(rows[1].slots[1].badge, "Zephyr Badge", "the badge's name")
  T.eq(rows[1].slots[1].gym, "Violet City Gym", "the gym")
  v = Card.view(save({ johto = 8, kanto = 2 }))
  T.eq(#v.badges.rows, 2, "a Kanto badge: Kanto's row")
  T.eq(v.badges.rows[2].won, 2, "Kanto's count")
  T.eq(v.badges.rows[2].slots[1].region, "kanto", "a Kanto slot")
end

do
  local counts = { 8, 8 }
  local function at(c) return c.row .. ":" .. c.col end
  T.eq(at(CardView.move({ row = 1, col = 1 }, counts, "left")), "1:8", "left wraps")
  T.eq(at(CardView.move({ row = 1, col = 8 }, counts, "right")), "1:1", "right wraps")
  T.eq(at(CardView.move({ row = 1, col = 3 }, counts, "down")), "2:3", "down keeps the column")
  T.eq(at(CardView.move({ row = 2, col = 3 }, counts, "down")), "1:3", "down wraps")
  T.eq(at(CardView.move({ row = 1, col = 3 }, { 8 }, "up")), "1:3", "one row: up stays")
end

do
  local v = Card.view(save({ johto = 8, kanto = 1 }))
  v.screen, v.cursor = "badges", { row = 2, col = 1 }
  local list = CardView.layout(kit, v)
  local text = smalls(list)
  T.check(text:find("BADGES", 1, true) ~= nil, "the card's title")
  T.check(text:find("9/16", 1, true) ~= nil, "the count on the band")
  T.check(text:find("Pewter City Gym", 1, true) ~= nil, "the footer: Brock's gym")
  T.check(text:find("Boulder Badge", 1, true) ~= nil, "and his badge")
  T.eq(#find(list, function(d) return d.pill == "ROCK" end), 1, "the gym's type")
  T.eq(#find(list, function(d) return d.call == "face" end), 1, "the leader's face")
  T.eq(#find(list, function(d) return d.call == "badge" end), 8, "Johto's eight from Crystal's sheet")
  T.eq(#find(list, function(d) return d.inks ~= nil end), 1, "one Kanto badge drawn")
  v.cursor = { row = 2, col = 2 }
  list = CardView.layout(kit, v)
  T.eq(#find(list, function(d) return d.call == "text" and d.text == "???" end), 1, "a badge not won: ???")
  T.check(smalls(list):find("Cerulean City", 1, true) ~= nil, "and the town")
  T.eq(#find(list, function(d) return d.call == "face" end), 0, "no face")
  v.cursor = { row = 2, col = 8 }
  v.badges.rows[2].slots[8].won = true
  list = CardView.layout(kit, v)
  T.eq(#find(list, function(d) return d.pill end), 0, "Blue: no type pill")
end

-- ------------------------------------------------------------ Records and Stats (PR 3)

-- Gleaming Records' exports, as its README gives them.
local function records(nMarks, nRows, nParts)
  local R = {}
  R.marks = function()
    local out = {}
    for i = 1, nMarks do out[i] = { key = "m" .. i, label = "Mark " .. i, met = i % 3 == 1 } end
    return out
  end
  R.rows = function()
    local out = { { key = "trainerWins", label = "Trainers", value = "214" },
      { key = "steps", label = "Steps", value = "48120" },
      { key = "playTime", label = "Time", value = "31:07" } }
    for i = 4, nRows do out[i] = { key = "r" .. i, label = "Row " .. i, value = tostring(i) } end
    return out
  end
  R.tier = function(key)
    if key == "trainerWins" then return { at = 250, items = {} } end
    if key == "playTime" then return { at = 50 } end
    return nil
  end
  R.completion = function()
    local rows = { { key = "dex", label = "Pokédex", have = 187, all = 251, done = false },
      { key = "unown", label = "Unown", have = 26, all = 26, done = true } }
    for i = 3, nParts do rows[i] = { key = "p" .. i, label = "Part " .. i, have = 1, all = 4, done = false } end
    return { rows = rows, total = 62 }
  end
  return R
end

do
  local v = Card.view(save(), { records = records(15, 7, 8) })
  T.eq(table.concat(v.buttons, ","), "badges,records,stats", "with Gleaming Records: three buttons")
  T.eq(v.records.all .. "/" .. v.records.met, "15/5", "the marks and how many are met")
  T.eq(v.stats.counters[1].value, "214/250", "a counter with its next tier")
  T.eq(v.stats.counters[2].value, "48120", "a counter with no tier left")
  T.eq(v.stats.counters[3].value, "31:07", "a value that is not a number keeps no tier")
  T.eq(v.stats.parts[1].done .. "/" .. v.stats.parts[1].all, "187/251", "COMPLETION's have and all")
  T.eq(v.stats.parts[2].full, true, "a full part")
  T.eq(v.stats.total, 62, "the total")
  local list = CardView.layout(kit, v)
  local text = smalls(list)
  T.check(text:find("Records|5/15", 1, true) ~= nil, "the Records button's number")
  T.check(text:find("Stats|62%", 1, true) ~= nil, "the Stats button's percentage")
  local noComp = records(3, 3, 0)
  noComp.completion = nil
  v = Card.view(save(), { records = noComp })
  T.eq(v.stats.total, nil, "no completion export: no total")
  T.eq(CardView.statsNumber(v), "", "and no percentage on the button")
  T.eq(#Card.view(save(), { records = {} }).buttons, 1, "a records mod with no exports: Badges alone")
end

do
  local v = Card.view(save(), { records = records(15, 7, 8) })
  v.screen = "records"
  local list = CardView.layout(kit, v)
  local text = smalls(list)
  T.check(text:find("RECORDS", 1, true) ~= nil, "the Records card")
  T.eq(#find(list, function(d) return d.glyph == CardView.CHECK end), 5, "a check on each mark met")
  T.eq(#find(list, function(d) return d.glyph == CardView.DOT end), 10, "a dot on the others")
  T.eq(CardView.maxScroll(v, "records"), 0, "fifteen marks: one page")
  local second = find(list, function(d) return d.small == "Mark 10" end)[1]
  T.eq(second and second.x, 6 + 78 + 7, "the tenth in the second column")
  v = Card.view(save(), { records = records(20, 3, 2) })
  v.screen = "records"
  T.eq(CardView.maxScroll(v, "records"), 1, "twenty marks: two pages")
  T.eq(#find(CardView.layout(kit, v), function(d) return d.glyph == CardView.DOWN end), 1, "an arrow down")
  v.scroll = 1
  list = CardView.layout(kit, v)
  T.check(smalls(list):find("Mark 19", 1, true) ~= nil, "page two")
  T.eq(#find(list, function(d) return d.glyph == CardView.UP end), 1, "an arrow up")
end

do
  local v = Card.view(save(), { records = records(3, 10, 8) })
  v.screen = "stats"
  local list = CardView.layout(kit, v)
  local text = smalls(list)
  T.check(text:find("STATS", 1, true) ~= nil, "the Stats card")
  T.check(text:find("214/250", 1, true) ~= nil, "the counter's tier")
  T.check(text:find("Row 8", 1, true) ~= nil and text:find("Row 9", 1, true) == nil, "eight counters shown")
  T.eq(#find(list, function(d) return d.small == "★" end), 1, "a star on the full part")
  T.eq(CardView.maxScroll(v, "stats"), 2, "ten counters: two rows more")
  v.scroll = 2
  text = smalls(CardView.layout(kit, v))
  T.check(text:find("Row 10", 1, true) ~= nil and text:find("Trainers", 1, true) == nil, "scrolled down")
  T.check(text:find("Pokédex", 1, true) ~= nil, "eight parts do not scroll")
end

-- ------------------------------------------------------------ the debug tab (PR 4)

do
  local Debug = require("mods.gleaming_card.src.Debug")
  local page
  local api = { addPage = function(p) page = p end }
  local opened = 0
  Debug.register(api, function() opened = opened + 1 end)
  T.eq(page and page.id, "gleaming_card", "the Card tab")
  local rows = page.rows()
  local labels = {}
  for i, r in ipairs(rows) do labels[i] = r.label end
  T.eq(table.concat(labels, ","), "Rank,All badges,Sample cards,Open card", "its rows")
  local said, touched = nil, 0
  local game = { save = { player = {} } }
  local ctx = { game = game, say = function(t) said = t end, touch = function() touched = touched + 1 end }
  T.eq(rows[1].value(), "Save", "the rank: the save's")
  rows[1].action(ctx)
  T.eq(Debug.state.rank, 0, "A: no star")
  local v = Debug.apply(Card.view(save({ hof = true })))
  T.eq(CardView.rankCount(v), 0, "the licence follows it")
  for _ = 1, 4 do rows[1].action(ctx) end
  T.eq(rows[1].value(), "4 stars", "up to four")
  T.eq(CardView.rankCount(Debug.apply(Card.view(save()))), 4, "four stars on the card")
  rows[1].action(ctx)
  T.eq(Debug.state.rank, nil, "and back to the save's")
  rows[2].action(ctx)
  T.eq(touched, 1, "All badges backs the save up first")
  T.eq(Card.view(game.save).badges.won, 16, "sixteen badges")
  rows[3].action(ctx)
  T.eq(rows[3].value(), "ON", "sample cards on")
  v = Card.view(save(), { records = Debug.records() })
  T.eq(#v.records.list .. "/" .. #v.stats.counters .. "/" .. #v.stats.parts, "20/10/9", "the samples")
  T.eq(CardView.maxScroll(v, "records") .. "/" .. CardView.maxScroll(v, "stats"), "1/2", "both scroll")
  rows[3].action(ctx)
  T.eq(Debug.state.sample, false, "and off")
  rows[4].action(ctx)
  T.eq(opened, 1, "Open card")
  T.check(said ~= nil, "each row says what it did")
end

T.eq(CardView.money(0), "¥0", "no money")
T.eq(CardView.money(1234567), "¥1,234,567", "a million")
T.eq(CardView.playTime(3, 5, false), "3 05", "the colon off")

-- Gleaming Frontier's Battle Points: a fourth line, second, inside the licence.
do
  T.eq(Card.view({ player = {} }, {}).bp, nil, "no Gleaming Frontier: no points")
  local v = Card.view({ player = { money = 5 } }, { bp = 1234 })
  T.eq(v.bp, 1234, "the points in the view")
  local lines = CardView.lines(v)
  T.eq(#lines, 4, "four lines")
  T.eq(lines[2][1] .. " " .. lines[2][2], "Battle Points 1,234", "Battle Points second")
  T.eq(#CardView.lines(Card.view({ player = {} }, {})), 3, "three without them")
  T.eq(CardView.bpText(0), "0", "0 BP")
  T.eq(CardView.bpText(9999), "9,999", "9,999 BP")
  T.check(CardView.LINE_Y4 + 3 * CardView.LINE_STEP4 + 7 <= CardView.LICENCE_END, "the fourth line fits")
end

-- Gleaming Runs' seed: a Seed line last, five digits; five lines fit.
do
  T.eq(Card.view({ player = {} }, {}).seed, nil, "no randomizer: no seed")
  local v = Card.view({ player = {} }, { seed = 42 })
  local lines = CardView.lines(v)
  T.eq(#lines, 4, "four lines with the seed")
  T.eq(lines[4][1] .. " " .. lines[4][2], "Seed 00042", "Seed last, five digits")
  T.eq(#CardView.lines(Card.view({ player = {} }, { seed = 0, bp = 5 })), 5, "five with the points")
  T.check(CardView.LINE_Y5 + 4 * CardView.LINE_STEP5 + 7 <= CardView.LICENCE_END, "the fifth line fits")
end

T.finish("gleaming_card")
