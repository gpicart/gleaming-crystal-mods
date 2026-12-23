-- The desk's top arm, drawn (gpicart, 2026-12-20: Nora's desk as in
-- Gleaming): Crystal's store counter has no piece for a bar that turns
-- east at its top, so three 8x8 tiles are drawn here, as Gleaming Crystal
-- drew its own (cart/runtime/Tilesets.lua DESK_ARM), and put in free slots
-- of the store tileset's sheet (TILESET_MART leaves $60 on empty).
--
--   DeskArt.ART                the tiles, a character a pixel (0 lightest
--                              .. 3 darkest)
--   DeskArt.ids()              their tile ids
--   DeskArt.install(ts)        their palette (the counter's) in the tileset
--   DeskArt.repaint(atlas, per) the game's sheet with them drawn in (main.lua
--                              puts it where the game keeps the sheet,
--                              World:atlasFor)
--
-- Nothing of the ROM is here; the sheet is the player's own, copied at run
-- time.
local DeskArt = {}

DeskArt.TILESET = "TILESET_MART"
DeskArt.FIRST = 0x60
-- The counter's upright lends its palette.
DeskArt.PALETTE_FROM = 0x3e

-- top: the bar's top edge going east over the corner; arm: the arm, edged
-- above and below; arm_end: the arm against the wall.
DeskArt.NAMES = { "top", "arm", "arm_end" }
DeskArt.ART = {
  top = { "33333333", "11111111", "00000000", "00000000", "00000000", "00000000", "00000000", "00000000" },
  arm = { "33333333", "11111111", "00000000", "00000000", "00000000", "00000000", "11111111", "33333333" },
  arm_end = { "33333333", "11111113", "00000013", "00000013", "00000013", "00000013", "11111113", "33333333" },
}

function DeskArt.ids()
  local out = {}
  for i, name in ipairs(DeskArt.NAMES) do out[name] = DeskArt.FIRST + i - 1 end
  return out
end

function DeskArt.install(ts)
  if type(ts) ~= "table" then return false end
  ts.tileAttrs = ts.tileAttrs or {}
  local a = ts.tileAttrs[DeskArt.PALETTE_FROM + 1]
  local pal = (a and a.palette) or (ts.tilePalettes and ts.tilePalettes[DeskArt.PALETTE_FROM + 1]) or 1
  for _, id in pairs(DeskArt.ids()) do
    ts.tileAttrs[id + 1] = { palette = pal, vramBank = 0, priority = false, xFlip = false, yFlip = false }
  end
  ts.gleamingHouseDeskArt = true
  return true
end

function DeskArt.grey(shade) return (3 - shade) * 85 / 255 end

function DeskArt.paint(data, per)
  per = per or 16
  local ids = DeskArt.ids()
  for _, name in ipairs(DeskArt.NAMES) do
    local id = ids[name]
    local tx, ty = (id % per) * 8, math.floor(id / per) * 8
    for y, row in ipairs(DeskArt.ART[name]) do
      for x = 1, 8 do
        local g = DeskArt.grey(tonumber(row:sub(x, x)))
        data:setPixel(tx + x - 1, ty + y - 1, g, g, g, 1)
      end
    end
  end
  return data
end

function DeskArt.repaint(atlas, per)
  local w, h = atlas:getDimensions()
  local canvas = love.graphics.newCanvas(w, h)
  love.graphics.push("all")
  love.graphics.setCanvas(canvas)
  love.graphics.clear(0, 0, 0, 0)
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.setBlendMode("replace")
  love.graphics.draw(atlas, 0, 0)
  love.graphics.pop()
  local data = DeskArt.paint(canvas:newImageData(), per)
  local image = love.graphics.newImage(data)
  image:setFilter("nearest", "nearest")
  return image
end

return DeskArt
