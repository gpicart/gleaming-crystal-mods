-- The candy man: a Super Nerd dressed in ice blue (src/CandySprite.lua) in
-- Goldenrod's Underground, every day, behind the first counter from the
-- north, below the Monday bargain man's place, where Crystal's sellers
-- stand (gpicart, 2026-12-15).  The first talk gives the
-- CANDY JAR with one S candy (the jar only when the bag has none); after
-- that he sells the five candies through Crystal's own mart (the pharmacist's
-- kind: an intro, then straight into the list with a quantity) at one yen an
-- Exp. Point.  A size at 99 says the jar is full; the quantity never takes a
-- size past 99.
local CandyMan = {}

CandyMan.MAP = "GOLDENROD_UNDERGROUND"
-- Behind the counter facing the corridor, as the bargain man (7,11), the
-- haircut brothers (7,14) (7,15) and the herb granny (7,21): talked to from
-- (5,12), across the counter.  `sprite` is the base his own is made from.
CandyMan.NPC = { x = 7, y = 12, sprite = "SPRITE_SUPER_NERD", movement = 8 } -- SPRITEMOVEDATA_STANDING_LEFT
CandyMan.MET = "candyManMet"
CandyMan.FIRST = "EXP_CANDY_S"
-- The name on Gleaming Menus' pill.
CandyMan.PILL = "Candies"

local function page(a, b) return { a, b } end
-- 18 glyphs a line.
CandyMan.TEXT = {
  hello = "I'm the CANDY MAN!\fI squeeze EXP.\nPoints into\fsweet CANDIES.\nHere, try some!",
  after = "Come back for\nmore! One yen an\fEXP. Point, no\nmore, no less.",
  intro = { page("CANDIES! One yen", "an EXP. Point!") },
  howMany = page("How many?", ""),
  comeAgain = { page("Sweet dreams!", "") },
  thanks = { page("Here you go!", "Into the JAR!") },
  noMoney = { page("You can't afford", "that, kid.") },
  full = { page("Your JAR can't", "hold any more"), page("hold any more", "of those!") },
  finalPrice = function(qty, name, total)
    return { page(("×%d %s"):format(qty, name), ("¥%d. OK?"):format(total)) }
  end,
}

-- The mart's rows: { id, name, price, size } for the five sizes; `mixed`
-- for Gleaming Menus' cards ("Exp.Candy XS").
function CandyMan.entries(Candy, mixed)
  local out = {}
  for i, size in ipairs(Candy.SIZES) do
    local name = mixed and ("Exp.Candy " .. size.short) or size.name
    out[#out + 1] = { id = size.id, name = name, price = size.price, size = i }
  end
  return out
end

-- How many of size `i` can still go in the jar.
function CandyMan.room(Candy, counts, i)
  return math.max(0, Candy.MAX - (counts[i] or 0))
end

-- The quantity box's top: what the jar takes and the money pays for, at
-- least 1 (so a broke player still hears "can't afford").
function CandyMan.most(room, money, price)
  local afford = price > 0 and math.floor((money or 0) / price) or room
  return math.max(1, math.min(room, afford))
end

return CandyMan
