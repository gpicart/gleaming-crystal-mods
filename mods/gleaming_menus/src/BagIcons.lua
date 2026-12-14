-- The bag's pocket tiles (docs/dev/ui-plan.md, gleaming_menus PR 2),
-- Gleaming Crystal's own drawings for Crystal's four pockets and the Held
-- items pocket.
--
-- One 10x10 drawing a pocket ('#' white, anything else clear) and one
-- colour.  Made with AI as the repository README's "Use of AI" section
-- covers.  Without LOVE but for BagIcons.image.
local BagIcons = {}

BagIcons.SIZE = 10

-- By pocket id: the name the open tile shows, the colour, the drawing.
BagIcons.POCKETS = {
  ITEM = { name = "Items", colour = { 176, 112, 48 }, rows = {
    "...####...",
    "..#....#..",
    ".########.",
    ".#......#.",
    ".#.####.#.",
    ".#.#..#.#.",
    ".#.####.#.",
    ".#......#.",
    ".########.",
    "..........",
  } },
  BALL = { name = "Balls", colour = { 216, 56, 48 }, rows = {
    "...####...",
    ".##....##.",
    ".#......#.",
    "#...##...#",
    "####..####",
    "#...##...#",
    "#........#",
    ".#......#.",
    ".##....##.",
    "...####...",
  } },
  -- Not one of Crystal's: this mod's Held items pocket (src/Pockets.lua),
  -- Gleaming Crystal's drawing.
  HELD = { name = "Held items", colour = { 48, 112, 208 }, rows = {
    ".#......#.",
    ".#......#.",
    "..#....#..",
    "...#..#...",
    "....##....",
    "...####...",
    "..#.##.#..",
    "..##..##..",
    "..#.##.#..",
    "...####...",
  } },
  KEY_ITEM = { name = "Key items", colour = { 232, 152, 24 }, rows = {
    "..........",
    "..........",
    ".###......",
    "#...#.....",
    "#...######",
    "#...#..#.#",
    ".###...#.#",
    "..........",
    "..........",
    "..........",
  } },
  TM_HM = { name = "TM/HM", colour = { 136, 88, 200 }, rows = {
    "...####...",
    ".########.",
    ".########.",
    "####..####",
    "###....###",
    "###....###",
    "####..####",
    ".########.",
    ".########.",
    "...####...",
  } },
}

-- Not a pocket: the mart's pill (src/MartView.lua), a basket.
BagIcons.POCKETS.MART = { name = "Pok\xc3\xa9 Mart", colour = { 48, 112, 208 }, rows = {
  "..........", ".#......#.", "..#....#..", "##########", "#.#.##.#.#",
  "#.#.##.#.#", ".#.#..#.#.", ".########.", "..........", "..........",
} }
-- The mail's bar (src/MailView.lua): an envelope, Gleaming Crystal's pink.
BagIcons.POCKETS.MAIL = { name = "Mail", colour = { 232, 104, 152 }, rows = {
  "..........", "##########", "##......##", "#.#....#.#", "#..#..#..#",
  "#...##...#", "#........#", "#........#", "##########", "..........",
} }

-- Not pockets: the PC's screens' bar tiles (docs/dev/screens-rest-plan.md,
-- PR 5): the item PC, the elevator's up and down, the decorations' lamp,
-- the Day-Care's egg and the Bank of Mom's coin.  Gleaming Crystal's
-- drawings but the coin.
BagIcons.POCKETS.ITEM_PC = { name = "Item PC", colour = { 64, 112, 168 }, rows = {
  "..........", "#########.", "#.......#.", "#.......#.", "#.......#.",
  "#########.", "....#.....", "..#####...", "..........", "..........",
} }
BagIcons.POCKETS.LIFT = { name = "Elevator", colour = { 104, 120, 152 }, rows = {
  "..........", "....#.....", "...###....", "..#####...", "..........",
  "..........", "..#####...", "...###....", "....#.....", "..........",
} }
BagIcons.POCKETS.LAMP = { name = "Decoration", colour = { 40, 160, 168 }, rows = {
  "..........", "...###....", "..#####...", ".#######..", ".#######..",
  "....#.....", "....#.....", "....#.....", "..#####...", "..........",
} }
BagIcons.POCKETS.EGG = { name = "Day-Care", colour = { 232, 104, 152 }, rows = {
  "..........", "...###....", "..#####...", ".###.###..", ".#######..",
  ".##.####..", ".#######..", "..#####...", "...###....", "..........",
} }
BagIcons.POCKETS.BANK = { name = "Mom's savings", colour = { 200, 148, 32 }, rows = {
  "..######..", ".#......#.", "#..#..#..#", "#...##...#", "#..####..#",
  "#...##...#", "#..####..#", "#...##...#", ".#......#.", "..######..",
} }

BagIcons.DEFAULT = { name = "?", colour = { 136, 136, 144 } }
-- True for SIZE strings of SIZE characters.
function BagIcons.valid(rows)
  if type(rows) ~= "table" or #rows ~= BagIcons.SIZE then return false end
  for _, row in ipairs(rows) do
    if type(row) ~= "string" or #row ~= BagIcons.SIZE then return false end
  end
  return true
end

-- A pocket's tile: { id, name, colour, rows (nil: none) }.  A pocket this
-- mod does not know (another mod's) gets the default grey and its id as name.
function BagIcons.lookup(id)
  local def = BagIcons.POCKETS[id]
  if def then return { id = id, name = def.name, colour = def.colour, rows = def.rows } end
  return { id = id, name = tostring(id or BagIcons.DEFAULT.name), colour = BagIcons.DEFAULT.colour }
end

-- The drawing as a LOVE image, white on clear, made once a pocket.
local images = {}
function BagIcons.image(id)
  local def = BagIcons.POCKETS[id]
  if not def then return nil end
  if images[id] then return images[id] end
  local n = BagIcons.SIZE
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
  images[id] = img
  return img
end

return BagIcons
