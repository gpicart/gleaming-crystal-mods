-- Gleaming Daily PR 7 (docs/dev/events-plan.md): the daily missions.
-- The draw, the counters, the board's pages, the prize, the board's place
-- and picture.
--
-- No ROM.  The real game is the driver's (tests/drivers/missions.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local M = require("mods.gleaming_daily.src.Missions")

-- ---------------------------------------------------------- the draw

local full = { rod = true, egg = true, types = { "FIRE", "WATER" }, berries = { "BERRY", "GOLD_BERRY" }, cap = true }
local kindsSeen, itemsSeen = {}, {}
for day = 1, 300 do
  local rows = M.draw(day, 4242, full)
  if #rows ~= 3 then T.check(false, "day " .. day .. ": three missions") end
  local seen = {}
  for _, row in ipairs(rows) do
    if seen[row.kind] then T.check(false, "day " .. day .. ": " .. row.kind .. " twice") end
    seen[row.kind] = true
    kindsSeen[row.kind] = true
    itemsSeen[row.item] = true
    local ok = false
    for _, n in ipairs(M.KINDS[row.kind].ns) do ok = ok or n == row.n end
    if not ok then T.check(false, row.kind .. ": n from its list") end
    if row.kind == "type" and row.type ~= "FIRE" and row.type ~= "WATER" then T.check(false, "type from ctx") end
  end
end
for _, kind in ipairs(M.ORDER) do T.check(kindsSeen[kind], kind .. " drawn some day") end
for _, id in ipairs({ "RARE_CANDY", "PP_UP", "NUGGET", "BERRY", "GOLD_BERRY", "ABILITY_CAP" }) do
  T.check(itemsSeen[id], id .. " a prize some day")
end
T.eq(M.draw(7, 1, full)[2].item, M.draw(7, 1, full)[2].item, "the same day, the same draw")

-- Gleaming Exp's candies: only with ctx.candy (the mod and its jar), sized
-- by the badges.
local function candies(badges)
  local got = {}
  local ctx = { cap = true, candy = true, badges = badges }
  for day = 1, 300 do
    for _, row in ipairs(M.draw(day, 4242, ctx)) do
      if row.candy then got[row.item] = true end
    end
  end
  return got
end
local s0, s5, s9 = candies(2), candies(5), candies(9)
T.check(s0.EXP_CANDY_S and not s0.EXP_CANDY_M and not s0.EXP_CANDY_L, "under 4 badges: S")
T.check(s5.EXP_CANDY_M and not s5.EXP_CANDY_S and not s5.EXP_CANDY_L, "under 8: M")
T.check(s9.EXP_CANDY_M and s9.EXP_CANDY_L and not s9.EXP_CANDY_S, "after: M or L")
for id in pairs(itemsSeen) do T.check(not id:find("EXP_CANDY"), "no candy without the jar: " .. id) end

local bare = {}
local bareKinds = {}
for day = 1, 200 do
  for _, row in ipairs(M.draw(day, 9, bare)) do
    bareKinds[row.kind] = true
    if row.item == "ABILITY_CAP" then T.check(false, "no cap without Gleaming Abilities") end
  end
end
T.check(not bareKinds.fish and not bareKinds.hatch and not bareKinds.type, "no rod, Egg or types: none of those")
T.check(bareKinds.trainers and bareKinds.steps, "the others still")

-- ---------------------------------------------------------- counters, board

local counts = { types = {} }
local rec = { rows = {
  { kind = "trainers", n = 3, item = "NUGGET", base = 0 },
  { kind = "type", n = 1, type = "WATER", item = "BERRY", base = 0 },
  { kind = "steps", n = 1000, item = "PP_UP", base = 0 },
} }
M.bump(counts, "trainers")
M.bump(counts, "type", 1, "FIRE")
M.bump(counts, "steps", 400)
T.eq(M.progress(counts, rec.rows[1]), 1, "one trainer of three")
T.eq(M.progress(counts, rec.rows[2]), 0, "a FIRE catch is not WATER")
local pages = M.board(rec, counts)
T.eq(#pages, 4, "the header and three missions")
T.eq(pages[2], "Beat 3 trainers.\nSo far: 1/3.", "the trainers' page")
T.eq(pages[3], "Catch 1 WATER.\nSo far: 0/1.", "the type's page")
T.eq(#M.toPay(rec, counts), 0, "nothing to pay yet")
M.bump(counts, "steps", 700)
M.bump(counts, "type", 1, "WATER")
local paid = M.toPay(rec, counts)
T.eq(#paid, 2, "two done")
T.eq(#M.toPay(rec, counts), 0, "paid once")
T.eq(M.board(rec, counts)[4], "Walk 1000 steps.\nDone!", "done on the board")
local based = { kind = "steps", n = 1000, base = 1100 }
T.eq(M.progress(counts, based), 0, "the counter's value at the draw is the base")
T.eq(M.board(nil, counts)[1], M.TEXT.none, "no record: get a Pokegear")
for _, row in ipairs({ { kind = "fish", n = 2 }, { kind = "wild", n = 20 }, { kind = "catch", n = 3 },
  { kind = "type", n = 1, type = "ELECTRIC" }, { kind = "hatch", n = 1 } }) do
  local line = M.line(row)
  T.check(#line:gsub("\xc3\xa9", "e") <= 18, line .. ": 18 glyphs")
end
T.eq(M.typesOf({ "R1", "R2" }, { R1 = { A = true }, R2 = { B = true } },
  { A = { types = { "WATER" } }, B = { types = { "FIRE", "WATER" } } })[1], "FIRE", "types sorted, once")

-- ---------------------------------------------------------- the board's place

local function fakeMap(rows)
  return {
    widthCells = #rows[1],
    isWalkableCell = function(_, x, y) return rows[y + 1]:sub(x + 1, x + 1) == "." end,
  }
end
T.eq(M.boardX(fakeMap({ "##########", "###..#...#" })), 6, "a Center: above (6,1)-(7,1)")
T.eq(M.boardX(fakeMap({ "##################", "##############...." })), 14, "the Indigo Plateau's")
T.eq(M.boardX(fakeMap({ "#####", "#.#.#" })), nil, "no two floor cells side by side: no board")
local clear, frame = 0, 0
for half = 1, 2 do
  for y = 0, 15 do
    for x = 0, 15 do
      local c = M.boardPixel(half, x, y)
      if not c then clear = clear + 1 elseif c[1] == 96 and c[2] == 56 then frame = frame + 1 end
    end
  end
end
T.check(clear > 0 and frame > 0, "the picture has a frame and clear rows")

-- With Gleaming Frontier: 3 BP in place of the money.
do
  local board = { rows = { { kind = "trainers", n = 3, item = "PP_UP" } } }
  T.eq(M.board(board, {}, true)[1], "DAILY MISSIONS\nEach: item+3 BP.", "the board says BP")
  T.eq(M.board(board, {})[1], "DAILY MISSIONS\nEach: item+¥1000.", "without it, money")
  for _, k in ipairs({ "headerBP", "completeBP", "toPcBP" }) do
    local body = k == "headerBP" and M.TEXT[k]:format(M.BP)
      or M.TEXT[k]:format("Beat 3 trainers.", "CHRIS", "DRAGON SCALE", M.BP)
    for line in body:gsub("\f", "\n"):gmatch("[^\n]+") do
      T.check(#line <= 18 or line:find("Beat", 1, true), k .. ": \"" .. line .. "\" fits 18")
    end
  end
end

T.finish("gleaming_daily missions")
