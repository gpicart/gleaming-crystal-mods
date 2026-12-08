-- Gleaming EVs, PR 1 (docs/dev/evs-plan.md): the rules, the stats formula
-- on the engine's real Mon.stats, the conversion of a save in progress, the
-- link packet, and the mod loaded by gen1recomp's own loader as if Crystal
-- were running (tests/modkit).
--
-- No ROM: the one species the tests need is typed below, in the shape
-- gen1recomp's import writes it.  The real game is the driver's
-- (tests/drivers/evs.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Mon = require("src.battle.gen2.Mon")
local Protocol = require("src.link.Protocol")
local Battle = require("src.battle.gen2.Battle")
local Evs = require("mods.gleaming_evs.src.Evs")
local Yields = require("mods.gleaming_evs.src.Yields")

local MOD = "mods/gleaming_evs"

-- Crystal's formula, typed from the engine's own comment, to compare with.
local function crystalStat(base, dv, level, exp)
  local term = math.floor(math.min(255, math.ceil(math.sqrt(exp))) / 4)
  return math.floor(((base * 2 + dv * 2 + term) * level) / 100) + 5
end

-- ---------------------------------------------------------- the rules

T.eq(Evs.MAX, 252, "252 a stat")
T.eq(Evs.TOTAL, 510, "510 in all")
T.check(Evs.isEvs({ hp = 0, attack = 0, defense = 0, speed = 0, specialAttack = 0, specialDefense = 0 }),
  "six keys are EVs")
T.check(not Evs.isEvs({ hp = 0, attack = 0, defense = 0, speed = 0, special = 0 }),
  "Crystal's five words are not")
T.check(not Evs.isEvs({ hp = 0, special = 0, specialAttack = 4 }), "a `special` word is Crystal's, whatever else")
T.check(not Evs.isEvs(nil), "no table is not EVs")

do
  local l = Evs.legal({ hp = 300, attack = 252, defense = 252, speed = 252, specialAttack = -5, specialDefense = 7.9 })
  T.eq(l.hp, 252, "legal: a stat over 252 is cut to 252")
  T.eq(l.attack, 252, "legal: HP and Attack fill 504 first (Evs.ORDER)")
  T.eq(l.defense, 6, "legal: Defense gets the 6 left")
  T.eq(l.speed + l.specialAttack + l.specialDefense, 0, "legal: and the rest nothing")
  local f = Evs.legal({ hp = 252, attack = 252, speed = 252 }, { "speed", "attack" })
  T.eq(f.speed .. "," .. f.attack .. "," .. f.hp, "252,252,6", "legal: `first` keeps Speed and Attack before HP")
  T.eq(Evs.total(f), 510, "legal: 510 in all")
  T.eq(f.specialDefense, 0, "legal: a missing stat is 0, and every key is there")
  local small = Evs.legal({ hp = 4, speed = 100 })
  T.eq(Evs.total(small), 104, "legal: a spread within the limits stays as it is")
end

do
  local maxed = { hp = 65535, attack = 65535, defense = 65535, speed = 65535, special = 65535 }
  local c = Evs.fromStatExp(maxed)
  T.eq(Evs.total(c), 510, "conversion: a maxed Crystal Pokemon ends at exactly 510")
  T.eq(c.hp .. "," .. c.attack .. "," .. c.specialAttack .. "," .. c.specialDefense, "85,85,85,85",
    "conversion: six 252s cut in proportion, 85 each")
  local p = Evs.fromStatExp({ hp = 65535, attack = 65535, defense = 0, speed = 10000, special = 2500 })
  -- 252, 252, 0, 100, 50, 50 = 704 -> *510/704 = 182.5, 182.5, 0, 72.4, 36.2, 36.2
  T.eq(p.hp .. "," .. p.attack .. "," .. p.defense .. "," .. p.speed .. "," .. p.specialAttack .. ","
    .. p.specialDefense, "183,183,0,72,36,36",
    "conversion: in proportion, the two points lost to the floors to the largest remainders")
  T.eq(Evs.total(p), 510, "conversion: exactly 510")
  local u = Evs.fromStatExp({ hp = 2500, attack = 1, defense = 0, speed = 0, special = 10000 })
  T.eq(u.hp .. "," .. u.attack .. "," .. u.specialAttack .. "," .. u.specialDefense, "50,1,100,100",
    "conversion: ceil(sqrt(exp)), the Special word to both special stats")
  T.eq(Evs.total(Evs.fromStatExp(nil)), 0, "conversion: no table is six zeros")
end

do
  local s = Evs.toStatExp({ hp = 100, attack = 100, defense = 0, speed = 3, specialAttack = 40, specialDefense = 115 })
  T.eq(s.hp .. "," .. s.attack .. "," .. s.defense .. "," .. s.speed .. "," .. s.special, "10000,10000,0,9,13225",
    "the link words: each EV squared, the stronger special stat for Special")
  local back = Evs.fromStatExp(s)
  T.eq(back.hp .. "," .. back.attack .. "," .. back.speed .. "," .. back.specialAttack, "100,100,3,115",
    "and read back, the same EVs (the stronger special stat in both)")
end

-- ---------------------------------------------------------- the mod

local data = T.fixtures.fresh()
data.pokemon.TESTMON = { id = "TESTMON", name = "TESTMON", types = { "NORMAL", "NORMAL" },
  growthRate = "MEDIUM_FAST", dex = 1,
  baseStats = { hp = 80, attack = 82, defense = 83, speed = 80, specialAttack = 100, specialDefense = 100 } }
data.moves.TACKLE = data.moves.TACKLE or { id = "TACKLE", name = "TACKLE", type = "NORMAL", power = 35,
  accuracy = 95, pp = 35, effect = "EFFECT_NORMAL_HIT" }

local base = data.pokemon.TESTMON.baseStats
local DVS = { attack = 15, defense = 10, speed = 7, special = 12 }

-- Before the mod: what Crystal gives, from the engine's own function.
local crystalMaxed = Mon.stats(base, DVS, 100,
  { hp = 65535, attack = 65535, defense = 65535, speed = 65535, special = 65535 })
local crystalZero = Mon.stats(base, DVS, 100, Mon.newStatExp())
local crystalSome = Mon.stats(base, DVS, 50, { hp = 2500, attack = 1, defense = 0, speed = 0, special = 10000 })
T.eq(crystalMaxed.attack, crystalStat(82, 15, 100, 65535), "(the engine's formula is Crystal's)")

local run = T.sdk.loadMods({ MOD }, { data = data, generation = 2 })
local entry = run.mods.gleaming_evs
T.check(entry ~= nil and entry.state == "loaded", "the mod loaded (" .. tostring(entry and entry.error) .. ")")
local exports = run.loader.exports.gleaming_evs
T.eq(exports.MAX .. "/" .. exports.TOTAL, "252/510", "exports MAX and TOTAL")

local function same(a, b)
  for _, key in ipairs(Evs.ORDER) do
    if a[key] ~= b[key] then return false end
  end
  return true
end
local function evs(hp, atk, def, spe, spa, spd)
  return { hp = hp, attack = atk, defense = def, speed = spe, specialAttack = spa, specialDefense = spd }
end

-- The formula.
T.check(same(Mon.stats(base, DVS, 100, Evs.zero()), crystalZero), "untrained: six zero EVs give Crystal's stats")
T.check(same(Mon.stats(base, DVS, 100, evs(252, 252, 252, 252, 252, 252)), crystalMaxed),
  "252 in a stat gives Crystal's maxed stat, in every stat")
do
  local s = Mon.stats(base, DVS, 100, evs(0, 0, 0, 0, 252, 0))
  T.eq(s.specialAttack, crystalMaxed.specialAttack, "Special Attack trained alone is maxed")
  T.eq(s.specialDefense, crystalZero.specialDefense, "and Special Defense stays untrained: they are apart")
  local q = Mon.stats(base, DVS, 100, evs(0, 7, 0, 0, 0, 0))
  T.eq(q.attack, crystalZero.attack + 1, "floor(EV / 4): 7 EVs are one point at level 100")
end
T.check(same(Mon.stats(base, DVS, 100, { hp = 65535, attack = 65535, defense = 65535, speed = 65535,
  special = 65535 }), crystalMaxed), "a table with `special` (an enemy, the Battle Tower) keeps Crystal's formula")
T.check(same(Mon.stats(base, DVS, 100, nil), crystalZero), "no table at all: Crystal's untrained stats")
T.check(same(Mon.new(data, "TESTMON", 100, { dvs = DVS }).stats, crystalZero),
  "a new Pokemon (Crystal's five zeros) as Crystal makes it")

-- A save in progress.
local function crystalMon(level, statExp)
  local mon = Mon.new(data, "TESTMON", level, { dvs = DVS })
  mon.statExp = statExp
  Mon.refreshStats(mon, data)
  return mon
end
local some = crystalMon(50, { hp = 2500, attack = 1, defense = 0, speed = 0, special = 10000 })
local maxed = crystalMon(100, { hp = 65535, attack = 65535, defense = 65535, speed = 65535, special = 65535 })
maxed.hp = maxed.stats.hp
local boxed = { species = "TESTMON", level = 30, dvs = DVS,
  statExp = { hp = 400, attack = 0, defense = 0, speed = 0, special = 0 } }
local enemy = Mon.new(data, "TESTMON", 40, { dvs = DVS })
enemy.statExp = { hp = 65535, attack = 65535, defense = 65535, speed = 65535, special = 65535 }
Mon.refreshStats(enemy, data)
local save = { party = { some, maxed }, boxes = { { boxed } },
  dayCare = { man = { mon = crystalMon(20, { hp = 100, attack = 0, defense = 0, speed = 0, special = 0 }) } } }
T.check(same(some.stats, crystalSome), "(before loading, Crystal's stats)")

run.loader.events:emit("game.ready", { game = { data = data, save = save } })
run.loader.events:emit("save.loaded", { save = save })
T.check(Evs.isEvs(some.statExp) and Evs.isEvs(maxed.statExp) and Evs.isEvs(boxed.statExp)
  and Evs.isEvs(save.dayCare.man.mon.statExp), "loading converts the party, the boxes and the Day-Care")
T.check(same(some.stats, crystalSome), "a Pokemon within 510 keeps exactly its stats")
T.eq(some.statExp.specialAttack .. "," .. some.statExp.specialDefense, "100,100", "its Special to both")
T.eq(Evs.total(maxed.statExp), 510, "a maxed Pokemon is cut to 510")
T.eq(maxed.stats.attack, Mon.stats(base, DVS, 100, evs(85, 85, 85, 85, 85, 85)).attack,
  "and its stats are worked out again")
T.eq(maxed.hp, maxed.stats.hp, "its HP follow the lower maximum")
T.eq(boxed.stats, nil, "a boxed Pokemon with no stats gets none (worked out when read)")
T.eq(boxed.statExp.hp, 20, "but its EVs are converted (sqrt 400)")
T.check(not Evs.isEvs(enemy.statExp), "an enemy's Pokemon is never the player's: not converted")
T.check(same(enemy.stats, Mon.stats(base, DVS, 40, enemy.statExp)), "and keeps Crystal's stats")
do
  local before = some.statExp
  run.loader.events:emit("save.loaded", { save = save })
  T.check(some.statExp == before, "loading twice changes nothing")
end

-- Whatever joins later is converted when the game is saved.
local caught = Mon.new(data, "TESTMON", 12, { dvs = DVS })
save.party[3] = caught
T.check(not Evs.isEvs(caught.statExp), "(a catch is made with Crystal's five words)")
run.loader.events:emit("save.writing", { save = save })
T.check(Evs.isEvs(caught.statExp) and Evs.total(caught.statExp) == 0, "saving converts it, to six zeros")

-- The exports.
do
  local traded = crystalMon(30, { hp = 900, attack = 0, defense = 0, speed = 0, special = 0 })
  local got = exports.get(traded)
  T.eq(got.hp, 30, "get converts a Pokemon still on Crystal's stat experience")
  got.hp = 200
  T.eq(traded.statExp.hp, 30, "get hands back a copy")
  local wrote = exports.set(traded, evs(252, 252, 252, 0, 0, 0), { "attack", "defense" })
  T.eq(wrote.attack .. "," .. wrote.defense .. "," .. wrote.hp, "252,252,6", "set makes the spread legal")
  T.eq(traded.stats.attack, Mon.stats(base, DVS, 30, evs(0, 252, 0, 0, 0, 0)).attack,
    "set works the stats out again")
  T.eq(Evs.total(exports.legal({ hp = 999, attack = 999, defense = 999 })), 510, "legal, exported")
  T.eq(Evs.total(exports.get(nil)), 0, "get of nothing: six zeros")
end

-- A link battle or a trade.
do
  local mon = crystalMon(50, nil)
  exports.set(mon, evs(4, 252, 0, 252, 0, 0))
  local packed = Protocol.packMon2(mon)
  T.eq(packed.statExp.attack .. "," .. packed.statExp.speed .. "," .. packed.statExp.special, "63504,63504,0",
    "the packet carries Crystal's words worth the EVs")
  T.check(Evs.isEvs(mon.statExp) and mon.statExp.attack == 252, "the Pokemon at home keeps its EVs")
  local there = Protocol.unpackMon2(data, packed)
  T.check(there ~= nil, "the other side rebuilds it")
  T.check(same(there.stats, mon.stats), "with the same stats as at home")
  T.check(not Evs.isEvs(there.statExp), "as Crystal's stat experience (converted again once it is the player's)")
  local lopsided = crystalMon(50, nil)
  exports.set(lopsided, evs(0, 0, 0, 0, 252, 0))
  local far = Protocol.unpackMon2(data, Protocol.packMon2(lopsided))
  T.eq(far.stats.specialAttack, lopsided.stats.specialAttack, "the stronger special stat arrives as it is")
  T.eq(far.stats.specialDefense, lopsided.stats.specialAttack,
    "the other one arrives as strong as it (one Special word): the known limit")
end

-- ---------------------------------------------------------- yields (PR 2)

do
  local n, bad = 0, {}
  for species, y in pairs(Yields.BY_SPECIES) do
    n = n + 1
    local sum = 0
    for key, v in pairs(y) do
      if Evs.zero()[key] == nil then bad[#bad + 1] = species .. "." .. key end
      sum = sum + v
    end
    if sum < 1 or sum > 3 then bad[#bad + 1] = species .. "=" .. sum end
  end
  T.eq(n, 251, "a yield for each of Crystal's 251 species")
  T.eq(table.concat(bad, " "), "", "every yield is 1 to 3 EVs, in the six stats")
  T.eq(Yields.of("PIKACHU").speed, 2, "Pikachu gives 2 Speed")
  T.eq(Yields.of("CHANSEY").hp, 2, "Chansey gives 2 HP")
  T.eq(Yields.of("TYRANITAR").attack, 3, "Tyranitar gives 3 Attack")
  T.eq(Yields.of("UNOWN").attack .. "," .. Yields.of("UNOWN").specialAttack, "1,1", "Unown gives Attack and Sp. Atk")
  T.eq(next(Yields.of("TESTMON")), nil, "a species it does not know gives nothing")
  T.eq(exports.yield("GEODUDE").defense, 1, "yield, exported")
end

do
  local e = evs(250, 0, 0, 0, 0, 0)
  local g = Evs.add(e, { hp = 3 }, 1)
  T.eq(e.hp .. "," .. g.hp, "252,2", "add: a stat stops at 252")
  local full = evs(252, 252, 0, 0, 0, 5)
  local g2 = Evs.add(full, { defense = 2, specialDefense = 2 }, 2)
  T.eq(full.defense .. "," .. full.specialDefense .. "," .. Evs.total(full), "1,5,510",
    "add: the whole stops at 510, the earlier stat first")
  T.eq(g2.defense .. "," .. g2.specialDefense, "1,0", "add: the gains as given")
  local p = evs(0, 0, 0, 0, 0, 0)
  Evs.add(p, { speed = 2 }, 2)
  T.eq(p.speed, 4, "add: Pokerus doubles")
end

-- A battle: the engine's own awardExperience and experience passes.
data.pokemon.GEODUDE = { id = "GEODUDE", name = "GEODUDE", types = { "ROCK", "GROUND" },
  growthRate = "MEDIUM_SLOW", dex = 74, baseExp = 86,
  baseStats = { hp = 40, attack = 80, defense = 100, speed = 20, specialAttack = 30, specialDefense = 30 } }
data.pokemon.SNORLAX = { id = "SNORLAX", name = "SNORLAX", types = { "NORMAL", "NORMAL" },
  growthRate = "SLOW", dex = 143, baseExp = 154,
  baseStats = { hp = 160, attack = 110, defense = 65, speed = 30, specialAttack = 65, specialDefense = 110 } }

local function fighter(level, statExp)
  local mon = Mon.new(data, "TESTMON", level, { dvs = DVS })
  if statExp then mon.statExp = statExp Mon.refreshStats(mon, data) end
  mon.hp = mon.maxHp
  mon.moves = { { id = "TACKLE", pp = 35, maxPp = 35 } }
  return mon
end
local function battleAgainst(party, species, level)
  local foe = Mon.new(data, species, level, { dvs = DVS })
  foe.moves = { { id = "TACKLE", pp = 35, maxPp = 35 } }
  local bt = Battle.new({ data = data, party = party, wild = foe, random = function() return 0 end })
  -- No ROM: the lines the experience pass prints are not needed here.
  bt.romText = function() return "" end
  bt.romLine = function() return "" end
  return bt, foe
end

do
  local a = fighter(100, nil)          -- Crystal's five zeros: converted when it gains
  local b = fighter(100, nil)          -- took part too
  local c = fighter(100, nil)          -- benched, holds an Exp. Share
  c.item = "EXP_SHARE"
  local d = fighter(100, nil)          -- benched, holds nothing
  local bt, foe = battleAgainst({ a, b, c, d }, "GEODUDE", 10)
  bt.participants = { [1] = true, [2] = true }
  bt:awardExperience(foe)
  T.check(Evs.isEvs(a.statExp), "a Pokemon on Crystal's words gains as EVs")
  T.eq(a.statExp.defense .. "," .. b.statExp.defense, "1,1", "each participant gets the whole yield (no split)")
  T.eq(c.statExp.defense, 1, "an Exp. Share holder gets the whole yield too (no halving)")
  T.check(not Evs.isEvs(d.statExp) or Evs.total(d.statExp) == 0, "a Pokemon that did nothing gets nothing")
  T.eq(Evs.total(a.statExp), 1, "only Geodude's stat: no base stats as stat experience")

  -- A participant holding an Exp. Share is paid once, not twice as in Crystal.
  a.item = "EXP_SHARE"
  bt.participants = { [1] = true }
  bt:awardExperience(foe)
  T.eq(a.statExp.defense, 2, "a participant holding an Exp. Share is paid once")

  -- Pokerus doubles.
  b.pokerus = 0x14
  bt.participants = { [2] = true }
  local before = b.statExp.defense
  bt:awardExperience(foe)
  T.eq(b.statExp.defense - before, 2, "Pokerus doubles the yield")
end

do
  -- A level 100 Pokemon grows when the battle ends, its HP rising by what its maximum rose.
  local a = fighter(100, Evs.zero())
  local maxBefore = a.maxHp
  a.hp = a.maxHp - 10
  local bt, foe = battleAgainst({ a }, "SNORLAX", 10)
  bt.participants = { [1] = true }
  for _ = 1, 6 do bt:awardExperience(foe) end
  T.eq(a.statExp.hp, 12, "six Snorlax (2 HP each): 12 HP EVs")
  T.eq(a.maxHp, maxBefore, "(the stats wait for the battle's end)")
  bt:endBattle("win")
  T.eq(a.maxHp, Mon.stats(base, DVS, 100, evs(12, 0, 0, 0, 0, 0)).hp, "at the end the stats are worked out again")
  T.eq(a.maxHp - maxBefore, 3, "(12 EVs, 3 HP at level 100)")
  T.eq(a.hp, a.maxHp - 10, "the current HP rose by what the maximum rose")
end

do
  -- A full spread gains nothing; a link battle and the Battle Tower give nothing.
  local a = fighter(50, evs(252, 252, 6, 0, 0, 0))
  local bt, foe = battleAgainst({ a }, "SNORLAX", 10)
  bt.participants = { [1] = true }
  bt:awardExperience(foe)
  T.eq(Evs.total(a.statExp), 510, "at 510 a battle gives nothing more")
  local b = fighter(50, Evs.zero())
  local bt2, foe2 = battleAgainst({ b }, "SNORLAX", 10)
  bt2.participants = { [1] = true }
  bt2.inBattleTowerBattle = true
  bt2:awardExperience(foe2)
  bt2.inBattleTowerBattle = nil
  bt2.linkBattle = true
  bt2:awardExperience(foe2)
  T.eq(Evs.total(b.statExp), 0, "the Battle Tower and a link battle give no EVs")
end

run.release()
T.finish("gleaming_evs")
