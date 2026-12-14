-- The item drawings of the bag (docs/dev/ui-plan.md, gleaming_menus PR 2).
--
-- Crystal has no item icons, so every item of the bag has a drawing of its
-- own (ItemIcons.ART, src/ItemArt.lua): 16x16, after the item's icon in the
-- modern games, on a slate tile.  An item with none (another mod's) gets the
-- drawing of its KIND (the plan's decision 2): a 16x16 drawing ('#' white,
-- anything else clear) on a tile of the kind's colour, in the look of the
-- START phone's icons.  TMs and HMs keep the kind's disc, shaded in the
-- move's type.  Without LOVE but for ItemIcons.image.
--
-- A drawing may carry a `palette` (a character to { r, g, b }) for drawings
-- in colour.  '#' is white in every drawing.
--
-- An item's kind comes from Crystal's own item data (pocket, field menu,
-- held effect) and its id, ItemIcons.kind; an item another mod adds can
-- name its kind in an `iconKind` field.
local MODULE = ...
local ItemIcons = {}

ItemIcons.SIZE = 16
ItemIcons.ORDER = { "ball", "medicine", "berry", "tm", "hm", "key", "mail", "stone", "treasure", "held",
  "battle", "repel", "apricorn", "item" }

ItemIcons.KINDS = {
  ball = { colour = { 216, 56, 48 }, rows = {
    "................",
    "......####......",
    "....########....",
    "...##########...",
    "..############..",
    "..############..",
    ".######..######.",
    ".#####.##.#####.",
    ".#####.##.#####.",
    ".#....#..#....#.",
    "..#....##....#..",
    "..#..........#..",
    "...#........#...",
    "....##....##....",
    "......####......",
    "................",
  } },
  medicine = { colour = { 40, 152, 96 }, rows = {
    "................",
    ".....######.....",
    ".....######.....",
    "......####......",
    "......#..#......",
    ".....##..##.....",
    "....#......#....",
    "....#..##..#....",
    "....#..##..#....",
    "....#.####.#....",
    "....#..##..#....",
    "....#..##..#....",
    "....#......#....",
    ".....######.....",
    "................",
    "................",
  } },
  berry = { colour = { 208, 72, 136 }, rows = {
    "................",
    ".......#..##....",
    "........###.....",
    "........#.......",
    ".....######.....",
    "....########....",
    "...##########...",
    "...####.#####...",
    "...###.######...",
    "...##########...",
    "...##########...",
    "....########....",
    ".....######.....",
    "......####......",
    "................",
    "................",
  } },
  tm = { colour = { 136, 88, 200 }, palette = {
    D = { 232, 232, 244 }, H = { 236, 236, 246 }, S = { 255, 255, 255 }, d = { 168, 168, 196 },
    W = { 255, 255, 255 }, k = { 48, 40, 72 },
  }, rows = {
    "................",
    ".....kkkkkk.....",
    "...kkDDDDDDkk...",
    "..kDDSSSDDDDdk..",
    ".kDDSSWSDDDDddk.",
    ".kDSSWSDDDDDddk.",
    "kDDSSSDHHHDDdddk",
    "kDDDDDHk.kHDdddk",
    "kDDDDDHk.kHddddk",
    "kDDDDDDHHHdddddk",
    ".kDDDDDDdddWddk.",
    ".kdDDDDdddWSddk.",
    "..kddddddSWddk..",
    "...kkddddddkk...",
    ".....kkkkkk.....",
    "................",
  } },
  hm = { colour = { 88, 72, 168 }, palette = {
    D = { 232, 232, 244 }, H = { 236, 236, 246 }, S = { 255, 255, 255 }, d = { 168, 168, 196 },
    W = { 255, 255, 255 }, k = { 48, 40, 72 },
  }, rows = {
    "................",
    ".....kkkkkk.....",
    "...kkDDDDDDkk...",
    "..kDDSSSDDDDdk..",
    ".kDDSSWSDDDDddk.",
    ".kDSSWSDDDDDddk.",
    "kDDSSSDHHHDDdddk",
    "kDDDDDHk.kHDdddk",
    "kDDDDDHk.kHddddk",
    "kDDDDDDHHHdddddk",
    ".kDDDDDDdddWddk.",
    ".kdDDDDdddWSddk.",
    "..kddddddSWddk..",
    "...kkddddddkk...",
    ".....kkkkkk.....",
    "................",
  } },
  key = { colour = { 232, 152, 24 }, rows = {
    "................",
    "................",
    "................",
    "................",
    "...####.........",
    "..#....#........",
    ".#..##..#.......",
    ".#.#..#.#######.",
    ".#.#..#.#######.",
    ".#..##..#..#.#..",
    "..#....#...#.#..",
    "...####.........",
    "................",
    "................",
    "................",
    "................",
  } },
  mail = { colour = { 48, 144, 216 }, rows = {
    "................",
    "................",
    "................",
    ".##############.",
    ".##..........##.",
    ".#.#........#.#.",
    ".#..#......#..#.",
    ".#...#....#...#.",
    ".#....#..#....#.",
    ".#.....##.....#.",
    ".#............#.",
    ".#............#.",
    ".##############.",
    "................",
    "................",
    "................",
  } },
  stone = { colour = { 96, 128, 160 }, rows = {
    "................",
    "................",
    "................",
    "......####......",
    "....##....##....",
    "...#.##.....#...",
    "..#.##.......#..",
    "..#..........#..",
    ".#............#.",
    ".#............#.",
    ".#............#.",
    "..#..........#..",
    "...##......##...",
    ".....######.....",
    "................",
    "................",
  } },
  treasure = { colour = { 200, 160, 40 }, rows = {
    "................",
    "................",
    "................",
    ".....######.....",
    "....#..##..#....",
    "...#..#..#..#...",
    "..############..",
    "...#..#..#..#...",
    "....#..##..#....",
    ".....#.##.#.....",
    "......####......",
    ".......##.......",
    "................",
    "................",
    "................",
    "................",
  } },
  held = { colour = { 64, 96, 176 }, rows = {
    "................",
    ".....######.....",
    "....#......#....",
    "....#......#....",
    ".....#....#.....",
    "......#..#......",
    "......####......",
    ".....######.....",
    "....########....",
    "....###..###....",
    "....##....##....",
    "....###..###....",
    "....########....",
    ".....######.....",
    "................",
    "................",
  } },
  battle = { colour = { 224, 104, 48 }, rows = {
    "................",
    ".......##.......",
    "......####......",
    ".....######.....",
    "....########....",
    "...##########...",
    "..############..",
    "......####......",
    "......####......",
    "......####......",
    "......####......",
    "......####......",
    "......####......",
    "......####......",
    "................",
    "................",
  } },
  repel = { colour = { 152, 160, 56 }, rows = {
    "................",
    ".......##.......",
    ".......##.#.#...",
    "......####.#....",
    "......####.#.#..",
    ".....######.....",
    ".....#....#.....",
    ".....######.....",
    ".....#....#.....",
    ".....#.##.#.....",
    ".....#.##.#.....",
    ".....#....#.....",
    ".....#....#.....",
    ".....######.....",
    "................",
    "................",
  } },
  apricorn = { colour = { 176, 112, 48 }, rows = {
    "................",
    ".......##.......",
    "......#..#......",
    "...##########...",
    "..############..",
    "..############..",
    "..#..........#..",
    ".#............#.",
    ".#............#.",
    ".#............#.",
    ".#............#.",
    "..#..........#..",
    "...##......##...",
    ".....######.....",
    "................",
    "................",
  } },
  item = { colour = { 136, 136, 144 }, rows = {
    "................",
    "................",
    "...##########...",
    "..#....##....#..",
    ".#.....##.....#.",
    ".##############.",
    ".#.....##.....#.",
    ".#.....##.....#.",
    ".#.....##.....#.",
    ".#....####....#.",
    ".#.....##.....#.",
    ".#............#.",
    ".##############.",
    "................",
    "................",
    "................",
  } },
}

-- Every item's own drawing (src/ItemArt.lua): Crystal's bag and the items the
-- other Gleaming mods add, each after the item's icon in the modern games, on the
-- slate tile.
ItemIcons.TILE = { 88, 96, 120 }
ItemIcons.ART = require((MODULE or "ItemIcons"):gsub("ItemIcons$", "ItemArt"))

-- Ids of the ITEM pocket that are not what their data says.
ItemIcons.BY_ID = {
  -- Battle items (no field use, no held effect).
  X_ACCURACY = "battle", X_ATTACK = "battle", X_DEFEND = "battle", X_SPECIAL = "battle",
  X_SPEED = "battle", DIRE_HIT = "battle", GUARD_SPEC = "battle", POKE_DOLL = "battle",
  -- Things to sell.
  NUGGET = "treasure", PEARL = "treasure", BIG_PEARL = "treasure", STARDUST = "treasure",
  STAR_PIECE = "treasure", TINYMUSHROOM = "treasure", BIG_MUSHROOM = "treasure",
  SLOWPOKETAIL = "treasure", BRICK_PIECE = "treasure", GOLD_LEAF = "treasure", SILVER_LEAF = "treasure",
  -- Held items Crystal gives no held effect (they act through the species
  -- or the battle's own checks).
  LUCKY_EGG = "held", EXP_SHARE = "held", LIGHT_BALL = "held", THICK_CLUB = "held",
  LUCKY_PUNCH = "held", STICK = "held", DRAGON_FANG = "held", BERSERK_GENE = "held",
  EVERSTONE = "held",
  -- Trade evolution items.
  UP_GRADE = "stone", KINGS_ROCK = "stone", METAL_COAT = "stone", DRAGON_SCALE = "stone",
  -- Sacred Ash heals the whole party from the field menu's CLOSE.
  SACRED_ASH = "medicine",
}

-- The kind of item `id` (its record `def`), one of ItemIcons.KINDS.
function ItemIcons.kind(id, def)
  def = type(def) == "table" and def or {}
  if type(def.iconKind) == "string" and ItemIcons.KINDS[def.iconKind] then return def.iconKind end
  id = tostring(id or def.id or "")
  local pocket = def.pocket
  if pocket == "BALL" then return "ball" end
  if pocket == "KEY_ITEM" then return "key" end
  if pocket == "TM_HM" then return id:sub(1, 3) == "HM_" and "hm" or "tm" end
  local byId = ItemIcons.BY_ID[id]
  if byId then return byId end
  if id:match("MAIL$") then return "mail" end
  if id:match("_APRICORN$") then return "apricorn" end
  if id:match("BERRY") then return "berry" end
  if id:match("REPEL$") then return "repel" end
  if id:match("STONE$") and def.fieldMenu == "ITEMMENU_PARTY" then return "stone" end
  if def.heldEffect and def.heldEffect ~= "HELD_NONE" then return "held" end
  if def.fieldMenu == "ITEMMENU_PARTY" then return "medicine" end
  return "item"
end

-- The tile of item `id`: { key (the drawing's cache key), kind, colour,
-- rows, palette (or nil) }.  An item with a drawing of its own (ART) gets
-- it, on the slate tile; any other, its kind's.  `tint` (or nil): a machine's move type colour, its disc
-- shaded in it.
function ItemIcons.lookup(id, def, tint)
  local kind = ItemIcons.kind(id, def)
  local own = ItemIcons.ART[tostring(id)]
  if own then
    return { key = tostring(id), kind = kind, colour = ItemIcons.TILE, rows = own.rows, palette = own.palette }
  end
  local k = ItemIcons.KINDS[kind]
  if tint and (kind == "tm" or kind == "hm") then
    return { key = kind .. ":" .. table.concat(tint, ","), kind = kind, colour = k.colour, rows = k.rows,
      palette = ItemIcons.tinted(k.palette, tint) }
  end
  return { key = kind, kind = kind, colour = k.colour, rows = k.rows, palette = k.palette }
end

-- A machine's disc (a CD: a glossy face, a white glint, a small hole with a
-- pale ring) in its move's type colour `c` ({ r, g, b }): the shadow in
-- the colour, the face a lighter wash of it.
function ItemIcons.tinted(palette, c)
  local out = {}
  for ch, v in pairs(palette) do out[ch] = v end
  local function mix(t, w)
    return { math.floor(c[1] * t + 255 * w), math.floor(c[2] * t + 255 * w), math.floor(c[3] * t + 255 * w) }
  end
  out.D = mix(0.55, 0.45)
  out.d = { c[1], c[2], c[3] }
  out.S = mix(0.25, 0.75)
  out.H = { 235, 235, 245 }
  out.k = { 40, 40, 56 }
  return out
end

-- True for SIZE strings of SIZE characters.
function ItemIcons.valid(rows)
  if type(rows) ~= "table" or #rows ~= ItemIcons.SIZE then return false end
  for _, row in ipairs(rows) do
    if type(row) ~= "string" or #row ~= ItemIcons.SIZE then return false end
  end
  return true
end

-- The colour of one character of a drawing (0..1 each, and alpha), or nil
-- for a clear pixel.
local WHITE = { 255, 255, 255 }
function ItemIcons.pixel(ch, palette)
  if ch == "#" then return WHITE end
  return palette and palette[ch] or nil
end

-- A tile's drawing (ItemIcons.lookup) as a LOVE image, made once a key:
-- drawn with white, it shows its own colours.
local images = {}
function ItemIcons.image(icon)
  if not (icon and icon.rows) then return nil end
  if images[icon.key] then return images[icon.key] end
  local n = ItemIcons.SIZE
  local data = love.image.newImageData(n, n)
  for y = 1, n do
    local row = icon.rows[y]
    for x = 1, n do
      local c = ItemIcons.pixel(row:sub(x, x), icon.palette)
      if c then data:setPixel(x - 1, y - 1, c[1] / 255, c[2] / 255, c[3] / 255, 1)
      else data:setPixel(x - 1, y - 1, 0, 0, 0, 0) end
    end
  end
  local img = love.graphics.newImage(data)
  img:setFilter("nearest", "nearest")
  images[icon.key] = img
  return img
end

return ItemIcons
