-- The DexNav's species card: A on the area screen (src/Area.lua) opens it
-- on the picked species.  LEFT and RIGHT go to the way's other species, B
-- goes back to the area with its cursor on the species shown last.  The
-- view is src/CardView.lua; this keeps the state, reads the input and
-- draws.
local base = (...):gsub("Card$", "")
local CardView = require(base .. "CardView")

local Card = {}
Card.__index = Card
Card.screenId = "GleamingDexNavCard"
-- How many cards were drawn (the driver's count).
Card.drawn = 0

-- area: the area screen it opens from; way: the way picked; index: the
-- species' place in the way's rows.
function Card.new(area, way, index)
  local self = setmetatable({}, Card)
  self.area = area
  self.game = area.game
  self.way = way
  self.index = index or 1
  -- The species' share at every time of day, read once.
  self.byTime = {}
  if CardView.timeMatters(way) then
    for _, time in ipairs(CardView.TIMES) do
      self.byTime[time] = area.deps.rows(area.mapId, { daytime = time }) or {}
    end
  end
  return self
end

function Card:row()
  return self.way.rows[self.index]
end

function Card:types(species)
  local data = self.game and self.game.data
  local def = data and data.pokemon and data.pokemon[species]
  local out = {}
  for i, t in ipairs(def and def.types or {}) do
    if i == 1 or t ~= out[1] then out[#out + 1] = t end
  end
  return out
end

function Card:state()
  local row = self:row()
  local names = self.area.names
  local from = row and CardView.scaledFrom(row)
  return {
    place = self.area.place, way = self.way, row = row,
    name = row and names[row.species], types = row and self:types(row.species),
    scaledFrom = from and names[from],
    where = row and CardView.where(self.way, row, self.byTime, self.area.nowTime),
    more = #self.way.rows > 1,
  }
end

function Card:view()
  return CardView.view(self:state(), self.area.deps.kit)
end

function Card:close()
  if self.done then return end
  self.done = true
  self.area:showRow(self.way, self.index)
  local stack = self.game and self.game.stack
  if stack and stack.top and stack:top() == self then stack:pop() end
end

-- One input step; `pressed(key)` answers whether a key was pressed.
function Card:step(pressed)
  if pressed("b") then
    self.area:playSfx("Sfx_ReadText2")
    return self:close()
  end
  local n = #self.way.rows
  if n > 1 and (pressed("left") or pressed("up")) then
    self.index = (self.index - 2) % n + 1
  elseif n > 1 and (pressed("right") or pressed("down")) then
    self.index = self.index % n + 1
  end
end

function Card:update(_dt)
  if self.done then return end
  local input = self.game and self.game.input
  if not input then return end
  self:step(function(k) return input:wasPressed(k) end)
end

-- ------------------------------------------------------------ drawing

local GREY = { 150, 156, 172 }
local PAPER = { 255, 255, 255 }
local PIC_PAD = { [7] = { 0, 0 }, [6] = { 1, 1 }, [5] = { 1, 2 } }

-- A host for the engine Pokedex's picture loader (Unown's first letter
-- seen included).
function Card:picHost()
  local host = self.area.picHost
  if not host then
    local PokedexMenu = require("src.ui.gen2.PokedexMenu")
    local data = self.game and self.game.data or {}
    host = setmetatable({ game = self.game, save = self.game and self.game.save, data = data,
      pokemon = data.pokemon, palettes = data.gen2Palettes, picCache = {} }, { __index = PokedexMenu })
    self.area.picHost = host
  end
  return host
end

-- Crystal's front picture at (x, y) in its colours, or a grey shape.
function Card:drawPic(d)
  local G = love.graphics
  local host = self:picHost()
  local image, trueColor = host:picFor(d.species)
  if not image then return end
  local GbcPalette = require("src.render.GbcPalette")
  local colours
  if d.seen then
    local Palettes = require("src.world.gen2.Palettes")
    colours = Palettes.monColors(host.palettes, d.species)
  else
    colours = { PAPER, GREY, GREY, GREY }
    trueColor = false
  end
  local pad = PIC_PAD[math.floor(image:getWidth() / 8)] or PIC_PAD[7]
  G.push()
  G.translate(d.x, d.y)
  G.setColor(1, 1, 1, 1)
  local function body() G.draw(image, pad[1] * 8, pad[2] * 8) end
  if colours and not (trueColor and GbcPalette.mode == "gbc") and GbcPalette.available() then
    GbcPalette.with(colours, body)
  else
    body()
  end
  G.pop()
  G.setColor(1, 1, 1, 1)
end

function Card:drawList()
  self.area.deps.kit.Draw.list(self:view(), {
    text = self.area.drawText,
    pic = function(d) pcall(self.drawPic, self, d) end,
  })
  Card.drawn = Card.drawn + 1
end

function Card.wantsFillScale(_) return true end
function Card.drawsWidescreen(_) return true end

function Card:draw()
  local Chrome = require("src.ui.gen2.Chrome")
  Chrome.withClip(function() self:drawList() end)
end

function Card:drawWidescreen(winW, winH)
  local Chrome = require("src.ui.gen2.Chrome")
  Chrome.withPanel(winW, winH, 1, 1, 1, function() self:drawList() end)
end

return Card
