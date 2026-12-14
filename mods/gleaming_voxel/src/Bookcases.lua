-- The labs' bookcases in 3D, as deep as they stand in the game.
--
-- Crystal draws a lab bookcase two cells tall and the game blocks both
-- cells.  Gmarc's Gen 2 Voxel Mod builds it (TILESET_LAB's `lab_bookcase`)
-- as a box half a cell deep at the back of the drawing, so the cell in
-- front of it looks like floor but cannot be walked on: in Elm's lab, the
-- aisle between the bookcases seems to open left and right a row before it
-- does.  Here the box goes back to two cells deep: the front keeps its art
-- and the top repeats its band over the extra depth.
--
-- The voxel mod lets another mod add shapes only under tileset names of its
-- own (exports.profileExtensions, apiVersion 1: "a companion owns new
-- names, never native content").  So the lab's record in data.gen2Tilesets
-- gets this mod's name (Bookcases.ID), and that name is registered with a
-- copy of the mod's own TILESET_LAB profile where only the bookcase
-- changes.  The record's key and each map's `tileset`, which is what the
-- Gen 2 world looks tilesets up by, stay as they are (the engine reads a
-- record's `id` only in Gen 1 paths).
--
--   Bookcases.deepen(asset)          a copy of the bookcase, two cells deep
--   Bookcases.spec(profile)          the extension's spec, or nil and why
--   Bookcases.install(api, tilesets) rename the record and register; true,
--                                    or false and why (nothing changed)
local Bookcases = {}

Bookcases.NATIVE = "TILESET_LAB"
Bookcases.PREFIX = "GLEAMING_VOXEL_"
Bookcases.ID = Bookcases.PREFIX .. "LAB"
Bookcases.EXTENSION = "gleaming_voxel"
Bookcases.ASSET = "lab_bookcase"
-- One cell is 16 voxels; the drawing is 16 wide and 32 tall, its top band
-- the first 8 rows, laid flat at the front's height.
Bookcases.CELL = 16
Bookcases.DEPTH = 2 * Bookcases.CELL

local function copy(v)
  if type(v) ~= "table" then return v end
  local out = {}
  for k, x in pairs(v) do out[k] = copy(x) end
  return out
end
Bookcases.copy = copy

-- The surfaces of Gmarc's bookcase: the top band (horizontal) and the
-- front (vertical).  nil when the asset is not the shape this was made for.
local function parts(asset)
  local top, front
  for i, s in ipairs(asset.surfaces or {}) do
    if s.orientation == "horizontal" then top = top or i end
    if s.orientation == "vertical" then front = front or i end
  end
  if not (top and front) then return nil end
  return top, front
end

function Bookcases.deepen(asset)
  if type(asset) ~= "table" or asset.id ~= Bookcases.ASSET then return nil end
  local top, front = parts(asset)
  if not top then return nil end
  local out = copy(asset)
  local t, f = out.surfaces[top], out.surfaces[front]
  local band = t.rect[4]              -- rows of art in the top band
  local width = t.rect[3]
  local y = (t.height or 0)           -- the top's height
  f.depth = Bookcases.DEPTH
  -- The top over the new depth: the drawn band's back rows stay, its last
  -- row (the front edge line) moves to the new front, and between them the
  -- band's plain middle row runs on.
  out.voxelEdits = out.voxelEdits or {}
  local W = #(asset.tiles[1]) * 8
  local back = t.rect[2]
  local plain = back + math.floor(band / 2)
  local edge = back + band - 1
  local last = (f.z or 0) + Bookcases.DEPTH - 1
  for z = (t.z or 0) + band - 1, last do
    local row = z == last and edge or plain
    for x = t.rect[1], t.rect[1] + width - 1 do
      out.voxelEdits[#out.voxelEdits + 1] = { x = x, y = y, z = z, i = row * W + x, region = top }
    end
  end
  return out
end

-- The extension for the lab: Gmarc's TILESET_LAB pins and buildings, the
-- bookcase deepened.  `profile` is the voxel mod's current profile
-- (api:current()).
function Bookcases.spec(profile)
  local tilesets = type(profile) == "table" and profile.tilesets
  local buildings = type(profile) == "table" and profile.buildings
  local pins = tilesets and tilesets[Bookcases.NATIVE]
  local assets = buildings and buildings[Bookcases.NATIVE]
  if type(pins) ~= "table" or type(assets) ~= "table" then
    return nil, "the voxel mod has no " .. Bookcases.NATIVE
  end
  local list, found = {}, false
  for i, a in ipairs(assets) do
    local deep = Bookcases.deepen(a)
    if deep then found = true end
    list[i] = deep or copy(a)
  end
  if not found then return nil, "the voxel mod's lab has no " .. Bookcases.ASSET .. " of the known shape" end
  return {
    schema = "voxel.extension.v1",
    tilesetPrefix = Bookcases.PREFIX,
    classPrefix = Bookcases.PREFIX,
    classes = {},
    tilesets = { [Bookcases.ID] = copy(pins) },
    buildings = { [Bookcases.ID] = list },
  }
end

-- `api` is the voxel mod's profileExtensions, `tilesets` data.gen2Tilesets.
-- Only records still named TILESET_LAB change: a cartridge that gives
-- every record a name of its own (Gleaming Crystal's) is left alone.
function Bookcases.install(api, tilesets)
  if type(api) ~= "table" or api.apiVersion ~= 1 then return false, "no profileExtensions v1" end
  if type(tilesets) ~= "table" then return false, "no tilesets" end
  local records = {}
  for _, def in pairs(tilesets) do
    if type(def) == "table" and def.id == Bookcases.NATIVE then records[#records + 1] = def end
  end
  if #records == 0 then return false, "no record is named " .. Bookcases.NATIVE end
  local okCur, profile = pcall(api.current, api)
  if not okCur then return false, tostring(profile) end
  local spec, why = Bookcases.spec(profile)
  if not spec then return false, why end
  local ok, err = pcall(api.register, api, Bookcases.EXTENSION, spec)
  if not ok then return false, tostring(err) end
  for _, def in ipairs(records) do
    def.gleamingVoxelId = def.id
    def.id = Bookcases.ID
  end
  return true
end

return Bookcases
