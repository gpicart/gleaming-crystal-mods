-- Gleaming IVs on Gold and Silver (docs/dev/gold-silver-plan.md, pull
-- request 3): the BOTTLE CAP among Goldenrod Game Corner's prizes
-- (src/Prize.lua) and the Hyper Trainer's place per game.  The counter in
-- the real game is tests/drivers/prize.lua's.
--
-- No ROM: the counter's scripts are typed below in the shape gen1recomp's
-- extractor gives them (keys are ROM addresses, jumps name other keys).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Prize = require("mods.gleaming_ivs.src.Prize")
local HyperTrainer = require("mods.gleaming_ivs.src.HyperTrainer")

local MOD = "mods/gleaming_ivs"
local CAP = 251

local function menu()
  return { key = "15:6cc9", flags = 64, dataFlags = 128, cursor = 1, left = 0, top = 2, right = 15, bottom = 11,
    items = { "TM25    5500", "TM14    5500", "TM38    5500", "CANCEL" } }
end
local function ladder(m)
  return {
    { op = "special", id = 79 },
    { op = "loadmenu", menu = m },
    { op = "verticalmenu" },
    { op = "closewindow" },
    { op = "ifequal", value = 1, script = "A:tm25" },
    { op = "ifequal", value = 2, script = "A:tm14" },
    { op = "ifequal", value = 3, script = "A:tm38" },
    { op = "sjump", script = "A:bye" },
  }
