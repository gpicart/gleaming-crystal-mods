-- Mr. Efficient's EV editor (src/Efficient.lua): pushed on the game's
-- screen stack over a Pokemon chosen; the view is src/EffortView.lua.  A
-- copy of Gleaming House's EFFORT screen (a mod only uses its own files).
-- A hands the edited EVs back (nil when nothing changed), B hands back
-- nil; nothing is written to the Pokemon here: the talk asks for the money
-- first.
local base = (...):gsub("Effort$", "")
local EffortView = require(base .. "EffortView")

local Effort = {}
Effort.__index = Effort
Effort.screenId = "GleamingEvsEffort"
Effort.isOpaque = true
Effort.REPEAT_DELAY, Effort.REPEAT_RATE = 16, 3

-- `deps`: kit (gleaming_ui's exports), name, level, evs (the mon's),
-- base (its stats), stats(evs) -> the stats `evs` give, onDone(evs or nil).
function Effort.new(game, deps)
  local self = setmetatable({}, Effort)
  self.game, self.deps = game, deps
  self.start = EffortView.copy(deps.evs)
  self.evs = EffortView.copy(deps.evs)
  self.cursor = 1
  self.held, self.heldFor = nil, 0
  self.stats = deps.stats(self.evs)
  return self
end

function Effort:view()
  return EffortView.view({ name = self.deps.name, level = self.deps.level, evs = self.evs, stats = self.stats,
    base = self.deps.base, cursor = self.cursor }, self.deps.kit)
end

function Effort:playSfx(name)
  local data = self.game and self.game.data
  pcall(function() require("src.core.Sound").play(data, name) end)
end

function Effort:finish(evs)
  if self.done then return end
  self.done = true
  local stack = self.game and self.game.stack
  if stack and stack.top and stack:top() == self then stack:pop() end
  if self.deps.onDone then self.deps.onDone(evs) end
end

function Effort:press(key)
  if key == "a" then
    self:playSfx("Sfx_ReadText2")
    return self:finish(EffortView.differs(self.evs, self.start) and EffortView.copy(self.evs) or nil)
  elseif key == "b" then
    return self:finish(nil)
  elseif key == "up" or key == "down" then
    self.cursor = EffortView.move(self.cursor, key)
  elseif key == "left" or key == "right" or key == "select" then
    local before = self.evs[EffortView.ORDER[self.cursor]]
    self.evs = EffortView.change(self.evs, self.cursor, key)
    if self.evs[EffortView.ORDER[self.cursor]] ~= before then self.stats = self.deps.stats(self.evs) end
  end
end

function Effort:update(_dt)
  if self.done then return end
  local input = self.game and self.game.input
  if not input then return end
  for _, key in ipairs({ "a", "b", "up", "down", "left", "right", "select" }) do
    if input:wasPressed(key) then
      self.held, self.heldFor = key, 0
      return self:press(key)
    end
  end
  -- Left and right repeat while held.
  local held = self.held
  if (held == "left" or held == "right") and input.isDown and input:isDown(held) then
    self.heldFor = self.heldFor + 1
    if self.heldFor >= Effort.REPEAT_DELAY and (self.heldFor - Effort.REPEAT_DELAY) % Effort.REPEAT_RATE == 0 then
      self:press(held)
    end
  else
    self.held = nil
  end
end

function Effort:drawList()
  self.deps.kit.Draw.list(self:view(), {})
end

function Effort.wantsFillScale(_) return true end
function Effort.drawsWidescreen(_) return true end

function Effort:draw()
  local Chrome = require("src.ui.gen2.Chrome")
  Chrome.withClip(function() self:drawList() end)
end

function Effort:drawWidescreen(winW, winH)
  local Chrome = require("src.ui.gen2.Chrome")
  Chrome.withPanel(winW, winH, 1, 1, 1, function() self:drawList() end)
end

return Effort
