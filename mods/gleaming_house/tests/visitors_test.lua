-- Gleaming House PR 10 (docs/dev/house-plan.md): the visitors' rules
-- (src/Visitors.lua), the script and the room's object (src/Guests.lua) and
-- the guest book's view (src/GuestBookView.lua).  Pure Lua, no ROM: the real
-- visits and battles are the driver's (tests/drivers/guests.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local V = require("mods.gleaming_house.src.Visitors")
local Guests = require("mods.gleaming_house.src.Guests")
local View = require("mods.gleaming_house.src.GuestBookView")

-- The people: five gift visitors, Kris, Silver and sixteen leaders.
do
  T.eq(#V.PEOPLE, 25, "25 people")
  local kinds = {}
  for _, p in ipairs(V.PEOPLE) do kinds[p.kind] = (kinds[p.kind] or 0) + 1 end
  T.eq(kinds.gift, 5, "five bring a gift")
  T.eq(kinds.friend, 1, "Kris: a gift, then a battle")
  T.eq(kinds.fight, 17, "Silver and the leaders fight")
  T.eq(kinds.rival, 2, "Cap and Laser: friends, then fights")
  T.check(V.fights("kris") and V.fights("whitney") and not V.fights("mom"), "who fights")
  T.eq(V.person("lt_surge").name, "LT.SURGE", "Lt. Surge's name")
  T.eq(V.everyone(function() return false end), 6, "without the other mods: six can come")
  T.eq(V.everyone(function() return true end), 25, "with them: all 25")
end

-- The pool: nothing before the house; the story and the mods open the rest.
do
  T.eq(#V.pool({ owned = false }), 0, "no house, nobody")
  local set = {}
  local env = { owned = true, event = function(n) return set[n] end, badge = function(b) return set[b] end,
    has = function(id) return set[id] end, krisNumber = function() return set.number end }
  T.eq(table.concat(V.pool(env), ","), "mom,elm,oak", "a new house: the family")
  set.EVENT_CLEARED_SLOWPOKE_WELL, set.EVENT_GOT_EEVEE = true, true
  set.EVENT_BEAT_RIVAL_IN_MT_MOON = true
  T.eq(table.concat(V.pool(env), ","), "mom,elm,oak,kurt,bill,silver", "Kurt, Bill and Silver by the story")
  set.gleaming_rivals = true
  T.eq(#V.pool(env), 6, "Kris needs the number too")
  set.number = true
  T.eq(V.pool(env)[6], "kris", "Kris with the number")
  set.PLAIN = true
  T.eq(#V.pool(env), 7, "a leader needs gleaming_rematch")
  set.gleaming_rematch = true
  T.eq(V.pool(env)[8], "whitney", "Whitney from her badge")
end

-- Cap and Laser (gleaming_rivals): from their first story battle, friends
-- until the last one, then a battle; Gleaming Crystal's gifts by their own
-- tiers.
do
  local guests = {}
  local env = { owned = true, event = function() return false end, badge = function() return false end,
    has = function(id) return id == "gleaming_rivals" end, krisNumber = function() return false end,
    rival = function(k) return guests[k] end }
  T.eq(table.concat(V.pool(env), ","), "mom,elm,oak", "before any battle: not them")
  guests.cap = { started = true }
  T.eq(V.pool(env)[4], "cap", "Cap after his first battle")
  guests.laser = { started = true, away = true }
  T.eq(#V.pool(env), 4, "not while away (the summit)")
  T.eq(V.mode("cap", guests.cap), "friend", "a friend during the story")
  T.eq(V.mode("cap", { started = true, done = true }), "fight", "a battle after the last one")
  T.eq(V.mode("mom"), "gift", "Mom brings a gift")
  T.check(V.fights("cap") and V.fights("laser"), "they fight")
  local seen = {}
  for day = 1, 60 do
    local g = V.gift("cap", day, 7, { badges = 4 })
    seen[g[1][1]] = true
    T.eq(#g, 1, "one row a visit")
  end
  T.check(seen.PP_UP and seen.RARE_CANDY and seen.REVIVE and not seen.SUPER_POTION, "Cap's middle tier")
  local candy = {}
  for day = 1, 60 do
    for _, badges in ipairs({ 4, 10 }) do
      local g = V.gift("cap", day, 7, { badges = badges })[1]
      if g[1] == "RARE_CANDY" then candy[badges] = g end
    end
  end
  T.check(candy[4] and candy[4].candy == "EXP_CANDY_S" and candy[4].candies == 3,
    "Cap's Rare Candy: 3 S with Gleaming Exp")
  T.check(candy[10] and candy[10].candy == "EXP_CANDY_M" and candy[10].candies == 2, "then 2 M")
  T.eq(V.gift("laser", 3, 7, { badges = 8 })[1][2], 2, "Laser's top tier: two vitamins")
  local x = V.gift("laser", 3, 7, { badges = 0 })[1][1]
  T.check(x:sub(1, 2) == "X_", "Laser's first tier: an X item (" .. x .. ")")
  for _, key in ipairs({ "cap", "laser" }) do
    for _, f in ipairs({ "ask", "rematch", "later", "win", "loss", "after", "gift" }) do
      T.check(V.LINES[key][f] ~= nil, key .. "'s " .. f)
    end
  end
end

-- The draw: one day in four nobody, never yesterday's, the new first.
do
  local pool = { "mom", "elm", "oak", "kurt", "falkner" }
  local empty, repeats, prev = 0, 0, nil
  for day = 1, 400 do
    local k = V.draw(day, 12345, pool, prev, nil)
    if not k then empty = empty + 1 end
    if k and k == prev then repeats = repeats + 1 end
    prev = k or nil
  end
  T.check(empty > 70 and empty < 130, ("about one day in four is empty (%d of 400)"):format(empty))
  T.eq(repeats, 0, "never yesterday's again")
  T.eq(V.draw(1, 1, { "mom" }, "mom", nil) or false, false, "alone and here yesterday: nobody")
  local seenNew = true
  for day = 1, 100 do
    local k = V.draw(day, 7, pool, nil, function(key) return key ~= "falkner" end)
    if k and k ~= "falkner" then seenNew = false end
  end
  T.check(seenNew, "while someone never came, they come first")
  local a, b = V.draw(50, 99, pool), V.draw(50, 99, pool)
  T.eq(a, b, "the same day and trainer: the same draw")
end

-- The gifts: Crystal's items, by tier.
do
  T.eq(V.tier(4), 1, "4 badges: tier 1")
  T.eq(V.tier(8), 2, "8 badges: tier 2")
  T.eq(V.tier(16), 3, "16 badges: tier 3")
  T.eq(V.tier(5, true), 3, "the Hall of Fame: tier 3")
  local mom = V.gift("mom", 3, 1, { badges = 4 })
  T.eq(mom[1][2], 3, "Mom brings three Berries")
  T.eq(V.gift("mom", 3, 1, { badges = 16 })[1][2], 5, "five with 16 badges")
  T.eq(V.gift("oak", 1, 1, { caught = 10 })[1][1], "POKE_BALL", "Oak: Poke Balls under 35")
  T.eq(V.gift("oak", 1, 1, { caught = 200 })[1][2], 10, "Oak: ten Ultra Balls from 155")
  local kurt = V.gift("kurt", 9, 3, { badges = 8 })
  T.eq(#kurt, 2, "Kurt brings balls and Apricorns")
  local ball, apricorn
  for i, b in ipairs(V.KURT_BALLS) do if b == kurt[1][1] then ball = i end end
  for i, a in ipairs(V.APRICORNS) do if a == kurt[2][1] then apricorn = i end end
  T.check(ball and apricorn and ball ~= apricorn, "the Apricorns are of another colour")
  local candies = 0
  for day = 1, 200 do
    if V.gift("elm", day, 5, { hof = true })[1][1] == "RARE_CANDY" then candies = candies + 1 end
  end
  T.check(candies > 20 and candies < 65, ("Elm's Rare Candy about one visit in five (%d of 200)"):format(candies))
  T.eq(V.gift("bill", 1, 1, { badges = 16 })[1][2], 2, "Bill: two stones with 16 badges")
end

-- The book: visits, wins, losses, the first win once.
do
  local book = {}
  T.check(not V.visited(book, "mom"), "nobody yet")
  V.count(book, "mom", "gift")
  T.check(V.visited(book, "mom"), "Mom came")
  T.check(not V.count(book, "kris", "gift"), "a gift is no win")
  T.check(V.count(book, "kris", "won", true), "Kris's battle after the gift: the first win")
  T.eq(book.kris.visits, 1, "the gift and its battle are one visit")
  T.check(not V.count(book, "kris", "won"), "the second win is not the first")
  V.count(book, "kris", "lost")
  local rows = V.rows(book)
  T.eq(#rows, 2, "two in the book")
  T.eq(rows[2].wins .. "/" .. rows[2].losses, "2/1", "Kris's wins and losses")
  T.check(rows[2].fights and not rows[1].fights, "only the fighters have pills")
end

-- The levels and the evolutions on the way.
do
  local out, d = V.scaled({ 30, 32, 34 }, 40)
  T.eq(table.concat(out, ","), "36,38,40", "all up by six")
  T.eq(d, 6, "the amount")
  local _, none = V.scaled({ 50 }, 40)
  T.eq(none, 0, "never down")
  T.eq(V.scaled({ 98 }, 120)[1], 100, "at most 100")
  local pokemon = {
    PIDGEY = { evolutions = { { method = "EVOLVE_LEVEL", level = 18, into = "PIDGEOTTO" } } },
    PIDGEOTTO = { evolutions = { { method = "EVOLVE_LEVEL", level = 36, into = "PIDGEOT" } } },
    PIDGEOT = { evolutions = {} },
  }
  T.eq(V.grown(pokemon, "PIDGEY", 40), "PIDGEOT", "a Pidgey raised to 40 is a Pidgeot")
  T.eq(V.grown(pokemon, "PIDGEY", 20), "PIDGEOTTO", "to 20 a Pidgeotto")
  T.eq(V.silverMember("TOTODILE"), 1, "Silver's member for a Totodile")
  T.eq(V.silverMember("CYNDAQUIL"), 3, "and a Cyndaquil")
  T.eq(V.krisTeam(function(n) return n == 2 or n == 4 end), 4, "Kris's last meeting's team")
  T.eq(V.krisTeam(function() return false end), 1, "the lab's before any meeting")
end

-- The lines: 18 glyphs a line, every fighter has their five.
do
  local function long(s)
    s = s:gsub("{PLAYER}", "AAAAAAA"):gsub("{N}", "251"):gsub("\195\169", "e"):gsub("\226\128\166", ".")
    for line in (s .. "\n"):gmatch("([^\n\v\f]*)[\n\v\f]") do
      if #line > 18 then return line end
    end
  end
  local bad = {}
  for key, t in pairs(V.LINES) do
    for what, v in pairs(t) do
      for _, s in ipairs(type(v) == "table" and v or { v }) do
        local l = long(s)
        if l then bad[#bad + 1] = key .. "." .. what .. ": " .. l end
      end
    end
  end
  T.eq(table.concat(bad, "; "), "", "every line fits")
  for _, p in ipairs(V.PEOPLE) do
    local lines = V.LINES[p.key]
    T.check(lines ~= nil, p.key .. " has lines")
    if p.kind ~= "gift" then
      for _, w in ipairs({ "ask", "later", "win", "loss", "after" }) do
        T.check(lines and lines[w] ~= nil, p.key .. " has " .. w)
      end
    else
      T.check(lines and lines.hello and lines.gift, p.key .. " has hello and gift")
    end
  end
  T.eq(V.fill("{PLAYER} got\n{N} BP!", { PLAYER = "GOLD", N = 2 }), "GOLD got\n2 BP!", "tokens")
end

-- The script and the object.
do
  local rows = Guests.script(7)
  local ops = {}
  for _, r in ipairs(rows) do ops[#ops + 1] = r.op end
  local s = table.concat(ops, ",")
  T.check(s:find("loadvar,startbattle,modcommand,reloadmap,special", 1, true) ~= nil,
    "a battle that can be lost, then the heal")
  T.eq(rows[#rows].op, "end", "it ends")
  local def = { objects = { { index = 1, sprite = "X" } } }
  Guests.place(def, Guests.object("SPRITE_KURT"))
  T.eq(#def.objects, 2, "the visitor is put in")
  T.eq(def.objects[2].index, 2, "after the others")
  T.eq(def.objects[2].x .. "," .. def.objects[2].y, "5,3", "above the table")
  Guests.place(def, nil)
  T.eq(#def.objects, 1, "and taken out")
  local save = {}
  T.eq(Guests.giveItem({ giveItemFn = function() return false end }, save, { index = 3, id = "BERRY" }, 3), "pc",
    "a full bag: the PC")
  T.eq(save.pcItems.BERRY, 3, "three in the PC")
end

-- The book's view.
do
  -- gleaming_ui's pieces, stood in for (a mod's tests use its own folder).
  local width = function(t) return #tostring(t) * 4 end
  local kit = {
    Palette = { COL = setmetatable({}, { __index = function() return { 0, 0, 0 } end }) },
    SmallFont = { width = width },
    Draw = {
      pillWidth = function(l) return width(l) + 8 end,
      pill = function(out, l, x, y) out[#out + 1] = { small = l, x = x, y = y } return width(l) + 8 end,
      bar = function(out, label, _, _, note)
        out[#out + 1] = { small = label, x = 0, y = 0 }
        out[#out + 1] = { small = note, x = 100, y = 0 }
      end,
      card = function(out, x, y, w, h) out[#out + 1] = { card = true, x = x, y = y, w = w, h = h } end,
    },
  }
  local function has(list, what)
    for _, d in ipairs(list) do if d.small == what or d.text == what then return true end end
    return false
  end
  local out = View.view({ rows = {}, total = 6 }, kit)
  T.check(has(out, "Nobody yet."), "empty: nobody yet")
  T.check(has(out, "0/6 guests"), "the count")
  local rows = {}
  for i = 1, 7 do rows[i] = { sprite = "S", name = "PROF.ELM", visits = i, fights = i == 2, wins = 1, losses = 0 } end
  out = View.view({ rows = rows, total = 23 }, kit)
  T.check(has(out, "Prof.Elm") and has(out, "W 1") and has(out, "L 0"), "names in mixed case, the pills")
  T.eq(View.move(0, 7, "down"), 1, "down a row")
  T.eq(View.move(1, 7, "right"), 2, "a page, as far as the last")
  T.eq(View.move(0, 3, "down"), 0, "no scroll for a short book")
end

T.finish("gleaming_house visitors")
