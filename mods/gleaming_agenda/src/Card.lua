-- The AGENDA card in the Pokegear (docs/dev/events-plan.md, gleaming_agenda
-- PR 2): a fifth card after the radio in Crystal's Pokegear, an app of the
-- dock with Gleaming Pokegear.
--
--   Card.state(gear)              the card's page, cursor and scroll, kept
--                                 on the gear while it is open
--   Card.move(state, rows, d)     the cursor `d` rows on, the scroll kept
--                                 round it
--   Card.input(state, input, n)   what a press does: "left" (to the card
--                                 before), "back", "filter" (SELECT on
--                                 Today or You), "open" (A: the row's
--                                 place on the map), or nil (handled here)
--   Card.landmarks(gear, data)    the map's landmarks: { byIndex, where
--                                 (map id -> index), regionOf(index) }
--   Card.head(page, ctx, rows, todo)
--                                 the head's two texts
--   Card.when(today, weekday)     "Today", "Tomorrow", "In 3 days"
--   Card.weekRows(lines, detail)
--                                 the registry's week lines as rows
--   Card.install(Patch, engine, kit, deps)
--                                 the patches: the card in the gear's list,
--                                 its input and drawing; with Gleaming
--                                 Pokegear, the app
--
-- Pages: Today, You, Week and Guide.  Up and down move the cursor; left
-- and right turn the page, left from Today to the card before (the radio).
-- On Week left and right pick the day, Monday to Sunday; left from Monday
-- is You, right from Sunday the GUIDE.  On the GUIDE A opens an entry:
-- right or A turn its screens (A on the last closes it), left goes back a
-- screen, B closes it.
-- A on a row with a place in the player's region opens the map card on it.
-- SELECT on Today or You switches ALL and TO DO (done rows hidden), kept
-- in the mod's save.  B is the gear's: back to Crystal's icon strip, or
-- home with Gleaming Pokegear.
local base = tostring(...):gsub("Card$", "")
local View = require(base .. "View")
local Icons = require(base .. "Icons")
local Day = require(base .. "Day")
local MapMarks = require(base .. "MapMarks")
local Guide = require(base .. "Guide")

local Card = {}

Card.TAG = "gleaming_agenda"
Card.ID = "agenda"
Card.NAME = "Agenda"
-- After the radio's icon in Crystal's strip (its columns 8 and 9).
Card.ICON_X = 8
-- What the driver reads.
Card.drawn = { card = 0, strip = 0 }
Card.failed = nil
-- The gear's updates, counted (A on a row needs the update before it to
-- have seen A up).
Card.tick = 0
-- Logic steps, counted by main.lua's input.step hook (nil without it).
Card.steps = nil

function Card.state(gear)
  gear.gleamingAgenda = gear.gleamingAgenda or { page = "today", cursor = 1, top = 1 }
  return gear.gleamingAgenda
end

function Card.move(state, n, d)
  if n <= 0 then
    state.cursor, state.top = 1, 1
    return state
  end
  local rows = View.shown(state.page)
  state.cursor = math.max(1, math.min(n, (state.cursor or 1) + (d or 0)))
  local top = state.top or 1
  if state.cursor < top then top = state.cursor end
  if state.cursor > top + rows - 1 then top = state.cursor - rows + 1 end
  state.top = math.max(1, math.min(top, math.max(1, n - rows + 1)))
  return state
end

local function turn(state, page)
  state.page, state.cursor, state.top = page, 1, 1
end

-- The Week page's day `d` on in View.WEEK_ORDER; nil past either end.
local function stepDay(weekday, d)
  for i, wd in ipairs(View.WEEK_ORDER) do
    if wd == weekday then return View.WEEK_ORDER[i + d] end
  end
  return View.WEEK_ORDER[1]
end

