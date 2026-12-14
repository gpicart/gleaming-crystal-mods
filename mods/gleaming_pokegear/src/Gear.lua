-- The engine's Pokegear (src/ui/gen2/Pokegear.lua) with Gleaming's frame
-- and home (docs/dev/ui-plan.md, gleaming_pokegear PR 1).
--
-- The engine keeps the model: the cards the player owns, the clock, the
-- map cursor, the phone and its calls, the radio's shows.  This patches:
--
--   update         the clock card is the home: left and right move the
--                  dock's cursor over the owned apps, A opens the one under
--                  it, B, START and SELECT close the gear.  B on an app (the
--                  phone's list, not a call or its Call/Delete menu) goes
--                  back home with the cursor on that app.  No icon strip to
--                  page: the gear opens on the home.  Everything else is
--                  the engine's (left and right on an app still turn to the
--                  next card, as in Crystal).
--   drawClock      the home (src/Home.lua) and its bar
--   drawStrip      the bar of the card (src/Apps.lua) over Crystal's icons
--   drawModeArrow  nothing: the bar says where the player is
--   the phone      src/Phone.lua: its list, box, menu and a number's card
--   the map        src/Map.lua: the free cursor and the map's drawing
--   the radio      src/Radio.lua: the dial, station to station
--   other apps     another mod's card added with Gear.addApp (Gleaming
--                  Agenda's): its button on the dock and the bar, right
--                  from the radio turns to it, B goes home, the rest of
--                  its input and its drawing are its own
--
-- With POKEGEAR CRYSTAL every patch hands over to the engine, read each
-- frame.  The Fly map and the wall's town map are the same screen on one
-- card: src/FlyMap.lua draws them, under FLY MAP, whatever POKEGEAR says.
-- If drawing fails, Crystal's Pokegear is back for the rest
-- of the session and the error is logged once.
local base = tostring(...):gsub("Gear$", "")
local Home = require(base .. "Home")
local Apps = require(base .. "Apps")
local Phone = require(base .. "Phone")
local Map = require(base .. "Map")
local Radio = require(base .. "Radio")
local FlyMap = require(base .. "FlyMap")

local Gear = {}

Gear.TAG = "gleaming_pokegear"
-- What the driver reads.
Gear.drawn = { home = 0, bar = 0 }
Gear.Phone = Phone
Gear.Map = Map
Gear.Radio = Radio
Gear.FlyMap = FlyMap
Gear.failed = nil
-- Other mods' apps by card id: { update(gear, input), draw(gear, ctx) }.
Gear.APPS = {}

-- Adds another mod's app (exports.addApp): `def` = { id, name, colour,
-- rows, update, draw, ownsBack (optional: true while the app takes its
-- own B) }.  The mod adds the card to the gear itself.
function Gear.addApp(def)
  if type(def) ~= "table" or type(def.update) ~= "function" or type(def.draw) ~= "function" then return false end
  if not Apps.add(def) then return false end
  Home.addToDock(def.id)
  Gear.APPS[def.id] = { update = def.update, draw = def.draw, ownsBack = def.ownsBack }
  return true
end

-- The owned apps of a gear: { map = true, ... } from its cards.
function Gear.owned(gear)
  local out = {}
  for _, card in ipairs(gear.cards or {}) do out[card.id] = true end
  return out
end

-- The dock's cursor: the app the player came back from, else the first.
function Gear.cursor(gear)
  local owned = Gear.owned(gear)
  local c = gear.gleamingDock
  if not (c and owned[c]) then c = Home.move(owned, nil, 0) end
  gear.gleamingDock = c
  return c, owned
end

