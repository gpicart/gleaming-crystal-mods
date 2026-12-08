-- Gleaming Exp PR 1 (docs/dev/options-plan.md): EXP RATE, the mod loaded
-- by gen1recomp's own loader as if Crystal were running (tests/modkit), and
-- a defeated Pokemon's experience paid by the engine's real
-- Battle:awardExperience, through the real `exp.gain` chain.
--
-- No ROM: the two species are typed below in the shape gen1recomp's import
-- writes them.  The real game is the driver's (tests/drivers/exp.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Battle = require("src.battle.gen2.Battle")
local Mon = require("src.battle.gen2.Mon")
local Rate = require("mods.gleaming_exp.src.Rate")
local Share = require("mods.gleaming_exp.src.Share")

local MOD = "mods/gleaming_exp"

-- ---------------------------------------------------------- the rate

T.eq(Rate.apply(110, 100), 110, "100%: Crystal's amount")
T.eq(Rate.apply(110, 75), 82, "75%: floored (82.5 -> 82)")
T.eq(Rate.apply(110, 50), 55, "50%")
T.eq(Rate.apply(110, 25), 27, "25%: floored (27.5 -> 27)")
T.eq(Rate.apply(3, 25), 1, "never below 1 (0.75 -> 1)")
T.eq(Rate.apply(0, 25), 0, "nothing earned stays nothing")
T.eq(Rate.apply(110, 60), 110, "a value the row never holds reads as 100%")
T.eq(Rate.apply(110, nil), 110, "no value: 100%")
T.eq(Rate.normalize("50"), 50, "a number's text is read as the number")
do
  local labels = {}
  for i, c in ipairs(Rate.choices()) do labels[i] = c[1] .. "=" .. c[2] end
  T.eq(table.concat(labels, ","), "100%=100,75%=75,50%=50,25%=25", "the row's four choices, 100% first")
end

-- ---------------------------------------------------------- the real award

local data = {
  pokemon = {
    growthRates = { GROWTH_SLOW = { numerator = 5, denominator = 4, squared = 0, linear = 0, constant = 0 } },
    MACHOP = {
      id = "MACHOP", index = 66, name = "MACHOP",
      baseStats = { hp = 70, attack = 80, defense = 50, speed = 35, specialAttack = 35, specialDefense = 35 },
      types = { "NORMAL", "NORMAL" }, catchRate = 180, baseExp = 75, growthRate = "GROWTH_SLOW",
      genderRatio = 63, levelMoves = { { level = 1, move = "TACKLE" } }, evolutions = {},
    },
    PIDGEY = {
      id = "PIDGEY", index = 16, name = "PIDGEY",
      baseStats = { hp = 40, attack = 45, defense = 40, speed = 56, specialAttack = 35, specialDefense = 35 },
      types = { "NORMAL", "NORMAL" }, catchRate = 255, baseExp = 55, growthRate = "GROWTH_SLOW",
      genderRatio = 127, levelMoves = { { level = 1, move = "TACKLE" } }, evolutions = {},
    },
  },
  moves = { TACKLE = { id = "TACKLE", name = "TACKLE", power = 35, type = "NORMAL", accuracy = 95, pp = 35,
    effect = "EFFECT_NORMAL_HIT" } },
  text = require("tests.gen2_battle_text_fixture")(),
  type_chart = { battleRules = require("tests.gen2_battle_rules_fixture")(),
    types = { NORMAL = { id = "NORMAL", index = 0, category = "physical" } }, matchups = {} },
  items = {
    LUCKY_EGG = { id = "LUCKY_EGG", name = "LUCKY EGG", heldEffect = "HELD_NONE", heldParameter = 0 },
    EXP_SHARE = { id = "EXP_SHARE", name = "EXP.SHARE", heldEffect = "HELD_NONE", heldParameter = 0 },
  },
}

local run = T.sdk.loadMods({ MOD }, { data = data, generation = 2 })
local entry = run.mods.gleaming_exp
T.check(entry ~= nil and entry.state == "loaded", "the mod loaded (" .. tostring(entry and entry.error) .. ")")
local exports = run.loader.exports.gleaming_exp
T.eq(exports.rate(), 100, "EXP RATE is 100% by default")

local function setRate(value)
  run.loader.modOptions = run.loader.modOptions or {}
  run.loader.modOptions.gleaming_exp = run.loader.modOptions.gleaming_exp or {}
  run.loader.modOptions.gleaming_exp.expRate = value
end

local perfect = { attack = 15, defense = 15, speed = 15, special = 15 }
perfect.hp = Mon.hpDV(perfect)
local PLAYER_ID = 31337

