-- FULL BOX NEXT: a catch with a full current box goes to the next box with
-- room, as in the later games, instead of Crystal's "The BOX is full" that
-- keeps the ball in the bag until a PC's CHANGE BOX.
--
-- Pure, with the engine's Boxes handed in.  main.lua wraps:
--   * BattleState:currentBox, which the ball's storage gate, the insert and
--     the "box just filled" test all ask (so the three agree): a full current
--     box moves save.currentBox on first, and Bill's "your box is full" call
--     never rings while another box has room;
--   * BattleState:sentToPcText, which adds a page saying where it went;
--   * World:readVar for BOXSPACE and BugContest.collectCaughtMon, the other
--     two readers of the current box.
-- With every box full nothing moves and Crystal's own refusal stays.
local Full = {}

-- save.currentBox the way the engine clamps it.
function Full.current(Boxes, save)
  local i = math.floor(tonumber(save and save.currentBox) or 1)
  return math.max(1, math.min(Boxes.NUM_BOXES, i))
end

-- The first box after `from` (wrapping) with room, or nil.
function Full.nextWithRoom(Boxes, save, from)
  local n = Boxes.NUM_BOXES
  for k = 1, n - 1 do
    local i = (from - 1 + k) % n + 1
    if not Boxes.isFull(save, i) then return i end
  end
  return nil
end

-- With the current box full, makes the next one with room current.
-- Returns from, to when it moved, else nil.
function Full.advance(Boxes, save)
  if not save then return nil end
  local from = Full.current(Boxes, save)
  if not Boxes.isFull(save, from) then return nil end
  local to = Full.nextWithRoom(Boxes, save, from)
  if not to then return nil end
  Boxes.setCurrent(save, to)
  return from, to
end

-- The page after "... was sent to BILL's PC.":
--   "was": the box was full before the catch, it went to the next one;
--   "now": this catch filled the box, the next catches go to the next one.
function Full.line(kind, fromName, toName)
  if kind == "was" then
    return fromName .. " was full.\nIt went to " .. toName .. "."
  end
  return fromName .. " is full now.\nNext: " .. toName .. "."
end

return Full
