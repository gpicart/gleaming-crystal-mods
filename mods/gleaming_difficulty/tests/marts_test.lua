-- Gleaming Difficulty and the items plan's pull request 4
-- (docs/dev/items-plan.md): the marts' battle items on HARD and ULTRA, by
-- badges, through the engine's real MartMenu:buildEntries.
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = "./?.lua;" .. ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path
local FakeMod = dofile("mods/gleaming_difficulty/tests/FakeMod.lua")
local Marts = require("mods.gleaming_difficulty.src.Marts")
local MartMenu = require("src.ui.gen2.MartMenu")

local failures, checks = 0, 0
local function check(ok, fmt, ...)
  checks = checks + 1
  if not ok then
    failures = failures + 1
    io.stderr:write("FAIL: " .. fmt:format(...) .. "\n")
  end
end
local function eq(got, want, what)
  check(got == want, "%s: got %s, want %s", what, tostring(got), tostring(want))
end

-- Crystal's prices for the items the tiers name, and the twelve new ones.
local items = {
  POTION = { name = "POTION", price = 300 }, CHARCOAL = { name = "CHARCOAL", price = 9800 },
  DRAGON_SCALE = { name = "DRAGON SCALE", price = 2100 }, LEFTOVERS = { name = "LEFTOVERS", price = 200 },
  FOCUS_BAND = { name = "FOCUS BAND", price = 200 }, BRIGHTPOWDER = { name = "BRIGHTPOWDER", price = 10 },
  BERRY = { name = "BERRY", price = 10 }, MINT_BERRY = { name = "MINT BERRY", price = 10 },
  GOLD_BERRY = { name = "GOLD BERRY", price = 10 }, MIRACLEBERRY = { name = "MIRACLEBERRY", price = 10 },
}
for _, id in ipairs(Marts.BOOSTERS) do items[id] = items[id] or { name = id, price = 100 } end
local NEW = { "MUSCLE_BAND", "WISE_GLASSES", "SHELL_BELL", "EVIOLITE", "CHOICE_BAND", "CHOICE_SPECS",
  "CHOICE_SCARF", "LIFE_ORB", "FOCUS_SASH", "ROCKY_HELMET", "EXPERT_BELT", "ASSAULT_VEST" }
for _, id in ipairs(NEW) do items[id] = { name = id:gsub("_", " "), price = id == "EVIOLITE" and 2000 or 4000 } end

