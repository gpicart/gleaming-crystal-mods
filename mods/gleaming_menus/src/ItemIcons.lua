-- The item drawings of the bag (docs/dev/ui-plan.md, gleaming_menus PR 2).
--
-- Crystal has no item icons and Polished Crystal's cannot be shipped, so
-- the bag shows one drawing per KIND of item (the plan's decision 2):
-- a 16x16 drawing ('#' white, anything else clear) on a tile of the kind's
-- colour, in the look of the START phone's icons.  Made with AI as the
-- repository README's "Use of AI" section covers.  Without LOVE but for
-- ItemIcons.image.
--
-- An item's kind comes from Crystal's own item data (pocket, field menu,
-- held effect) and its id, ItemIcons.kind; an item another mod adds can
-- name its kind in an `iconKind` field.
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
  tm = { colour = { 136, 88, 200 }, rows = {
    "................",
    ".....######.....",
    "...##########...",
    "..############..",
    ".##############.",
    ".##############.",
    ".#####....#####.",
    ".#####.##.#####.",
    ".#####.##.#####.",
    ".#####....#####.",
    ".##############.",
    ".##############.",
    "..############..",
    "...##########...",
    ".....######.....",
    "................",
  } },
  hm = { colour = { 88, 72, 168 }, rows = {
    "................",
    ".....######.....",
    "...##########...",
    "..############..",
    ".##############.",
    ".##############.",
    ".#####....#####.",
    ".#####.##.#####.",
    ".#####.##.#####.",
    ".#####....#####.",
    ".##############.",
    ".##############.",
    "..############..",
    "...##########...",
    ".....######.....",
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
    "................",
    "..##........##..",
    "..###......###..",
    "...###....###...",
    "....###..###....",
    ".....######.....",
    "......####......",
    "......####......",
    ".....######.....",
    "....###..###....",
    "...###....###...",
    "..###......###..",
    "..##........##..",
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

-- The tile of item `id`: { kind, colour, rows }.
function ItemIcons.lookup(id, def)
  local kind = ItemIcons.kind(id, def)
  local k = ItemIcons.KINDS[kind]
  return { kind = kind, colour = k.colour, rows = k.rows }
end

-- True for SIZE strings of SIZE characters.
function ItemIcons.valid(rows)
  if type(rows) ~= "table" or #rows ~= ItemIcons.SIZE then return false end
  for _, row in ipairs(rows) do
    if type(row) ~= "string" or #row ~= ItemIcons.SIZE then return false end
  end
  return true
end

-- The kind's drawing as a LOVE image, white on clear, made once a kind.
local images = {}
function ItemIcons.image(kind)
  local def = ItemIcons.KINDS[kind]
  if not def then return nil end
  if images[kind] then return images[kind] end
  local n = ItemIcons.SIZE
  local data = love.image.newImageData(n, n)
  for y = 1, n do
    local row = def.rows[y]
    for x = 1, n do
      if row:sub(x, x) == "#" then data:setPixel(x - 1, y - 1, 1, 1, 1, 1)
      else data:setPixel(x - 1, y - 1, 0, 0, 0, 0) end
    end
  end
  local img = love.graphics.newImage(data)
  img:setFilter("nearest", "nearest")
  images[kind] = img
  return img
end

return ItemIcons
