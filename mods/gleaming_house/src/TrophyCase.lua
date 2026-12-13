-- The trophy case's screen (docs/dev/house-plan.md, pull request 11):
-- opened from the room's table (TROPHIES) or from the case itself, pushed
-- on the game's screen stack.  The arrows move the cursor (left and right
-- past a board's end turn the page); A or B closes it.  The view is
-- src/TrophyCaseView.lua; this keeps the cursor, reads the input and draws.
local base = (...):gsub("TrophyCase$", "")
local View = require(base .. "TrophyCaseView")
local Trophies = require(base .. "Trophies")

local TrophyCase = {}
TrophyCase.__index = TrophyCase
TrophyCase.screenId = "GleamingHouseTrophies"
TrophyCase.isOpaque = true
-- How many cases were drawn (the driver's count).
TrophyCase.drawn = 0

-- `deps`: kit (gleaming_ui's exports), states (Trophies.state's), onClose().
function TrophyCase.new(game, deps)
  local self = setmetatable({}, TrophyCase)
  self.game, self.deps = game, deps
  self.states = deps.states or {}
  self.page, self.index = 1, 1
  return self
end

function TrophyCase:view()
  return View.view({ states = self.states, page = self.page, index = self.index }, self.deps.kit)
end

function TrophyCase:playSfx(name)
  local data = self.game and self.game.data
  pcall(function() require("src.core.Sound").play(data, name) end)
end

function TrophyCase:close()
  if self.done then return end
  self.done = true
  local stack = self.game and self.game.stack
  if stack and stack.top and stack:top() == self then stack:pop() end
  if self.deps.onClose then self.deps.onClose() end
end

-- One input step; `pressed(key)` answers whether a key was pressed.
function TrophyCase:step(pressed)
  if pressed("b") or pressed("a") then
    self:playSfx("Sfx_ReadText2")
    return self:close()
  end
  for _, key in ipairs({ "up", "down", "left", "right" }) do
    if pressed(key) then
      local page, index = Trophies.step(self.page, self.index, key, #self.states)
      if page ~= self.page or index ~= self.index then
        self.page, self.index = page, index
        self:playSfx("Sfx_Select")
      end
      return
    end
  end
end

function TrophyCase:update(_dt)
  if self.done then return end
  local input = self.game and self.game.input
  if not input then return end
  self:step(function(k) return input:wasPressed(k) end)
end

function TrophyCase.drawText(d)
  local Chrome = require("src.ui.gen2.Chrome")
  local G = love.graphics
  G.push()
  G.translate(d.x, d.y)
  Chrome.printThrough(d.text, 0, 0, { d.paper, d.paper, d.paper, d.ink }, false, true)
  G.pop()
end

function TrophyCase:drawList()
  self.deps.kit.Draw.list(self:view(), { text = TrophyCase.drawText })
  TrophyCase.drawn = TrophyCase.drawn + 1
end

function TrophyCase.wantsFillScale(_) return true end
function TrophyCase.drawsWidescreen(_) return true end

function TrophyCase:draw()
  local Chrome = require("src.ui.gen2.Chrome")
  Chrome.withClip(function() self:drawList() end)
end

function TrophyCase:drawWidescreen(winW, winH)
  local Chrome = require("src.ui.gen2.Chrome")
  Chrome.withPanel(winW, winH, 1, 1, 1, function() self:drawList() end)
end

return TrophyCase
