-- Gleaming Rivals: Cap and Laser's phone, calls and tips
-- (docs/dev/cap-laser-plan.md, pull request 5; src/CapLaserPhone.lua and
-- src/Tips.lua).  Pure Lua, no ROM; the calls in the game are the driver's
-- (tests/drivers/phone.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Tips = require("mods.gleaming_rivals.src.Tips")
local CapLaserPhone = require("mods.gleaming_rivals.src.CapLaserPhone")
local Encounters = require("mods.gleaming_rivals.src.Encounters")
local Lab = require("mods.gleaming_rivals.src.Lab")

-- A world of facts for the tips.
local function facts(over)
  local f = {
    mods = {}, badges = 0, hof = false, house = false, upgrades = {}, effectiveness = false, lastItem = true,
    radar = false, rematch = false, hard = false, sharp = false, tea = false, visited = {},
  }
  for k, v in pairs(over or {}) do f[k] = v end
  f.e = {
    installed = function(id) return f.mods[id] == true end,
    badges = function() return f.badges end,
    hof = function() return f.hof end,
    house = function() return f.house end,
    upgrade = function(key) return f.upgrades[key] == true end,
    effectiveness = function() return f.effectiveness end,
    lastItem = function() return f.lastItem end,
    radar = function() return f.radar end,
    tea = function() return f.tea end,
    rematch = function() return f.rematch end,
    hard = function() return f.hard end,
    sharp = function() return f.sharp end,
    visited = function(mapId) return f.visited[mapId] == true end,
  }
  return f
end

local function lineWidths(text, what)
  for box in (text .. "\f"):gmatch("(.-)\f") do
    local n = 0
    for line in (box:gsub("\v", "\n") .. "\n"):gmatch("(.-)\n") do
      n = n + 1
      T.check(Tips.width(line) <= Tips.WIDTH, what .. ": '" .. line .. "' fits")
    end
    T.check(n >= 1, what .. ": a box with lines")
  end
end

-- The text.
do
  T.eq(Tips.width("{PLAYER}"), 7, "a name is seven glyphs")
  T.eq(Tips.width("What? \226\128\166Fine."), 12, "the ellipsis is one")
  T.eq(Tips.format("one two / three"), "one two\fthree", "boxes joined by \\f")
  T.eq(Tips.format("aaaaaaaaa bbbbbbbbb ccccccccc ddd"), "aaaaaaaaa\nbbbbbbbbb\vccccccccc ddd",
    "lines of 18, then \\n, then \\v")
  for key, text in pairs(Tips.LINES) do
    T.check(Tips.BY_KEY[key] ~= nil, key .. ": in the list")
    lineWidths(Tips.format(text), key)
  end
  for who, ways in pairs(Tips.GREETINGS) do
    for way, list in pairs(ways) do
      T.eq(#list, 3, who .. " " .. way .. ": three greetings")
      for i, g in ipairs(list) do lineWidths(Tips.format(g), who .. " " .. way .. " " .. i) end
    end
  end
  for id in pairs(Tips.LASER_CALLS) do
    local boxes = Tips.laserCall(id)
    T.check(#boxes >= 2, id .. ": Laser's boxes")
    for _, b in ipairs(boxes) do lineWidths(b, id) end
  end
  T.eq(Tips.laserCall("gleaming_agenda.nothing"), nil, "only his three calls")
  for _, key in ipairs(CapLaserPhone.KEYS) do
    for name, text in pairs(CapLaserPhone.LINES[key]) do lineWidths(text, key .. " " .. name) end
  end
  local whose = { cap = 0, laser = 0 }
  for _, tip in ipairs(Tips.LIST) do whose[tip.who] = whose[tip.who] + 1 end
  T.eq(whose.cap, 10, "ten of Cap's")
  T.eq(whose.laser, 5, "five of Laser's")
end

-- A tip needs its mods.
do
  local f = facts()
  T.check(not Tips.exists(Tips.BY_KEY.effect, f.e), "no comforts: no EFFECTIVENESS tip")
  f.mods.gleaming_comforts = true
  T.check(Tips.exists(Tips.BY_KEY.effect, f.e), "comforts: the tip")
  f.mods.gleaming_house = true
  T.check(not Tips.exists(Tips.BY_KEY.tutor, f.e), "the tutor needs the moveset too")
  T.check(not Tips.exists(Tips.BY_KEY.trainer, f.e), "the trainer needs EVs or IVs")
  f.mods.gleaming_ivs = true
  T.check(Tips.exists(Tips.BY_KEY.trainer, f.e), "IVs is enough")
end

-- Opened, pending, told.
do
  local f = facts({ mods = { gleaming_comforts = true, gleaming_rematch = true, gleaming_difficulty = true,
    gleaming_menus = true } })
  local rec = Tips.refresh(nil, f.e)
  T.eq(Tips.pending(rec, "cap", f.e), nil, "no badge: nothing yet")
  f.badges = 1
  rec = Tips.refresh(rec, f.e)
  T.eq(Tips.pending(rec, "cap", f.e).key, "effect", "first badge: EFFECTIVENESS first")
  T.eq(Tips.pending(rec, "laser", f.e).key, "rematch", "and Laser's REMATCH")
  local greet, tip, key = Tips.tell(rec, "cap", "out", f.e)
  T.eq(key, "effect", "told")
  T.eq(greet, Tips.format(Tips.GREETINGS.cap.out[1]), "the first greeting")
  T.check(tip:find("EFFECTIVENESS") ~= nil, "the tip's text")
  T.eq(Tips.pending(rec, "cap", f.e).key, "sort", "then the PACK")
  greet = Tips.tell(rec, "cap", "out", f.e)
  T.eq(greet, Tips.format(Tips.GREETINGS.cap.out[2]), "the greetings turn")
  T.eq(Tips.pending(rec, "cap", f.e), nil, "nothing more for now")
  T.eq(Tips.tell(rec, "cap", "in", f.e), nil, "a call with nothing: nil")
  -- Found on the player's own: told silently.
  f.badges = 2
  f.lastItem = false
  f.hard = true
  rec = Tips.refresh(rec, f.e)
  T.eq(Tips.pending(rec, "cap", f.e), nil, "LAST ITEM off already: no SELECT tip")
  T.check(rec.told.select and rec.told.hard, "both told silently")
  f.rematch = true
  rec = Tips.refresh(rec, f.e)
  T.eq(Tips.pending(rec, "laser", f.e), nil, "REMATCH turned on before he said it: gone")
  -- Order: by when they opened.
  local g = facts({ mods = { gleaming_frontier = true, gleaming_ai = true }, badges = 4 })
  local r = Tips.refresh(nil, g.e)
  T.eq(Tips.pending(r, "laser", g.e).key, "sharp", "two opened together: in the list's order")
  g.visited.GLEAMING_TRIAL_ISLE = true
  r = Tips.refresh(r, g.e)
  T.check(r.told.trial, "the isle visited before he said it: told silently")
  T.check(r.opened.arcade ~= nil, "the ARCADE opens with the visit")
end

-- Cap's mint tea (Gleaming Natures).
do
  local f = facts({ badges = 2 })
  T.check(not Tips.exists(Tips.BY_KEY.tea, f.e), "no natures: no tea tip")
  f.mods.gleaming_natures = true
  local rec = Tips.refresh(nil, f.e)
  T.eq(Tips.pending(rec, "cap", f.e), nil, "Goldenrod not seen yet: not open")
  f.visited.GOLDENROD_CITY = true
  rec = Tips.refresh(rec, f.e)
  T.eq(Tips.pending(rec, "cap", f.e).key, "tea", "Goldenrod seen: the tea")
  local _, tip = Tips.tell(rec, "cap", "out", f.e)
  T.check(tip:find("mint tea") ~= nil, "the tip's text")
  local g = facts({ mods = { gleaming_natures = true }, badges = 3 })
  local r = Tips.refresh(nil, g.e)
  T.eq(Tips.pending(r, "cap", g.e).key, "tea", "a save past Whitney: open without the visit")
  g.tea = true
  r = Tips.refresh(r, g.e)
  T.check(r.told.tea, "a cup already poured: told silently")
end

-- The house's tips.
do
  local f = facts({ mods = { gleaming_house = true, gleaming_moveset = true, gleaming_evs = true }, badges = 4 })
  local rec = Tips.refresh(nil, f.e)
  T.eq(Tips.pending(rec, "cap", f.e), nil, "no house: no house tips")
  f.house = true
  f.upgrades.dummy = true
  rec = Tips.refresh(rec, f.e)
  T.check(rec.told.dummy, "the DUMMY bought: told")
  T.eq(Tips.pending(rec, "cap", f.e).key, "tms", "the TM COUNTER")
  f.hof = true
  f.badges = 16
  rec = Tips.refresh(rec, f.e)
  T.check(rec.opened.trainer ~= nil and rec.opened.shop ~= nil, "the CATALOGUE and the TRAINER open")
end

-- The phone's rows and scripts.
do
  T.eq(CapLaserPhone.INDEX.cap, 40, "Cap at 40")
  T.eq(CapLaserPhone.INDEX.laser, 41, "Laser at 41")
  T.eq(CapLaserPhone.keyOf(41), "laser", "41 is Laser")
  T.eq(CapLaserPhone.keyOf(38), nil, "38 is not theirs")
  local c = CapLaserPhone.contact("cap")
  T.eq(c.callerTime, 0, "no tip: he doesn't call")
  T.eq(c.calleeTime, CapLaserPhone.ANYTIME, "but he answers any time")
  T.eq(CapLaserPhone.contact("cap", true).callerTime, CapLaserPhone.ANYTIME, "a tip waiting: he calls")
  T.eq(c.sprite, nil, "no look given: no picture of his own")
  local tint = function(colors) return colors end
  local looked = CapLaserPhone.contact("laser", false, { sprite = "SPRITE_ROCKER", palette = 12, colors = tint })
  T.eq(looked.sprite, "SPRITE_ROCKER", "the Pokégear's picture: his sprite")
  T.eq(looked.spritePalette, 12, "in his colours")
  T.eq(looked.spriteColors, tint, "retouched as he walks")
  T.eq(looked.spriteTag, "rivals:laser", "cached apart from Crystal's Rockers")
  local data = {}
  CapLaserPhone.apply(data)
  for _, key in ipairs(CapLaserPhone.KEYS) do
    local number = data.gen2Scripts[CapLaserPhone.k(key, "number")]
    T.eq(number[1].verb, CapLaserPhone.GIVE, key .. ": GIVE first")
    T.check(Lab.has(number, { op = "playsound", id = CapLaserPhone.SFX_REGISTER }) ~= nil, key .. ": the jingle")
    for _, way in ipairs({ "in", "out" }) do
      local s = data.gen2Scripts[CapLaserPhone.k(key, way)]
      T.eq(s[1].verb, CapLaserPhone.CALL, key .. " " .. way .. ": CALL first")
      T.eq(s[2].script, CapLaserPhone.k(key, "idle"), "nothing to tell: the idle line")
      T.check(data.gen2Scripts[CapLaserPhone.k(key, "idle")] ~= nil, "which exists")
    end
    T.check(data.gen2Text[CapLaserPhone.k(key, "registered")]:find("{PLAYER}") ~= nil, key .. ": registered")
  end
  -- give
  local held, given = {}, {}
  local deps = {
    has = function(i) return held[i] == true end,
    add = function(i)
      if held.full then return false end
      held[i] = true
      return true
    end,
    setGiven = function(key) given[key] = true end,
  }
  T.eq(CapLaserPhone.give("cap", deps), true, "the number goes in")
  T.check(held[40] and given.cap, "held, given")
  T.eq(CapLaserPhone.give("cap", deps), false, "twice: no box")
  held.full = true
  T.eq(CapLaserPhone.give("laser", deps), false, "full phone: not now")
  T.eq(given.laser, nil, "still owed")
end

-- The first battle's tails give the number; the others don't.
do
  local cap = Encounters.byKey("cap")
  local maps = {}
  for _, b in ipairs(cap.battles) do maps[b.map] = { objects = {}, environment = "ROUTE" } end
  local data = { gen2Maps = { maps = maps } }
  Encounters.apply(data, { music = { cap = 40 }, heal = 20, number = CapLaserPhone.giveRow })
  local row = { op = "scall", script = CapLaserPhone.k("cap", "number") }
  local seen = 0
  for _, tail in ipairs({ "seen:after", "seen:afterLoss", "talk:after" }) do
    local rows = data.gen2Scripts[Encounters.scriptKey(cap, 1, 1, tail)]
    if rows then
      seen = seen + 1
      local at = Lab.has(rows, row)
      T.check(at ~= nil, "battle 1 " .. tail .. ": his number")
      T.check(at and at < Lab.has(rows, { op = "applymovement", movement = Encounters.LEAVE }),
        "before he walks off")
    end
  end
  T.check(seen >= 2, "both ways of meeting him")
  local two = data.gen2Scripts[Encounters.scriptKey(cap, 2, 1, "seen:after")]
  T.eq(Lab.has(two, { op = "scall", script = CapLaserPhone.k("cap", "number") }), nil, "battle 2: not again")
end

T.finish("gleaming_rivals phone")
