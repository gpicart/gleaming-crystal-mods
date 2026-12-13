-- The Battle Arcade's roulette (docs/dev/frontier-plan.md, pull request 7):
-- sixteen panels on a 4x4 board, a cursor that runs over them in reading
-- order, A stops it; the landed panel blinks three times, then
-- onStop(panelId).
--
-- CRYSTAL look: the panels in Crystal's font, two lines each (what, whom),
-- the cursor's panel printed inverted; the dialogue box below says what it
-- does and the battle's number.  GLEAMING look (Gleaming UI installed):
-- cards coloured by whom the panel favours (blue for you, red against you,
-- grey for both), the cursor a gold ring.
local Arcade = require((...):gsub("ArcadeBoard$", "Arcade"))

local ArcadeBoard = {}
ArcadeBoard.__index = ArcadeBoard
ArcadeBoard.isOpaque = true
ArcadeBoard.ID = "GleamingFrontierArcadeBoard"

ArcadeBoard.COLS, ArcadeBoard.ROWS = 4, 4
ArcadeBoard.BLINKS = 3
ArcadeBoard.BLINK_FRAMES = 8

function ArcadeBoard.next(n, count)
  return n % (count or 16) + 1
end

-- "BATTLE 3/7".
function ArcadeBoard.title(battle)
  return ("BATTLE %d/%d"):format(battle or 1, Arcade.BATTLES)
end

-- opts: board (sixteen ids), speed (frames a step), battle, start (the
-- cursor's first panel), kit (Gleaming UI's exports or nil), onStop(id)
function ArcadeBoard.new(game, opts)
  opts = opts or {}
  local self = setmetatable({}, ArcadeBoard)
  self.game = game
  self.board = opts.board or Arcade.board(0, false)
  self.speed = opts.speed or Arcade.SPEEDS[1]
  self.battle = opts.battle or 1
  self.index = opts.start or 1
  self.kit = opts.kit
  self.onStop = opts.onStop
  self.frames = 0
  return self
end

function ArcadeBoard:gleaming()
  local kit = self.kit
  return kit ~= nil and kit.Draw ~= nil and (not kit.frameOn or kit.frameOn())
end

function ArcadeBoard:lit()
  if not self.stopped then return true end
  return math.floor(self.frames / ArcadeBoard.BLINK_FRAMES) % 2 == 0
end

function ArcadeBoard:playSfx(name)
  local world = self.game and self.game.world
  if world and world.playSfxNamed then world:playSfxNamed(name) end
end

