-- The TM Radar's screen (src/Radar.lua's list), pushed over the bag or the
-- overworld.  Up and down move, A opens the box of every source (A or B
-- closes it), B closes the screen.
--
--   RadarScreen.new(game, deps)   deps: kit, sources() (src/Sources.lua's
--                                 table, built once), kanto(save)
local Radar = require((...):gsub("RadarScreen$", "Radar"))

local RadarScreen = {}
RadarScreen.__index = RadarScreen

-- How many times the screen was drawn, and the last view (the driver's).
RadarScreen.drawn = 0
RadarScreen.last = nil

local function placeName(data)
  return function(mapId)
    local maps = data and data.gen2Maps
    local def = maps and maps[mapId]
    local landmarks = data and data.gen2Landmarks
    local lm = def and def.landmark
    local key = lm
    if type(lm) == "number" and type(landmarks) == "table" and landmarks.order then key = landmarks.order[lm + 1] end
    local entry = type(key) == "string" and type(landmarks) == "table" and type(landmarks.landmarks) == "table"
      and (landmarks.landmarks[key] or landmarks.landmarks["LANDMARK_" .. key])
    local text = type(entry) == "table" and entry.name
    if type(text) == "string" and text ~= "" then
      return (text:gsub("\n", " "):gsub("\194\175", " "):gsub("%s+", " "))
    end
    return (tostring(mapId or ""):gsub("_", " "))
  end
end

function RadarScreen.new(game, deps)
  local self = setmetatable({ game = game, deps = deps, cursor = 1, scroll = 0, box = false }, RadarScreen)
  local data = game and game.data or {}
  local save = game and game.save
  self.rows = Radar.missing(data.items, save, deps.sources(), deps.kanto(save), placeName(data),
    function(move) local def = data.moves and data.moves[move] return def and def.name or move end)
  return self
end

function RadarScreen:playSfx(name)
  local data = self.game and self.game.data
  pcall(function() require("src.core.Sound").play(data, name) end)
end

function RadarScreen:close()
  if self.done then return end
  self.done = true
  local stack = self.game and self.game.stack
  if stack and stack.top and stack:top() == self then stack:pop() end
end

function RadarScreen:step(pressed)
  if self.box then
    if pressed("a") or pressed("b") then self.box = false end
    return
  end
  if pressed("b") then
    self:playSfx("Sfx_ReadText2")
    return self:close()
  end
  if pressed("a") and #self.rows > 0 then
    self:playSfx("Sfx_ReadText2")
    self.box = true
    return
  end
  if pressed("up") then self.cursor, self.scroll = Radar.move(self.cursor, self.scroll, -1, #self.rows) end
  if pressed("down") then self.cursor, self.scroll = Radar.move(self.cursor, self.scroll, 1, #self.rows) end
  if pressed("left") then self.cursor, self.scroll = Radar.move(self.cursor, self.scroll, -Radar.ROWS, #self.rows) end
  if pressed("right") then self.cursor, self.scroll = Radar.move(self.cursor, self.scroll, Radar.ROWS, #self.rows) end
end

function RadarScreen:update(_dt)
  if self.done then return end
  local input = self.game and self.game.input
  if input then self:step(function(k) return input:wasPressed(k) end) end
end

function RadarScreen:view()
  return { rows = self.rows, cursor = self.cursor, scroll = self.scroll, box = self.box }
end

function RadarScreen:drawList()
  local view = self:view()
  self.deps.kit.Draw.list(Radar.layout(self.deps.kit, view), {})
  RadarScreen.drawn = RadarScreen.drawn + 1
  RadarScreen.last = view
end

function RadarScreen.wantsFillScale(_) return true end
function RadarScreen.drawsWidescreen(_) return true end

function RadarScreen:draw()
  local Chrome = require("src.ui.gen2.Chrome")
  Chrome.withClip(function() self:drawList() end)
end

function RadarScreen:drawWidescreen(winW, winH)
  local Chrome = require("src.ui.gen2.Chrome")
  Chrome.withPanel(winW, winH, 1, 1, 1, function() self:drawList() end)
end

return RadarScreen
