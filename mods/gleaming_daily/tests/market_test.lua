-- Gleaming Daily PR 8 (docs/dev/events-plan.md): the Underground market
-- and the daily gift.  The draws, the PC's rows, the pages.
--
-- No ROM.  The real game is the driver's (tests/drivers/market.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Market = require("mods.gleaming_daily.src.Market")
local Gift = require("mods.gleaming_daily.src.Gift")

-- ---------------------------------------------------------- the market

local seen = {}
for day = 1, 200 do
  local rows = Market.draw(day, 77)
  if #rows ~= 5 then T.check(false, "day " .. day .. ": five rows") end
  local ids = {}
  for _, r in ipairs(rows) do
    if ids[r.item] then T.check(false, "day " .. day .. ": " .. r.item .. " twice") end
    ids[r.item] = true
    seen[r.item] = true
    if not (r.price and r.price > 0) then T.check(false, r.item .. ": a price") end
  end
end
for _, row in ipairs(Market.POOL) do T.check(seen[row[1]], row[1] .. " on sale some day") end
T.eq(Market.draw(9, 1)[3].item, Market.draw(9, 1)[3].item, "the same day, the same rows")
for _, row in ipairs(Market.draw(5, 5, function(id) return id ~= "SUN_STONE" end)) do
  T.check(row.item ~= "SUN_STONE", "an item the game lacks is never on sale")
end
for _, row in ipairs(Market.POOL) do
  T.check(not row[1]:find("^HP_UP$") and row[1] ~= "PROTEIN" and row[1] ~= "ABILITY_CAP",
    row[1] .. ": nothing a mart sells")
end
local player = { money = 5, bargainShop = { X = true } }
local sold = {}
local view = Market.saveView(player, sold)
view.bargainShop.FIRE_STONE = true
view.money = 1
T.check(sold.FIRE_STONE and not player.bargainShop.FIRE_STONE, "a row sold marks the market's record only")
T.eq(player.money, 1, "the rest is the player's save")
for _, p in ipairs(Market.TEXT.intro) do
  for _, line in ipairs(p) do T.check(#line <= 18, line .. ": 18 glyphs") end
end

-- ---------------------------------------------------------- the gift

local kinds = { item = 0, deco = 0, candy = 0 }
for day = 1, 1000 do
  local g = Gift.draw(day, 3, { 5, 6, 7 })
  kinds[g.kind] = kinds[g.kind] + 1
  if g.item == "RARE_CANDY" then kinds.candy = kinds.candy + 1 end
end
T.check(kinds.candy > 60 and kinds.candy < 140, "a RARE CANDY about one day in ten (" .. kinds.candy .. ")")
T.check(kinds.deco > 320 and kinds.deco < 480, "a decoration about four in ten (" .. kinds.deco .. ")")
for day = 1, 100 do
  if Gift.draw(day, 3, {}).kind ~= "item" then T.check(false, "all owned: an item") end
end
local house = { { id = "withdraw" }, { id = "deposit" }, { id = "toss" }, { id = "mailbox" }, { id = "decoration" } }
local rows = Gift.rows(house)
T.eq(rows[5].id, Gift.ENTRY.id, "MYSTERY GIFT after MAIL BOX")
T.eq(#Gift.rows(rows), 6, "added once")
local bills = { { id = "bills" }, { id = "players" } }
T.eq(#Gift.rows(bills), 2, "not in a Center's PC")
local pages = Gift.pages("A gift has\narrived!\nSURF PIKACHU DOLL\nwas sent home!")
T.eq(#pages, 2, "four lines, two pages")
local attrs = { { action = "SET_UP_BED" }, { action = "PUT_AWAY_BED" }, { action = "SET_UP_DOLL" } }
T.eq(#Gift.giftable(attrs, { [3] = true }), 1, "headers and skipped ones out")

T.finish("gleaming_daily market")
