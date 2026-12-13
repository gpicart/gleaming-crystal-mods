-- Gleaming Frontier PR 7 (docs/dev/frontier-plan.md): the Battle Arcade.
-- Pure Lua, no ROM: the panels, the boards, the effects on stand-in
-- Pokemon, the points, the roulette's steps and the lines.  The real
-- Arcade (the desk, the roulette, seven battles, a save between two) is the
-- driver's (tests/drivers/arcade.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Arcade = require("mods.gleaming_frontier.src.annex.Arcade")
local ArcadeBoard = require("mods.gleaming_frontier.src.annex.ArcadeBoard")
local ArcadeScenes = require("mods.gleaming_frontier.src.annex.ArcadeScenes")
local Maps = require("mods.gleaming_frontier.src.annex.Maps")
local Scenes = require("mods.gleaming_frontier.src.annex.Scenes")

local function first() return 0 end

-- ------------------------------------------------------------- the panels
T.eq(Arcade.panel("HP_DOWN:foe").who, "foe", "a panel's side")
T.eq(Arcade.panel("SUN").who, "both", "a one-side panel leaves it out")
T.eq(Arcade.panel("SUN:player"), nil, "the sun hits both or none")
T.eq(Arcade.panel("JUNK"), nil, "an unknown effect")
for _, id in ipairs(Arcade.allPanels()) do
  local p = Arcade.panel(id)
  T.check(p ~= nil, id .. " reads back")
  T.check(#p.def.short <= 4, id .. ": the CRYSTAL label fits 4")
  T.check(#Arcade.says(p) <= 18, id .. ": its line fits 18 (" .. Arcade.says(p) .. ")")
end
T.eq(Arcade.says(Arcade.panel("POISON:foe")), "FOE'S: POISONED", "a side's line")
T.eq(Arcade.says(Arcade.panel("RAIN")), "RAIN", "the weather's line")
T.eq(Arcade.lean(Arcade.panel("POISON:foe")), "good", "a foe poisoned is good")
T.eq(Arcade.lean(Arcade.panel("ATK_UP:foe")), "bad", "a foe boosted is bad")
T.eq(Arcade.lean(Arcade.panel("BP_DOWN")), "bad", "fewer points are bad")
T.eq(Arcade.lean(Arcade.panel("SWAP")), "neutral", "the swap is neither")

-- ------------------------------------------------------------- the boards
for streak = 0, 50, 7 do
  local b = Arcade.board(streak, true)
  T.eq(#b, 16, "sixteen panels at streak " .. streak)
  for _, id in ipairs(b) do T.check(Arcade.panel(id) ~= nil, id .. " is a panel") end
  for _, id in ipairs(Arcade.board(streak, false)) do T.neq(id, "HAIL", "no hail without it") end
end
T.eq(Arcade.band(6), 1, "streak 6, the first board")
T.eq(Arcade.band(7), 2, "streak 7, the second")
T.eq(Arcade.band(99), 5, "the last board")
local good = 0
for _, id in ipairs(Arcade.board(0)) do if Arcade.lean(Arcade.panel(id)) == "good" then good = good + 1 end end
T.eq(good, 9, "the first board leans your way")
local shuffled = Arcade.shuffle(Arcade.board(0), function(n) return n - 1 end)
T.eq(#shuffled, 16, "the shuffle keeps every panel")
T.eq(Arcade.speed(1), 24, "the first challenge spins slowly")
T.eq(Arcade.speed(9), 5, "and faster later")

-- ------------------------------------------------------------- the effects
local function mons()
  return {
    { species = "A", hp = 100, maxHp = 100 },
    { species = "B", hp = 81, maxHp = 81, item = "LEFTOVERS" },
  }
end
local mine, foes = mons(), mons()
local types = { A = { "FIRE" }, B = { "WATER" } }
local ctx = { typesOf = function(m) return types[m.species] end, random = first }
T.eq(Arcade.applyMons(Arcade.panel("HP_DOWN:foe"), { player = mine, foe = foes }, ctx), 2, "two foes halved")
T.eq(foes[1].hp, 50, "half of 100")
T.eq(foes[2].hp, 40, "half of 81, down")
T.eq(mine[1].hp, 100, "yours untouched")
T.eq(Arcade.applyMons(Arcade.panel("BURN:both"), { player = mine, foe = foes }, ctx), 2, "a Fire type is not burned")
T.eq(mine[1].status, nil, "Fire: no burn")
T.eq(mine[2].status, "burn", "Water: burned")
mine = mons()
Arcade.applyMons(Arcade.panel("SLEEP:player"), { player = mine, foe = {} }, ctx)
T.eq(mine[1].status, "sleep", "asleep")
T.eq(mine[1].statusTurns, 1, "for the rolled turns")
mine = mons()
T.eq(Arcade.applyMons(Arcade.panel("BERRY:player"), { player = mine, foe = {} }, ctx), 1, "only an empty hand")
T.eq(mine[1].item, Arcade.BERRY, "a GOLD BERRY")
T.eq(mine[2].item, "LEFTOVERS", "a held item stays")
local m2, f2 = Arcade.swap(Arcade.panel("SWAP"), "mine", "foes")
T.eq(m2, "foes", "the swap gives you their team")
T.eq(f2, "mine", "and them yours")
T.eq(Arcade.field(Arcade.panel("SUN")).weather, "sun", "the sun on the field")
T.eq(Arcade.field(Arcade.panel("ATK_UP:foe")).stages.enemy.attack, 1, "a stage on the foe's side")
T.eq(Arcade.field(Arcade.panel("POISON:foe")), nil, "no field for a status")
T.eq(Arcade.levels(Arcade.panel("LEVEL_UP:foe")).foe, 55, "the foes at 55")
T.eq(Arcade.levels(Arcade.panel("LEVEL_DOWN:player")).player, 45, "yours at 45")
local act = { points = 2 }
T.eq(Arcade.applyPoints(Arcade.panel("BP_DOWN"), act), -2, "never below 0")
T.eq(act.points, 0, "0 points")
T.eq(Arcade.applyPoints(Arcade.panel("BP_UP"), act), 3, "3 more")

-- ------------------------------------------------------------- the points
local run = 0
for b = 0, 6 do run = run + Arcade.points(0, b) end
T.eq(run, 20, "a first challenge pays 20")
T.eq(Arcade.points(300, 0), Arcade.MAX_POINTS, "8 at most")
T.eq(Arcade.tiers(0)[1], 0, "the first challenge's foes are small")
T.eq(Arcade.tiers(100)[1], 3, "the late ones big")

local s = Arcade.state(nil)
Arcade.start(s, { 1, 2, 3 }, {})
T.eq(s.challenges, 1, "one challenge")
local p, done = Arcade.win(s)
T.eq(p, 1, "the first win pays 1")
T.eq(done, false, "one of seven")
for _ = 2, 6 do Arcade.win(s) end
done = select(2, Arcade.win(s))
T.eq(done, true, "seven end it")
T.eq(Arcade.finish(s, "won"), 20, "20 BP")
T.eq(s.streak, 7, "the streak goes on")
Arcade.start(s, { 1, 2, 3 }, {})
T.eq(Arcade.win(s), 2, "the second challenge pays more")
Arcade.finish(s, "lost")
T.eq(s.streak, 0, "a loss ends the streak")
T.eq(s.record, 8, "the record stays")

-- ------------------------------------------------------------- the foes
local sets = {}
for i = 1, 12 do sets[i] = { species = "S" .. math.floor((i + 1) / 2), tier = i <= 8 and 0 or 3 } end
local team = ArcadeScenes.pickTeam(sets, { 0 }, {}, first)
T.eq(#team, 3, "three sets")
local seen = {}
for _, i in ipairs(team) do
  T.eq(sets[i].tier, 0, "of the challenge's tiers")
  T.check(not seen[sets[i].species], "no species twice")
  seen[sets[i].species] = true
end
team = ArcadeScenes.pickTeam(sets, { 0 }, { 1, 3, 5, 7 }, first)
for _, i in ipairs(team) do T.check(i % 2 == 0, "the last ones skipped while others are left") end
T.eq(#ArcadeScenes.pickTeam(sets, { 0 }, { 1, 2, 3, 4, 5, 6, 7, 8 }, first), 3, "the last ones again when nothing else")

-- ------------------------------------------------------------- the owners
local Hall = require("mods.gleaming_frontier.src.annex.Hall")
local function mon(sp, v) return { species = sp, dvs = { attack = v, defense = v, speed = v, special = v } } end
local party = { mon("A", 1), mon("A", 1), mon("C", 3), mon("B", 2) }
local owners = { Hall.ownerOf(party[1]), Hall.ownerOf(party[2]), Hall.ownerOf(party[4]) }
local slots = ArcadeScenes.slotsOf(owners, { party[4], party[1], party[3], party[2] })
T.eq(slots and table.concat(slots, ","), "2,4,1", "found again in a new order, twins apart")
T.eq(ArcadeScenes.slotsOf(owners, { party[1], party[4] }), nil, "one missing")

-- ------------------------------------------------------------- the board
T.eq(ArcadeBoard.next(16, 16), 1, "the cursor wraps")
local x, y = ArcadeBoard.cell(6)
T.eq(x, 5, "panel 6's column")
T.eq(y, 4, "panel 6's row")
T.eq(ArcadeBoard.title(3), "BATTLE 3/7", "the battle's number")
local stopped
local board = ArcadeBoard.new(nil, { board = Arcade.board(0), speed = 2, onStop = function(id) stopped = id end })
board:tick(false)
board:tick(false)
T.eq(board.index, 2, "a step every `speed` frames")
board:tick(true)
for _ = 1, ArcadeBoard.BLINKS * 2 * ArcadeBoard.BLINK_FRAMES do board:tick(false) end
T.eq(stopped, Arcade.board(0)[2], "A stops it on its panel")

-- ------------------------------------------------------------- the maps
do
  local recs = Maps.records()
  T.eq(#recs, 3, "the lobby and two rooms")
  T.eq(recs[3].map, 108, "the Arcade's room is 108")
  local scripts = Scenes.scripts(Maps)
  T.check(scripts[Maps.key("arcadeDesk")] ~= nil, "the Arcade's desk script")
  T.check(scripts[Maps.key("arcadeRoom")] ~= nil, "its room's")
end

-- ------------------------------------------------------------- the lines
for k, text in pairs(ArcadeScenes.TEXT) do
  for line in (text .. "\n"):gmatch("([^\n\v\f]*)[\n\v\f]") do
    local plainLine = line:gsub("\195\169", "e"):gsub("{%u+}", "")
    T.check(#plainLine <= 18, ("%s: %q fits"):format(k, line))
  end
end

T.finish("gleaming_frontier arcade")
