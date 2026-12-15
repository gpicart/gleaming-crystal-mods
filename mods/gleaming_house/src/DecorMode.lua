-- The decorating mode (docs/dev/house-plan.md, "What the player sees" 4;
-- pull request 4), as Gleaming's: a screen over the room, opened from the
-- table's DECORATE and the PC's DECORATION row.
--
--   * a cursor the size of a cell moves over the room with the pad (the
--     camera follows it); the cell under it is tinted free (green), taken
--     (yellow) or not for pieces (red); the line at the bottom names it;
--   * A on a free cell: the categories that have something to set up,
--     then that category's pieces; the one chosen goes on the cursor, or
--     a line says why it can't ("That goes on / the wall.");
--   * A on a piece: MOVE (it follows the cursor, A drops it, B leaves it
--     where it was), PUT AWAY, CANCEL; on the bed: MOVE, COVER (the beds
--     owned), CANCEL;
--   * SELECT puts everything away after a yes/no; B leaves.
--
-- The model is src/Decor.lua's; this file is the input and the drawing.
-- `press(key)` is the whole input, so the unit test drives it without a
-- window.  env: layout, reg, name(key), available(category) -> keys,
-- covers() -> deco ids, player ({ x, y }), changed(what, key), sfx(name),
-- onClose(changed).
local base = (...):gsub("DecorMode$", "")
local Decor = require(base .. "Decor")
local DecorPieces = require(base .. "DecorPieces")

local Mode = {}
Mode.__index = Mode
Mode.isOpaque = false

Mode.TEXT = {
  nothing = "There's nothing\nto set up.",
  setUp = "Set up the\n%s.",
  putAway = "Put away the\n%s.",
  moved = "Moved the\n%s.",
  cover = "The bed now has\nthe %s.",
  clearAsk = "Put everything\naway?",
  cleared = "Everything was\nput away.",
  empty = "There's nothing\nto put away.",
  bed = "The bed stays.\nMove it instead.",
  riders = "Take off what's\non it first.",
}
-- Why a piece won't go on the cursor (Decor.fits' answers).
Mode.WHY = {
  floor = "That goes on\nthe floor.",
  wall = "That goes on\nthe wall.",
  taken = "Something's\nalready there.",
  out = "There's no room\nfor it there.",
  blocked = "That would block\nthe way.",
  player = "You're standing\nthere.",
}
Mode.ACTIONS = { setup = "SET UP", move = "MOVE", away = "PUT AWAY", cover = "COVER", cancel = "CANCEL" }
Mode.FREE, Mode.FIXED = "FREE", "THE HOUSE'S"
Mode.TINTS = {
  free = { 0.25, 0.85, 0.35, 0.45 },
  taken = { 0.95, 0.80, 0.20, 0.45 },
  no = { 0.90, 0.25, 0.20, 0.45 },
}
Mode.VISIBLE = 6
-- Frames a held direction waits before it repeats, then between steps.
Mode.REPEAT_FIRST, Mode.REPEAT_NEXT = 16, 5

function Mode.new(game, env)
  local self = setmetatable({}, Mode)
  self.game = game
  self.env = env
  local p = env.player or { 4, 6 }
  self.x, self.y = p[1], math.max(1, p[2] - 1)
  if self:isPlayer(self.x, self.y) then self.y = math.min(Decor.H - 1, self.y + 2) end
  self.changed = false
  self.menu = nil     -- { labels, index, scroll, onPick(i), onCancel() }
  self.message = nil  -- text; A or B dismisses
  self.ask = nil      -- { text, index, onAnswer(yes) }
  self.moving = nil   -- { index }
  self.held, self.heldFor = nil, 0
  self.screenId = "GleamingHouseDecor"
  return self
end

function Mode:isPlayer(x, y)
  local p = self.env.player
  return p ~= nil and p[1] == x and p[2] == y
end

function Mode:sfx(name) if self.env.sfx then self.env.sfx(name) end end

function Mode:name(key) return self.env.name(key) end

-- ------------------------------------------------------------ the model

