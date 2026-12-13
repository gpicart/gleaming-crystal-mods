-- The Battle Hall's type list (docs/dev/frontier-plan.md, pull request 6):
-- the types with their ranks, picked before each battle, over the room.
--
--   CRYSTAL look   Crystal's boxes: one column of the types with their
--                  ranks at the right (ten shown, the list scrolls), the
--                  dialogue box below with the type's rank and the foe's
--                  level
--   GLEAMING look  with Gleaming UI installed (its FRAME on GLEAMING): a
--                  card of two columns of the types' pills, the rank at
--                  each one's right (on gold at 10), the cursor's cell
--                  lit; a footer card with the same line
--
-- Up and down move the cursor (in the GLEAMING grid, left and right change
-- column), A picks (Sfx_ReadText2), B asks to save and leave (onCancel).
local Hall = require((...):gsub("HallTypes$", "Hall"))

local HallTypes = {}
HallTypes.__index = HallTypes
HallTypes.isOpaque = false
HallTypes.ID = "GleamingFrontierHallTypes"

HallTypes.HINT = "Pick a type."
HallTypes.HELP = "A: battle  B: save & leave"

-- "PSYCHIC_TYPE" -> "PSYCHIC".
function HallTypes.name(t)
  return (tostring(t or ""):gsub("_TYPE$", ""))
end

function HallTypes.line(ranks, typeId)
  local rank = Hall.clampRank((ranks or {})[typeId] or 1)
  return ("%s  RANK %d"):format(HallTypes.name(typeId), rank), ("FOE Lv%d"):format(Hall.level(rank))
end

-- ------------------------------------------------------------ the model