local function all() return true end
local function none() return false end
local function ids(rows)
  local out = {}
  for _, r in ipairs(rows) do out[#out + 1] = r[1] end
  return " " .. table.concat(out, " ") .. " "
end

-- ------------------------------------------------------------ the tiers

eq(#Marts.BOOSTERS, 17, "seventeen type boosters")
eq(#Marts.rows(2, 0, items, all), 0, "no badge: nothing")
local violet1 = Marts.rows(2, 1, items, all)
eq(#violet1, 19, "one badge at Violet: 17 boosters and two Berries")
local price = {}
for _, r in ipairs(violet1) do price[r[1]] = r[2] end
eq(price.MAGNET, 1000, "a booster at 1000")
eq(price.CHARCOAL, 1000, "Charcoal at 1000 like every booster (Crystal's is 9800)")
eq(price.DRAGON_SCALE, 1000, "Dragon Scale at 1000 too (Crystal's is 2100)")
eq(Marts.sellPrice("CHARCOAL", items.CHARCOAL), 1000, "Charcoal sells on 1000's half")
eq(Marts.sellPrice("MAGNET", items.MAGNET), 100, "a booster cheaper in Crystal keeps its own")
eq(Marts.sellPrice("LEFTOVERS", items.LEFTOVERS), 200, "not a booster: its own price")
eq(price.BERRY, 200, "Berry 200")
eq(price.MINT_BERRY, 250, "Mint Berry 250")
check(not ids(Marts.rows(2, 3, items, all)):find(" LEFTOVERS ", 1, true), "Violet: no second tier")
check(not ids(Marts.rows(3, 8, items, all)):find(" MUSCLE_BAND ", 1, true), "Azalea: no second tier")
local olivine3 = ids(Marts.rows(13, 3, items, all))
for _, id in ipairs({ "LEFTOVERS", "FOCUS_BAND", "BRIGHTPOWDER", "MUSCLE_BAND", "WISE_GLASSES", "SHELL_BELL",
  "EVIOLITE" }) do
  check(olivine3:find(" " .. id .. " ", 1, true), "Olivine at 3 badges sells %s", id)
end
check(not olivine3:find(" GOLD_BERRY ", 1, true), "Gold Berry waits for 4 badges")
local olivineCrystal = ids(Marts.rows(13, 3, items, none))
check(olivineCrystal:find(" LEFTOVERS ", 1, true) and not olivineCrystal:find(" MUSCLE_BAND ", 1, true),
  "without gleaming_items: Crystal's items only")
check(ids(Marts.rows(13, 4, items, all)):find(" GOLD_BERRY ", 1, true), "Gold Berry at 4 badges")
check(ids(Marts.rows(13, 6, items, all)):find(" MIRACLEBERRY ", 1, true), "MiracleBerry at 6 badges")
check(not ids(Marts.rows(13, 6, items, all)):find(" CHOICE_BAND ", 1, true), "Olivine: no Choice items")
eq(#Marts.rows(7, 5, items, all), 0, "Goldenrod 3F at 5 badges: nothing")
local g3 = Marts.rows(7, 6, items, all)
eq(#g3, 8, "Goldenrod 3F at 6 badges: the eight strongest")
eq(#Marts.rows(7, 6, items, none), 0, "...none without gleaming_items")
local indigo = ids(Marts.rows(32, 16, items, all))
check(indigo:find(" CHOICE_SCARF ", 1, true) and indigo:find(" LEFTOVERS ", 1, true)
  and indigo:find(" MAGNET ", 1, true), "Indigo is general and a battle store")
eq(#Marts.rows(0, 16, items, all), 0, "Cherrygrove: nothing")
eq(#Marts.rows(15, 16, items, all), 0, "Mahogany's Rocket shop: nothing")
local sparse = { MAGNET = { name = "MAGNET", price = 100 } }
eq(#Marts.rows(13, 16, sparse, all), 1, "an item the game lacks is never shown")
for _, r in ipairs(Marts.rows(32, 16, items, all)) do
  local floor = Marts.sellPrice(r[1], items[r[1]])
  check(r[2] >= floor, "%s at %d is not under what it sells on, %d", r[1], r[2], floor)
end

-- ------------------------------------------------------------ main.lua

local lists = {}
for i = 1, 34 do lists[i] = { "POTION" } end
lists[14] = { "POTION", "LEFTOVERS" }
local marts = { lists = lists, bargain = {} }
local save = { player = { badges = {}, kantoBadges = {}, money = 0 } }
local mod = FakeMod.new({ gleaming_ai = { request = function() end }, gleaming_evs = {}, gleaming_items = {} })
dofile("mods/gleaming_difficulty/main.lua")(mod)
local function open(martId, martType)
  local m = setmetatable({ items = items, marts = marts, save = save, martId = martId,
    martType = martType or "STANDARD" }, MartMenu)
  m:buildEntries()
  return m.entries
end
eq(#open(13), 2, "NORMAL: Crystal's shelf")
mod.options:set("difficulty", "hard")
eq(#open(13), 2, "HARD, no badge: Crystal's shelf")
for _, n in ipairs({ "ZEPHYRBADGE", "HIVEBADGE", "PLAINBADGE" }) do save.player.badges[n] = true end
local e = open(13)
local count = 0
for _, row in ipairs(e) do if row.id == "LEFTOVERS" then count = count + 1 end end
eq(count, 1, "a row already on the shelf is not repeated")
eq(#e, 2 + 19 + 6, "HARD, 3 badges at Olivine: boosters, Berries and the second tier")
check(e[1].id == "POTION" and e[2].id == "LEFTOVERS", "Crystal's rows stay first")
local last = e[#e]
eq(last.id .. " " .. last.price, "EVIOLITE 2000", "the new rows carry their own price")
eq(#open(13, "BARGAIN"), 0, "the bargain shop is left alone")
-- Selling back: half the shelf price on HARD, half Crystal's on NORMAL.
local function sellPay(id)
  local m = setmetatable({ items = items, marts = marts, save = save, martId = 13,
    martType = "STANDARD", text = {}, sellText = {} }, MartMenu)
  m:offerToSell(id, 1)
  return MartMenu.sellPrice(m.qtyItem.price, 1)
end
eq(sellPay("CHARCOAL"), 500, "HARD: Charcoal sells for 500, not 4900")
eq(sellPay("DRAGON_SCALE"), 500, "HARD: Dragon Scale sells for 500")
eq(sellPay("POTION"), 150, "HARD: anything else sells as in Crystal")
for _, r in ipairs(open(13)) do
  check(r.price >= 2 * sellPay(r.id), "HARD: %s bought at %d sells for no more", r.id, r.price)
end
mod.options:set("difficulty", "ultra")
eq(#open(13), 27, "ULTRA too")
mod.options:set("difficulty", "normal")
eq(#open(13), 2, "back to NORMAL: Crystal's shelf")
eq(sellPay("CHARCOAL"), 4900, "NORMAL: Charcoal sells as in Crystal")

-- ------------------------------------------------------------ the call

local MartCall = require("mods.gleaming_difficulty.src.MartCall")
check(MartCall.due(true, 6, true, {}), "the call is due on HARD with six badges and Gleaming Items")
check(not MartCall.due(false, 16, true, {}), "...never on NORMAL")
check(not MartCall.due(true, 5, true, {}), "...not before six badges")
check(not MartCall.due(true, 6, false, {}), "...not without Gleaming Items")
check(not MartCall.due(true, 6, true, { battle_items = true }), "...said once")
local function holding(keys) return function(k) return keys[k] == true end end
eq(MartCall.who(holding({ laser = true, elm = true }), 41).key, "laser", "Laser calls when he can")
eq(MartCall.who(holding({ laser = true, elm = true }), nil).key, "elm", "without Gleaming Rivals: Elm")
eq(MartCall.who(holding({ elm = true }), 41).contact, 4, "without Laser's number: Elm, contact 4")
eq(MartCall.who(holding({}), 41), nil, "nobody to call")
for key, text in pairs(MartCall.LINES) do
  for line in (text .. "\n"):gmatch("([^\n\v\f]*)[\n\v\f]") do
    local plain = line:gsub("{PLAYER}", "XXXXXXX")
    check(#plain <= 18, "%s's line fits 18 glyphs: %q", key, line)
  end
end
local rows, texts = MartCall.script(MartCall.who(holding({ laser = true }), 41))
eq(rows[1].op .. " " .. tostring(texts[rows[1].text] ~= nil), "writetext true", "the script writes its text")

if failures > 0 then
  io.stderr:write(("%d of %d checks failed\n"):format(failures, checks))
  os.exit(1)
end
print(("marts_test: %d checks passed"):format(checks))
