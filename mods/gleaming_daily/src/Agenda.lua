-- Gleaming Daily's entries in Gleaming Agenda's registry
-- (docs/dev/events-plan.md, gleaming_daily PR 9).  Only used when
-- gleaming_agenda is installed: main.lua finds it at `game.ready` and hands
-- its exports here.
--
--   rows (today)   the outbreak (once Oak has told it), the weather, the
--                  alpha, the wanderer, the challenger, the three missions,
--                  the market, the gift; a done one with its tick
--   row (you)      the challenger's best streak
--   marks          the outbreak's route (once told), the rain and the sun,
--                  the alpha's and the wanderer's routes
--   news           the outbreak and the weather
--   guide          one entry an event
--   calls          the wanderer, the challenger and the market opening
local Agenda = {}

Agenda.ID = "gleaming_daily"
Agenda.ORDER = 30

-- 18 glyphs a line; \n a line, \v a scroll.
Agenda.GUIDE = {
  { "Outbreaks", {
    "Every day one\nPOKéMON appears on\va route where it\vdoes not live.",
    "PROF.OAK's radio\nshow tells which\vone and where.",
  } },
  { "Daily weather", {
    "Every day three\nroutes have rain\vor harsh sunlight.",
    "Cold routes can\nget snow, rocky\vones sandstorms,\vgreen ones MIST.",
    "Battles there\nstart in that\vweather. Snow\vbrings hail.",
    "In MIST no one's\nstats can be\vlowered by a foe.",
  } },
  { "The alpha", {
    "Every day one wild\nPOKéMON, far\vstronger than the\vothers, waits in\vthe grass of a\vroute you walked.",
    "Beat it, catch it\nor run: it is gone\vuntil tomorrow.",
  } },
  { "The wanderer", {
    "From your second\nBADGE, a trainer\vwaits every day on\va route you have\vwalked.",
    "Talk to fight,\nonce a day. A win\vpays a prize.",
  } },
  { "The challenger", {
    "After you beat\nRED, a trainer\vwaits every day at\vthe INDIGO PLATEAU\vPOKéMON CENTER.",
    "A loss costs\nnothing. Every win\vadds to your\vstreak.",
  } },
  { "Missions", {
    "With a POKéGEAR,\nthree missions a\vday on the board\vof every POKéMON\vCENTER.",
    "Each one done pays\nan item and ¥1000.",
  } },
  { "The market", {
    "Once the RADIO\nTOWER is free, a\vseller in the\vUNDERGROUND sells\vrare goods.",
    "Five a day, one of\neach.",
  } },
  { "Mystery Gift", {
    "Your room's PC has\na gift for you\vevery day.",
  } },
}

Agenda.CALLS = {
  wanderer = {
    "Have you seen the\ntrainers on the\vroads? A new one\vevery day!",
    "They only fight\ntrainers with two\vBADGES or more.",
  },
  challenger = {
    "You beat RED?\nWord travels fast!",
    "Trainers are going\nto the INDIGO\vPLATEAU to take\vyour title.",
  },
  market = {
    "The ROCKETS are\ngone! A seller\vopened a stall in\vthe UNDERGROUND.",
  },
}

-- The agenda's texts are in mixed case: GENTLEMAN -> Gentleman.
local function mixed(text)
  return (tostring(text):gsub("%u[%u%d_]+", function(w)
    return w:sub(1, 1) .. w:sub(2):lower():gsub("_", " ")
  end))
end
Agenda.mixed = mixed

local function placeOf(ctx, map)
  return (ctx and ctx.place and ctx.place(map)) or tostring(map)
end
local function speciesOf(ctx, id)
  return (ctx and ctx.species and ctx.species(id)) or tostring(id)
end

-- The today rows, part by part.  `d` = main.lua's readers (see main.lua's
-- AGENDA part).
Agenda.WEATHER = {
  { "rain", "Rain", "Rain" }, { "sun", "Sunlight", "Sunshine" }, { "snow", "Snow", "Snow" },
  { "sandstorm", "Sandstorm", "Sandstorms" }, { "mist", "Mist", "Mist" },
}
local NEWS = {}
for _, w in ipairs(Agenda.WEATHER) do NEWS[w[1]] = w[3] end

