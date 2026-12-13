-- The Underground market: a seller in Goldenrod's Underground, in the
-- shops' corridor, with five rows a day, one of each, through Crystal's own
-- bargain shop (the intro, the buy list, "sold out" for a row bought) with
-- the market's lines.  He opens once the Radio Tower is free; before, he
-- waits for Team Rocket to leave.  Drawn from the day and the trainer ID
-- like every daily event.
--
-- The pool: what no mart of Crystal sells (the six evolution stones, RARE
-- CANDY, PP UP, held items worth holding).  The vitamins stay out: Goldenrod
-- sells them; so does the ABILITY CAP with Gleaming Abilities.
local Today = require((...):gsub("Market$", "Today"))

local Market = {}

Market.SALT = "market"
Market.ROWS = 5
Market.MAP = "GOLDENROD_UNDERGROUND"
-- In the corridor's wide part, by the wall, facing the passers-by.
Market.NPC = { x = 2, y = 17, sprite = "SPRITE_POKEFAN_M", movement = 9 } -- SPRITEMOVEDATA_STANDING_RIGHT
Market.OPEN_EVENT = "EVENT_CLEARED_RADIO_TOWER"

-- { item, price }: a price of the market's own where Crystal's is a selling
-- price only (held items cost 100-200 in Crystal's table).
Market.POOL = {
  { "FIRE_STONE", 2100 }, { "WATER_STONE", 2100 }, { "THUNDERSTONE", 2100 }, { "LEAF_STONE", 2100 },
  { "MOON_STONE", 3000 }, { "SUN_STONE", 3000 },
  { "RARE_CANDY", 4800 }, { "PP_UP", 9800 },
  { "LEFTOVERS", 10000 }, { "AMULET_COIN", 10000 }, { "SCOPE_LENS", 8000 }, { "QUICK_CLAW", 8000 },
  { "KINGS_ROCK", 8000 }, { "FOCUS_BAND", 8000 },
}

local function page(a, b) return { a, b } end
-- 18 glyphs a line.
Market.TEXT = {
  closed = "Psst... I'll open\nmy stall once\fthose ROCKETS are\ngone from town.",
  intro = { page("Psst! Rare goods,", "new every day."), page("One of each, and", "no haggling!") },
  comeAgain = { page("New stock comes", "in tomorrow.") },
  thanks = { page("Pleasure doing", "business!") },
  soldOut = { page("That one's gone.", "Come back"), page("Come back", "tomorrow!") },
}

-- The day's rows: { { item, price } }, ROWS distinct rows of the pool in
-- the pool's order; `has(id)` false drops an item the game lacks.
function Market.draw(day, tid, has)
  local pool = {}
  for _, row in ipairs(Market.POOL) do
    if not has or has(row[1]) then pool[#pool + 1] = row end
  end
  local left = {}
  for i = 1, #pool do left[i] = i end
  local picked = {}
  for i = 1, math.min(Market.ROWS, #pool) do
    picked[#picked + 1] = table.remove(left, Today.roll(#left, day, tid, Market.SALT, i) + 1)
  end
  table.sort(picked)
  local rows = {}
  for _, i in ipairs(picked) do rows[#rows + 1] = { item = pool[i][1], price = pool[i][2] } end
  return rows
end

-- A save that is the player's for everything but `bargainShop`, which is
-- the market's sold set for today (so Crystal's own bargain shop keeps its
-- flags).
function Market.saveView(save, sold)
  return setmetatable({ bargainShop = sold }, {
    __index = save,
    __newindex = function(_, k, v) save[k] = v end,
  })
end

return Market
