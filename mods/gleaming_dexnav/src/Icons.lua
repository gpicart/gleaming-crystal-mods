-- The DexNav's way tiles: one per way of meeting a Pokemon, at the start of
-- its line on the area screen.  Each is a 12x12 drawing in a few colours on
-- a 16x16 rounded tile tinted with the way's colour.  Gleaming Crystal's
-- own tiles (cart/runtime/ui/DexNavIcons.lua there) were one white shape;
-- these are drawn again with shading.
--
-- A drawing is twelve rows of twelve characters: "." is clear, any other
-- character is a colour of the drawing's `ink` table (RGB, 0-255).
-- Pure data plus `pixels`, so the tests and the mock-up read the same rows.
local Icons = {}

Icons.SIZE, Icons.TILE = 12, 16

local OUTLINE = { 40, 44, 64 }

Icons.WAYS = {
  grass = {
    name = "Grass", tile = { 222, 240, 212 }, edge = { 120, 176, 104 },
    ink = { o = OUTLINE, d = { 48, 128, 56 }, g = { 88, 176, 72 }, l = { 160, 216, 120 } },
    rows = {
      "............",
      "...o....o...",
      "..olo..olo..",
      "..ogo..ogo.o",
      ".oggo.oggolo",
      ".ogdgooggogo",
      "oggdgogdggdo",
      "ogddgogdgddo",
      "odgddodgddgo",
      "odddddddddo.",
      ".oooooooooo.",
      "............",
    },
  },
  cave = {
    name = "Cave", tile = { 236, 226, 212 }, edge = { 168, 136, 104 },
    ink = { o = OUTLINE, b = { 152, 104, 64 }, l = { 200, 160, 112 }, k = { 32, 28, 40 }, d = { 112, 76, 48 } },
    rows = {
      "............",
      "....oooo....",
      "..oollbboo..",
      ".olbbbbbddo.",
      ".olbookbbdo.",
      "olbokkkkbddo",
      "olbkkkkkkbdo",
      "obbkkkkkkddo",
      "obdkkkkkkddo",
      "odddkkkkdddo",
      ".oooooooooo.",
      "............",
    },
  },
  floor = {
    name = "Floor", tile = { 238, 230, 220 }, edge = { 160, 128, 96 },
    ink = { o = OUTLINE, b = { 168, 112, 64 }, l = { 216, 168, 112 }, d = { 120, 80, 48 } },
    rows = {
      "oooooooooooo",
      "ollllbollllb",
      "obbbbdobbbbd",
      "oddddoodddoo",
      "ollbollllbol",
      "obbdobbbbdob",
      "oddoodddddoo",
      "ollllbollllb",
      "obbbbdobbbbd",
      "oddddoodddoo",
      "oooooooooooo",
      "............",
    },
  },
  surf = {
    name = "Surf", tile = { 214, 232, 248 }, edge = { 96, 152, 216 },
    ink = { o = OUTLINE, b = { 48, 112, 208 }, l = { 112, 176, 240 }, w = { 248, 248, 248 } },
    rows = {
      "............",
      "...www......",
      "..wllbw..ww.",
      ".wlbbbbwwlbw",
      ".lbboobbbbbo",
      "obbo..obbbo.",
      "............",
      "...www......",
      "..wllbw..ww.",
      ".wlbbbbwwlbw",
      ".lbboobbbbbo",
      "obbo..obbbo.",
    },
  },
  old = {
    name = "Old Rod", tile = { 240, 230, 214 }, edge = { 176, 136, 96 },
    ink = { o = OUTLINE, r = { 136, 88, 48 }, l = { 192, 144, 96 }, s = { 96, 104, 128 }, h = { 64, 72, 96 } },
    rows = {
      "..........ol",
      ".........olr",
      "........olr.",
      ".......olr.s",
      "......olr..s",
      ".....olr...s",
      "....olr....s",
      "...olr.....s",
      "..orr......s",
      ".orr.......s",
      "oro.....h..s",
      ".o......hhh.",
    },
  },
  good = {
    name = "Good Rod", tile = { 220, 232, 248 }, edge = { 104, 144, 208 },
    ink = { o = OUTLINE, r = { 48, 96, 184 }, l = { 120, 168, 240 }, s = { 96, 104, 128 }, h = { 64, 72, 96 },
      k = { 232, 184, 40 } },
    rows = {
      "..........ol",
      ".........olr",
      "........olr.",
      ".......olr.s",
      "......olr..s",
      ".....olr...s",
      "....olr....s",
      "...okk.....s",
      "..okko.....s",
      ".orr.......s",
      "oro.....h..s",
      ".o......hhh.",
    },
  },
  super = {
    name = "Super Rod", tile = { 248, 222, 218 }, edge = { 216, 104, 88 },
    ink = { o = OUTLINE, r = { 200, 48, 48 }, l = { 248, 120, 104 }, s = { 96, 104, 128 }, h = { 64, 72, 96 },
      k = { 232, 184, 40 }, w = { 248, 248, 248 } },
    rows = {
      "..........ol",
      ".........olr",
      "........olr.",
      ".......olr.s",
      "......olr..s",
      ".....olr...s",
      "...oooo....s",
      "..okwkko...s",
      "..okkkko...s",
      ".orooo.....s",
      "oro.....h..s",
      ".o......hhh.",
    },
  },
  headbutt = {
    name = "Headbutt", tile = { 220, 238, 214 }, edge = { 104, 160, 96 },
    ink = { o = OUTLINE, d = { 40, 112, 64 }, g = { 72, 160, 80 }, l = { 144, 208, 112 }, t = { 136, 88, 48 } },
    rows = {
      "....oooo....",
      "..oollggoo..",
      ".olllgggggo.",
      ".olggggggdo.",
      "olggggggggdo",
      "ogggggggggdo",
      "oggggggggddo",
      ".oggggggddo.",
      "..oodddddo..",
      "....otto....",
      "....otto....",
      "...oooooo...",
    },
  },
  rocksmash = {
    name = "Rock Smash", tile = { 230, 232, 238 }, edge = { 144, 152, 168 },
    ink = { o = OUTLINE, g = { 136, 144, 160 }, l = { 200, 206, 218 }, d = { 88, 96, 112 } },
    rows = {
      "............",
      "............",
      "....oooo....",
      "...ollggo...",
      "..ollgggdo..",
      ".olggodggdo.",
      ".oggggodgdo.",
      "olgggggoddo.",
      "oggggggddddo",
      "odgggggdddo.",
      ".oooooooooo.",
      "............",
    },
  },
}

