-- The Exp. Candies (docs/dev/candy-plan.md, pull request 1): the five
-- sizes, the jar that holds them and the arithmetic of a use.  Pure: tested
-- without LOVE (tests/candy_test.lua).
--
-- The candies are not items in the bag.  Each size has a count, at most
-- 99, kept in the mod's save data behind the CANDY JAR key item, as
-- Gleaming Crystal keeps them (its CandyJar.lua, after Polished Crystal's
-- wCandyAmounts).  The sizes give Gleaming's points: XS 100, S 800,
-- M 3,000, L 10,000, XL 30,000.
local Candy = {}

Candy.JAR = "CANDY_JAR"
Candy.JAR_NAME = "CANDY JAR"
Candy.JAR_DESCRIPTION = "Holds EXP.CANDIES.<NEXT>Use on a POKéMON."
Candy.TEMPLATE = "PASS"
Candy.KEY = "candies"
Candy.MAX = 99
Candy.MAX_LEVEL = 100

-- id: what other mods hand to giveCandy; short: the jar's row; name: the
-- candy in a line of text; price: one yen a point (the candy man's).
Candy.SIZES = {
  { id = "EXP_CANDY_XS", short = "XS", name = "EXP.CANDY XS", points = 100, price = 100 },
  { id = "EXP_CANDY_S", short = "S", name = "EXP.CANDY S", points = 800, price = 800 },
  { id = "EXP_CANDY_M", short = "M", name = "EXP.CANDY M", points = 3000, price = 3000 },
  { id = "EXP_CANDY_L", short = "L", name = "EXP.CANDY L", points = 10000, price = 10000 },
  { id = "EXP_CANDY_XL", short = "XL", name = "EXP.CANDY XL", points = 30000, price = 30000 },
}
Candy.INDEX = {}
for i, size in ipairs(Candy.SIZES) do Candy.INDEX[size.id] = i end

Candy.TEXT = {
  which = "Which candy for\n%s? (Lv%d)",
  none = "You don't have\nany.",
  howMany = "How many?\nLv%d → Lv%d",
  confirm = "×%d %s:\nLv%d → Lv%d. Use?",
  noLevel = "×%d %s:\nno new level. Use?",
  gotJar = "%s received\nCANDY JAR.",
  got = "%s received\n%s.",
  full = "The CANDY JAR is\nfull of those.",
}

-- The size of an id ("EXP_CANDY_S" -> its row), or nil.
function Candy.size(id)
  local i = Candy.INDEX[id]
  return i and Candy.SIZES[i] or nil
end

-- The counts as the save keeps them: a list of five numbers, 0 to 99.
-- Anything else in `stored` reads as 0.
function Candy.counts(stored)
  local out = {}
  for i = 1, #Candy.SIZES do
    local n = math.floor(tonumber(type(stored) == "table" and stored[i]) or 0)
    out[i] = math.max(0, math.min(Candy.MAX, n))
  end
  return out
end

-- Adds `n` of size `i` to `counts` (changed in place).  Answers how many
-- went in: never past 99, so a full size takes none.
function Candy.add(counts, i, n)
  if not counts[i] then return 0 end
  local room = Candy.MAX - counts[i]
  local put = math.max(0, math.min(room, math.floor(tonumber(n) or 0)))
  counts[i] = counts[i] + put
  return put
end

-- How many candies of `points` a Pokemon with `exp` can use before it
-- reaches `ceiling` (the experience of Lv 100 or of the level cap): the
-- last one may pass it (the rest is cut), none after.  At most `have` and
-- 99.
function Candy.usable(exp, ceiling, points, have)
  local room = (ceiling or 0) - (exp or 0)
  if room <= 0 or not points or points <= 0 then return 0 end
  local need = math.ceil(room / points)
  return math.max(0, math.min(need, have or 0, Candy.MAX))
end

-- The experience after `n` candies of `points`: never past `ceiling`.
function Candy.after(exp, ceiling, points, n)
  return math.min(ceiling, (exp or 0) + points * (n or 0))
end

-- The jar's row of size `i`: "CANDY S   ×5" (the counts line up).
function Candy.label(i, count)
  local size = Candy.SIZES[i]
  local left = "CANDY " .. size.short
  return left .. string.rep(" ", 10 - #left) .. "×" .. tostring(count or 0)
end

-- The first size the player has any of (the list's cursor), else 1.
function Candy.first(counts)
  for i = 1, #Candy.SIZES do
    if (counts[i] or 0) > 0 then return i end
  end
  return 1
end

return Candy
