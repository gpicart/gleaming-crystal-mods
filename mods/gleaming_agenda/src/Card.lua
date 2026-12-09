-- The AGENDA card in the Pokegear (docs/dev/events-plan.md, gleaming_agenda
-- PR 2): a fifth card after the radio in Crystal's Pokegear, an app of the
-- dock with Gleaming Pokegear.
--
--   Card.state(gear)              the card's page, cursor and scroll, kept
--                                 on the gear while it is open
--   Card.move(state, rows, d)     the cursor `d` rows on, the scroll kept
--                                 round it
--   Card.input(state, input, n)   what a press does: "left" (to the card
--                                 before), "back", or nil (handled here)
--   Card.head(page, ctx, rows)    the head's two texts
--   Card.install(Patch, engine, kit, deps)
--                                 the patches: the card in the gear's list,
--                                 its input and drawing; with Gleaming
--                                 Pokegear, the app
--
-- Pages: Today and You (Week comes in pull request 3).  Up and down move
-- the cursor; left and right turn the page, left from Today to the card
-- before (the radio).  B is the gear's: back to Crystal's icon strip, or
-- home with Gleaming Pokegear.
local base = tostring(...):gsub("Card$", "")
local View = require(base .. "View")
local Icons = require(base .. "Icons")
local Day = require(base .. "Day")

local Card = {}

Card.TAG = "gleaming_agenda"
Card.ID = "agenda"
Card.NAME = "Agenda"
-- After the radio's icon in Crystal's strip (its columns 8 and 9).
Card.ICON_X = 8
-- What the driver reads.
Card.drawn = { card = 0, strip = 0 }
Card.failed = nil

function Card.state(gear)
  gear.gleamingAgenda = gear.gleamingAgenda or { page = "today", cursor = 1, top = 1 }
  return gear.gleamingAgenda
end

function Card.move(state, n, d)
  if n <= 0 then
    state.cursor, state.top = 1, 1
    return state
  end
  state.cursor = math.max(1, math.min(n, (state.cursor or 1) + (d or 0)))
  local top = state.top or 1
  if state.cursor < top then top = state.cursor end
  if state.cursor > top + View.ROWS - 1 then top = state.cursor - View.ROWS + 1 end
  state.top = math.max(1, math.min(top, math.max(1, n - View.ROWS + 1)))
  return state
end

local function turn(state, page)
  state.page, state.cursor, state.top = page, 1, 1
end

-- `n` the page's rows.  `input:wasPressed(button)` consumes the press, so
-- each button is asked once.
function Card.input(state, input, n)
  if input:wasPressed("b") then return "back" end
  if input:wasPressed("left") then
    if state.page == "you" then turn(state, "today") return nil end
    return "left"
  end
  if input:wasPressed("right") then
    if state.page == "today" then turn(state, "you") end
    return nil
  end
  if input:wasPressed("up") then Card.move(state, n, -1)
  elseif input:wasPressed("down") then Card.move(state, n, 1) end
  return nil
end

-- "2:05 PM", Crystal's twelve hours.
function Card.time(hour, minute)
  local h = hour % 12
  if h == 0 then h = 12 end
  return ("%d:%02d %s"):format(h, minute, hour < 12 and "AM" or "PM")
end

function Card.head(page, ctx, rows)
  local left = ("%s %s"):format(Day.WEEKDAY_NAME[ctx.weekday] or "", Card.time(ctx.hour or 0, ctx.minute or 0))
  if page == "you" then
    local left_ = 0
    for _, r in ipairs(rows) do if not r.done then left_ = left_ + 1 end end
    return { left = left, right = left_ == 0 and "All done" or (left_ .. " to do") }
  end
  local lucky = tonumber(ctx.save and ctx.save.luckyNumber)
  return { left = left, right = lucky and ("Lucky No.%05d"):format(lucky % 100000) or nil }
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

  local function rowsOf(state)
    return deps.rows(state.page) or {}
  end

  local function update(gear, input)
    local state = Card.state(gear)
    local rows = rowsOf(state)
    Card.move(state, #rows, 0)
    local what = Card.input(state, input, #rows)
    if what == "left" then
      gear:switchCard("radio", "phone", "map", "clock")
    elseif what == "back" then
      if asApp() and deps.pokegear.goHome then return deps.pokegear.goHome(gear) end
      gear.mode = "strip"
    end
  end

  -- `crystal`: on Crystal's Pokegear, under its icon strip.
  local function draw(gear, ctx, crystal)
    local state = Card.state(gear)
    local rows = rowsOf(state)
    Card.move(state, #rows, 0)
    local v = { page = state.page, rows = rows, cursor = state.cursor, top = state.top,
      head = Card.head(state.page, deps.context(), rows) }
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

  -- With Gleaming Pokegear: an app of the dock.
  if deps.pokegear and deps.pokegear.addApp then
    deps.pokegear.addApp({ id = Card.ID, name = Card.NAME, colour = Icons.APP.colour, rows = Icons.APP.rows,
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
