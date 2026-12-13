-- The trophy case's picture in the room (docs/dev/house-plan.md, decision
-- 13; pull request 11): Gleaming Crystal's own drawing (gpicart/
-- gleaming-crystal, cart/runtime/HouseArt.lua, the look gpicart approved
-- there on 2026-11-26), a glass case of four shelves, 16 by 32 pixels: one
-- cell wide, two tall, standing in front of the wall with its top on it.
--
-- A tile keeps the Game Boy Color's rule: four shades of one palette ("0"
-- the lightest to "3" the darkest).  The dark frame and the white glass are
-- the same in every palette, so each shelf (a tile row) wears its own:
-- gold cups, a Poke Ball, silver cups, crystal cups.  Nothing of the ROM.
local CaseArt = {}

CaseArt.ART = {
  "3333333333333333",
  "3222222222222223",
  "3300000000000033",
  "3301010001110033",
  "3301110000100033",
  "3300100000100033",
  "3301110001110033",
  "3333333333333333",
  "3300000000000033",
  "3300222000110033",
  "3302222201211033",
  "3300000001110033",
  "3300333000100033",
  "3300000001110033",
  "3333333333333333",
  "3300000000000033",
  "3300000000000033",
  "3301010001110033",
  "3301110001210033",
  "3300100001110033",
  "3301110000100033",
  "3300000001110033",
  "3333333333333333",
  "3300000000000033",
  "3300000000000033",
  "3301210000110033",
  "3300100001221033",
  "3300100000110033",
  "3301110000100033",
  "3333333333333333",
  "3311111111111133",
  "3333333333333333",
}
-- The palette slot of each tile row, top to bottom, in the engine's
-- numbering of the indoor palettes (1 GRAY, 2 RED, 4 WATER, 5 YELLOW).
CaseArt.PALETTES = { 5, 2, 1, 4 }

-- The 8 by 8 tile at column `tx` (0, 1), row `ty` (0..3): rows of shades.
function CaseArt.tile(tx, ty)
  local out = {}
  for y = 1, 8 do
    local row = CaseArt.ART[ty * 8 + y]
    local line = {}
    for x = 1, 8 do line[x] = tonumber(row:sub(tx * 8 + x, tx * 8 + x)) end
    out[y] = line
  end
  return out
end

return CaseArt