local function weatherRows(rows, ctx, d)
  local by = {}
  local weather = d.weather() or {}
  local maps = {}
  for map in pairs(weather) do maps[#maps + 1] = map end
  table.sort(maps)
  for _, map in ipairs(maps) do
    local kind = weather[map]
    by[kind] = by[kind] or {}
    by[kind][#by[kind] + 1] = placeOf(ctx, map)
  end
  for _, w in ipairs(Agenda.WEATHER) do
    if by[w[1]] then rows[#rows + 1] = { icon = w[1], title = w[2], names = by[w[1]] } end
  end
end

local function objectRows(rows, ctx, d)
  local a = d.alpha()
  if a then
    rows[#rows + 1] = { icon = "alpha", title = "Alpha", map = a.map, done = d.alphaGone() or nil,
      detail = ("%s Lv%d - %s"):format(speciesOf(ctx, a.species), a.level or 0, placeOf(ctx, a.map)) }
  end
  local w = d.wanderer()
  if w then
    rows[#rows + 1] = { icon = "wanderer", title = "Wanderer", map = w.map, done = d.wandererDone() or nil,
      detail = mixed(d.className(w.classRow.class)) .. " - " .. placeOf(ctx, w.map) }
  end
  local c = d.challenger()
  if c then
    rows[#rows + 1] = { icon = "swords", title = "Challenger", map = c.map, done = c.done or nil,
      detail = ("Streak %d"):format(c.streak or 0) }
  end
end

local function shopRows(rows, d)
  local m = d.missions()
  for _, row in ipairs(m and m.rows or {}) do
    local p = d.missionProgress(row)
    rows[#rows + 1] = { icon = "star", title = mixed(d.Missions.label(row)), progress = { p, row.n },
      done = (row.done or p >= row.n) or nil }
  end
  local market = d.marketOpen() and d.market()
  if market then
    local names = {}
    for _, r in ipairs(market.rows) do
      if not market.sold[r.item] then names[#names + 1] = d.itemName(r.item) end
    end
    rows[#rows + 1] = { icon = "market", title = "Market", names = names, map = d.Market.MAP,
      done = #names == 0 or nil }
  end
  if d.giftOn() then
    local waiting = d.giftWaiting()
    rows[#rows + 1] = { icon = "present", title = "Mystery Gift", done = not waiting or nil,
      detail = waiting and "Your room's PC" or "Taken today" }
  end
end

function Agenda.today(ctx, d)
  local rows = {}
  local o = d.outbreak()
  if o and d.outbreakTold() then
    rows[#rows + 1] = { icon = "outbreak", title = "Outbreak", map = o.map,
      detail = speciesOf(ctx, o.species) .. " - " .. placeOf(ctx, o.map) }
  end
  weatherRows(rows, ctx, d)
  objectRows(rows, ctx, d)
  shopRows(rows, d)
  return rows
end

-- The map's marks for today.
function Agenda.marks(_, d)
  local out = {}
  local o = d.outbreak()
  if o and d.outbreakTold() then out[#out + 1] = { map = o.map, icon = "outbreak" } end
  for map, kind in pairs(d.weather() or {}) do out[#out + 1] = { map = map, icon = kind } end
  local a = d.alpha()
  if a and not d.alphaGone() then out[#out + 1] = { map = a.map, icon = "alpha" } end
  local w = d.wanderer()
  if w and not d.wandererDone() then out[#out + 1] = { map = w.map, icon = "wanderer" } end
  return out
end

-- The news station's lines.
function Agenda.news(ctx, d)
  local lines = {}
  local o = d.outbreak()
  if o and d.outbreakTold() then
    lines[#lines + 1] = ("%s are out\nin numbers on\v%s!"):format(speciesOf(ctx, o.species), placeOf(ctx, o.map))
  end
  local maps = {}
  for map in pairs(d.weather() or {}) do maps[#maps + 1] = map end
  table.sort(maps)
  for _, map in ipairs(maps) do
    local kind = NEWS[d.weather()[map]] or "Sunshine"
    lines[#lines + 1] = ("%s today on\n%s."):format(kind, placeOf(ctx, map))
  end
  return lines
end

-- `a` = the agenda's exports; `d` = main.lua's readers.
function Agenda.register(a, d)
  if not (a and a.API == 1 and a.add) then return false end
  a.add({ id = Agenda.ID .. ".today", kind = "row", page = "today", order = Agenda.ORDER,
    rows = function(ctx) return Agenda.today(ctx, d) end })
  a.add({ id = Agenda.ID .. ".best", kind = "row", page = "you", order = Agenda.ORDER,
    rows = function()
      local r = d.challengerRecord()
      if not (d.redBeaten() and r) then return nil end
      return { icon = "swords", title = "Challenger best", count = r.best or 0 }
    end })
  a.add({ id = Agenda.ID .. ".marks", kind = "mark", marks = function(ctx) return Agenda.marks(ctx, d) end })
  a.add({ id = Agenda.ID .. ".news", kind = "news", lines = function(ctx) return Agenda.news(ctx, d) end })
  for i, g in ipairs(Agenda.GUIDE) do
    a.add({ id = Agenda.ID .. ".guide" .. i, kind = "guide", order = Agenda.ORDER + i, title = g[1],
      pages = g[2] })
  end
  a.add({ id = Agenda.ID .. ".call_wanderer", kind = "call", lines = Agenda.CALLS.wanderer,
    when = function() return d.wanderer() ~= nil end })
  a.add({ id = Agenda.ID .. ".call_challenger", kind = "call", lines = Agenda.CALLS.challenger,
    when = function() return d.challenger() ~= nil end })
  a.add({ id = Agenda.ID .. ".call_market", kind = "call", lines = Agenda.CALLS.market,
    when = function() return d.marketOpen() and d.market() ~= nil end })
  return true
end

return Agenda
