-- The guest book's screen (docs/dev/house-plan.md, pull request 10):
-- opened from the room's table, pushed on the game's screen stack; B or A
-- closes it.  Up and down scroll a row, left and right a page.  The view is
-- src/GuestBookView.lua; this keeps the scroll, reads the input and draws.
local base = (...):gsub("GuestBook$", "")
local GuestBookView = require(base .. "GuestBookView")

local GuestBook = {}
GuestBook.__index = GuestBook
GuestBook.screenId = "GleamingHouseGuestBook"
GuestBook.isOpaque = true
-- How many guest books were drawn (the driver's count).
GuestBook.drawn = 0

-- `deps`: kit (gleaming_ui's exports), rows() -> the view's rows,
-- total() -> everybody who can come.
function GuestBook.new(game, deps)
  local self = setmetatable({}, GuestBook)
  self.game, self.deps = game, deps
  self.rows = deps.rows() or {}
  self.total = deps.total and deps.total() or #self.rows
  self.scroll = 0
  return self
end

function GuestBook:view()
  return GuestBookView.view({ rows = self.rows, scroll = self.scroll, total = self.total }, self.deps.kit)
end

function GuestBook:playSfx(name)
  local data = self.game and self.game.data
  pcall(function() require("src.core.Sound").play(data, name) end)
end

function GuestBook:close()
  if self.done then return end
  self.done = true
  local stack = self.game and self.game.stack
  if stack and stack.top and stack:top() == self then stack:pop() end
  if self.deps.onClose then self.deps.onClose() end
end

-- One input step; `pressed(key)` answers whether a key was pressed.
function GuestBook:step(pressed)
  if pressed("b") or pressed("a") then
    self:playSfx("Sfx_ReadText2")
    return self:close()
  end
  for _, key in ipairs({ "up", "down", "left", "right" }) do
    if pressed(key) then
      self.scroll = GuestBookView.move(self.scroll, #self.rows, key)
      return
    end
  end
end

function GuestBook:update(_dt)
  if self.done then return end
  local input = self.game and self.game.input
  if not input then return end
  self:step(function(k) return input:wasPressed(k) end)
end

-- ------------------------------------------------------------ drawing

-- The visitors' overworld sprites, facing down in the day's colours.
local renderers = {}
local function renderer(game, name)
  local data = game and game.data or {}
  local key = tostring(name)
  local kept = renderers[key]
  if kept ~= nil and kept.data == data then return kept.icon end
  renderers[key] = { data = data, icon = false }
  local def = data.gen2Sprites and data.gen2Sprites[name]
  if not (def and def.image) then return false end
  local okR, SpriteRenderer = pcall(require, "src.render.SpriteRenderer")
  local okP, Palettes = pcall(require, "src.world.gen2.Palettes")
  if not (okR and okP) then return false end
  local ok, icon = pcall(SpriteRenderer.new, def, "gleaming_house:guest:" .. key)
  if not (ok and icon) then return false end
  local colors = data.gen2Palettes and Palettes.spritePalette(data.gen2Palettes, "DAY", def)
  if colors then icon:setObjPalette(colors, ("gen2:DAY:%d"):format(def.paletteId or 0)) end
  renderers[key].icon = icon
  return icon
end

function GuestBook.drawText(d)
  local Chrome = require("src.ui.gen2.Chrome")
  local G = love.graphics
  G.push()
  G.translate(d.x, d.y)
  Chrome.printThrough(d.text, 0, 0, { d.paper, d.paper, d.paper, d.ink }, false, true)
  G.pop()
end

function GuestBook:drawList()
  local game = self.game
  self.deps.kit.Draw.list(self:view(), {
    text = GuestBook.drawText,
    sprite = function(d)
      local icon = renderer(game, d.id)
      if not icon then return end
      local G = love.graphics
      G.push()
      G.translate(d.x, d.y)
      G.setColor(1, 1, 1, 1)
      icon:draw(0, 0, 0, -4, "down", 0, false)
      G.pop()
    end,
  })
  GuestBook.drawn = GuestBook.drawn + 1
end

function GuestBook.wantsFillScale(_) return true end
function GuestBook.drawsWidescreen(_) return true end

function GuestBook:draw()
  local Chrome = require("src.ui.gen2.Chrome")
  Chrome.withClip(function() self:drawList() end)
end

function GuestBook:drawWidescreen(winW, winH)
  local Chrome = require("src.ui.gen2.Chrome")
  Chrome.withPanel(winW, winH, 1, 1, 1, function() self:drawList() end)
end

return GuestBook