function Gear.install(Patch, engine, kit, on, log, artOn, flyOn)
  local Pokegear, Chrome, Clock = engine.Pokegear, engine.Chrome, engine.Clock
  local function active(gear)
    return not Gear.failed and on() and not (gear.fly or gear.townMap)
  end
  local function fail(err)
    if Gear.failed then return end
    Gear.failed = tostring(err)
    if log then log("drawing failed, Crystal's Pokegear for the rest of the session: %s", Gear.failed) end
  end

  -- Game-font text at a pixel position, `ink` on `paper`, at `scale`.
  local ctx = {
    text = function(d)
      local G = love.graphics
      G.push()
      G.translate(d.x, d.y)
      if d.scale and d.scale ~= 1 then G.scale(d.scale, d.scale) end
      Chrome.printThrough(d.text, 0, 0, { d.paper, d.paper, d.paper, d.ink }, false, true)
      G.pop()
    end,
  }
  local function width(text) return kit.SmallFont.width(text) end

  local function goHome(gear)
    local id = gear:card() and gear:card().id
    gear:stopRadio()
    gear.call, gear.phoneSubmenu = nil, nil
    if gear:switchCard("clock") then
      if id and id ~= "clock" then gear.gleamingDock = id end
      return true
    end
    if gear.onClose then gear.onClose() end
    return false
  end
  Gear.goHome = goHome

  -- The home's buttons: the dock's cursor, A opens, B/START/SELECT close.
  local function homeButtons(self, input)
    -- Back home from an app by the engine's own paging (left on the map):
    -- the cursor on that app.
    if self.gleamingLast then
      self.gleamingDock, self.gleamingLast = self.gleamingLast, nil
    end
    self.iconTimer = ((self.iconTimer or 0) + 1) % 32
    if input:wasPressed("b") or input:wasPressed("start") or input:wasPressed("select") then
      if self.onClose then self.onClose() end
      return
    end
    local cursor, owned = Gear.cursor(self)
    local delta = (input:wasPressed("left") and -1) or (input:wasPressed("right") and 1) or 0
    if delta ~= 0 then
      self.gleamingDock = Home.move(owned, cursor, delta)
    elseif input:wasPressed("a") and cursor then
      self:switchCard(cursor)
    end
  end

  -- An app's B, answered here or nil: on a number's card it goes back to
  -- the list (the engine's phone would close the gear); elsewhere home,
  -- unless the phone is in a call or its menu, or the app says it takes
  -- its own B (they take their own B).
  -- The question comes first, since asking about B eats the press.
  local function appBack(self, id, input)
    local phone = id == "phone"
    if phone and (self.call or self.phoneSubmenu) then return nil end
    -- An app that takes its own B for now (ownsBack(gear) true).
    local app = Gear.APPS[id]
    if app and type(app.ownsBack) == "function" and app.ownsBack(self) then return nil end
    if not input:wasPressed("b") then return nil end
    if phone and self.gleamingInfo then
      self.gleamingInfo = nil
      return true
    end
    goHome(self)
    self.gleamingLast = nil
    return true
  end

  -- The radio card (src/Radio.lua): its update wrap goes in first, so the
  -- home's and B's (below) run before it.
  Radio.install(Patch, engine, kit, active, fail, ctx)

  Patch.wrap(Pokegear, "update", Gear.TAG, function(update, self, dt, ...)
    if not active(self) then return update(self, dt, ...) end
    local input = self.game and self.game.input
    self.mode = "card"
    local card = self:card()
    local id = card and card.id
    if id ~= "clock" and id then self.gleamingLast = id end
    if not input then return update(self, dt, ...) end
    if id == "clock" then return homeButtons(self, input) end
    if appBack(self, id, input) then return end
    local app = Gear.APPS[id]
    if app then return app.update(self, input) end
    -- Right from the radio, the last of Crystal's cards: the next app.
    if id == "radio" and next(Gear.APPS) and input:wasPressed("right") then
      for _, other in ipairs(Apps.ORDER) do
        if Gear.APPS[other] and self:switchCard(other) then return end
      end
    end
    return update(self, dt, ...)
  end)

  Patch.wrap(Pokegear, "drawClock", Gear.TAG, function(drawClock, self, ...)
    if not active(self) then return drawClock(self, ...) end
    local card = self:card()
    local app = card and Gear.APPS[card.id]
    if app then
      -- Another mod's card: the bar's left part here, the rest its own.
      local ok, err = pcall(function()
        kit.Draw.list(Apps.bar({}, card.id, nil, width), ctx)
        app.draw(self, ctx)
      end)
      if not ok then
        fail(err)
        return drawClock(self, ...)
      end
      return
    end
    local ok, err = pcall(function()
      local hour, minute, weekday = self:clockParts()
      local data = self.game and self.game.data
      local cursor, owned = Gear.cursor(self)
      local v = Home.view({ hour = hour, minute = minute, weekday = Clock.weekdayName(weekday, data) },
        owned, cursor)
      self.gleamingView = v
      local list = Home.list(v, kit, Apps.button)
      Apps.bar(list, "clock", v.weekday, width)
      kit.Draw.list(list, ctx)
      Gear.drawn.home = Gear.drawn.home + 1
    end)
    if not ok then
      fail(err)
      return drawClock(self, ...)
    end
  end)

  Patch.wrap(Pokegear, "drawStrip", Gear.TAG, function(drawStrip, self, ...)
    if not active(self) then return drawStrip(self, ...) end
    local card = self:card()
    local ok, err = pcall(function()
      kit.Draw.list(Apps.bar({}, card and card.id or "clock", nil, width), ctx)
      Gear.drawn.bar = Gear.drawn.bar + 1
    end)
    if not ok then
      fail(err)
      return drawStrip(self, ...)
    end
  end)

  Patch.wrap(Pokegear, "drawModeArrow", Gear.TAG, function(drawModeArrow, self, ...)
    if not active(self) then return drawModeArrow(self, ...) end
  end)

  -- The phone card (src/Phone.lua).
  Phone.install(Patch, engine, kit, active, fail)
  -- The map card (src/Map.lua).
  Map.install(Patch, engine, kit, active, fail, ctx, artOn or function() return true end)
  -- Fly and the wall's town map (src/FlyMap.lua): its own switch and
  -- fallback, outside the gear's.
  FlyMap.install(Patch, engine, kit, Map, flyOn or function() return true end, log, ctx)
  return true
end

return Gear
