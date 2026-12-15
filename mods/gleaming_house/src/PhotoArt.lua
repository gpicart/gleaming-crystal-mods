-- The Champion Photo's picture on the room's wall (the house audit against
-- Gleaming Crystal, 2026-12-15): Gleaming's own drawing (gpicart/
-- gleaming-crystal, cart/runtime/HouseArt.lua PHOTO), a gold frame round
-- the team's silhouettes, 32 by 16 pixels: the top half of a wall block,
-- two cells wide, one tall.
--
-- Shades "0" (lightest) to "3" (darkest) of the wall's own palette, as in
-- Gleaming (it drew it in the wall's brown); "." keeps the wall's pixel.
-- Nothing of the ROM.
local PhotoArt = {}

PhotoArt.ART = {
  "................................",
  "22222222222222222222222222222222",
  "21111111111111111111111111111112",
  "21000000000000000000000000000012",
  "21003000300000000003300003030012",
  "21003303300003330033330003330012",
  "21003333300033333003300003330012",
  "21000333000003330033330033333012",
  "21003333300033333033330333333012",
  "21003303300333333303300333330012",
  "21003000300330003303030003000312",
  "21111111111111111111111111111112",
  "22222222222222222222222222222222",
  "................................",
  "................................",
  "................................",
}

-- The 8 by 8 tile at column `tx` (0..3), row `ty` (0, 1): rows of shades,
-- false where the wall shows.
function PhotoArt.tile(tx, ty)
  local out = {}
  for y = 1, 8 do
    local row = PhotoArt.ART[ty * 8 + y]
    local line = {}
    for x = 1, 8 do
      local c = row:sub(tx * 8 + x, tx * 8 + x)
      line[x] = c ~= "." and tonumber(c) or false
    end
    out[y] = line
  end
  return out
end

return PhotoArt
