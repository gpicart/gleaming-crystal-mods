-- Gleaming Moveset, the line's moves (docs/dev/helpers-plan.md, PR 1): the
-- rule as a table, the reader over the game's data with MOVESETS, and
-- gen1recomp's own level-up, Rare Candy and Day-Care code reading the full
-- list for the player's Pokemon while the species' list stays as it is.
--
-- No ROM: the lists below are stand-ins.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local LineMoves = require("mods.gleaming_moveset.src.LineMoves")
local Patch = require("mods.gleaming_moveset.src.Patch")

local function rows(list)
  local out = {}
  for _, r in ipairs(list or {}) do out[#out + 1] = r.level .. ":" .. r.move end
  return table.concat(out, " ")
end
local function L(t)
  local out = {}
  for i = 1, #t, 2 do out[#out + 1] = { level = t[i], move = t[i + 1] } end
  return out
end

-- ------------------------------------------------------------- the rule

do
  local own = L({ 1, "WRAP", 1, "VINE_WHIP", 37, "LEAF_BLADE" })
  local weepinbell = L({ 1, "VINE_WHIP", 13, "ACID", 29, "KNOCK_OFF", 37, "SLAM" })
  local bellsprout = L({ 1, "VINE_WHIP", 7, "GROWTH", 13, "POISONPOWDER", 29, "KNOCK_OFF", 33, "ACID" })
  T.eq(rows(LineMoves.rule(own, { weepinbell, bellsprout })),
    "1:WRAP 1:VINE_WHIP 7:GROWTH 13:ACID 13:POISONPOWDER 29:KNOCK_OFF 37:LEAF_BLADE 37:SLAM",
    "own rows keep their level, the nearest pre-evolution's level wins, each move once, own rows first on a tie")
  T.eq(rows(own), "1:WRAP 1:VINE_WHIP 37:LEAF_BLADE", "the species' own list is not changed")
  T.eq(rows(LineMoves.rule(own, {})), rows(own), "no pre-evolution: its own list")
  T.eq(#LineMoves.taken(own, { L({ 1, "NO_MOVE" }) }), 0, "NO_MOVE is never taken")
end

-- ------------------------------------------------------------- the line

local function data()
  local function mon(index, into, levelMoves)
    return { index = index, levelMoves = levelMoves, baseStats = { hp = 50, attack = 50, defense = 50,
      speed = 50, specialAttack = 50, specialDefense = 50 }, growthRate = "MEDIUM_FAST",
      evolutions = into and { { method = "LEVEL", level = 21, into = into } } or {} }
  end
  return {
    pokemon = {
      BELLSPROUT = mon(69, "WEEPINBELL", L({ 1, "VINE_WHIP", 7, "GROWTH", 13, "POISONPOWDER", 29, "KNOCK_OFF" })),
      WEEPINBELL = mon(70, "VICTREEBEL", L({ 1, "VINE_WHIP", 13, "ACID", 23, "WRAP" })),
      VICTREEBEL = mon(71, nil, L({ 1, "VINE_WHIP", 37, "LEAF_BLADE" })),
      EEVEE = { index = 133, levelMoves = L({ 1, "TACKLE", 8, "SAND_ATTACK" }), evolutions = {
        { into = "VAPOREON" }, { into = "ESPEON" } } },
      VAPOREON = { index = 134, levelMoves = L({ 1, "TACKLE", 16, "WATER_GUN" }), evolutions = {} },
      ESPEON = { index = 196, levelMoves = L({ 1, "TACKLE", 16, "CONFUSION" }), evolutions = {} },
    },
    moves = {},
    text = { _GrewToLevelText = "{STRBUF} grew to\nlevel {NUM}!{PROMPT}" },
  }
end

do
  local d = data()
  local parents = LineMoves.parents(d.pokemon)
  T.eq(table.concat(LineMoves.ancestors(parents, "VICTREEBEL"), " "), "WEEPINBELL BELLSPROUT",
    "Victreebel's pre-evolutions, nearest first")
  T.eq(#LineMoves.ancestors(parents, "BELLSPROUT"), 0, "a first stage has none")
  T.eq(#LineMoves.ancestors(parents, "EEVEE"), 0, "ancestors only: Eevee gets nothing from Espeon")
  T.eq(table.concat(LineMoves.ancestors(parents, "ESPEON"), " "), "EEVEE", "Espeon's is Eevee")
end

-- ----------------------------------------------------------- the reader

do
  local d = data()
  local gleaming = true
  local reader = LineMoves.new(function() return d end, function() return gleaming end)
  T.eq(rows(reader.rows("VICTREEBEL")),
    "1:VINE_WHIP 7:GROWTH 13:ACID 13:POISONPOWDER 23:WRAP 29:KNOCK_OFF 37:LEAF_BLADE",
    "GLEAMING: Victreebel's own list and its line's")
  T.check(reader.rows("VICTREEBEL") == reader.rows("VICTREEBEL"), "built once while the lists stay")
  T.check(reader.rows("BELLSPROUT") == d.pokemon.BELLSPROUT.levelMoves, "a first stage: its own list itself")
  T.eq(reader.rows("MISSINGNO"), nil, "a species the game lacks: nil")
  -- MOVESETS puts new tables on a switch: the full list follows.
  d.pokemon.WEEPINBELL.levelMoves = L({ 1, "VINE_WHIP", 20, "SLUDGE_BOMB" })
  T.eq(rows(reader.rows("VICTREEBEL")),
    "1:VINE_WHIP 7:GROWTH 13:POISONPOWDER 20:SLUDGE_BOMB 29:KNOCK_OFF 37:LEAF_BLADE",
    "a pre-evolution's new list: the full list is built again")
  gleaming = false
  T.check(reader.rows("VICTREEBEL") == d.pokemon.VICTREEBEL.levelMoves, "CRYSTAL: the species' own list")
  T.check(reader.dataFor(d, "VICTREEBEL") == d, "CRYSTAL: the game's data as it is")
  gleaming = true
  local proxy = reader.dataFor(d, "VICTREEBEL")
  T.check(proxy ~= d, "GLEAMING: a view of the data")
  T.eq(rows(proxy.pokemon.VICTREEBEL.levelMoves), rows(reader.rows("VICTREEBEL")), "with the full list")
  T.eq(proxy.pokemon.VICTREEBEL.growthRate, "MEDIUM_FAST", "the record's other fields read through")
  T.check(proxy.pokemon.EEVEE == d.pokemon.EEVEE, "other species read through")
  T.check(proxy.moves == d.moves, "the rest of the data reads through")
  T.eq(rows(d.pokemon.VICTREEBEL.levelMoves), "1:VINE_WHIP 37:LEAF_BLADE", "the species' list untouched")
  T.check(reader.dataFor(d, "BELLSPROUT") == d, "nothing to add: the data itself")
end

-- ------------------------------------------------ the engine reads it

do
  local Mon = require("src.battle.gen2.Mon")
  local ItemEffects = require("src.core.gen2.ItemEffects")
  local Breeding = require("src.core.gen2.Breeding")
  local d = data()
  local gleaming = true
  local reader = LineMoves.new(function() return d end, function() return gleaming end)
  LineMoves.install(Patch, { Mon = Mon, ItemEffects = ItemEffects, Breeding = Breeding }, reader)

  -- The Day-Care: a Victreebel from 12 to 30 learns its line's moves.
  local mon = { species = "VICTREEBEL", level = 30, moves = { { id = "VINE_WHIP", pp = 25 } } }
  Breeding.learnMovesFromDayCare(d, mon, 12, 30)
  local ids = {}
  for _, m in ipairs(mon.moves) do ids[#ids + 1] = m.id end
  T.eq(table.concat(ids, " "), "ACID POISONPOWDER WRAP KNOCK_OFF",
    "the Day-Care's levels: Weepinbell's and Bellsprout's moves in range, the oldest pushed out")
  gleaming = false
  mon = { species = "VICTREEBEL", level = 30, moves = { { id = "VINE_WHIP", pp = 25 } } }
  Breeding.learnMovesFromDayCare(d, mon, 12, 30)
  T.eq(#mon.moves, 1, "CRYSTAL: Victreebel's own list, nothing in range")
  gleaming = true

  -- A Rare Candy to 29: Bellsprout's Knock Off is offered.
  local growth = { expForLevel = function(level) return level * level * level end }
  d.growth_rates = { MEDIUM_FAST = growth }
  mon = { species = "VICTREEBEL", level = 28, experience = 28 ^ 3, dvs = { attack = 8, defense = 8, speed = 8,
    special = 8 }, statExp = {}, hp = 50, maxHp = 50, moves = { { id = "VINE_WHIP", pp = 25 } } }
  local result = ItemEffects.useOnMon("RARE_CANDY", mon, d, {})
  T.check(result and result.used, "the Rare Candy is used")
  T.eq(table.concat((result and result.learned) or {}, " "), "KNOCK_OFF", "the candy offers Knock Off at 29")

  -- A battle's experience from 29 to 37: Leaf Blade (its own); the old
  -- moves below 29 are not offered again.
  local gained = Mon.gainExperience(mon, 37 ^ 3 - mon.experience, d)
  T.eq(gained and gained.to, 37, "the experience takes it to 37")
  T.eq(table.concat((gained and gained.learned) or {}, " "), "LEAF_BLADE", "its own move at its own level")
  mon.level, mon.experience = 12, 12 ^ 3
  gained = Mon.gainExperience(mon, 13 ^ 3 - mon.experience, d)
  T.eq(table.concat((gained and gained.learned) or {}, " "), "ACID POISONPOWDER",
    "a level-up at 13: Weepinbell's Acid and Bellsprout's Poisonpowder")
  -- A wild Victreebel is built from its own list.
  local known = {}
  for _, m in ipairs(Mon.movesAtLevel(d.pokemon.VICTREEBEL, 40, d.moves)) do known[#known + 1] = m.id end
  T.eq(table.concat(known, " "), "VINE_WHIP LEAF_BLADE", "wild and trainer Pokemon keep the species' list")
end

T.finish("gleaming_moveset line moves")
