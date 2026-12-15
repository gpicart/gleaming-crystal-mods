-- The OPTIONS screen's tiles (docs/dev/ui-plan.md, gleaming_menus PR 5),
-- Gleaming Crystal's own (cart/runtime/ui/OptionIcons.lua).
--
-- One 10x10 drawing ('#' white, anything else clear) and one colour per
-- top-level row of OPTIONS: the Gleaming mods' pages in their colour, the
-- engine's rows in slate with a glyph by row id, and the plain gear for a
-- row this mod does not know (another mod's page, or one a newer engine
-- adds).  The lock is the 5x7 glyph of a row another mod holds.  Without
-- LOVE but for OptionIcons.image.
local OptionIcons = {}

OptionIcons.SIZE = 10
OptionIcons.SLATE = { 88, 104, 160 }

local G = {}
OptionIcons.GLYPHS = G
G.gear = { "..........", "...#.#....", ".#.###.#..", "..#####...", ".###.###..", "..#####...", ".#.###.#..",
  "...#.#....", "..........", ".........." }
G.book = { "..........", ".###.###..", "#...#...#.", "#...#...#.", "#...#...#.", "#...#...#.", "#########.",
  "....#.....", "..........", ".........." }
G.sword = { "......##..", ".....###..", "....###...", "...###....", "#.###.....", ".###......", ".##.......",
  "#..#......", "..........", ".........." }
G.star = { "....#.....", "....#.....", "...###....", "#########.", ".#######..", "..#####...", "..#####...",
  ".###.###..", ".#.....#..", ".........." }
G.flag = { ".#........", ".######...", ".######...", ".######...", ".######...", ".#........", ".#........",
  ".#........", ".#........", ".........." }
G.heart = { "..........", ".##..##...", "####.###..", "########..", "########..", ".######...", "..####....",
  "...##.....", "..........", ".........." }
G.fast = { "..........", "#...#.....", "##..##....", "###.###...", "#######...", "###.###...", "##..##....",
  "#...#.....", "..........", ".........." }
G.pad = { "..........", "..........", ".#######..", "#.#...#.#.", "###...#.#.", "#.#..#.##.", "#########.",
  ".##...##..", "..........", ".........." }
G.tv = { "..........", "#########.", "#.......#.", "#.......#.", "#.......#.", "#.......#.", "#########.",
  "...###....", "..#####...", ".........." }
G.brush = { ".......##.", "......###.", ".....###..", "....###...", "...###....", ".###......", "####......",
  "###.......", "#.........", ".........." }
G.note = { "...#####..", "...#####..", "...#...#..", "...#...#..", "...#...#..", ".###.###..", "####.###..",
  ".##...##..", "..........", ".........." }
G.bolt = { ".....##...", "....##....", "...##.....", "..#####...", "....##....", "...##.....", "..##......",
  ".#........", "..........", ".........." }
G.plus = { "..........", "...##.....", "...##.....", ".######...", ".######...", "...##.....", "...##.....",
  "..........", "..........", ".........." }
G.menu = { "..........", "#########.", "..........", "..........", "#########.", "..........", "..........",
  "#########.", "..........", ".........." }
G.eye = { "..........", "..........", "..#####...", ".#.....#..", "#..###..#.", "#..###..#.", ".#.....#..",
  "..#####...", "..........", ".........." }
G.globe = { "...###....", ".##.#.##..", ".#..#..#..", "#########.", "#...#...#.", "#########.", ".#..#..#..",
  ".##.#.##..", "...###....", ".........." }
G.hand = { "...#......", "...#.#....", "...#.#.#..", "...#.#.#..", "#..#####..", "##.#####..", ".#######..",
  "..#####...", "..#####...", ".........." }

OptionIcons.LOCK = { "..#..", ".#.#.", ".#.#.", "#####", "#####", "#####", "....." }

-- By top-level row id: { glyph, colour }.  A `pipeline:` row (the engine's
-- render pipelines, listed after TILT) draws the brush.
OptionIcons.ROWS = {
  ["gleaming.rules"] = { glyph = "sword", colour = { 216, 56, 48 } },
  ["gleaming.battles"] = { glyph = "bolt", colour = { 200, 64, 160 } },
  ["gleaming.exp"] = { glyph = "star", colour = { 64, 144, 248 } },
  ["gleaming.comfort"] = { glyph = "heart", colour = { 48, 168, 96 } },
  ["gleaming.world"] = { glyph = "globe", colour = { 32, 150, 150 } },
  ["gleaming.look"] = { glyph = "eye", colour = { 232, 152, 32 } },
  ["gleaming.mods"] = { glyph = "flag", colour = { 136, 88, 200 } },
  mods = { glyph = "flag" },
  ["group.speed"] = { glyph = "fast" },
  controls = { glyph = "pad" },
  ["group.video"] = { glyph = "tv" },
  ["group.graphics"] = { glyph = "brush" },
  ["group.audio"] = { glyph = "note" },
  performance = { glyph = "bolt" },
  ["group.battle"] = { glyph = "sword" },
  ["group.extras"] = { glyph = "plus" },
  menuAccount = { glyph = "menu" },
  print = { glyph = "menu" },
  touchControls = { glyph = "hand" },
  touchLayout = { glyph = "hand" },
  haptics = { glyph = "hand" },
  hotbar = { glyph = "pad" },
}

-- A row's tile: { glyph (a name in GLYPHS), colour }.  A Gleaming
-- sub-page ("gleaming.comfort.battle") takes its page's tile; any other id
-- the cart does not know is the slate gear.
function OptionIcons.lookup(id)
  local def = OptionIcons.ROWS[id]
  local up = type(id) == "string" and id:match("^gleaming%.") and id or nil
  while not def and up do
    up = up:match("^(.+)%.[^.]+$")
    def = up and OptionIcons.ROWS[up]
  end
  if not def and type(id) == "string" and id:match("^pipeline:") then def = { glyph = "brush" } end
  def = def or { glyph = "gear" }
  return { glyph = def.glyph, colour = def.colour or OptionIcons.SLATE }
end

-- True for SIZE strings of SIZE characters.
function OptionIcons.valid(rows)
  if type(rows) ~= "table" or #rows ~= OptionIcons.SIZE then return false end
  for _, row in ipairs(rows) do
    if type(row) ~= "string" or #row ~= OptionIcons.SIZE then return false end
  end
  return true
end

-- A drawing as a LOVE image, white on clear, made once a glyph.
local images = {}
function OptionIcons.image(name)
  if images[name] then return images[name] end
  local rows = name == "lock" and OptionIcons.LOCK or G[name]
  if not rows then return nil end
  local h, w = #rows, #rows[1]
  local data = love.image.newImageData(w, h)
  for y = 1, h do
    for x = 1, w do
      if rows[y]:sub(x, x) == "#" then data:setPixel(x - 1, y - 1, 1, 1, 1, 1)
      else data:setPixel(x - 1, y - 1, 0, 0, 0, 0) end
    end
  end
  local img = love.graphics.newImage(data)
  img:setFilter("nearest", "nearest")
  images[name] = img
  return img
end

return OptionIcons
