-- PAGE JUMP: left and right move a whole page in a list that shows `rows`
-- at a time (the marts' BUY list and the item PC both show four).  The
-- cursor keeps its place on the screen where it can: the window and the
-- cursor move together, and stop at either end of the list.
local PageJump = { ROWS = 4 }

local function clamp(v, lo, hi)
  if v < lo then return lo end
  if v > hi then return hi end
  return v
end

-- index: the cursor (1-based, CANCEL counted), scroll: rows above the
-- window, total: rows in the list with CANCEL, dir: -1 (left) or 1 (right).
-- Answers the new index and scroll.
function PageJump.step(index, scroll, total, dir, rows)
  rows = rows or PageJump.ROWS
  total = math.max(1, total or 1)
  local newIndex = clamp((index or 1) + dir * rows, 1, total)
  local newScroll = clamp((scroll or 0) + dir * rows, 0, math.max(0, total - rows))
  if newIndex <= newScroll then
    newScroll = newIndex - 1
  elseif newIndex > newScroll + rows then
    newScroll = newIndex - rows
  end
  return newIndex, newScroll
end

-- -1, 1 or nil for this frame's left / right press.
function PageJump.direction(input)
  if not (input and input.wasPressed) then return nil end
  if input:wasPressed("left") then return -1 end
  if input:wasPressed("right") then return 1 end
  return nil
end

return PageJump