-- One frame: the cursor's step, A, the blinks.
function ArcadeBoard:tick(pressedA)
  if self.done then return end
  self.frames = self.frames + 1
  if self.stopped then
    if self.frames >= ArcadeBoard.BLINKS * 2 * ArcadeBoard.BLINK_FRAMES then
      self.done = true
      if self.onStop then self.onStop(self.board[self.index]) end
    end
    return
  end
  if pressedA then
    self:playSfx("Sfx_ReadText2")
    self.stopped, self.frames = true, 0
    return
  end
  if self.frames >= self.speed then
    self.frames = 0
    self.index = ArcadeBoard.next(self.index, #self.board)
  end
end

function ArcadeBoard:update(dt)
  local input = self.game and self.game.input
  local steps = math.max(1, math.floor((dt or 1 / 60) * 60 + 0.5))
  local a = input and input:wasPressed("a") or false
  for i = 1, steps do self:tick(a and i == 1) end
end

-- ------------------------------------------------------------ CRYSTAL

-- Panel n's cell: x 0/5/10/15, two rows each from y 1, 4, 7, 10 (tiles).
function ArcadeBoard.cell(n)
  local i = n - 1
  return (i % ArcadeBoard.COLS) * 5, 1 + math.floor(i / ArcadeBoard.COLS) * 3
end

local function centred(text, w)
  local pad = math.floor((w - #text) / 2)
  return (" "):rep(pad) .. text .. (" "):rep(w - #text - pad)
end

function ArcadeBoard:drawCrystal()
  local Chrome = require("src.ui.gen2.Chrome")
  Chrome.clear()
  local lit = self:lit()
  for n, id in ipairs(self.board) do
    local panel = Arcade.panel(id)
    if panel then
      local x, y = ArcadeBoard.cell(n)
      local a, b = centred(panel.def.short, 5), centred(Arcade.WHO[panel.who], 5)
      if n == self.index and lit then
        local pal = Chrome.DEFAULT_BOX_PALETTE
        Chrome.printInverted(a, x, y, pal)
        Chrome.printInverted(b, x, y + 1, pal)
      else
        Chrome.print(a, x, y)
        Chrome.print(b, x, y + 1)
      end
    end
  end
  Chrome.textbox(0, 12, 18, 4)
  Chrome.print(Arcade.says(Arcade.panel(self.board[self.index])), 1, 14)
  local title = ArcadeBoard.title(self.battle)
  Chrome.print(title, 1, 16)
  if not self.stopped then Chrome.printRight("A:STOP", 19, 16) end
  love.graphics.setColor(1, 1, 1, 1)
end

-- ------------------------------------------------------------ GLEAMING

ArcadeBoard.GRID = { x = 3, y = 23, w = 37, h = 22, px = 39, py = 24 }
-- The cards' colours by lean: { ground, ink }.
ArcadeBoard.PAL = {
  good = { { 224, 236, 255 }, { 48, 96, 208 } },
  bad = { { 255, 226, 222 }, { 208, 56, 48 } },
  neutral = { { 232, 234, 240 }, { 96, 104, 120 } },
}

-- The draw list (Gleaming UI's Draw.list) of `view` = { board, index, lit,
-- battle, stopped }.
function ArcadeBoard.layout(kit, view)
  local Draw, C, SmallFont = kit.Draw, kit.Palette.COL, kit.SmallFont
  local out = {}
  local G = ArcadeBoard.GRID
  out[#out + 1] = { rect = C.panel, x = 0, y = 0, w = 160, h = 144 }
  Draw.bar(out, "Battle Arcade", C.blue, nil, ("Battle %d of %d"):format(view.battle or 1, Arcade.BATTLES))
  for n, id in ipairs(view.board or {}) do
    local panel = Arcade.panel(id)
    if panel then
      local i = n - 1
      local x, y = G.x + (i % 4) * G.px, G.y + math.floor(i / 4) * G.py
      local pal = ArcadeBoard.PAL[Arcade.lean(panel)]
      local ground, ink = pal[1], pal[2]
      local label, pill, word = ink, ink, C.white
      if n == view.index and view.lit ~= false then
        out[#out + 1] = { rect = C.gold, x = x - 1, y = y - 1, w = G.w + 2, h = G.h + 2, r = 4 }
        out[#out + 1] = { rect = ink, x = x + 1, y = y + 1, w = G.w - 2, h = G.h - 2, r = 3 }
        label, pill, word = C.white, C.white, ink
      else
        out[#out + 1] = { rect = ground, x = x, y = y, w = G.w, h = G.h, r = 3 }
      end
      local text = panel.def.label
      out[#out + 1] = { small = text, x = x + math.floor((G.w - SmallFont.width(text)) / 2), y = y + 3,
        colour = label }
      local whom = Arcade.WHO[panel.who]
      local pw = SmallFont.width(whom) + 6
      local px = x + math.floor((G.w - pw) / 2)
      out[#out + 1] = { rect = pill, x = px, y = y + 11, w = pw, h = 9, r = 3 }
      out[#out + 1] = { small = whom, x = px + 3, y = y + 12, colour = word }
    end
  end
  local top = G.y + 4 * G.py + 2
  Draw.card(out, 2, top, 156, 144 - top - 2)
  local says = Arcade.says(Arcade.panel((view.board or {})[view.index or 1]))
  out[#out + 1] = { small = says, x = 8, y = top + 4, colour = C.ink }
  if not view.stopped then
    local help = "A: stop!"
    out[#out + 1] = { small = help, x = 152 - SmallFont.width(help), y = top + 4, colour = C.grey }
  end
  return out
end

function ArcadeBoard:drawGleaming()
  local view = { board = self.board, index = self.index, lit = self:lit(), battle = self.battle,
    stopped = self.stopped }
  self.kit.Draw.list(ArcadeBoard.layout(self.kit, view))
end

function ArcadeBoard:draw()
  if self:gleaming() then
    local ok = pcall(self.drawGleaming, self)
    if ok then return end
    self.kit = nil
  end
  self:drawCrystal()
end

return ArcadeBoard
