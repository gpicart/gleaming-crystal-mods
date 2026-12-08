-- CATCH RATE: each ball's chance of a catch, in percent, as the battle would
-- roll it now (docs/dev/options-plan.md, wave 2).  The number is the
-- engine's own preview of Crystal's roll (BattleState:catchChance, which is
-- Catching.chance: the ball's multiplier or its own rule, the HP term with
-- the cart's precision loss, the status bonus as the cart adds it).  When
-- another mod hooks `catch.rate`, the engine gives no preview and nothing is
-- shown: a guess would mislead.
local CatchRate = {}

-- "  6", " 24", "100": three tiles, right-aligned; never 0 for a ball that
-- can catch (Crystal's lowest rate, 1 in 256, shows 1).
function CatchRate.text(chance)
  if type(chance) ~= "number" or chance ~= chance then return nil end
  local n = chance >= 100 and 100 or math.max(1, math.floor(chance + 0.5))
  if n >= 100 and chance < 100 then n = 99 end
  return ("%3d"):format(n)
end

-- Crystal's font has no "%": the mod's own tile, in the font's 1-pixel
-- strokes, drawn in the box's ink.
CatchRate.PERCENT = {
  ".##...#.",
  ".##..#..",
  "....#...",
  "...#....",
  "..#..##.",
  ".#...##.",
  "........",
  "........",
}

function CatchRate.drawPercent(tx, ty, ink)
  local G = love.graphics
  local r, g, b = 0, 0, 0
  if ink then
    r, g, b = ink[1] or 0, ink[2] or 0, ink[3] or 0
    if r > 1 or g > 1 or b > 1 then r, g, b = r / 255, g / 255, b / 255 end
  end
  local pr, pg, pb, pa = G.getColor()
  G.setColor(r, g, b, 1)
  for y, row in ipairs(CatchRate.PERCENT) do
    for x = 1, #row do
      if row:sub(x, x) == "#" then G.rectangle("fill", tx * 8 + x - 1, ty * 8 + y - 1, 1, 1) end
    end
  end
  G.setColor(pr, pg, pb, pa)
end

return CatchRate
