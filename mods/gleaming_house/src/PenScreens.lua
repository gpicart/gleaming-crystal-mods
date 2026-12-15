-- The garden pen's two screens (src/PenView.lua draws them), pushed on
-- the game's stack by the sign and the honey tree when gleaming_ui is
-- there:
--
--   PenScreens.list(game, kit, opts)  the sign's list: up and down a group,
--                                     left and right a Pokemon; A or B
--                                     closes.  opts: rows, odds,
--                                     names(species), onClose()
--   PenScreens.menu(game, kit, opts)  the tree's menu: up and down a honey,
--                                     A picks it (onClose(key)), B leaves
--                                     (onClose(nil)).  opts: rows,
--                                     money() -> n, rare, onClose(key)
local base = (...):gsub("PenScreens$", "")
local PenView = require(base .. "PenView")

local PenScreens = {}
-- How many were drawn (the driver's count).
PenScreens.drawn = 0

local function sfx(game, name)
  local data = game and game.data
  pcall(function() require("src.core.Sound").play(data, name) end)
end

local function pop(self)
  local stack = self.game and self.game.stack
  if stack and stack.top and stack:top() == self then stack:pop() end
end

-- Crystal's icons in the party menu's colours, or all grey for a species
-- never seen (Gleaming DexNav's way, src/Area.lua there).
local hosts = {}
local function iconHost(game, seen)
  local k = seen and "seen" or "shape"
  local data = game and game.data or {}
  local host = hosts[k]
  if host and host.data == data then return host end
  local PartyMenu = require("src.ui.gen2.PartyMenu")
  local palettes = data.gen2Palettes
  if not seen then
    local grey = { 112, 116, 132 }
    palettes = setmetatable({ partyMenu = { { { 248, 248, 248 }, grey, grey, grey } } },
      { __index = data.gen2Palettes })
  end
  host = setmetatable({ game = game, data = data, icons = data.gen2Icons, palettes = palettes,
    pokemon = data.pokemon, iconCache = {}, clock = 0 }, { __index = PartyMenu })
  hosts[k] = host
  return host
end

local function drawIcon(game, d)
  local host = iconHost(game, d.seen)
  host.game = game
  pcall(host.drawIcon, host, { species = d.species }, d.x, d.y)
  love.graphics.setShader()
end

local function screen(cls, game, kit, opts)
  local self = setmetatable({}, cls)
  self.game, self.kit, self.opts = game, kit, opts or {}
  return self
end

local function common(cls)
  cls.__index = cls
  cls.isOpaque = true
  function cls.wantsFillScale() return true end
  function cls.drawsWidescreen() return true end
  function cls:draw()
    local Chrome = require("src.ui.gen2.Chrome")
    Chrome.withClip(function() self:drawList() end)
  end
  function cls:drawWidescreen(winW, winH)
    local Chrome = require("src.ui.gen2.Chrome")
    Chrome.withPanel(winW, winH, 1, 1, 1, function() self:drawList() end)
  end
  function cls:update(_dt)
    if self.done then return end
    if (self.delay or 0) > 0 then self.delay = self.delay - 1 return end
    local input = self.game and self.game.input
    if not input then return end
    for _, k in ipairs({ "a", "b", "up", "down", "left", "right" }) do
      if input:wasPressed(k) then self:press(k) return end
    end
  end
  return cls
end

-- ------------------------------------------------------------ the list

local List = common({ screenId = "GleamingHousePenList" })
PenScreens.List = List

function PenScreens.list(game, kit, opts)
  local self = screen(List, game, kit, opts)
  self.row, self.col, self.offset = 1, 1, 0
  self.delay = 6
  return self
end

function List:view()
  return PenView.list({ rows = self.opts.rows, row = self.row, col = self.col, offset = self.offset,
    names = self.opts.names, odds = self.opts.odds }, self.kit)
end

function List:press(key)
  if self.done then return end
  if key == "a" or key == "b" then
    sfx(self.game, "Sfx_ReadText2")
    self.done = true
    pop(self)
    if self.opts.onClose then self.opts.onClose() end
    return
  end
  self.row, self.col, self.offset = PenView.step(self.row, self.col, self.offset, self.opts.rows or {}, key)
end

function List:drawList()
  local game = self.game
  self.kit.Draw.list(self:view(), { icon = function(d) drawIcon(game, d) end })
  PenScreens.drawn = PenScreens.drawn + 1
end

-- ------------------------------------------------------------ the menu

local Menu = common({ screenId = "GleamingHouseHoneyMenu" })
PenScreens.Menu = Menu

function PenScreens.menu(game, kit, opts)
  local self = screen(Menu, game, kit, opts)
  self.index = 1
  self.delay = 10
  -- The cursor starts on the honey on the tree, if any.
  for i, r in ipairs(self.opts.rows or {}) do
    if r.left then self.index = i break end
  end
  return self
end

function Menu:money() return self.opts.money and self.opts.money() or 0 end

function Menu:view()
  return PenView.menu({ rows = self.opts.rows, index = self.index, line = self.line, rare = self.opts.rare,
    money = self:money() }, self.kit)
end

function Menu:press(key)
  if self.done then return end
  local rows = self.opts.rows or {}
  if key == "up" or key == "down" then
    self.index = PenView.menuStep(self.index, #rows, key)
    self.line = nil
    return
  end
  local picked
  if key == "a" then
    local r = rows[self.index]
    if not r then return end
    local why
    if r.locked then why = PenView.FOOTER.locked
    elseif (r.price or 0) > self:money() then why = PenView.FOOTER.poor end
    if why then
      sfx(self.game, "Sfx_Wrong")
      self.line = why
      return
    end
    picked = r.key
  elseif key ~= "b" then
    return
  end
  self.done = true
  self.picked = picked
  pop(self)
  if self.opts.onClose then self.opts.onClose(picked) end
end

function Menu:drawList()
  self.kit.Draw.list(self:view(), {})
  PenScreens.drawn = PenScreens.drawn + 1
end

return PenScreens
