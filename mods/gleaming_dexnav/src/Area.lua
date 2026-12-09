-- The DexNav's area screen: what lives on the map the player stands on.
-- Opened from START (main.lua), pushed on the game's screen stack; B closes
-- it back to START.  The arrows move between the species, A opens the
-- picked one's card (src/Card.lua), SELECT shows the next time of day
-- (morning, day, night) where the time matters.  The view
-- is src/AreaView.lua; this keeps the state, reads the input and draws.
local base = (...):gsub("Area$", "")
local AreaView = require(base .. "AreaView")
local Rows = require(base .. "Rows")
local Card = require(base .. "Card")

local Area = {}
Area.__index = Area
Area.screenId = "GleamingDexNav"
-- How many area screens were drawn (the driver's count).
Area.drawn = 0

-- The name of a map's landmark, as its sign shows it ("ROUTE 29").
function Area.placeName(data, mapId)
  local maps = data and (data.gen2Maps or data.maps)
  local def = maps and maps[mapId]
  local landmarks = data and data.gen2Landmarks
  local lm = def and def.landmark
  local order = type(landmarks) == "table" and landmarks.order or nil
  local key = lm
  if type(lm) == "number" and order then key = order[lm + 1] end
  local entry = type(key) == "string" and type(landmarks) == "table" and type(landmarks.landmarks) == "table"
    and (landmarks.landmarks[key] or landmarks.landmarks["LANDMARK_" .. key])
  local text = type(entry) == "table" and entry.name
  if type(text) == "string" and text ~= "" then
    return (text:gsub("\n", " "):gsub("\194\175", " "):gsub("%s+", " "))
  end
  return (tostring(mapId or ""):gsub("_", " "))
end

-- deps: kit (gleaming_ui's exports), rows(mapId, opts), area(mapId),
-- daytime() (the time now), mapId (default where the player stands).
function Area.new(game, deps)
  local self = setmetatable({}, Area)
  self.game = game
  self.deps = deps
  local world = game and game.world
  self.mapId = deps.mapId or (world and world.map and world.map.id)
  self.nowTime = Rows.timeKey(deps.daytime and deps.daytime() or "DAY")
  self.daytime = self.nowTime
  self.cursor = { line = 1, cell = 1, scroll = 0 }
  local data = game and game.data
  self.place = Area.placeName(data, self.mapId)
  self.names = setmetatable({}, { __index = function(t, species)
    local def = data and data.pokemon and data.pokemon[species]
    local name = def and def.name or species
    rawset(t, species, name)
    return name
  end })
  self:refresh()
  return self
end

function Area:refresh()
  self.ways = self.deps.rows(self.mapId, { daytime = self.daytime }) or {}
  local _, total, caught = self.deps.area(self.mapId)
  self.total, self.caught = total or 0, caught or 0
  self.lines = AreaView.lines(self.ways)
  local n = #self.lines
  local line = math.max(1, math.min(self.cursor.line, math.max(1, n)))
  local count = n > 0 and #self.lines[line].cells or 1
  self.cursor = { line = line, cell = math.max(1, math.min(self.cursor.cell, count)),
    scroll = AreaView.scrollFor(line, self.cursor.scroll, n) }
end

function Area:state()
  return {
    place = self.place, daytime = self.daytime, now = self.daytime == self.nowTime,
    caught = self.caught, total = self.total, ways = self.ways, cursor = self.cursor, names = self.names,
    chain = self.deps.chain and self.deps.chain() or nil,
  }
end

function Area:view()
  return AreaView.view(self:state(), self.deps.kit)
end

-- The picked row ({ species, share, ... }) and its way, or nil.
function Area:picked()
  local line = self.lines[self.cursor.line]
  return line and line.cells[self.cursor.cell], line and line.way
end

-- Puts the cursor on a way's row (the card's last species).
function Area:showRow(way, index)
  for i, line in ipairs(self.lines) do
    if line.way == way then
      local target = i + math.floor((index - 1) / AreaView.PER_LINE)
      if self.lines[target] and self.lines[target].way == way then
        self.cursor = { line = target, cell = (index - 1) % AreaView.PER_LINE + 1,
          scroll = AreaView.scrollFor(target, self.cursor.scroll, #self.lines) }
      end
      return
    end
  end
end

-- Opens the picked species' card on top of the area.
function Area:openCard()
  local row, way = self:picked()
  if not row then return nil end
  local index = 1
  for i, r in ipairs(way.rows) do if r == row then index = i end end
  local card = Card.new(self, way, index)
  local stack = self.game and self.game.stack
  if stack and stack.push then stack:push(card) end
  self.card = card
  return card
end

function Area:playSfx(name)
  local data = self.game and self.game.data
  pcall(function() require("src.core.Sound").play(data, name) end)
end

function Area:close()
  if self.done then return end
  self.done = true
  local stack = self.game and self.game.stack
  if stack and stack.top and stack:top() == self then stack:pop() end
end

local NEXT_TIME = { MORN = "DAY", DAY = "NITE", NITE = "MORN" }

-- One input step; `pressed(key)` answers whether a key was pressed.
function Area:step(pressed)
  if pressed("b") then
    self:playSfx("Sfx_ReadText2")
    return self:close()
  end
  if pressed("a") and self:picked() then
    self:playSfx("Sfx_ReadText2")
    self:openCard()
    return
  end
  if pressed("select") and AreaView.timeMatters(self.ways) then
    self:playSfx("Sfx_ReadText2")
    self.daytime = NEXT_TIME[self.daytime] or "DAY"
    return self:refresh()
  end
  for _, key in ipairs({ "up", "down", "left", "right" }) do
    if pressed(key) then
      self.cursor = AreaView.move(self.lines, self.cursor, key)
      return
    end
  end
end

function Area:update(_dt)
  if self.done then return end
  local input = self.game and self.game.input
  if not input then return end
  self:step(function(k) return input:wasPressed(k) end)
end

-- ------------------------------------------------------------ drawing

-- A host for the engine's PartyMenu icon drawing: Crystal's icons in the
-- party menu's colours, or all in grey for a species never seen.
local hosts = {}
local function iconHost(game, seen)
  local key = seen and "seen" or "shape"
  local data = game and game.data or {}
  local host = hosts[key]
  if host and host.data == data then return host end
  local PartyMenu = require("src.ui.gen2.PartyMenu")
  local palettes = data.gen2Palettes
  if not seen then
    local grey = { 150, 156, 172 }
    palettes = setmetatable({ partyMenu = { { { 248, 248, 248 }, grey, grey, grey } } },
      { __index = data.gen2Palettes })
  end
  host = setmetatable({ game = game, data = data, icons = data.gen2Icons, palettes = palettes,
    pokemon = data.pokemon, iconCache = {}, clock = 0 }, { __index = PartyMenu })
  hosts[key] = host
  return host
end

-- The game's 8x8 font at a draw list's { call = "text" } entry.
function Area.drawText(d)
  local Chrome = require("src.ui.gen2.Chrome")
  local G = love.graphics
  G.push()
  G.translate(d.x, d.y)
  Chrome.printThrough(d.text, 0, 0, { d.paper, d.paper, d.paper, d.ink }, false, true)
  G.pop()
end

function Area:drawList()
  local game = self.game
  self.deps.kit.Draw.list(self:view(), {
    text = Area.drawText,
    icon = function(d)
      local host = iconHost(game, d.seen)
      host.game = game
      pcall(host.drawIcon, host, { species = d.species }, d.x, d.y)
      love.graphics.setShader()
    end,
  })
  Area.drawn = Area.drawn + 1
end

function Area.wantsFillScale(_) return true end
function Area.drawsWidescreen(_) return true end

function Area:draw()
  local Chrome = require("src.ui.gen2.Chrome")
  Chrome.withClip(function() self:drawList() end)
end

function Area:drawWidescreen(winW, winH)
  local Chrome = require("src.ui.gen2.Chrome")
  Chrome.withPanel(winW, winH, 1, 1, 1, function() self:drawList() end)
end

return Area
