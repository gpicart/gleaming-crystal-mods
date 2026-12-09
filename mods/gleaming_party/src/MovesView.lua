-- The move screens as a draw list (docs/dev/ui-plan.md, gleaming_party
-- PR 4), drawn as the summary's Moves tab.  Ported from Gleaming Crystal's
-- own (gpicart/gleaming-crystal, cart/runtime/ui/MovesView.lua):
--
--   the bar     20 px, the summary's dark bar: a lit tile with the mode
--               (Learn green, Forget red, PP and Remind blue) and a short
--               prompt; the nickname and level at the right
--   learn       five rows (SummaryView.moveRow): the four known moves,
--               then the move being learned on a green row with a "+"
--               tab; a footer with the highlighted move's description
--   reminder    five rows from the offset, PP as the move's full PP, a
--               "3/9" counter in the bar, arrows where there is more
--   deleter, pp four rows; the summary's footer with the description and
--               "A Forget" or "A Restore"
--
-- `view` = { mode, nickname, level, moves (Summary.moveRow rows, false for
-- an empty slot), newMove (learn), cursor (1-based, in `moves`), offset
-- (reminder, 0-based) }.  Pure: `kit` is gleaming_ui's exports.
local here = (...):gsub("MovesView$", "")
local SummaryView = require(here .. "SummaryView")

local MovesView = {}

MovesView.TILE_X, MovesView.TILE_Y, MovesView.TILE_H, MovesView.TILE_PAD = 3, 3, 13, 10
MovesView.ROWS = 5

MovesView.MODES = {
  learn = { tile = "Learn", colour = { 88, 176, 96 }, prompt = "Forget which?", rows = 5, foot = 121 },
  reminder = { tile = "Remind", colour = { 88, 144, 232 }, rows = 5, foot = 121 },
  deleter = { tile = "Forget", colour = { 208, 72, 64 }, prompt = "Which move?", rows = 4, foot = 101,
    hint = "A Forget" },
  pp = { tile = "PP", colour = { 88, 144, 232 }, prompt = "Restore which?", rows = 4, foot = 101, hint = "A Restore" },
}

MovesView.UP = { "...#...", "..###..", ".#####.", "#######" }
MovesView.DOWN = { "#######", ".#####.", "..###..", "...#..." }

local function right(kit, out, text, x, y, colour)
  out[#out + 1] = { small = text, x = x - kit.SmallFont.width(text), y = y, colour = colour }
end

function MovesView.mode(view)
  return MovesView.MODES[view.mode or "deleter"] or MovesView.MODES.deleter
end

-- "3/9": the highlighted row of the reminder's list.
function MovesView.counter(view)
  return ("%d/%d"):format(view.cursor or 1, #(view.moves or {}))
end

function MovesView.bar(kit, out, view)
  local C, SmallFont = kit.Palette.COL, kit.SmallFont
  local mode = MovesView.mode(view)
  out[#out + 1] = { rect = C.bar, x = 0, y = 0, w = SummaryView.W, h = SummaryView.BAR_H }
  out[#out + 1] = { rect = C.barRule, x = 0, y = SummaryView.BAR_H - 1, w = SummaryView.W, h = 1 }
  local w = SmallFont.width(mode.tile) + MovesView.TILE_PAD
  out[#out + 1] = { rect = mode.colour, x = MovesView.TILE_X, y = MovesView.TILE_Y, w = w, h = MovesView.TILE_H,
    r = 4, tile = mode.tile }
  out[#out + 1] = { small = mode.tile, x = MovesView.TILE_X + 5, y = MovesView.TILE_Y + 3, colour = C.white }
  local level = "Lv" .. tostring(view.level or 1)
  local name = kit.Draw.fit(view.nickname or "", 60)
  local nameRoom = math.max(SmallFont.width(name), SmallFont.width(level)) + 4
  local px = MovesView.TILE_X + w + 5
  local prompt = mode.prompt or MovesView.counter(view)
  out[#out + 1] = { small = kit.Draw.fit(prompt, SummaryView.RIGHT - nameRoom - px), x = px, y = 6,
    colour = C.barNote, prompt = true }
  right(kit, out, name, SummaryView.RIGHT, 3, C.white)
  right(kit, out, level, SummaryView.RIGHT, 11, C.barNote)
end

-- The footer from `top`: the highlighted move's description, and the
-- mode's hint under a rule when it has one.
function MovesView.footer(kit, out, view, top, move)
  local C, mode = kit.Palette.COL, MovesView.mode(view)
  out[#out + 1] = { rect = C.panel, x = 0, y = top, w = SummaryView.W, h = SummaryView.H - top }
  out[#out + 1] = { rect = C.grey, x = 0, y = top, w = SummaryView.W, h = 1 }
  if move and move.desc and move.desc ~= "" then
    for j, line in ipairs(SummaryView.lines(kit, move.desc, 148, 2)) do
      out[#out + 1] = { small = line, x = 6, y = top + (mode.hint and 6 or 4) + (j - 1) * 9, colour = C.ink }
    end
  end
  if mode.hint then
    out[#out + 1] = { rect = C.rule, x = 4, y = 127, w = 152, h = 1 }
    right(kit, out, mode.hint, SummaryView.RIGHT, 131, C.pickedOutline)
  end
end

function MovesView.layout(kit, view)
  local C = kit.Palette.COL
  local out = { { rect = C.paper, x = 0, y = 0, w = SummaryView.W, h = SummaryView.H } }
  local mode = MovesView.mode(view)
  MovesView.bar(kit, out, view)
  local moves = view.moves or {}
  local cursor = view.cursor or 1
  if view.mode == "reminder" then
    local offset = view.offset or 0
    for n = 1, mode.rows do
      local move = moves[offset + n]
      if move then
        SummaryView.moveRow(kit, out, move, n, offset + n == cursor, false,
          { pp = ("PP %d"):format(move.maxPp or 0) })
      end
    end
    if offset > 0 then
      out[#out + 1] = { glyph = MovesView.UP, x = 76, y = SummaryView.BAR_H + 1, colour = C.grey, arrow = "up" }
    end
    if offset + mode.rows < #moves then
      out[#out + 1] = { glyph = MovesView.DOWN, x = 76, y = mode.foot - 5, colour = C.grey, arrow = "down" }
    end
    MovesView.footer(kit, out, view, mode.foot, moves[cursor])
    return out
  end
  for n = 1, 4 do
    SummaryView.moveRow(kit, out, moves[n] or nil, n, cursor == n, false)
  end
  if view.mode == "learn" and view.newMove then
    SummaryView.moveRow(kit, out, view.newMove, 5, false, false, { new = true })
  end
  MovesView.footer(kit, out, view, mode.foot, moves[cursor] or nil)
  return out
end

return MovesView