-- A Poke Ball, 9x9: the bar's count (big) and a caught cell's corner
-- (BALL_SMALL, 7x7).
Icons.BALL = {
  ink = { o = OUTLINE, r = { 224, 56, 48 }, l = { 248, 136, 120 }, w = { 248, 248, 248 }, g = { 200, 206, 218 } },
  rows = {
    "..ooooo..",
    ".olrrrro.",
    "olrrrrrro",
    "orrrowrro",
    "oooowoooo",
    "owwwowwgo",
    "owwwwwwgo",
    ".owwwwgo.",
    "..ooooo..",
  },
}
Icons.BALL_SMALL = {
  ink = Icons.BALL.ink,
  rows = {
    ".ooooo.",
    "olrrrro",
    "orrrrro",
    "ooowooo",
    "owwwwgo",
    "owwwwgo",
    ".ooooo.",
  },
}

-- The tile of a way: the land is grass or a cave's floor.
function Icons.forWay(way)
  if not way then return nil end
  if way.way == "land" then return way.land or (way.cave and "cave") or "grass" end
  return way.way
end

-- A drawing's coloured pixels: { x, y, {r, g, b} } from 0, or nil for a
-- drawing that is not twelve rows of twelve, or uses a colour it lacks.
function Icons.pixels(id)
  local def = Icons.WAYS[id]
  if not def or #def.rows ~= Icons.SIZE then return nil end
  local out = {}
  for y, row in ipairs(def.rows) do
    if #row ~= Icons.SIZE then return nil end
    for x = 1, Icons.SIZE do
      local ch = row:sub(x, x)
      if ch ~= "." then
        local ink = def.ink[ch]
        if not ink then return nil end
        out[#out + 1] = { x - 1, y - 1, ink }
      end
    end
  end
  return out
end

-- The chain's mark (src/Chain.lua): two links, orange.
Icons.LINK = { rows = { "xx.xx", "x.x.x", "xx.xx" }, ink = { x = { 248, 128, 16 } } }

return Icons
