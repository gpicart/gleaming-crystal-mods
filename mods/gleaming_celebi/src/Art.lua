-- Celebi's 4 drawings for the descent.
--
-- Crystal keeps them as SpecialCelebiGFX (pokecrystal gfx/overworld/
-- celebi.png): 16 tiles of 2bpp, 4 per drawing, laid out by
-- .OAMData_Celebi as top-left, top-right, bottom-left, bottom-right.
-- gen1recomp does not extract them, so they are read from the player's own
-- ROM (Art.fromRom).
--
-- A drawing is 256 colour indices (0 clear .. 3 darkest), row by row.
local Art = {}

-- The manifest's optional import: the player's Crystal ROM.
Art.IMPORT = "crystal"

Art.TILES = 16
Art.BYTES = Art.TILES * 16

-- Where SpecialCelebiGFX sits, by the ROM's MD5: the ROMs the manifest's
-- import accepts.
Art.OFFSETS = {
  ["301899b8087289a6436b0a241fbbb474"] = 0x499a2, -- Crystal 1.1 (USA, Europe)
}

local function tile(bytes, index)
  local px = {}
  local base = index * 16
  for y = 0, 7 do
    local lo = bytes:byte(base + y * 2 + 1) or 0
    local hi = bytes:byte(base + y * 2 + 2) or 0
    for x = 0, 7 do
      local bit = 7 - x
      local l = math.floor(lo / 2 ^ bit) % 2
      local h = math.floor(hi / 2 ^ bit) % 2
      px[y * 8 + x] = l + h * 2
    end
  end
  return px
end

-- The 4 drawings from SpecialCelebiGFX's 256 bytes.
function Art.decode(bytes)
  if type(bytes) ~= "string" or #bytes < Art.BYTES then return nil end
  local frames = {}
  for f = 0, 3 do
    local out = {}
    for t = 0, 3 do
      local px = tile(bytes, f * 4 + t)
      local ox, oy = (t % 2) * 8, math.floor(t / 2) * 8
      for y = 0, 7 do
        for x = 0, 7 do out[(oy + y) * 16 + ox + x + 1] = px[y * 8 + x] end
      end
    end
    frames[f] = out
  end
  return frames
end

-- From a whole ROM and its MD5 (lowercase hex).
function Art.fromRom(rom, md5)
  local at = Art.OFFSETS[md5]
  if not (at and type(rom) == "string" and #rom >= at + Art.BYTES) then return nil end
  return Art.decode(rom:sub(at + 1, at + Art.BYTES))
end

-- Whether a drawing set looks like a Celebi rather than blank bytes: every
-- drawing has an outline (colour 3) and some body.
function Art.valid(frames)
  if type(frames) ~= "table" then return false end
  for f = 0, 3 do
    local px = frames[f]
    if type(px) ~= "table" then return false end
    local dark, body = 0, 0
    for i = 1, 256 do
      if px[i] == 3 then dark = dark + 1 elseif (px[i] or 0) > 0 then body = body + 1 end
    end
    if dark < 8 or body < 8 then return false end
  end
  return true
end

return Art