-- Whether `key` fits with the cursor on (x, y); the player's own cell is
-- never covered.  Answers ok, why, and the piece's (x, y).
function Mode:fits(key, skip)
  local env = self.env
  local tx, ty = Decor.target(env.reg, key, self.x, self.y)
  local ok, why = Decor.fits(env.layout, env.reg, key, tx, ty, skip)
  if ok and env.player then
    local trial = { pieces = {}, cover = env.layout.cover }
    for i, p in ipairs(env.layout.pieces) do if i ~= skip then trial.pieces[#trial.pieces + 1] = p end end
    trial.pieces[#trial.pieces + 1] = { key = key, x = tx, y = ty }
    local solid = Decor.solid(trial, env.reg)
    if solid[env.player[1] .. "," .. env.player[2]] then return false, "player" end
  end
  return ok, why, tx, ty
end

function Mode:change(what, key)
  self.changed = true
  if self.env.changed then self.env.changed(what, key) end
end

-- What the cursor is on: "piece" (and its index), "fixed", "free".
function Mode:under()
  local env = self.env
  local i = Decor.at(env.layout, env.reg, self.x, self.y)
  if i then return "piece", i end
  -- A free cell of the room's table: a doll may go there.
  if Decor.surfaces(env.layout, env.reg)[self.x .. "," .. self.y] then return "free" end
  local fixed = Decor.FIXED[math.floor(self.x / 2) .. "," .. math.floor(self.y / 2)]
  if fixed then return "fixed" end
  return "free"
end

function Mode:tint()
  if self.moving then
    local p = self.env.layout.pieces[self.moving.index]
    return self:fits(p.key, self.moving.index) and "free" or "no"
  end
  local what = self:under()
  if what == "piece" then return "taken" end
  if what == "fixed" then return "no" end
  return "free"
end

-- The line at the bottom.
function Mode:status()
  if self.moving then
    return self:name(self.env.layout.pieces[self.moving.index].key)
  end
  local what, i = self:under()
  if what == "piece" then return self:name(self.env.layout.pieces[i].key) end
  if what == "fixed" then return Mode.FIXED end
  return Mode.FREE
end

-- ------------------------------------------------------------ menus

function Mode:say(text) self.message = text end

function Mode:openMenu(labels, onPick, onCancel)
  self.menu = { labels = labels, index = 1, scroll = 0, onPick = onPick, onCancel = onCancel }
end

-- The categories with something to set up, then that category's pieces.
function Mode:setUpMenu()
  local env = self.env
  local cats, keys = {}, {}
  for _, c in ipairs(DecorPieces.CATEGORIES) do
    if c.id ~= "bed" then
      local list = env.available(c.id)
      if #list > 0 then
        cats[#cats + 1] = c
        keys[#cats] = list
      end
    end
  end
  if #cats == 0 then return self:say(Mode.TEXT.nothing) end
  local labels = {}
  for i, c in ipairs(cats) do labels[i] = c.label end
  labels[#labels + 1] = Mode.ACTIONS.cancel
  self:openMenu(labels, function(i)
    local list = keys[i]
    if not list then self.menu = nil return end
    local names = {}
    for n, key in ipairs(list) do names[n] = self:name(key) end
    names[#names + 1] = Mode.ACTIONS.cancel
    self:openMenu(names, function(n)
      local key = list[n]
      self.menu = nil
      if key then self:setUp(key) end
    end, function() self:setUpMenu() end)
  end, function() self.menu = nil end)
end

function Mode:setUp(key)
  local ok, why, tx, ty = self:fits(key)
  if not ok then
    self:sfx("Sfx_Wrong")
    return self:say(Mode.WHY[why] or Mode.WHY.taken)
  end
  Decor.place(self.env.layout, key, tx, ty)
  self:change("setup", key)
  self:say(Mode.TEXT.setUp:format(self:name(key)))
end

function Mode:pieceMenu(index)
  local p = self.env.layout.pieces[index]
  local A = Mode.ACTIONS
  if p.key == "bed" then
    local covers = self.env.covers()
    local labels = { A.move }
    if #covers > 1 then labels[#labels + 1] = A.cover end
    labels[#labels + 1] = A.cancel
    return self:openMenu(labels, function(i)
      self.menu = nil
      if labels[i] == A.move then self.moving = { index = index }
      elseif labels[i] == A.cover then self:coverMenu(covers) end
    end, function() self.menu = nil end)
  end
  -- On a table's free top (or a rug), a doll may still go: SET UP first.
  local env = self.env
  local here = self.x .. "," .. self.y
  local onTop = Decor.surfaces(env.layout, env.reg)[here] == index
    or (Decor.kind(env.reg, p.key) == "rug" and not Decor.solid(env.layout, env.reg)[here])
  local items = {}
  if onTop and Decor.at(env.layout, env.reg, self.x, self.y) == index then items[#items + 1] = "setup" end
  items[#items + 1] = "move"
  items[#items + 1] = "away"
  items[#items + 1] = "cancel"
  local labels = {}
  for n, a in ipairs(items) do labels[n] = A[a] end
  self:openMenu(labels, function(i)
    self.menu = nil
    local a = items[i]
    if a == "setup" then
      return self:setUpMenu()
    elseif a == "move" then
      -- A table with something on it is not carried along.
      if #Decor.riders(env.layout, env.reg, index) > 0 then
        self:sfx("Sfx_Wrong")
        return self:say(Mode.TEXT.riders)
      end
      self.moving = { index = index }
    elseif a == "away" then
      -- What stands on it goes away with it (still owned).
      local key = Decor.putAway(env.layout, env.reg, index)
      if key then
        self:change("away", key)
        self:say(Mode.TEXT.putAway:format(self:name(key)))
      end
    end
  end, function() self.menu = nil end)
end

function Mode:coverMenu(covers)
  local labels = {}
  for i, id in ipairs(covers) do labels[i] = self:name(DecorPieces.decoKey(id)) end
  labels[#labels + 1] = Mode.ACTIONS.cancel
  self:openMenu(labels, function(i)
    self.menu = nil
    local id = covers[i]
    if not id or id == self.env.layout.cover then return end
    self.env.layout.cover = id
    self:change("cover", DecorPieces.decoKey(id))
    self:say(Mode.TEXT.cover:format(self:name(DecorPieces.decoKey(id))))
  end, function() self.menu = nil end)
end

function Mode:drop()
  local index = self.moving.index
  local p = self.env.layout.pieces[index]
  local ok, why, tx, ty = self:fits(p.key, index)
  if not ok then
    self:sfx("Sfx_Wrong")
    return self:say(Mode.WHY[why] or Mode.WHY.taken)
  end
  self.moving = nil
  if tx == p.x and ty == p.y then return end
  Decor.move(self.env.layout, index, tx, ty)
  self:change("move", p.key)
  self:say(Mode.TEXT.moved:format(self:name(p.key)))
end

function Mode:clearAll()
  local layout = self.env.layout
  if #layout.pieces <= 1 then return self:say(Mode.TEXT.empty) end
  self.ask = { text = Mode.TEXT.clearAsk, index = 2, onAnswer = function(yes)
    if not yes then return end
    Decor.clear(layout)
    self:change("clear")
    self:say(Mode.TEXT.cleared)
  end }
end

function Mode:close()
  if self.closed then return end
  self.closed = true
  if self.env.onClose then self.env.onClose(self.changed) end
end

-- ------------------------------------------------------------ input

-- One step of the cursor, over the player's cell, inside the room.
function Mode:step(dx, dy)
  local nx, ny = self.x + dx, self.y + dy
  if self:isPlayer(nx, ny) and not self.moving then nx, ny = nx + dx, ny + dy end
  if nx < 0 or ny < 0 or nx >= Decor.W or ny >= Decor.H then return end
  self.x, self.y = nx, ny
end

local DIRS = { up = { 0, -1 }, down = { 0, 1 }, left = { -1, 0 }, right = { 1, 0 } }

function Mode:pressAsk(key)
  local a = self.ask
  if key == "up" or key == "down" then a.index = 3 - a.index
  elseif key == "a" then self.ask = nil a.onAnswer(a.index == 1)
  elseif key == "b" then self.ask = nil a.onAnswer(false) end
end

function Mode:pressMenu(key)
  local m = self.menu
  local back = m.onCancel or function() self.menu = nil end
  if key == "up" then m.index = m.index > 1 and m.index - 1 or #m.labels
  elseif key == "down" then m.index = m.index < #m.labels and m.index + 1 or 1
  elseif key == "a" then
    if m.index == #m.labels then back() else m.onPick(m.index) end
  elseif key == "b" then back() end
  local mm = self.menu
  if mm then
    if mm.index > mm.scroll + Mode.VISIBLE then mm.scroll = mm.index - Mode.VISIBLE end
    if mm.index <= mm.scroll then mm.scroll = mm.index - 1 end
  end
end

function Mode:pressRoom(key)
  if self.moving then
    if key == "a" then self:drop()
    elseif key == "b" then self.moving = nil end
    return
  end
  if key == "a" then
    local what, i = self:under()
    if what == "piece" then return self:pieceMenu(i) end
    if what == "free" then return self:setUpMenu() end
  elseif key == "select" then
    return self:clearAll()
  elseif key == "b" then
    return self:close()
  end
end

function Mode:press(key)
  if self.message then
    if key == "a" or key == "b" then self.message = nil end
    return
  end
  if self.ask then return self:pressAsk(key) end
  if self.menu then return self:pressMenu(key) end
  if DIRS[key] then return self:step(DIRS[key][1], DIRS[key][2]) end
  return self:pressRoom(key)
end

function Mode:update(_dt)
  if self.closed then return end
  local input = self.game and self.game.input
  if not input then return end
  for _, k in ipairs({ "a", "b", "select", "up", "down", "left", "right" }) do
    if input:wasPressed(k) then
      if DIRS[k] then self.held, self.heldFor = k, 0 end
      self:press(k)
      return
    end
  end
  -- A held direction repeats, on the cursor only.
  if self.held and input.isDown and input:isDown(self.held) and not (self.menu or self.message or self.ask) then
    self.heldFor = self.heldFor + 1
    if self.heldFor >= Mode.REPEAT_FIRST and (self.heldFor - Mode.REPEAT_FIRST) % Mode.REPEAT_NEXT == 0 then
      self:press(self.held)
    end
  else
    self.held = nil
  end
end

-- ------------------------------------------------------------ drawing

-- The cell (x, y) on the window, from the world's camera (World:draw's own
-- arithmetic: (pixel - camera) * zoom / ratio).
function Mode:cellRect(x, y, w, h)
  local world = self.game and self.game.world
  local cam = world and world.camera
  if not (cam and world.pixelZoomScale) then return nil end
  local d = require("src.render.Playfield").ratio()
  local s = world:pixelZoomScale() / d
  return (x * 16 - cam.x) * s, (y * 16 - cam.y) * s, 16 * (w or 1) * s, 16 * (h or 1) * s
end

-- The cursor's cells: the piece being moved's whole footprint.
function Mode:footprint()
  if not self.moving then return self.x, self.y, 1, 1 end
  local env = self.env
  local p = env.layout.pieces[self.moving.index]
  local kind = Decor.kind(env.reg, p.key)
  local tx, ty = Decor.target(env.reg, p.key, self.x, self.y)
  if kind == "big" then return tx, ty, 2, 2 end
  if kind == "wide" then return tx * 2, ty * 2, 4, 2 end
  if Decor.BLOCK_KINDS[kind] then return tx * 2, ty * 2, 2, 2 end
  return tx, ty, 1, 1
end

function Mode:drawCursor()
  local G = love.graphics
  local x, y, w, h = self:footprint()
  local rx, ry, rw, rh = self:cellRect(x, y, w, h)
  if not rx then return end
  G.push()
  G.origin()
  local c = Mode.TINTS[self:tint()] or Mode.TINTS.no
  G.setColor(c[1], c[2], c[3], c[4])
  G.rectangle("fill", rx, ry, rw, rh)
  local t = math.max(2, math.floor(rw / 16 / w * 1.5))
  G.setColor(0.1, 0.1, 0.1, 1)
  G.setLineWidth(t)
  G.rectangle("line", rx + t / 2, ry + t / 2, rw - t, rh - t)
  G.setLineWidth(1)
  G.pop()
  G.setColor(1, 1, 1, 1)
end

function Mode:drawPanel()
  local Chrome = require("src.ui.gen2.Chrome")
  if self.message or self.ask then
    Chrome.box(0, 12, 20, 6)
    local line = 14
    for part in (((self.message or self.ask.text) or "") .. "\n"):gmatch("(.-)\n") do
      Chrome.print(part, 1, line)
      line = line + 2
    end
    if self.ask then
      Chrome.box(14, 7, 6, 5)
      Chrome.print("YES", 16, 8)
      Chrome.print("NO", 16, 10)
      Chrome.cursor(15, self.ask.index == 1 and 8 or 10)
    end
  else
    Chrome.box(0, 15, 20, 3)
    Chrome.print(self:status(), 1, 16)
  end
  if self.menu then
    local m = self.menu
    local w = 2
    for _, l in ipairs(m.labels) do w = math.max(w, #l + 3) end
    w = math.min(20, w)
    local rows = math.min(#m.labels, Mode.VISIBLE)
    local x = 20 - w
    Chrome.box(x, 0, w, rows * 2 + 2)
    for row = 1, rows do
      local i = row + m.scroll
      local ty = row * 2
      if i == m.index then Chrome.cursor(x + 1, ty) end
      Chrome.print(m.labels[i], x + 2, ty)
    end
  end
  love.graphics.setColor(1, 1, 1, 1)
end

function Mode:draw()
  if not (self.menu or self.message or self.ask) or self.moving then self:drawCursor() end
  self:drawPanel()
end

-- The camera follows the cursor while the mode is up, and the player again
-- after: an instance field over Camera:follow, taken off on the way out.
function Mode:enter()
  local cam = self.game and self.game.world and self.game.world.camera
  if not cam then return end
  local Camera = getmetatable(cam) and getmetatable(cam).__index
  local follow = type(Camera) == "table" and Camera.follow
  if not follow then return end
  local mode = self
  rawset(cam, "follow", function(c, _px, _py, vw, vh)
    return follow(c, mode.x * 16, mode.y * 16, vw, vh)
  end)
  self.camera = cam
end

function Mode:exit()
  if self.camera then rawset(self.camera, "follow", nil) end
  self.camera = nil
end

return Mode