end
-- The counter as the extractor gives it: the talk (with its own copy of
-- the menu) runs into the loop, the loop comes back after each prize.
-- `shared`: both hold the same menu table.
local function counter(shared)
  local m = menu()
  local talk = { { op = "faceplayer" }, { op = "opentext" } }
  for _, op in ipairs(ladder(m)) do talk[#talk + 1] = op end
  local s = {
    ["A:talk"] = talk,
    ["A:loop"] = ladder(shared and m or menu()),
    ["A:tm25"] = {
      { op = "checkcoins", args = { 124, 21 } },
      { op = "ifequal", value = 2, script = "A:short" },
      { op = "getitemname", buffer = 0, item = 216 },
      { op = "scall", script = "A:sure" },
      { op = "iffalse", script = "A:bye" },
      { op = "giveitem", item = 216, quantity = 1 },
      { op = "iffalse", script = "A:full" },
      { op = "takecoins", args = { 124, 21 } },
      { op = "sjump", script = "A:thanks" },
    },
    ["A:thanks"] = { { op = "writetext", text = "A:t1" }, { op = "sjump", script = "A:loop" } },
    ["A:bye"] = { { op = "writetext", text = "A:t2" }, { op = "closetext" }, { op = "end" } },
    -- Celadon's counter, another map: never touched.
    ["B:celadon"] = ladder(menu()),
  }
  local maps = {
    GOLDENROD_GAME_CORNER = { objects = { { scriptKey = "A:coins" }, { scriptKey = "A:talk" } } },
    CELADON_GAME_CORNER_PRIZE_ROOM = { objects = { { scriptKey = "B:celadon" } } },
  }
  return s, maps
end

local function count(ops, value)
  local n = 0
  for _, op in ipairs(ops) do
    if op.op == "ifequal" and op.script == Prize.KEY and op.value == value then n = n + 1 end
  end
  return n
end
local function menuOf(ops)
  for _, op in ipairs(ops) do if op.op == "loadmenu" then return op.menu end end
end

-- ------------------------------------------------------------ the counter

for _, shared in ipairs({ false, true }) do
  local tag = shared and " (one menu for both)" or ""
  local s, maps = counter(shared)
  T.check(Prize.apply(s, maps, CAP, 5000), "the row goes in" .. tag)
  for _, key in ipairs({ "A:talk", "A:loop" }) do
    local m = menuOf(s[key])
    T.eq(table.concat(m.items, "|"),
      "TM25       5500|TM14       5500|TM38       5500|BOTTLE CAP 5000|CANCEL",
      key .. ": five rows, the prices lined up" .. tag)
    T.eq(m.left .. "," .. m.top .. "," .. m.right .. "," .. m.bottom, "0,2,18,13",
      key .. ": wider, and taller downwards under the COIN window" .. tag)
    T.eq(count(s[key], 4), 1, key .. ": row 4 leads to the cap, once" .. tag)
    T.eq(s[key][#s[key]].op, "sjump", key .. ": CANCEL still ends the ladder" .. tag)
  end
  local b = s[Prize.KEY]
  T.eq(b[1].args[1] + b[1].args[2] * 256, 5000, "it checks 5000 coins" .. tag)
  T.eq(b[3].item .. "/" .. b[6].item, CAP .. "/" .. CAP, "it names and gives the cap" .. tag)
  T.eq(b[8].args[1] + b[8].args[2] * 256, 5000, "it takes 5000 coins" .. tag)
  T.eq(b[9].script, "A:thanks", "then the TM's own thanks, back to the menu" .. tag)
  T.eq(s["A:tm25"][3].item, 216, "the TM's own branch is not changed" .. tag)
  T.eq(#menuOf(s["B:celadon"]).items, 4, "Celadon's counter is not touched" .. tag)
  T.check(Prize.apply(s, maps, CAP, 5000), "again: still true" .. tag)
  T.eq(#menuOf(s["A:loop"]).items, 5, "again: no second row" .. tag)
  T.eq(count(s["A:loop"], 4) + count(s["A:loop"], 5), 1, "again: no second ifequal" .. tag)
end

local s, maps = counter(false)
T.eq(Prize.apply(s, { GOLDENROD_GAME_CORNER = { objects = {} } }, CAP, 5000), false, "no counter on the map: false")
T.eq(#menuOf(s["A:loop"]).items, 4, "and nothing changed")
T.eq(Prize.apply(s, maps, nil, 5000), false, "no item: false")
T.check(Prize.isTmMenu(menu()), "a TM menu is one")
T.check(not Prize.isTmMenu({ items = { "ABRA       100", "CANCEL" } }), "the Pokemon counter is not")

-- ------------------------------------------------------------ the Hyper Trainer's place

for _, v in ipairs({ "gold", "silver", "crystal" }) do
  local at = HyperTrainer.placeFor(v)
  T.eq(at.map .. " " .. at.npc.x .. "," .. at.npc.y, "GOLDENROD_POKECENTER_1F 9,4", v .. ": Goldenrod's center")
end
T.eq(HyperTrainer.placeFor("ruby").map, "GOLDENROD_POKECENTER_1F", "another game: Crystal's place")

-- ------------------------------------------------------------ in the mod

local data = T.fixtures.fresh()
data.items = data.items or {}
data.items.NUGGET = { id = "NUGGET", name = "NUGGET", index = 145, price = 10000, pocket = "ITEM", pocketId = 1,
  fieldMenu = "ITEMMENU_NOUSE", battleMenu = "ITEMMENU_NOUSE", canToss = true, canSelect = false,
  heldEffect = "HELD_NONE", heldParameter = 0, description = "Made of pure gold.<NEXT>Sell high." }
data.pokemon = data.pokemon or {}
data.moves = data.moves or {}
data.gen2Maps = maps
data.gen2Scripts = s
local run = T.sdk.loadMods({ MOD }, { data = data, generation = 2 })
T.check(run.mods.gleaming_ivs and run.mods.gleaming_ivs.state == "loaded", "the mod loaded")
data = run.data or data
run.loader.events:emit("game.ready", { game = { data = data, save = { party = {} },
  world = { map = { id = "GOLDENROD_GAME_CORNER" } } } })
T.eq(#menuOf(data.gen2Scripts["A:loop"]).items, 5, "without Gleaming Frontier the counter has the cap")
local b = data.gen2Scripts[Prize.KEY]
T.eq(b and b[6].item, data.items.BOTTLE_CAP.index, "the BOTTLE CAP's own index")
run.release()
T.finish("gleaming_ivs prize")