local function setShare(value)
  run.loader.modOptions = run.loader.modOptions or {}
  run.loader.modOptions.gleaming_exp = run.loader.modOptions.gleaming_exp or {}
  run.loader.modOptions.gleaming_exp.expShare = value
end

-- One KO of a wild Pidgey 14 against a fresh battle.  `spec` rows:
-- { otId =, item =, participant =, hp =, level =, egg = }.  Returns what
-- each party member gained, the battle's "gained N EXP. Points" amounts and
-- the texts of every event, in order.
local function award(spec)
  local party, participants = {}, {}
  for i, s in ipairs(spec) do
    local mon = Mon.new(data, "MACHOP", s.level or 20, { dvs = perfect })
    mon.otId = s.otId or PLAYER_ID
    mon.item = s.item
    if s.hp then mon.hp = s.hp end
    if s.egg then mon.isEgg = true end
    party[i] = mon
    if s.participant then participants[i] = true end
  end
  local wild = Mon.new(data, "PIDGEY", 14, { dvs = perfect })
  local battle = Battle.new({ data = data, party = party, wild = wild,
    save = { player = { id = PLAYER_ID, badges = {} } },
    random = function(n) return (n or 1) > 1 and 1 or 0 end })
  battle.participants = participants
  local before = {}
  for i, mon in ipairs(party) do before[i] = mon.experience end
  battle:awardExperience(wild)
  local gained, lines, texts = {}, {}, {}
  for i, mon in ipairs(party) do gained[i] = mon.experience - before[i] end
  for _, event in ipairs(battle:takeEvents()) do
    if event.kind == "experience" then lines[#lines + 1] = event.amount end
    texts[#texts + 1] = event.kind .. ":" .. tostring(event.text)
  end
  return gained, lines, texts
end

-- Pidgey 14: floor(55 * 14 / 7) = 110 in Crystal.
local solo = { { participant = true } }
for _, case in ipairs({ { 100, 110 }, { 75, 82 }, { 50, 55 }, { 25, 27 } }) do
  setRate(case[1])
  local gained, lines = award(solo)
  T.eq(gained[1], case[2], ("EXP RATE %d%%: a lone fighter is paid %d"):format(case[1], case[2]))
  T.eq(lines[1], case[2], ("EXP RATE %d%%: and the line says %d"):format(case[1], case[2]))
end

setRate(50)
do
  local gained = award({ { participant = true, otId = 48926, item = "LUCKY_EGG" } })
  -- Crystal: 110 traded -> 165, Lucky Egg -> 247; then 50%.
  T.eq(gained[1], 123, "after Crystal's boosts: traded and Lucky Egg (247), then 50%")
  gained = award({ { participant = true }, { participant = true } })
  T.eq(gained[1], 27, "two fighters: Crystal's split (55 each), then 50%")
  T.eq(gained[2], 27, "both of them")
  gained = award({ { participant = true }, { item = "EXP_SHARE" } })
  -- Crystal: the pool halved (54), each pass 54; then 50%.
  T.eq(gained[1], 27, "the Exp. Share's halved pool, then 50%: the fighter")
  T.eq(gained[2], 27, "and the holder")
end

setRate(25)
do
  -- A foe worth 2 at 25% still pays 1.
  data.pokemon.PIDGEY.baseExp = 1
  local gained = award(solo)
  T.eq(gained[1], 1, "25% of 2 is still 1: never nothing")
  data.pokemon.PIDGEY.baseExp = 55
end

setRate(100)
T.eq(award(solo)[1], 110, "back to 100%: Crystal's amount, from the next Pokemon defeated")

-- ---------------------------------------------------------- EXP SHARE

T.eq(Share.normalize(nil), "held", "EXP SHARE: no value is HELD")
T.eq(Share.normalize("PARTY"), "party", "a label reads as its value")
T.eq(Share.cut(110, 1 / 2), 55, "half")
T.eq(Share.cut(110, 1 / 4), 27, "a quarter, floored")
T.eq(Share.cut(1, 1 / 4), 1, "never below 1")
T.eq(Share.cut(0, 1 / 2), 0, "nothing stays nothing")
do
  local labels = {}
  for i, c in ipairs(Share.choices()) do labels[i] = c[1] .. "=" .. c[2] end
  T.eq(table.concat(labels, ","), "HELD=held,PARTY=party,REDUCED=reduced", "the row's three choices, HELD first")
end
T.eq(exports.share(), "held", "EXP SHARE is HELD by default")

local function restLines(texts)
  local n = 0
  for _, t in ipairs(texts) do
    if t:find("rest of your", 1, true) then n = n + 1 end
  end
  return n
end

setRate(100)
setShare("held")
do
  local gained, _, texts = award({ { participant = true }, { item = "EXP_SHARE" }, {} })
  T.eq(gained[1], 54, "HELD: Crystal's halved pool (54), the fighter")
  T.eq(gained[2], 54, "HELD: the holder")
  T.eq(gained[3], 0, "HELD: the rest get nothing")
  T.eq(restLines(texts), 0, "HELD: no line for the rest")
end

setShare("party")
do
  local gained, lines, texts = award({ { participant = true }, {}, {} })
  T.eq(gained[1], 110, "PARTY: the fighter gets the whole amount")
  T.eq(gained[2], 55, "PARTY: the rest get half")
  T.eq(gained[3], 55, "PARTY: all of the rest")
  T.eq(#lines, 1, "PARTY: one gained line, the fighter's")
  T.eq(restLines(texts), 1, "PARTY: one line for the rest")
  local fighterAt, restAt
  for i, t in ipairs(texts) do
    if t:find("^experience:") and not fighterAt then fighterAt = i end
    if t:find("rest of your", 1, true) then restAt = i end
  end
  T.check(fighterAt and restAt and fighterAt < restAt, "PARTY: the fighter's line comes first")

  gained = award({ { participant = true }, { participant = true }, {} })
  T.eq(gained[1], 110, "PARTY: two fighters, no split: the first")
  T.eq(gained[2], 110, "PARTY: and the second")
  T.eq(gained[3], 55, "PARTY: the rest half")

  gained = award({ { participant = true }, { item = "EXP_SHARE" } })
  T.eq(gained[1], 110, "PARTY: the Exp. Share does nothing, the fighter is not taxed")
  T.eq(gained[2], 55, "PARTY: the holder is one of the rest")

  gained = award({ { participant = true, item = "EXP_SHARE" } })
  T.eq(gained[1], 110, "PARTY: a fighter holding the Share is paid once")

  local _
  gained, _, texts = award({ { participant = true }, { hp = 0 }, { egg = true } })
  T.eq(gained[2], 0, "PARTY: a fainted Pokemon gets nothing")
  T.eq(gained[3], 0, "PARTY: an Egg gets nothing")
  T.eq(restLines(texts), 0, "PARTY: no rest line when none of the rest can be paid")

  _, _, texts = award({ { participant = true }, { level = 100 } })
  T.eq(restLines(texts), 0, "PARTY: no rest line for a rest at level 100")

  gained = award({ { participant = true, otId = 48926 }, { otId = 48926 } })
  T.eq(gained[1], 165, "PARTY: a traded fighter keeps its boost")
  T.eq(gained[2], 82, "PARTY: a traded rest gets half of its boosted amount")
end

setShare("reduced")
do
  local gained, _, texts = award({ { participant = true }, {}, { item = "EXP_SHARE" } })
  T.eq(gained[1], 110, "REDUCED: the fighter gets the whole amount")
  T.eq(gained[2], 27, "REDUCED: the rest a quarter")
  T.eq(gained[3], 27, "REDUCED: the holder too")
  T.eq(restLines(texts), 1, "REDUCED: one line for the rest")
end

setShare("party")
setRate(50)
do
  local gained = award({ { participant = true }, {} })
  T.eq(gained[1], 55, "PARTY + 50%: the fighter")
  T.eq(gained[2], 27, "PARTY + 50%: half, then 50% (55 -> 27)")
end
setRate(100)

-- Stat experience follows the same recipients: the rest get it whole.
do
  local party = {}
  for i = 1, 2 do
    party[i] = Mon.new(data, "MACHOP", 20, { dvs = perfect })
    party[i].otId = PLAYER_ID
  end
  local wild = Mon.new(data, "PIDGEY", 14, { dvs = perfect })
  local battle = Battle.new({ data = data, party = party, wild = wild,
    save = { player = { id = PLAYER_ID, badges = {} } },
    random = function(n) return (n or 1) > 1 and 1 or 0 end })
  battle.participants = { [1] = true }
  local function total(mon)
    local n = 0
    for _, v in pairs(mon.statExp or {}) do n = n + v end
    return n
  end
  local a, b = total(party[1]), total(party[2])
  battle:awardExperience(wild)
  T.check(total(party[2]) - b > 0, "PARTY: the rest earn stat experience")
  T.eq(total(party[2]) - b, total(party[1]) - a, "PARTY: the same stat experience as the fighter")
end

setShare("held")
T.eq(award({ { participant = true }, {} })[2], 0, "back to HELD: Crystal's award from the next Pokemon defeated")

run.release()
T.finish("gleaming_exp")
