-- The item drawings of the bag (docs/dev/ui-plan.md, gleaming_menus PR 2).
--
-- Crystal has no item icons and Polished Crystal's cannot be shipped, so
-- the bag shows one drawing per KIND of item (the plan's decision 2):
-- a 16x16 drawing ('#' white, anything else clear) on a tile of the kind's
-- colour, in the look of the START phone's icons.  Made with AI as the
-- repository README's "Use of AI" section covers.  Without LOVE but for
-- ItemIcons.image.
--
-- A drawing may carry a `palette` (a character to { r, g, b }) for drawings
-- in colour: the TM/HM disc, and the balls, each in its own colours
-- (ItemIcons.BALLS), the potions and status heals (ItemIcons.BOTTLES), the
-- Apricorns and Berries (ItemIcons.FRUITS), on a slate tile.  '#' is white in every drawing.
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
  tm = { colour = { 136, 88, 200 }, palette = {
    D = { 232, 232, 244 }, H = { 112, 112, 144 }, S = { 255, 255, 255 }, d = { 168, 168, 196 },
    k = { 48, 40, 72 },
  }, rows = {
    "................",
    ".....kkkkkk.....",
    "...kkDDDDDDkk...",
    "..kDDSSDDDDDDk..",
    "..kDSSDDDDDDdk..",
    ".kDDSDDddDDDDdk.",
    ".kDDDDdHHdDDDdk.",
    ".kDDDdH..HdDDdk.",
    ".kDDDdH..HdDDdk.",
    ".kDDDDdHHdDDddk.",
    ".kDDDDDddDDDddk.",
    "..kDDDDDDDDddk..",
    "..kdDDDDDDdddk..",
    "...kkddddddkk...",
    ".....kkkkkk.....",
    "................",
  } },
  hm = { colour = { 88, 72, 168 }, palette = {
    D = { 232, 232, 244 }, H = { 112, 112, 144 }, S = { 255, 255, 255 }, d = { 168, 168, 196 },
    k = { 48, 40, 72 },
  }, rows = {
    "................",
    ".....kkkkkk.....",
    "...kkDDDDDDkk...",
    "..kDDSSDDDDDDk..",
    "..kDSSDDDDDDdk..",
    ".kDDSDDddDDDDdk.",
    ".kDDDDdHHdDDDdk.",
    ".kDDDdH..HdDDdk.",
    ".kDDDdH..HdDDdk.",
    ".kDDDDdHHdDDddk.",
    ".kDDDDDddDDDddk.",
    "..kDDDDDDDDddk..",
    "..kdDDDDDDdddk..",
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

-- Crystal's balls, each in its own colours.
ItemIcons.BALL_TILE = { 88, 96, 120 }
ItemIcons.BALLS = {
  POKE_BALL = { palette = {
    S = { 255, 160, 150 }, T = { 224, 56, 48 }, W = { 248, 248, 248 }, k = { 40, 40, 48 },
    w = { 200, 204, 216 },
  }, rows = {
    "................",
    ".....kkkkkk.....",
    "...kkTTTTTTkk...",
    "..kTSSTTTTTTTk..",
    "..kTSTTTTTTTTk..",
    ".kTTTTTTTTTTTTk.",
    ".kTTTTkkkkTTTTk.",
    ".kkkkkkWWkkkkkk.",
    ".kWWWWkWWkWWWWk.",
    ".kWWWWWkkWWWWWk.",
    ".kWWWWWWWWWWWWk.",
    "..kWWWWWWWWWWk..",
    "..kwWWWWWWWWwk..",
    "...kkwwwwwwkk...",
    ".....kkkkkk.....",
    "................",
  } },
  GREAT_BALL = { palette = {
    R = { 224, 56, 48 }, S = { 150, 190, 255 }, T = { 48, 104, 216 }, W = { 248, 248, 248 },
    k = { 40, 40, 48 }, w = { 200, 204, 216 },
  }, rows = {
    "................",
    ".....kkkkkk.....",
    "...kkRTTTTRkk...",
    "..kRRRTTTTRRRk..",
    "..kRRRTTTTRRRk..",
    ".kTTTTTTTTTTTTk.",
    ".kTTTTkkkkTTTTk.",
    ".kkkkkkWWkkkkkk.",
    ".kWWWWkWWkWWWWk.",
    ".kWWWWWkkWWWWWk.",
    ".kWWWWWWWWWWWWk.",
    "..kWWWWWWWWWWk..",
    "..kwWWWWWWWWwk..",
    "...kkwwwwwwkk...",
    ".....kkkkkk.....",
    "................",
  } },
  ULTRA_BALL = { palette = {
    S = { 120, 120, 136 }, T = { 48, 48, 56 }, W = { 248, 248, 248 }, Y = { 248, 200, 40 },
    k = { 40, 40, 48 }, w = { 200, 204, 216 },
  }, rows = {
    "................",
    ".....kkkkkk.....",
    "...kkTTTTTTkk...",
    "..kYYSTTTTTYYk..",
    "..kYYTTTTTTYYk..",
    ".kTYYTTTTTTYYTk.",
    ".kTYYTkkkkTYYTk.",
    ".kkkkkkWWkkkkkk.",
    ".kWWWWkWWkWWWWk.",
    ".kWWWWWkkWWWWWk.",
    ".kWWWWWWWWWWWWk.",
    "..kWWWWWWWWWWk..",
    "..kwWWWWWWWWwk..",
    "...kkwwwwwwkk...",
    ".....kkkkkk.....",
    "................",
  } },
  MASTER_BALL = { palette = {
    M = { 248, 248, 248 }, P = { 240, 104, 184 }, S = { 200, 150, 232 }, T = { 128, 56, 176 },
    W = { 248, 248, 248 }, k = { 40, 40, 48 }, w = { 200, 204, 216 },
  }, rows = {
    "................",
    ".....kkkkkk.....",
    "...kkTTTTTTkk...",
    "..kPPSMTTMTPPk..",
    "..kPSTMMMMTTPk..",
    ".kTTTTMTTMTTTTk.",
    ".kTTTTkkkkTTTTk.",
    ".kkkkkkWWkkkkkk.",
    ".kWWWWkWWkWWWWk.",
    ".kWWWWWkkWWWWWk.",
    ".kWWWWWWWWWWWWk.",
    "..kWWWWWWWWWWk..",
    "..kwWWWWWWWWwk..",
    "...kkwwwwwwkk...",
    ".....kkkkkk.....",
    "................",
  } },
  LEVEL_BALL = { palette = {
    R = { 224, 56, 48 }, S = { 120, 120, 136 }, T = { 48, 48, 56 }, W = { 248, 248, 248 },
    Y = { 248, 200, 40 }, k = { 40, 40, 48 }, w = { 200, 204, 216 },
  }, rows = {
    "................",
    ".....kkkkkk.....",
    "...kkTRRRRTkk...",
    "..kTSSRRRRTTTk..",
    "..kTSTRRRRTTTk..",
    ".kTYTTRRRRTTYTk.",
    ".kTTTTkkkkTTTTk.",
    ".kkkkkkWWkkkkkk.",
    ".kWWWWkWWkWWWWk.",
    ".kWWWWWkkWWWWWk.",
    ".kWWWWWWWWWWWWk.",
    "..kWWWWWWWWWWk..",
    "..kwWWWWWWWWwk..",
    "...kkwwwwwwkk...",
    ".....kkkkkk.....",
    "................",
  } },
  LURE_BALL = { palette = {
    R = { 224, 56, 48 }, S = { 150, 200, 248 }, T = { 56, 120, 200 }, W = { 248, 248, 248 },
    k = { 40, 40, 48 }, w = { 200, 204, 216 },
  }, rows = {
    "................",
    ".....kkkkkk.....",
    "...kkTTTTTTkk...",
    "..kTSSTTTTTTTk..",
    "..kRRRRRRRRRRk..",
    ".kTTTTTTTTTTTTk.",
    ".kTTTTkkkkTTTTk.",
    ".kkkkkkWWkkkkkk.",
    ".kWWWWkWWkWWWWk.",
    ".kWWWWWkkWWWWWk.",
    ".kWWWWWWWWWWWWk.",
    "..kWWWWWWWWWWk..",
    "..kwWWWWWWWWwk..",
    "...kkwwwwwwkk...",
    ".....kkkkkk.....",
    "................",
  } },
  MOON_BALL = { palette = {
    S = { 120, 136, 200 }, T = { 40, 56, 120 }, W = { 248, 248, 248 }, Y = { 248, 216, 72 },
    k = { 40, 40, 48 }, w = { 200, 204, 216 },
  }, rows = {
    "................",
    ".....kkkkkk.....",
    "...kkTTTTTYkk...",
    "..kTSYYTTTTTTk..",
    "..kTYYTTTTTYTk..",
    ".kTTYYTTTTTTTTk.",
    ".kTTTYkkkkTTTTk.",
    ".kkkkkkWWkkkkkk.",
    ".kWWWWkWWkWWWWk.",
    ".kWWWWWkkWWWWWk.",
    ".kWWWWWWWWWWWWk.",
    "..kWWWWWWWWWWk..",
    "..kwWWWWWWWWwk..",
    "...kkwwwwwwkk...",
    ".....kkkkkk.....",
    "................",
  } },
  FRIEND_BALL = { palette = {
    R = { 224, 56, 48 }, S = { 160, 224, 150 }, T = { 56, 168, 72 }, W = { 248, 248, 248 },
    k = { 40, 40, 48 }, w = { 200, 204, 216 },
  }, rows = {
    "................",
    ".....kkkkkk.....",
    "...kkTTRRTTkk...",
    "..kTSSRRRRTTTk..",
    "..kTSTTRRTTTTk..",
    ".kTTTTTRRTTTTTk.",
    ".kTTTTkkkkTTTTk.",
    ".kkkkkkWWkkkkkk.",
    ".kWWWWkWWkWWWWk.",
    ".kWWWWWkkWWWWWk.",
    ".kWWWWWWWWWWWWk.",
    "..kWWWWWWWWWWk..",
    "..kwWWWWWWWWwk..",
    "...kkwwwwwwkk...",
    ".....kkkkkk.....",
    "................",
  } },
  LOVE_BALL = { palette = {
    R = { 224, 40, 72 }, S = { 255, 200, 224 }, T = { 240, 128, 176 }, W = { 248, 248, 248 },
    k = { 40, 40, 48 }, w = { 200, 204, 216 },
  }, rows = {
    "................",
    ".....kkkkkk.....",
    "...kkTTTTTTkk...",
    "..kTSSRTTRTTTk..",
    "..kTSRRRRRRTTk..",
    ".kTTTTRRRRTTTTk.",
    ".kTTTTkkkkTTTTk.",
    ".kkkkkkWWkkkkkk.",
    ".kWWWWkWWkWWWWk.",
    ".kWWWWWkkWWWWWk.",
    ".kWWWWWWWWWWWWk.",
    "..kWWWWWWWWWWk..",
    "..kwWWWWWWWWwk..",
    "...kkwwwwwwkk...",
    ".....kkkkkk.....",
    "................",
  } },
  FAST_BALL = { palette = {
    R = { 224, 56, 48 }, S = { 255, 240, 160 }, T = { 248, 200, 40 }, W = { 248, 248, 248 },
    k = { 40, 40, 48 }, w = { 200, 204, 216 },
  }, rows = {
    "................",
    ".....kkkkkk.....",
    "...kkRTTTTRkk...",
    "..kRRRTTTTRRRk..",
    "..kRRRTTTTRRRk..",
    ".kTRRRTTTTRRRTk.",
    ".kTRRRkkkkRRRTk.",
    ".kkkkkkWWkkkkkk.",
    ".kWWWWkWWkWWWWk.",
    ".kWWWWWkkWWWWWk.",
    ".kWWWWWWWWWWWWk.",
    "..kWWWWWWWWWWk..",
    "..kwWWWWWWWWwk..",
    "...kkwwwwwwkk...",
    ".....kkkkkk.....",
    "................",
  } },
  HEAVY_BALL = { palette = {
    N = { 48, 64, 120 }, S = { 208, 212, 224 }, T = { 136, 144, 160 }, W = { 248, 248, 248 },
    k = { 40, 40, 48 }, w = { 200, 204, 216 },
  }, rows = {
    "................",
    ".....kkkkkk.....",
    "...kkTTTTTTkk...",
    "..kTSSTTTTTTTk..",
    "..kNNNNNNNNNNk..",
    ".kNNNNNNNNNNNNk.",
    ".kTTTTkkkkTTTTk.",
    ".kkkkkkWWkkkkkk.",
    ".kWWWWkWWkWWWWk.",
    ".kWWWWWkkWWWWWk.",
    ".kWWWWWWWWWWWWk.",
    "..kWWWWWWWWWWk..",
    "..kwWWWWWWWWwk..",
    "...kkwwwwwwkk...",
    ".....kkkkkk.....",
    "................",
  } },
  PARK_BALL = { palette = {
    G = { 64, 160, 80 }, S = { 255, 240, 170 }, T = { 248, 208, 56 }, W = { 248, 248, 248 },
    k = { 40, 40, 48 }, w = { 200, 204, 216 },
  }, rows = {
    "................",
    ".....kkkkkk.....",
    "...kkTTTTTTkk...",
    "..kTSSGGGGTTTk..",
    "..kTSTGGGGTTTk..",
    ".kTTTTGGGGTTTTk.",
    ".kTTTTkkkkTTTTk.",
    ".kkkkkkWWkkkkkk.",
    ".kWWWWkWWkWWWWk.",
    ".kWWWWWkkWWWWWk.",
    ".kWWWWWWWWWWWWk.",
    "..kWWWWWWWWWWk..",
    "..kwWWWWWWWWwk..",
    "...kkwwwwwwkk...",
    ".....kkkkkk.....",
    "................",
  } },
}

-- Crystal's potions (a round flask under a white sprayer) and status heals
-- (a can under its head), each in its own colours.
local POTION = {
  "................",
  "....kkkkkk......",
  "...kWWWWWWk.....",
  "..kCkWWWWWWk....",
  ".kCCkWWWWWWk....",
  ".kCCkWWWWWWk....",
  "..kkwWWLLWWk....",
  "...kwWLLLwwk....",
  "...kwwLLLwk.....",
  "...kkLLLLLkk....",
  "..kLLLLLLLLLk...",
  ".kLSLLLLLLLLLk..",
  ".kLSLLLLLLLLLk..",
  ".kLLLLLLLLLLDk..",
  "..kDDDDDDDDDk...",
  "...kkkkkkkkk....",
}
local HEAL = {
  "................",
  ".....kkkkkkk....",
  "....kHHHHHHHk...",
  "...kHHHHHHHHk...",
  "..kCkHHHHHHHk...",
  "..kkkkHHHHHHk...",
  "....kkkkkkkkk...",
  "...kBSBBDBBDBk..",
  "...kBSBBDBBDBk..",
  "...kBSBBDBBDBk..",
  "...kBSBBDBBDBk..",
  "...kBSBBDBBDBk..",
  "...kBSBBDBBDBk..",
  "...kDBBBBBBBDk..",
  "....kkkkkkkkk...",
  "................",
}
ItemIcons.BOTTLES = {
  POTION = { palette = {
    C = { 136, 88, 200 }, D = { 95, 61, 140 }, L = { 136, 88, 200 },
    S = { 189, 163, 224 }, W = { 248, 248, 248 }, k = { 40, 40, 48 }, w = { 196, 196, 212 },
  }, rows = POTION },
  SUPER_POTION = { palette = {
    C = { 232, 56, 48 }, D = { 173, 112, 28 }, L = { 248, 160, 40 },
    S = { 251, 202, 136 }, W = { 248, 248, 248 }, k = { 40, 40, 48 }, w = { 196, 196, 212 },
  }, rows = POTION },
  HYPER_POTION = { palette = {
    C = { 232, 56, 48 }, D = { 168, 67, 112 }, L = { 240, 96, 160 },
    S = { 246, 167, 202 }, W = { 248, 248, 248 }, k = { 40, 40, 48 }, w = { 196, 196, 212 },
  }, rows = POTION },
  MAX_POTION = { palette = {
    C = { 248, 200, 40 }, D = { 44, 84, 156 }, L = { 64, 120, 224 },
    S = { 149, 180, 237 }, W = { 248, 248, 248 }, k = { 40, 40, 48 }, w = { 196, 196, 212 },
  }, rows = POTION },
  FULL_RESTORE = { palette = {
    C = { 248, 200, 40 }, D = { 44, 123, 61 }, L = { 64, 176, 88 },
    S = { 149, 211, 163 }, W = { 248, 248, 248 }, k = { 40, 40, 48 }, w = { 196, 196, 212 },
  }, rows = POTION },
  ANTIDOTE = { palette = {
    B = { 152, 200, 56 }, C = { 128, 72, 176 }, D = { 106, 140, 39 },
    H = { 198, 224, 145 }, S = { 198, 224, 145 }, k = { 40, 40, 48 },
  }, rows = HEAL },
  BURN_HEAL = { palette = {
    B = { 232, 104, 48 }, C = { 248, 200, 40 }, D = { 162, 72, 33 },
    H = { 242, 171, 141 }, S = { 242, 171, 141 }, k = { 40, 40, 48 },
  }, rows = HEAL },
  ICE_HEAL = { palette = {
    B = { 112, 192, 240 }, C = { 48, 104, 216 }, D = { 78, 134, 168 },
    H = { 176, 220, 246 }, S = { 176, 220, 246 }, k = { 40, 40, 48 },
  }, rows = HEAL },
  AWAKENING = { palette = {
    B = { 72, 96, 200 }, C = { 248, 216, 72 }, D = { 50, 67, 140 },
    H = { 154, 167, 224 }, S = { 154, 167, 224 }, k = { 40, 40, 48 },
  }, rows = HEAL },
  PARLYZ_HEAL = { palette = {
    B = { 240, 208, 48 }, C = { 224, 128, 32 }, D = { 168, 145, 33 },
    H = { 246, 229, 141 }, S = { 246, 229, 141 }, k = { 40, 40, 48 },
  }, rows = HEAL },
  FULL_HEAL = { palette = {
    B = { 176, 168, 40 }, C = { 224, 56, 48 }, D = { 123, 117, 28 },
    H = { 211, 207, 136 }, S = { 211, 207, 136 }, k = { 40, 40, 48 },
  }, rows = HEAL },
}

-- Crystal's Apricorns and Berries, each fruit in its own colours.
local APRICORN = {
  "................",
  ".......kk.......",
  "......kGGk......",
  "...kkkkGGkkkk...",
  "..kAAAAkkAAAAk..",
  ".kASSAAAAAAAAAk.",
  ".kASAAAAAAAAAAk.",
  ".kAAAAAAAAAAAAk.",
  ".kAAAAAAAAAAAAk.",
  ".kAAAAAAAAAAAdk.",
  ".kAAAAAAAAAAAdk.",
  "..kAAAAAAAAAdk..",
  "..kdAAAAAAAddk..",
  "...kkddddddkk...",
  ".....kkkkkk.....",
  "................",
}
local BERRY = {
  "................",
  ".......kk.......",
  "..kkk.kGGk.kkk..",
  ".kGGGkkGGkkGGGk.",
  "..kkGGGkkGGGkk..",
  "...kkkkkkkkkk...",
  "..kBBBBBBBBBBk..",
  ".kBSSBBBBBBBBBk.",
  ".kBSBBBBdBBBBBk.",
  ".kBBBBBBBBBdBBk.",
  ".kBBBdBBBBBBBBk.",
  ".kBBBBBBBdBBBDk.",
  "..kBBBBBBBBBDk..",
  "...kDBBBBBBDk...",
  "....kkkkkkkk....",
  "................",
}
ItemIcons.FRUITS = {
  BLK_APRICORN = { palette = {
    A = { 72, 72, 84 }, G = { 64, 160, 72 }, S = { 163, 163, 169 },
    d = { 51, 51, 60 }, k = { 40, 40, 48 },
  }, rows = APRICORN },
  BLU_APRICORN = { palette = {
    A = { 64, 112, 216 }, G = { 64, 160, 72 }, S = { 159, 183, 235 },
    d = { 46, 80, 155 }, k = { 40, 40, 48 },
  }, rows = APRICORN },
  GRN_APRICORN = { palette = {
    A = { 88, 184, 72 }, G = { 64, 160, 72 }, S = { 171, 219, 163 },
    d = { 63, 132, 51 }, k = { 40, 40, 48 },
  }, rows = APRICORN },
  PNK_APRICORN = { palette = {
    A = { 240, 128, 176 }, G = { 64, 160, 72 }, S = { 247, 191, 215 },
    d = { 172, 92, 126 }, k = { 40, 40, 48 },
  }, rows = APRICORN },
  RED_APRICORN = { palette = {
    A = { 224, 64, 56 }, G = { 64, 160, 72 }, S = { 239, 159, 155 },
    d = { 161, 46, 40 }, k = { 40, 40, 48 },
  }, rows = APRICORN },
  WHT_APRICORN = { palette = {
    A = { 232, 232, 240 }, G = { 64, 160, 72 }, S = { 243, 243, 247 },
    d = { 167, 167, 172 }, k = { 40, 40, 48 },
  }, rows = APRICORN },
  YLW_APRICORN = { palette = {
    A = { 248, 208, 48 }, G = { 64, 160, 72 }, S = { 251, 231, 151 },
    d = { 178, 149, 34 }, k = { 40, 40, 48 },
  }, rows = APRICORN },
  BERRY = { palette = {
    B = { 224, 64, 64 }, D = { 161, 46, 46 }, G = { 64, 160, 72 },
    S = { 239, 159, 159 }, d = { 123, 35, 35 }, k = { 40, 40, 48 },
  }, rows = BERRY },
  GOLD_BERRY = { palette = {
    B = { 232, 168, 32 }, D = { 167, 120, 23 }, G = { 64, 160, 72 },
    S = { 243, 211, 143 }, d = { 127, 92, 17 }, k = { 40, 40, 48 },
  }, rows = BERRY },
  BITTER_BERRY = { palette = {
    B = { 136, 176, 64 }, D = { 97, 126, 46 }, G = { 64, 160, 72 },
    S = { 195, 215, 159 }, d = { 74, 96, 35 }, k = { 40, 40, 48 },
  }, rows = BERRY },
  BURNT_BERRY = { palette = {
    B = { 232, 112, 40 }, D = { 167, 80, 28 }, G = { 64, 160, 72 },
    S = { 243, 183, 147 }, d = { 127, 61, 22 }, k = { 40, 40, 48 },
  }, rows = BERRY },
  ICE_BERRY = { palette = {
    B = { 120, 192, 240 }, D = { 86, 138, 172 }, G = { 64, 160, 72 },
    S = { 187, 223, 247 }, d = { 66, 105, 132 }, k = { 40, 40, 48 },
  }, rows = BERRY },
  MINT_BERRY = { palette = {
    B = { 72, 208, 168 }, D = { 51, 149, 120 }, G = { 64, 160, 72 },
    S = { 163, 231, 211 }, d = { 39, 114, 92 }, k = { 40, 40, 48 },
  }, rows = BERRY },
  MIRACLEBERRY = { palette = {
    B = { 248, 136, 184 }, D = { 178, 97, 132 }, G = { 64, 160, 72 },
    S = { 251, 195, 219 }, d = { 136, 74, 101 }, k = { 40, 40, 48 },
  }, rows = BERRY },
  MYSTERYBERRY = { palette = {
    B = { 200, 72, 160 }, D = { 144, 51, 115 }, G = { 64, 160, 72 },
    S = { 227, 163, 207 }, d = { 110, 39, 88 }, k = { 40, 40, 48 },
  }, rows = BERRY },
  PRZCUREBERRY = { palette = {
    B = { 248, 224, 72 }, D = { 178, 161, 51 }, G = { 64, 160, 72 },
    S = { 251, 239, 163 }, d = { 136, 123, 39 }, k = { 40, 40, 48 },
  }, rows = BERRY },
  PSNCUREBERRY = { palette = {
    B = { 144, 88, 192 }, D = { 103, 63, 138 }, G = { 64, 160, 72 },
    S = { 199, 171, 223 }, d = { 79, 48, 105 }, k = { 40, 40, 48 },
  }, rows = BERRY },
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

-- The tile of item `id`: { key (the drawing's cache key), kind, colour,
-- rows, palette (or nil) }.  A ball, potion, status heal, Apricorn or Berry
-- Crystal has
-- gets its own drawing, on the slate tile.
function ItemIcons.lookup(id, def)
  local kind = ItemIcons.kind(id, def)
  local own = (kind == "ball" and ItemIcons.BALLS[tostring(id)])
    or (kind == "medicine" and ItemIcons.BOTTLES[tostring(id)])
    or ((kind == "berry" or kind == "apricorn") and ItemIcons.FRUITS[tostring(id)])
  if own then
    return { key = tostring(id), kind = kind, colour = ItemIcons.BALL_TILE, rows = own.rows, palette = own.palette }
  end
  local k = ItemIcons.KINDS[kind]
  return { key = kind, kind = kind, colour = k.colour, rows = k.rows, palette = k.palette }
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
