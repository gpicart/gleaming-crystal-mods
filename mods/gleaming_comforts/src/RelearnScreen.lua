-- RELEARN's list: Crystal's move screen (the party menu's MOVE, MoveScreenLoop)
-- showing the moves the Pokemon can relearn instead of the four it knows.
--
-- It is the engine's own SummaryMenu opened as the MOVE row opens it
-- (`moveScreen`), with three of its steps replaced on the instance:
--   * moveList: the four rows in view of the list, each at its full PP;
--   * updateMoveDetail: up and down step through the whole list, scrolling
--     at the ends; left and right jump a page; A picks the move, B leaves;
--   * drawMoveDetail: Crystal's screen, plus ▲ and ▼ at the list box's right
--     edge while there is more above or below.
-- The TYPE plaque, the power and the description below are the engine's,
-- for the move under the cursor.
--
-- With another mod's look for the list (`opts.look`, Gleaming Party's), the
-- screen hands it the model and draws nothing of its own; input stays here.
local Chrome = require("src.ui.gen2.Chrome")
local SummaryMenu = require("src.ui.gen2.SummaryMenu")
local BattleMarks = require((...):gsub("RelearnScreen$", "BattleMarks"))

local RelearnScreen = {}

-- MoveScreen's four rows (names on rows 3, 5, 7, 9).
RelearnScreen.ROWS = 4

local DOWN = "\u{25BC}"

-- The cursor's arithmetic: `index` (1..n) and `offset` (0-based first row in
-- view) after `key`, with `rows` in view.  Up and down step and scroll at
-- the ends, with no wrap; left and right jump a page.
function RelearnScreen.step(index, offset, n, rows, key)
  if n < 1 then return 1, 0 end
  if key == "up" then
    index = math.max(1, index - 1)
  elseif key == "down" then
    index = math.min(n, index + 1)
  elseif key == "left" then
    index = math.max(1, index - rows)
    offset = offset - rows
  elseif key == "right" then
    index = math.min(n, index + rows)
    offset = offset + rows
  end
  offset = math.max(0, math.min(offset, n - rows))
  if index - 1 < offset then offset = index - 1 end
  if index > offset + rows then offset = index - rows end
  return index, offset
end

-- MoveScreenLoop's A and B both play SFX_READ_TEXT_2.
function RelearnScreen.sfx(data, name)
  local ok, Sound = pcall(require, "src.core.Sound")
  if not (ok and Sound and Sound.play and data) then return end
  local sfx = data.audio and data.audio.sfx
  if sfx and sfx[Sound.resolve(data, name)] then pcall(Sound.play, data, name) end
end

-- The model a look draws: { mode, mon, moves (ids), cursor, offset, rows }.
function RelearnScreen.view(self)
  return { mode = "reminder", mon = self.mon, moves = self.relearn, cursor = self.cursor,
    offset = self.offset, rows = self.rows }
end

-- opts: mon, moves (ids), onChoose(moveId), onCancel(), look (optional
-- { draw(view), rows }).
function RelearnScreen.new(game, opts)
  local screen = SummaryMenu.new(game, { mon = opts.mon, moveScreen = true, onClose = opts.onCancel })
  screen.screenId = "GleamingComfortsRelearn"
  screen.relearn = opts.moves or {}
  screen.cursor, screen.offset = 1, 0
  screen.look = opts.look
  screen.rows = (screen.look and tonumber(screen.look.rows)) or RelearnScreen.ROWS
  local data = (game and game.data) or {}
  local maxPp = require("src.battle.gen2.Mon").maxPpOf

  function screen.moveList(self)
    local out = {}
    for row = 1, RelearnScreen.ROWS do
      local id = self.relearn[self.offset + row]
      if not id then break end
      local entry = { id = id }
      entry.pp = maxPp(entry, data)
      out[row] = entry
    end
    return out
  end

  function screen.updateMoveDetail(self, input)
    local n = #self.relearn
    for _, key in ipairs({ "up", "down", "left", "right" }) do
      if input:wasPressed(key) then
        self.cursor, self.offset = RelearnScreen.step(self.cursor, self.offset, n, self.rows, key)
        self.moveIndex = self.cursor - self.offset
        return
      end
    end
    if input:wasPressed("a") then
      local id = self.relearn[self.cursor]
      if id and opts.onChoose then
        RelearnScreen.sfx(data, "Sfx_ReadText2")
        opts.onChoose(id)
      end
    elseif input:wasPressed("b") then
      RelearnScreen.sfx(data, "Sfx_ReadText2")
      self:close()
    end
  end

  local drawMoveDetail = screen.drawMoveDetail
  function screen.drawMoveDetail(self, ...)
    if self.look and self.look.draw then
      local ok = pcall(self.look.draw, RelearnScreen.view(self))
      if ok then return end
      self.look = nil
      self.rows = RelearnScreen.ROWS
      self.cursor, self.offset = RelearnScreen.step(self.cursor, self.offset, #self.relearn, self.rows, nil)
      self.moveIndex = self.cursor - self.offset
    end
    drawMoveDetail(self, ...)
    local palette = Chrome.DEFAULT_BOX_PALETTE
    if self.offset > 0 then BattleMarks.drawMark("up", 18, 2, palette) end
    if self.offset + RelearnScreen.ROWS < #self.relearn then
      Chrome.printThrough(DOWN, 18, 9, palette)
    end
  end

  screen.moveIndex = 1
  return screen
end

return RelearnScreen