-- opts: types, ranks, index, kit (Gleaming UI's exports, or nil for the
-- CRYSTAL look), onChoose(typeId), onCancel()
function HallTypes.new(game, opts)
  opts = opts or {}
  local self = setmetatable({}, HallTypes)
  self.game = game
  self.types = opts.types or Hall.types(false)
  self.ranks = opts.ranks or {}
  self.index = math.max(1, math.min(#self.types, opts.index or 1))
  self.kit = opts.kit
  self.onChoose, self.onCancel = opts.onChoose, opts.onCancel
  self.top = 1
  return self
end

HallTypes.ROWS = 10       -- the CRYSTAL list's rows shown
HallTypes.GRID_ROWS = 9   -- the GLEAMING grid's rows (two columns)

-- The cursor after `key`.  The list wraps; the grid fills column by column
-- and left/right keep the row.
function HallTypes.step(index, count, key, grid)
  if not grid then
    if key == "up" then return index > 1 and index - 1 or count end
    if key == "down" then return index < count and index + 1 or 1 end
    return index
  end
  local rows = HallTypes.GRID_ROWS
  local cols = math.ceil(count / rows)
  local col, row = math.floor((index - 1) / rows), (index - 1) % rows
  local function ok(c, r) return c * rows + r + 1 <= count end
  if key == "up" or key == "down" then
    local d = key == "up" and -1 or 1
    repeat row = (row + d) % rows until ok(col, row)
  elseif key == "left" or key == "right" then
    local d = key == "left" and -1 or 1
    repeat col = (col + d) % cols until ok(col, row)
  end
  return col * rows + row + 1
end

function HallTypes:gleaming()
  local kit = self.kit
  return kit ~= nil and kit.Draw ~= nil and (not kit.frameOn or kit.frameOn())
end

function HallTypes:playSfx(name)
  local world = self.game and self.game.world
  if world and world.playSfxNamed then world:playSfxNamed(name) end
end

function HallTypes:update(_dt)
  if self.done then return end
  local input = self.game and self.game.input
  if not input then return end
  if input:wasPressed("a") then
    self:playSfx("Sfx_ReadText2")
    self.done = true
    if self.onChoose then self.onChoose(self.types[self.index]) end
    return
  elseif input:wasPressed("b") then
    self:playSfx("Sfx_ReadText2")
    self.done = true
    if self.onCancel then self.onCancel() end
    return
  end
  for _, key in ipairs({ "up", "down", "left", "right" }) do
    if input:wasPressed(key) then
      self.index = HallTypes.step(self.index, #self.types, key, self:gleaming())
      if self.index < self.top then self.top = self.index end
      if self.index >= self.top + HallTypes.ROWS then self.top = self.index - HallTypes.ROWS + 1 end
      return
    end
  end
end

-- ------------------------------------------------------------ CRYSTAL

-- The list's box: x 6-19, rows 0-11; the dialogue box below.
HallTypes.BOX = { x = 6, y = 0, w = 12, h = 10 }
function HallTypes:drawCrystal()
  local Chrome = require("src.ui.gen2.Chrome")
  local B = HallTypes.BOX
  Chrome.box(B.x, B.y, B.w + 2, B.h + 2)
  for r = 0, HallTypes.ROWS - 1 do
    local i = self.top + r
    local t = self.types[i]
    if t then
      local y = B.y + 1 + r
      Chrome.print(HallTypes.name(t), B.x + 2, y)
      Chrome.printRight(tostring(Hall.clampRank(self.ranks[t] or 1)), B.x + B.w + 1, y)
      if i == self.index then Chrome.cursor(B.x + 1, y) end
    end
  end
  if self.top > 1 then Chrome.print("\xe2\x96\xb2", B.x + B.w, B.y) end
  if self.top + HallTypes.ROWS <= #self.types then Chrome.print("\xe2\x96\xbc", B.x + B.w, B.y + B.h + 1) end
  Chrome.textbox(0, 12, 18, 4)
  local a, b = HallTypes.line(self.ranks, self.types[self.index])
  Chrome.print(a, 1, 14)
  Chrome.print(b, 1, 16)
  love.graphics.setColor(1, 1, 1, 1)
end

-- ------------------------------------------------------------ GLEAMING

HallTypes.GRID = { x = 10, y = 7, cellW = 72, cellH = 12 }
function HallTypes.layout(kit, view)
  local Draw, Palette, SmallFont = kit.Draw, kit.Palette, kit.SmallFont
  local C = Palette.COL
  local out = {}
  local G = HallTypes.GRID
  local rows = HallTypes.GRID_ROWS
  Draw.card(out, 2, 2, 156, G.y + rows * G.cellH + 2)
  for i, t in ipairs(view.types) do
    local col, row = math.floor((i - 1) / rows), (i - 1) % rows
    local x, y = G.x + col * G.cellW, G.y + row * G.cellH
    if i == view.index then
      out[#out + 1] = { rect = C.pickedOutline, x = x - 3, y = y - 1, w = G.cellW - 2, h = G.cellH + 1, r = 3 }
      out[#out + 1] = { rect = C.picked, x = x - 2, y = y, w = G.cellW - 4, h = G.cellH - 1, r = 2 }
    end
    Draw.typePill(out, t, x, y)
    local rank = Hall.clampRank(view.ranks[t] or 1)
    local right = x + G.cellW - 9
    if rank >= Hall.MAX_RANK then
      Draw.badge(out, "10", right + 1, y + 1, C.gold)
    else
      local s = tostring(rank)
      out[#out + 1] = { small = s, x = right - SmallFont.width(s), y = y + 2, colour = C.ink }
    end
  end
  local top = G.y + rows * G.cellH + 6
  Draw.card(out, 2, top, 156, 144 - top - 2)
  local t = view.types[view.index]
  local rank = Hall.clampRank(view.ranks[t] or 1)
  local line = ("%s   Rank %d   Foe Lv%d"):format(Draw.typeName(t), rank, Hall.level(rank))
  out[#out + 1] = { small = line, x = 8, y = top + 4, colour = C.ink }
  out[#out + 1] = { small = HallTypes.HELP, x = 8, y = top + 13, colour = C.grey }
  return out
end

function HallTypes:drawGleaming()
  local view = { types = self.types, ranks = self.ranks, index = self.index }
  self.kit.Draw.list(HallTypes.layout(self.kit, view))
end

function HallTypes:draw()
  if self:gleaming() then
    local ok = pcall(self.drawGleaming, self)
    if ok then return end
    self.kit = nil
  end
  self:drawCrystal()
end

return HallTypes
