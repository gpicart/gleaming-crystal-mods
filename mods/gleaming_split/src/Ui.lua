-- The player sees each move's category (plan, PR 5): a 16x8 mark of this
-- mod's own in the battle move box, in the row Crystal's MoveInfoBox leaves
-- free left of the PP (tiles 1-2 of row 11; "TYPE/" is at (1,9), the type
-- at (2,10), the PP at (5,11)).
--
-- The three marks are drawn here pixel by pixel, from the rows below: no
-- picture file, nothing from the ROM.  Physical is an orange plate with a
-- yellow burst, special a blue plate with a ring, status a grey plate with
-- two dots.  They are drawn on the public `battle.overlay` hook, which runs
-- after the whole battle screen, in the 160x144 space.
local Ui = {}

Ui.X, Ui.Y = 8, 88  -- tile (1, 11)

Ui.COLORS = {
  d = { 24, 24, 32 },     -- outline
  o = { 216, 88, 40 },    -- physical plate
  y = { 248, 216, 64 },   -- physical burst
  b = { 56, 96, 200 },    -- special plate
  w = { 232, 240, 255 },  -- special ring, status dots
  g = { 140, 140, 150 },  -- status plate
}

Ui.MARKS = {
  physical = {
    ".dddddddddddddd.",
    "doooooyooyoooood",
    "dooooooyyooooood",
    "dooooyyyyyyooood",
    "doooooyyyyoooood",
    "dooooyoyyoyooood",
    "dooooooooooooood",
    ".dddddddddddddd.",
  },
  special = {
    ".dddddddddddddd.",
    "dbbbbbwwwwbbbbbd",
    "dbbbbwbbbbwbbbbd",
    "dbbbwbbwwbbwbbbd",
    "dbbbwbbwwbbwbbbd",
    "dbbbbwbbbbwbbbbd",
    "dbbbbbwwwwbbbbbd",
    ".dddddddddddddd.",
  },
  status = {
    ".dddddddddddddd.",
    "dggggggggggggggd",
    "dgggwwggggwwgggd",
    "dggwwwwggwwwwggd",
    "dggwwwwggwwwwggd",
    "dgggwwggggwwgggd",
    "dggggggggggggggd",
    ".dddddddddddddd.",
  },
}

-- Draws `category`'s mark with its top-left at (x, y), through `G`
-- (love.graphics): one 1x1 rectangle per pixel, 128 at most, so there is
-- no image to build or keep.
function Ui.drawMark(G, category, x, y)
  local rows = Ui.MARKS[category]
  if not rows then return false end
  local r0, g0, b0, a0 = G.getColor()
  for row, line in ipairs(rows) do
    for col = 1, #line do
      local c = Ui.COLORS[line:sub(col, col)]
      if c then
        G.setColor(c[1] / 255, c[2] / 255, c[3] / 255, 1)
        G.rectangle("fill", x + col - 1, y + row - 1, 1, 1)
      end
    end
  end
  G.setColor(r0, g0, b0, a0)
  return true
end

-- A mark's rows and colours, for another mod that draws it itself (the
-- rows' letters index the colours; '.' is clear).  nil for no category.
function Ui.mark(category)
  local rows = Ui.MARKS[category]
  if not rows then return nil end
  return rows, Ui.COLORS
end

-- The category to mark on the battle screen `state` right now, or nil:
-- only while the move list is open, the box is shown and the move under
-- the cursor is not disabled (Crystal prints "Disabled!" there instead).
function Ui.battleCategory(state, Categories)
  if not state or state.phase ~= "moves" then return nil end
  if state.bottomUIVisible and not state:bottomUIVisible() then return nil end
  if state.captureScreen and not state.message then return nil end
  local battle = state.battle
  local moves = state.playerMoves and state:playerMoves() or {}
  local move = moves[state.moveIndex or 0]
  if not move then return nil end
  if battle and battle.player and battle.moveDisabled and battle:moveDisabled(battle.player, move.id) then
    return nil
  end
  local data = state.game and state.game.data
  local def = data and data.moves and data.moves[move.id]
  if not def then return nil end
  local types = data.type_chart and data.type_chart.types
  return Categories.of(move.id, def.type, types)
end

-- The battle.overlay hook body: (next, state).  `elsewhere(state)`, when
-- given, says another mod draws the move box now (Gleaming Battle's card
-- in 3D, which shows the category on its own tab): no mark then.
function Ui.hook(Categories, enabled, graphics, elsewhere)
  return function(nextHook, state)
    local result = nextHook(state)
    if enabled() and not (elsewhere and elsewhere(state)) then
      local G = graphics()
      local category = G and Ui.battleCategory(state, Categories)
      if category then Ui.drawMark(G, category, Ui.X, Ui.Y) end
    end
    return result
  end
end

return Ui
