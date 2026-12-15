-- The pieces the room can hold (src/Decor.lua's registry): Crystal's own
-- decorations, the house's own pieces and Nora's furniture.
--
--   DecorPieces.registry(o) -> reg
--     o.attributes  Crystal's decoration rows (src.core.gen2.Decorations
--                   ATTRIBUTES, indexed by DECO id)
--     o.spriteOrder the game's sprite names by byte (a doll's sprite)
--     o.furniture   { [catalogue id] = block id } (src/Tiles.lua)
--     o.coll        function(block) -> its four collision bytes
--     o.fixed       the house's own blocks (Decor.FIXED's names)
--
-- Crystal's decorations by type (constants/deco_constants.asm):
--   beds      the bed's cover, not pieces of their own (the bed is the
--             house's, it heals; a cover chosen stays in the bedroom too)
--   carpets   rugs: the carpet's fill block, walked on
--   plants    floor blocks
--   posters   wall blocks
--   consoles, dolls, trophies   one cell, as the bedroom's objects
--   big dolls two cells by two
local DecorPieces = {}

-- The categories of the mode's menu, in the bedroom menu's order, then the
-- furniture (the house's own pieces and Nora's).
DecorPieces.CATEGORIES = {
  { id = "bed", label = "BED" },
  { id = "carpet", label = "CARPET" },
  { id = "plant", label = "PLANT" },
  { id = "poster", label = "POSTER" },
  { id = "console", label = "CONSOLE" },
  { id = "doll", label = "DOLL" },
  { id = "bigdoll", label = "BIG DOLL" },
  { id = "furniture", label = "FURNITURE" },
}

-- The house's own pieces: the bedroom's TV shelf and a plant (Crystal's
-- Magnaplant's block, the house's own: the MAGNAPLANT itself is a
-- decoration of its own).
DecorPieces.HOUSE = {
  { key = "bed", kind = "block", block = 0x1b, label = "BED", category = "bed", house = true },
  { key = "house:shelf", kind = "wall", block = 0x03, label = "TV SHELF", category = "furniture", house = true },
  { key = "house:plant", kind = "block", block = 0x20, label = "POT PLANT", category = "furniture", house = true },
}

-- The category of a Crystal decoration (its DECO id).
function DecorPieces.category(id)
  if id >= 2 and id <= 5 then return "bed" end
  if id >= 7 and id <= 10 then return "carpet" end
  if id >= 12 and id <= 14 then return "plant" end
  if id >= 16 and id <= 19 then return "poster" end
  if id >= 21 and id <= 24 then return "console" end
  if id >= 26 and id <= 28 then return "bigdoll" end
  if id >= 30 and id <= 52 then return "doll" end
  return nil
end

function DecorPieces.decoKey(id) return "deco:" .. id end
function DecorPieces.decoId(key)
  local n = type(key) == "string" and key:match("^deco:(%d+)$")
  return n and tonumber(n) or nil
end
function DecorPieces.furnKey(id) return "furn:" .. id end
function DecorPieces.furnId(key)
  return type(key) == "string" and key:match("^furn:(.+)$") or nil
end

-- The trophy case (pull request 11): the house's, drawn (src/CaseArt.lua),
-- its block made by src/Tiles.lua; A on it opens the trophies.
DecorPieces.CASE = { key = "house:case", kind = "wall", label = "TROPHY CASE", category = "furniture",
  house = true, opens = "trophies" }

-- The Champion Photo (Gleaming's, free after the Hall of Fame): drawn
-- (src/PhotoArt.lua), on the wall; A on it shows the Hall of Fame's teams.
DecorPieces.PHOTO = { key = "house:photo", kind = "wall", label = "CHAMPION PHOTO", category = "furniture",
  house = true, opens = "photo", onWall = true }

-- A drawn piece (the case, the photo) into the registry when its block was
-- made.
local function drawnPiece(reg, def, block)
  if not block then return end
  local p = { block = block }
  for k, v in pairs(def) do p[k] = v end
  reg.pieces[p.key] = p
end

function DecorPieces.registry(o)
  local reg = { pieces = {}, coll = o.coll, fixed = o.fixed or {}, covers = {} }
  for _, h in ipairs(DecorPieces.HOUSE) do
    local p = {}
    for k, v in pairs(h) do p[k] = v end
    reg.pieces[h.key] = p
  end
  drawnPiece(reg, DecorPieces.CASE, o.case)
  drawnPiece(reg, DecorPieces.PHOTO, o.photo)
  local attrs = o.attributes or {}
  for id = 2, 52 do
    local a = attrs[id]
    local cat = DecorPieces.category(id)
    if a and cat then
      local key = DecorPieces.decoKey(id)
      if cat == "bed" then
        reg.covers[id] = a.sprite
      elseif cat == "carpet" then
        -- The carpet's own block is its top, on the wall; the next is the
        -- fill.
        reg.pieces[key] = { kind = "rug", block = a.sprite + 1, category = cat, deco = id }
      elseif cat == "plant" then
        reg.pieces[key] = { kind = "block", block = a.sprite, category = cat, deco = id }
      elseif cat == "poster" then
        reg.pieces[key] = { kind = "wall", block = a.sprite, category = cat, deco = id }
      else
        local sprite = o.spriteOrder and o.spriteOrder[a.sprite] or nil
        if sprite then
          reg.pieces[key] = { kind = cat == "bigdoll" and "big" or "cell", sprite = sprite, category = cat, deco = id }
        end
      end
    end
  end
  for id, block in pairs(o.furniture or {}) do
    if not id:find(":right", 1, true) then
      local c = o.catalogue and o.catalogue.BY_ID[id]
      if c then
        reg.pieces[DecorPieces.furnKey(id)] = { kind = c.kind, block = block,
          right = o.furniture[id .. ":right"], label = c.label, category = "furniture", furniture = id,
          order = c.order, surface = c.surface }
      end
    end
  end
  function reg.cover(id) return reg.covers[id] end
  return reg
end

-- The keys a category offers, in order: `owns(key)` says what the player
-- has; Crystal's in DECO order, then the house's, then Nora's.
function DecorPieces.keys(reg, category, owns)
  local out = {}
  if category == "bed" then
    for id = 2, 5 do
      local key = DecorPieces.decoKey(id)
      if reg.covers[id] and owns(key) then out[#out + 1] = key end
    end
    return out
  end
  for id = 2, 52 do
    local key = DecorPieces.decoKey(id)
    local p = reg.pieces[key]
    if p and p.category == category and owns(key) then out[#out + 1] = key end
  end
  if category == "furniture" then
    for _, h in ipairs(DecorPieces.HOUSE) do
      if h.category == "furniture" then out[#out + 1] = h.key end
    end
    if reg.pieces[DecorPieces.CASE.key] then out[#out + 1] = DecorPieces.CASE.key end
    if reg.pieces[DecorPieces.PHOTO.key] and owns(DecorPieces.PHOTO.key) then out[#out + 1] = DecorPieces.PHOTO.key end
    local furn = {}
    for key, p in pairs(reg.pieces) do
      if p.furniture and owns(key) then furn[#furn + 1] = key end
    end
    table.sort(furn, function(a, b) return reg.pieces[a].order < reg.pieces[b].order end)
    for _, key in ipairs(furn) do out[#out + 1] = key end
  end
  return out
end

return DecorPieces