-- `n` the page's rows, `today` the weekday (for Week's first day).
-- `input:wasPressed(button)` consumes the press, so each button is asked
-- once.
function Card.input(state, input, n, today)
  if input:wasPressed("b") then return "back" end
  if input:wasPressed("left") then
    if state.page == "week" then
      local day = stepDay(state.day or today or 1, -1)
      if day then state.day, state.cursor, state.top = day, 1, 1 else turn(state, "you") end
      return nil
    end
    if state.page == "you" then turn(state, "today") return nil end
    if state.page == "guide" then
      turn(state, "week")
      state.day = View.WEEK_ORDER[#View.WEEK_ORDER]
      return nil
    end
    return "left"
  end
  if input:wasPressed("right") then
    if state.page == "today" then turn(state, "you")
    elseif state.page == "you" then
      turn(state, "week")
      state.day = today or 1
    else
      if state.page == "guide" then return nil end
      local day = stepDay(state.day or today or 1, 1)
      if day then state.day, state.cursor, state.top = day, 1, 1 else turn(state, "guide") end
    end
    return nil
  end
  if input:wasPressed("select") then
    return (state.page == "today" or state.page == "you") and "filter" or nil
  end
  if input:wasPressed("a") then return "open" end
  if input:wasPressed("up") then Card.move(state, n, -1)
  elseif input:wasPressed("down") then Card.move(state, n, 1) end
  return nil
end

-- An open GUIDE entry: `screens` its count.  Answers "closed" when it
-- closes.
function Card.readInput(state, input, screens)
  if input:wasPressed("b") then state.reading = nil return "closed" end
  local at = state.screen or 1
  if input:wasPressed("left") then state.screen = math.max(1, at - 1) return nil end
  if input:wasPressed("right") then state.screen = math.min(screens, at + 1) return nil end
  if input:wasPressed("a") then
    if at >= screens then state.reading = nil return "closed" end
    state.screen = at + 1
  end
  return nil
end

-- From `today` to `weekday` in the week ahead.
function Card.when(today, weekday)
  local n = (weekday - today) % 7
  if n == 0 then return "Today" end
  if n == 1 then return "Tomorrow" end
  return ("In %d days"):format(n)
end

-- The registry's week lines (reg:week) as rows: the place and the period
-- under the title, or the line's note.  `detail(map, where, period)`.
function Card.weekRows(lines, detail)
  local out = {}
  for _, l in ipairs(lines or {}) do
    out[#out + 1] = { icon = l.icon, title = l.title, detail = l.note or detail(l.map, l.where, l.period),
      map = l.map }
  end
  return out
end

-- "2:05 PM", Crystal's twelve hours.
function Card.time(hour, minute)
  local h = hour % 12
  if h == 0 then h = 12 end
  return ("%d:%02d %s"):format(h, minute, hour < 12 and "AM" or "PM")
end

-- `todo`: the TO DO filter is on (the right text in green; on Today it
-- says so in place of the Lucky Number, a row of the page anyway).
function Card.head(page, ctx, rows, todo)
  local left = ("%s %s"):format(Day.WEEKDAY_NAME[ctx.weekday] or "", Card.time(ctx.hour or 0, ctx.minute or 0))
  if page == "you" then
    local left_ = 0
    for _, r in ipairs(rows) do if not r.done then left_ = left_ + 1 end end
    return { left = left, right = left_ == 0 and "All done" or (left_ .. " to do"), todo = todo or nil }
  end
  if todo then return { left = left, right = "To do only", todo = true } end
  local lucky = tonumber(ctx.save and ctx.save.luckyNumber)
  return { left = left, right = lucky and ("Lucky No.%05d"):format(lucky % 100000) or nil }
end

-- The landmarks as the map card sees them.  A map's `landmark` is its
-- index in the landmarks' order, whose record has the screen x and y.
function Card.landmarks(gear, data)
  local records = gear.landmarks and gear.landmarks.landmarks
  local order = gear.landmarks and gear.landmarks.order
  if type(records) ~= "table" then return nil end
  local cache = gear.gleamingAgendaMarks
  if cache and cache.records == records then return cache end
  local byIndex = {}
  for _, e in pairs(records) do
    if type(e) == "table" and e.index then byIndex[e.index] = e end
  end
  local maps = data and data.gen2Maps
  maps = maps and (maps.maps or maps) or {}
  local where = setmetatable({}, { __index = function(t, map)
    local def = maps[map]
    local lm = def and def.landmark
    local id = type(lm) == "number" and type(order) == "table" and order[lm + 1]
    local e = id and records[id]
    local index = e and e.index or false
    rawset(t, map, index)
    return index
  end })
  local okP, pallet = pcall(gear.landmarkIndex, gear, "PALLET_TOWN")
  local okF, fast = pcall(gear.landmarkIndex, gear, "FAST_SHIP")
  local function regionOf(index)
    if okF and index == fast then return "johto" end
    if okP and index >= pallet then return "kanto" end
    return "johto"
  end
  cache = { records = records, byIndex = byIndex, where = where, regionOf = regionOf }
  gear.gleamingAgendaMarks = cache
  return cache
end

function Card.install(Patch, engine, kit, deps)
  local Pokegear, Chrome = engine.Pokegear, engine.Chrome
  local function fail(err)
    if Card.failed then return end
    Card.failed = tostring(err)
    if deps.log then deps.log("the AGENDA card failed, left out for the session: " .. Card.failed) end
  end
  local function on() return not Card.failed and deps.on() end
  -- With Gleaming Pokegear drawing apps, the card is its app.
  local function asApp() return deps.pokegear and deps.pokegear.appsOn and deps.pokegear.appsOn() end
  local function isAgenda(gear)
    local card = gear:card()
    return card and card.id == Card.ID and not (gear.fly or gear.townMap)
  end

  local textCtx = {
    -- Chrome prints at tile cells: move to the pixel first.
    text = function(d)
      local G = love.graphics
      G.push()
      G.translate(d.x, d.y)
      Chrome.printThrough(d.text, 0, 0, { d.paper, d.paper, d.paper, d.ink }, false, true)
      G.pop()
    end,
  }

  local function todo() return deps.filter and deps.filter() == "todo" end
  local function rowsOf(state, ctx)
    if state.page == "guide" then return Guide.rows(deps.guide and deps.guide() or {}) end
    if state.page == "week" then
      state.day = state.day or ctx.weekday or 1
      return Card.weekRows(deps.week(state.day) or {}, deps.detail)
    end
    local rows = deps.rows(state.page) or {}
    if not todo() then return rows end
    local out = {}
    for _, r in ipairs(rows) do if not r.done then out[#out + 1] = r end end
    return out
  end

  local function screensOf(row)
    return Guide.screens(row and row.entry and row.entry.pages, View.READ_W, kit.SmallFont.width, View.readLines())
  end

  -- A on a row: a GUIDE entry opens; a row with a place in the player's
  -- region opens the map card on it.
  local function openRow(gear, state, rows)
    local row = rows[state.cursor]
    if state.page == "guide" then
      if row then state.reading, state.screen = state.cursor, 1 end
      return
    end
    local lm = row and row.map and Card.landmarks(gear, gear.game and gear.game.data)
    local index = lm and lm.where[row.map]
    if index and lm.regionOf(index) == gear:region() and gear:switchCard("map") then
      gear.mapCursor = index
      Card.opened = row.map
    end
  end

  local function update(gear, input)
    local state = Card.state(gear)
    local ctx = deps.context()
    local rows = rowsOf(state, ctx)
    Card.move(state, #rows, 0)
    if state.page == "guide" and state.reading then
      local row = rows[state.reading]
      if not row then state.reading = nil return end
      if not input:wasPressed("a") then state.upStep = Card.steps or Card.tick end
      Card.readInput(state, input, #screensOf(row))
      return
    end
    local what = Card.input(state, input, #rows, ctx.weekday)
    -- A opens only once the card has just seen A up: the press that opened
    -- the card (Crystal's strip, the dock) is still down for that frame's
    -- other updates.
    -- Counted in logic steps (Card.steps, the input.step hook; else the
    -- update wrap's calls): armed when the card was open on the step before
    -- and saw A up on an earlier step.
    local step = Card.steps or Card.tick
    local open = state.seenStep ~= nil and state.seenStep >= step - 1
    local armed = open and state.upStep ~= nil and state.upStep < step
    if not input:wasPressed("a") then state.upStep = step end
    state.seenStep = step
    if what == "open" and armed then
      openRow(gear, state, rows)
    elseif what == "filter" then
      if deps.setFilter then deps.setFilter(todo() and "all" or "todo") end
      Card.move(state, #rowsOf(state, ctx), -1000)
    elseif what == "left" then
      gear:switchCard("radio", "phone", "map", "clock")
    elseif what == "back" then
      if asApp() and deps.pokegear.goHome then return deps.pokegear.goHome(gear) end
      gear.mode = "strip"
    end
  end

  -- `crystal`: on Crystal's Pokegear, under its icon strip.
  local function draw(gear, ctx, crystal)
    local state = Card.state(gear)
    local c = deps.context()
    local rows = rowsOf(state, c)
    Card.move(state, #rows, 0)
    local v = { page = state.page, rows = rows, cursor = state.cursor, top = state.top, todo = todo() }
    if state.page == "guide" then
      local row = state.reading and rows[state.reading]
      if row then
        local screens = screensOf(row)
        local at = math.min(state.screen or 1, #screens)
        v.read = { lines = screens[at], more = at < #screens, before = at > 1 }
        v.head = { left = row.title, right = #screens > 1 and ("%d/%d"):format(at, #screens) or nil }
      else
        v.head = { left = "Guide", right = #rows == 1 and "1 entry" or (#rows .. " entries") }
      end
    elseif state.page == "week" then
      local dots = {}
      for wd = 0, 6 do dots[wd] = #(deps.week(wd) or {}) end
      v.week = { today = c.weekday, chosen = state.day, dots = dots }
      v.day = { name = Day.WEEKDAY_NAME[state.day] or "", when = Card.when(c.weekday or 0, state.day) }
    else
      local all = state.page == "you" and todo() and deps.rows("you") or rows
      v.head = Card.head(state.page, c, all, todo())
    end
    local list = {}
    if crystal then gear:drawStrip() end
    for _, e in ipairs(View.screen(v, kit, crystal and View.CRYSTAL or View.GLEAMING)) do list[#list + 1] = e end
    kit.Draw.list(list, ctx)
    Card.drawn.card = Card.drawn.card + 1
    Card.last = v
  end

  -- The card in the gear's list, after the radio.
  Patch.wrap(Pokegear, "visibleCards", Card.TAG, function(visibleCards, self, ...)
    local cards = visibleCards(self, ...)
    if on() and type(cards) == "table" then
      cards[#cards + 1] = { id = Card.ID, icon = 0, iconX = Card.ICON_X, agenda = true }
    end
    return cards
  end)

  Patch.wrap(Pokegear, "update", Card.TAG, function(original, self, dt, ...)
    Card.tick = Card.tick + 1
    if not on() or asApp() or self.fly or self.townMap then return original(self, dt, ...) end
    local input = self.game and self.game.input
    if not input then return original(self, dt, ...) end
    if isAgenda(self) and self.mode == "card" then
      local ok, err = pcall(update, self, input)
      if not ok then fail(err) end
      return
    end
    -- Right from the radio's card: the AGENDA.
    local card = self:card()
    if self.mode == "card" and card and card.id == "radio" and input:wasPressed("right") then
      self:stopRadio()
      if self:switchCard(Card.ID) then return end
    end
    return original(self, dt, ...)
  end)

  -- The engine draws any card it does not know as the clock.
  Patch.wrap(Pokegear, "drawClock", Card.TAG, function(drawClock, self, ...)
    if not (on() and isAgenda(self)) or asApp() then return drawClock(self, ...) end
    local ok, err = pcall(draw, self, textCtx, true)
    if not ok then
      fail(err)
      return drawClock(self, ...)
    end
  end)

  -- Crystal's strip: the four icons as Crystal draws them, then the
  -- AGENDA's calendar after the radio's.
  Patch.wrap(Pokegear, "drawStrip", Card.TAG, function(drawStrip, self, ...)
    if not on() or asApp() then return drawStrip(self, ...) end
    local cards = self.cards
    local mine
    local kept = {}
    for _, c in ipairs(cards or {}) do
      if c.id == Card.ID then mine = c else kept[#kept + 1] = c end
    end
    if not mine then return drawStrip(self, ...) end
    self.cards = kept
    local ok, err = pcall(drawStrip, self, ...)
    self.cards = cards
    if not ok then error(err, 0) end
    local ok2, err2 = pcall(function()
      kit.Draw.list({ { glyph = Card.STRIP_ICON, x = Card.ICON_X * 8, y = 0, colour = Card.STRIP_INK,
        inks = Card.STRIP_INKS } })
      Card.drawn.strip = Card.drawn.strip + 1
    end)
    if not ok2 then fail(err2) end
  end)

  -- The day's marks on the map card, under the player's icon (the map card
  -- draws it after the map, in Crystal's and in Gleaming Pokegear's).
  Card.drawn.marks = 0
  Patch.wrap(Pokegear, "drawPlayerIcon", Card.TAG, function(drawPlayerIcon, self, ...)
    local card = self.card and self:card()
    if on() and card and card.id == "map" and not (self.fly or self.townMap) then
      local ok, err = pcall(function()
        local lm = Card.landmarks(self, self.game and self.game.data)
        if not lm then return end
        local list = MapMarks.collect(deps.rows("today"), deps.marks and deps.marks() or {})
        local placed = MapMarks.place(list, lm.where, lm.byIndex, lm.regionOf, self:region())
        local out = {}
        for _, m in ipairs(placed) do MapMarks.add(out, m.icon, m.x, m.y) end
        if #out > 0 then kit.Draw.list(out) end
        Card.marks = placed
        Card.drawn.marks = Card.drawn.marks + 1
      end)
      if not ok then fail(err) end
    end
    return drawPlayerIcon(self, ...)
  end)

  -- With Gleaming Pokegear: an app of the dock.
  if deps.pokegear and deps.pokegear.addApp then
    deps.pokegear.addApp({ id = Card.ID, name = Card.NAME, colour = Icons.APP.colour, rows = Icons.APP.rows,
      -- An open GUIDE entry takes B (it closes the entry, not the app).
      ownsBack = function(gear) return Card.state(gear).reading ~= nil end,
      update = function(gear, input)
        local ok, err = pcall(update, gear, input)
        if not ok then fail(err) end
      end,
      draw = function(gear, ctx) draw(gear, ctx, false) end })
  end
  return true
end

-- Crystal's strip icon: a calendar in the strip's four colours ('#' black,
-- '+' brown, '.' orange, ' ' pale), Gleaming Crystal's
-- (gpicart/gleaming-crystal, cart/runtime/ui/Agenda.lua).
Card.STRIP_ICON = {
  "................",
  ".              .",
  ". ............+.",
  ". ...#....#...+.",
  ". .##########.+.",
  ". .#        #.+.",
  ". .##########.+.",
  ". .#        #.+.",
  ". .# + + + +#.+.",
  ". .#        #.+.",
  ". .# + + ## #.+.",
  ". .#     ## #.+.",
  ". .##########.+.",
  ". ............+.",
  ". +++++++++++++.",
  "................",
}
Card.STRIP_INK = { 0, 0, 0 }
-- The strip's own four colours on Crystal's Pokegear palette.
Card.STRIP_INKS = { [" "] = { 230, 255, 165 }, ["."] = { 255, 123, 0 }, ["+"] = { 123, 58, 0 } }

return Card
