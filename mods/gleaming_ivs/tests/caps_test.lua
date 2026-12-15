-- Gleaming IVs, Bottle Caps and Hyper Training
-- (docs/dev/casual-cup-shiny-plan.md, section 3, pull request 1): the rule,
-- the two items, the Hyper Trainer's talk on a stand-in for the engine, his
-- place in Goldenrod's Pokemon Center, and the export, with the mod loaded by
-- gen1recomp's own loader.  The talk in the real game is
-- tests/drivers/hyper_trainer.lua's.
--
-- No ROM: NUGGET's record and the species are typed below.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Mon = require("src.battle.gen2.Mon")
local Ivs = require("mods.gleaming_ivs.src.Ivs")
local Caps = require("mods.gleaming_ivs.src.Caps")
local HyperTrainer = require("mods.gleaming_ivs.src.HyperTrainer")

local MOD = "mods/gleaming_ivs"

local function ivs(hp, atk, def, spe, spa, spd)
  return { hp = hp, attack = atk, defense = def, speed = spe, specialAttack = spa, specialDefense = spd }
end
local function show(t)
  if not t then return "nil" end
  local out = {}
  for _, key in ipairs(Caps.STATS) do out[#out + 1] = tostring(t[key]) end
  return table.concat(out, ",")
end

-- ------------------------------------------------------------ the rule

T.eq(show(Caps.train(ivs(25, 31, 10, 31, 30, 18), "defense", 31)), "25,31,31,30,18,31",
  "one stat: only DEFENSE goes to 31 (menu order HP, ATK, DEF, SPA, SPD, SPE)")
T.eq(show(Caps.train(ivs(25, 31, 10, 31, 30, 18), nil, 31)), "31,31,31,31,31,31", "no stat: all six")
T.eq(Caps.train(ivs(25, 31, 10, 31, 30, 18), "attack", 31), nil, "a stat already at 31: nothing changes")
T.eq(Caps.train(Ivs.perfect(), nil, 31), nil, "six 31s: nothing changes")
T.eq(Caps.train(Ivs.zero(), "special", 31), nil, "Crystal's one Special is not a stat here")
T.eq(show(Caps.train({}, "hp", 31)), "31,0,0,0,0,0", "a missing IV is 0")
local before = ivs(1, 2, 3, 4, 5, 6)
Caps.train(before, nil, 31)
T.eq(show(before), "1,2,3,5,6,4", "the IVs given are not changed")
T.eq(Caps.costOf(nil), Caps.GOLD, "all six cost a GOLD CAP")
T.eq(Caps.costOf("speed"), Caps.BOTTLE, "one stat costs a BOTTLE CAP")
local rows = Caps.statRows(ivs(25, 31, 10, 31, 30, 18))
T.eq(rows[1], "HP       25", "the stat rows: name, then the IV")
T.eq(rows[4], "SPCL.ATK 30", "SPCL.ATK, the longest, still has its space")
T.eq(#rows, 6, "six rows")

-- ------------------------------------------------------------ the items

for _, e in ipairs(Caps.LIST) do
  T.check(#e.name <= 12, e.name .. " fits Crystal's twelve letters")
  for line in (e.description .. "<NEXT>"):gmatch("(.-)<NEXT>") do
    T.check(#line:gsub("\195\169", "e") <= 18, e.name .. "'s words fit a line: " .. line)
  end
end
local NUGGET = { id = "NUGGET", name = "NUGGET", index = 145, price = 10000, pocket = "ITEM", pocketId = 1,
  fieldMenu = "ITEMMENU_NOUSE", battleMenu = "ITEMMENU_NOUSE", canToss = true, canSelect = false,
  heldEffect = "HELD_NONE", heldParameter = 0, description = "Made of pure gold.<NEXT>Sell high." }
local gold = Caps.item(NUGGET, Caps.LIST[2])
T.eq(gold.id .. "/" .. gold.name .. "/" .. gold.price, "GOLD_CAP/GOLD CAP/0", "GOLD CAP's record: no price")
T.eq(gold.pocket .. "/" .. gold.fieldMenu .. "/" .. gold.battleMenu, "ITEM/ITEMMENU_NOUSE/ITEMMENU_NOUSE",
  "in the ITEM pocket, used from neither menu")
T.eq(gold.index, nil, "the template's index is not copied")
T.eq(NUGGET.price, 10000, "the template is not changed")

-- ------------------------------------------------------------ the talk

-- A stand-in for the engine: the bag, the answers the player gives, what
-- was said.
local function env(opts)
  local e = { said = {}, asked = {}, bag = opts.bag or {}, max = 31 }
  local answers = opts.answers or {}
  local mon = opts.mon
  e.say = function(text) e.said[#e.said + 1] = text end
  e.ask = function(text, labels)
    e.asked[#e.asked + 1] = text .. "=" .. table.concat(labels, "|")
    return table.remove(answers, 1) or 0
  end
  e.count = function(item) return e.bag[item] or 0 end
  e.take = function(item) e.bag[item] = (e.bag[item] or 0) - 1 end
  e.pickMon = function() return mon end
  e.get = function(m) return m.ivs end
  e.set = function(m, new) m.ivs = new end
  e.name = function() return "TYPHLOSION" end
  e.shops = 0
  e.casual = function() return opts.casual or false end
  e.shop = function() e.shops = e.shops + 1 e.bag.BOTTLE_CAP = (e.bag.BOTTLE_CAP or 0) + 1 end
  return e
end
local function typhlosion() return { ivs = ivs(25, 31, 10, 31, 30, 18) } end

do
  local e = env({ bag = {} })
  T.eq(HyperTrainer.talk(e), "none", "no cap: he sends you away")
  T.eq(#e.said, 2, "his words, then come back")
  T.eq(#e.asked, 0, "and nothing is asked")
end
do
  local m = typhlosion()
  local e = env({ bag = { BOTTLE_CAP = 2 }, mon = m, answers = { 3 } })
  T.eq(HyperTrainer.talk(e), "one:defense", "one BOTTLE CAP: no cap question, the stat menu")
  T.eq(e.asked[1], "Which stat?=HP       25|ATTACK   31|DEFENSE  10|SPCL.ATK 30|SPCL.DEF 18|SPEED    31",
    "the stat menu shows each IV")
  T.eq(show(m.ivs), "25,31,31,30,18,31", "DEFENSE is 31")
  T.eq(e.bag.BOTTLE_CAP, 1, "one BOTTLE CAP taken")
  T.check(e.said[#e.said]:find("a BOTTLE CAP.", 1, true) and e.said[#e.said]:find("TYPHLOSION", 1, true),
    "he names the cap and the Pokemon")
end
do
  local m = typhlosion()
  local e = env({ bag = { BOTTLE_CAP = 1, GOLD_CAP = 1 }, mon = m, answers = { 2 } })
  T.eq(HyperTrainer.talk(e), "all", "both caps: he asks which; GOLD CAP trains all six")
  T.eq(e.asked[1], "Which CAP?=BOTTLE CAP|GOLD CAP", "the caps' menu")
  T.eq(#e.asked, 1, "no stat menu with a GOLD CAP")
  T.eq(show(m.ivs), "31,31,31,31,31,31", "all six are 31")
  T.eq(e.bag.GOLD_CAP .. "/" .. e.bag.BOTTLE_CAP, "0/1", "the GOLD CAP is taken, the BOTTLE CAP kept")
end
do
  local m = typhlosion()
  local e = env({ bag = { BOTTLE_CAP = 1 }, mon = m, answers = { 2 } })
  T.eq(HyperTrainer.talk(e), "maxed", "a stat already at 31")
  T.eq(e.bag.BOTTLE_CAP, 1, "takes nothing")
  local g = env({ bag = { GOLD_CAP = 1 }, mon = { ivs = Ivs.perfect() } })
  T.eq(HyperTrainer.talk(g), "maxed", "six 31s and a GOLD CAP")
  T.eq(g.bag.GOLD_CAP, 1, "takes nothing either")
end
do
  local e = env({ bag = { BOTTLE_CAP = 1, GOLD_CAP = 1 }, mon = typhlosion(), answers = { 0 } })
  T.eq(HyperTrainer.talk(e), "no", "B on the caps' menu")
  local p = env({ bag = { BOTTLE_CAP = 1 } })
  T.eq(HyperTrainer.talk(p), "no", "B on the party menu")
  local s = env({ bag = { BOTTLE_CAP = 1 }, mon = typhlosion(), answers = { 0 } })
  T.eq(HyperTrainer.talk(s), "no", "B on the stat menu")
  T.eq(e.bag.GOLD_CAP + p.bag.BOTTLE_CAP + s.bag.BOTTLE_CAP, 3, "B never takes a cap")
  local egg = env({ bag = { BOTTLE_CAP = 1 }, mon = { isEgg = true, ivs = Ivs.zero() } })
  T.eq(HyperTrainer.talk(egg), "egg", "an Egg is refused")
  T.eq(egg.bag.BOTTLE_CAP, 1, "and keeps the cap")
end

-- CASUAL: BUY / TRAIN / QUIT, the mart, then a training with what he sold.
do
  local plain = env({ bag = {} })
  HyperTrainer.talk(plain)
  T.eq(#plain.asked, 0, "without CASUAL: no BUY / TRAIN / QUIT menu")
  T.eq(plain.shops, 0, "and no mart")
  local m = typhlosion()
  local e = env({ bag = {}, casual = true, mon = m, answers = { 1, 2, 1, 3 } })
  T.eq(HyperTrainer.talk(e), "one:hp", "CASUAL: BUY, then TRAIN with the cap bought, then QUIT")
  T.eq(e.shops, 1, "the mart opened once")
  T.eq(e.asked[1], HyperTrainer.TEXT.ask .. "=BUY|TRAIN|QUIT", "his menu")
  T.eq(e.asked[4]:match("^[^=]+"), HyperTrainer.TEXT.more, "back to his menu after the training")
  T.eq(m.ivs.hp, 31, "the cap trained HP")
  T.eq(e.bag.BOTTLE_CAP, 0, "and was taken")
  T.check(e.said[1]:find(HyperTrainer.TEXT.sells, 1, true) ~= nil, "he says he sells caps")
  T.eq(e.said[#e.said], HyperTrainer.TEXT.hyped, "and the brothers' goodbye")
  local q = env({ bag = {}, casual = true, answers = { 0 } })
  T.eq(HyperTrainer.talk(q), "quit", "CASUAL: B on his menu")
  T.eq(HyperTrainer.PRICES.BOTTLE_CAP .. "/" .. HyperTrainer.PRICES.GOLD_CAP, "100/600", "his prices")
end

-- He is there with CASUAL and Whitney's badge only; the call that says so.
do
  local Call = require("mods.gleaming_ivs.src.Call")
  local plain = { player = { badges = { PLAIN = true } } }
  T.check(HyperTrainer.open(plain, true), "CASUAL and the PLAINBADGE: he is there")
  T.check(HyperTrainer.open({ player = { badges = { [3] = true } } }, true), "the badge by position")
  T.check(not HyperTrainer.open(plain, false), "no CASUAL: not there")
  T.check(not HyperTrainer.open({ player = { badges = { HIVE = true } } }, true), "no PLAINBADGE: not there")
  T.eq(HyperTrainer.PALETTE, 10, "painted green")
  local function holds(set) return function(k) return set[k] == true end end
  T.eq(Call.who(holds({ kris = true, elm = true }), { kris = 31 }).key, "kris", "Kris calls when held")
  T.eq(Call.who(holds({ elm = true }), { kris = 31 }).contact, 4, "else Elm")
  T.eq(Call.who(holds({}), {}), nil, "nobody")
  T.check(Call.lines("kris", true):find("MR.EFFICIENT", 1, true) ~= nil, "with Gleaming EVs: Mr. Efficient too")
  T.check(Call.lines("elm", false):find("MR.EFFICIENT", 1, true) == nil, "without: only the caps")
  for _, key in ipairs({ "kris", "elm" }) do
    for _, eff in ipairs({ true, false }) do
      for l in (Call.lines(key, eff):gsub("[\f\v]", "\n") .. "\n"):gmatch("(.-)\n") do
        T.check(#l:gsub("\195\169", "e"):gsub("{PLAYER}", "PLAYERNAME") <= 18, "the call's line fits: " .. l)
      end
    end
  end
end

-- Every line fits Crystal's text box: 18 glyphs (an accented e is one).
for key in pairs(HyperTrainer.TEXT) do
  local filled = HyperTrainer.line(key, { NAME = "TYPHLOSION", ITEM = "BOTTLE CAP" })
  for l in (filled:gsub("[\f\v]", "\n") .. "\n"):gmatch("(.-)\n") do
    T.check(#l:gsub("\195\169", "e") <= 18, "the line fits: " .. l)
  end
end

-- ------------------------------------------------------------ the mod

local data = T.fixtures.fresh()
data.items = data.items or {}
data.items.NUGGET = NUGGET
data.pokemon.TESTMON = { id = "TESTMON", name = "TESTMON", types = { "NORMAL", "NORMAL" },
  growthRate = "MEDIUM_FAST", dex = 1, genderRatio = 127,
  baseStats = { hp = 80, attack = 82, defense = 83, speed = 80, specialAttack = 100, specialDefense = 100 } }
data.moves.TACKLE = data.moves.TACKLE or { id = "TACKLE", name = "TACKLE", type = "NORMAL", power = 35,
  accuracy = 95, pp = 35, effect = "EFFECT_NORMAL_HIT" }
data.gen2Maps = data.gen2Maps or {}
data.gen2Maps.GOLDENROD_POKECENTER_1F = { id = "GOLDENROD_POKECENTER_1F", objects = {} }
data.gen2Sprites = data.gen2Sprites or {}
data.gen2Sprites.SPRITE_COOLTRAINER_M = {}

local run = T.sdk.loadMods({ MOD }, { data = data, generation = 2 })
local entry = run.mods.gleaming_ivs
T.check(entry ~= nil and entry.state == "loaded", "the mod loaded (" .. tostring(entry and entry.error) .. ")")
data = run.data or data
local exports = run.loader.exports.gleaming_ivs
T.eq(exports.BOTTLE_CAP .. "/" .. exports.GOLD_CAP, "BOTTLE_CAP/GOLD_CAP", "the caps' ids are exported")
for _, e in ipairs(Caps.LIST) do
  local item = data.items[e.id]
  T.eq(item and item.name, e.name, e.id .. " is an item of the game")
  T.check(item and item.index ~= NUGGET.index, e.name .. " has an index of its own")
end

local save = { party = {}, boxes = {}, player = { money = 0 } }
local mon = Mon.new(data, "TESTMON", 50, {})
save.party[1] = mon
run.loader.events:emit("game.ready", { game = { data = data, save = save } })
exports.set(mon, ivs(25, 31, 10, 31, 30, 18), data)
local hp = mon.maxHp
T.eq(show(exports.hyperTrain(mon, "hp", data)), "31,31,10,30,18,31", "hyperTrain(mon, \"hp\")")
T.check(mon.maxHp > hp, "and the stats are worked out again (" .. hp .. " -> " .. mon.maxHp .. ")")
T.eq(exports.hyperTrain(mon, "hp", data), nil, "again: nothing changed, nil")
T.eq(show(exports.hyperTrain(mon, nil, data)), "31,31,31,31,31,31", "hyperTrain(mon, nil): all six")
T.eq(exports.hyperTrain(mon, nil, data), nil, "six 31s: nil")
T.eq(exports.hyperTrain({ isEgg = true, species = "TESTMON", dvs = Ivs.pack(Ivs.zero()) }, nil, data), nil,
  "an Egg: nil")
T.eq(exports.hyperTrain(mon, "special", data), nil, "not a stat: nil")
T.eq(exports.hyperTrain(nil, "hp", data), nil, "no Pokemon: nil")

run.release()
T.finish("gleaming_ivs caps")
