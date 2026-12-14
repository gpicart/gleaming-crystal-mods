-- A Crystal-looking menu on the right of the screen that scrolls (a copy of
-- Gleaming IVs' src/ListBox.lua: a mod only uses its own files).  The
-- Candy Jar's five sizes are more than the script menu's box holds above
-- the text box.
--
-- Four rows (or `visible`, at most five) show at once, two tiles apart,
-- with ▲ / ▼ when there is more
-- (as the Dept. Store's elevator and the marts' lists).  The text box under
-- it stays up with the question, and with `money` the player's money shows
-- top left, in the box a mart's counter shows it in.
--
--   ListBox.new(game, { labels, money, start, visible,
--                       onDone = function(index) end })
--
-- `index` is the row chosen, 0 on B; `start` the row the cursor starts on.
local ListBox = {}
ListBox.__index = ListBox
ListBox.isOpaque = false

ListBox.VISIBLE = 4
-- The box's bottom row: the text box starts on row 12.
ListBox.BOTTOM = 11

local UP_ARROW = "\xe2\x96\xb2"

-- The box for `labels`: { x, y, w, h, rows } in tiles.  Right-aligned on
-- column 19; as tall as its rows, four at most (the money box
-- stays clear above it).
function ListBox.layout(labels, visible)
  local width = 0
  for _, l in ipairs(labels) do width = math.max(width, ListBox.glyphs(l)) end
  local rows = math.min(#labels, math.min(visible or ListBox.VISIBLE, 5))
  local w = width + 4
  local h = rows * 2 + 1
  return { x = 20 - w, y = ListBox.BOTTOM + 1 - h, w = w, h = h, rows = rows }
end

-- Glyphs in a label (a two-byte letter is one).
function ListBox.glyphs(s)
  local _, n = tostring(s):gsub("[^\128-\191]", "")
  return n
end

-- Gleaming UI's kit.ListBox, when that mod is installed (main.lua sets
-- this to a function answering it): the same menu, drawn as its box menus.
ListBox.kit = nil

function ListBox.new(game, opts)
  local kit = ListBox.kit and ListBox.kit()
  if kit and kit ~= ListBox and kit.new then return kit.new(game, opts) end
  local Chrome = require("src.ui.gen2.Chrome")
  local self = setmetatable({}, ListBox)
  self.game = game
  self.labels = opts.labels or {}
  self.money = opts.money
  self.onDone = opts.onDone
  self.box = ListBox.layout(self.labels, opts.visible)
  local items = {}
  for i, l in ipairs(self.labels) do items[i] = { label = l, value = i } end
  self.list = Chrome.List.new({
    items = items, x = self.box.x + 2, y = self.box.y + 1, spacing = 2, rows = self.box.rows, wrap = false,
    index = opts.start,
    onChoose = function(value) self:finish(value) end,
    onCancel = function() self:finish(0) end,
  })
  return self
end

function ListBox.wantsFillScale() return true end

function ListBox:playSfx(name)
  local data = self.game and self.game.data
  local ok, Sound = pcall(require, "src.core.Sound")
  if not (ok and data and data.audio and data.audio.sfx) then return end
  if data.audio.sfx[Sound.resolve(data, name)] then Sound.play(data, name) end
end

function ListBox:finish(index)
  if self.done then return end
  self.done = true
  self:playSfx("Sfx_ReadText2")
  if self.game and self.game.stack and self.game.stack:top() == self then self.game.stack:pop() end
  if self.onDone then self.onDone(index) end
end

function ListBox:update(_dt)
  if self.done then return end
  local input = self.game and self.game.input
  if input then self.list:update(input) end
end

function ListBox:draw()
  local Chrome = require("src.ui.gen2.Chrome")
  if self.money then
    -- PlaceMoneyTopRight's box, on the left (the list takes the right).
    Chrome.box(0, 0, 9, 3)
    Chrome.printThrough(Chrome.money(self.money()), 1, 1, Chrome.DEFAULT_BOX_PALETTE)
  end
  local b = self.box
  Chrome.box(b.x, b.y, b.w, b.h)
  self.list:draw()
  -- Chrome.List puts the ▼ under the cursor's column; the ▲ goes over it.
  if self.list.scroll > 0 then Chrome.print(UP_ARROW, b.x + 1, b.y) end
  love.graphics.setColor(1, 1, 1, 1)
end

return ListBox
