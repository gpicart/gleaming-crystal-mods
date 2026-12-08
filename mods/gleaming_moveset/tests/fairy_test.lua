-- Gleaming Moveset, PR 8 (docs/dev/moveset-plan.md, "The Fairy type"): the
-- type, its chart rows, the species and Crystal moves that become Fairy,
-- the seven Fairy moves, and the Pokedex SEARCH wheel.
--
-- No ROM: the Crystal records the mod touches are typed below, in the shape
-- gen1recomp's import writes them; type ids and bytes are the engine's own
-- manifest constants.  The real screens are the driver's
-- (tests/drivers/fairy.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Json = require("src.link.Json")
local Damage = require("src.battle.gen2.Damage")
local TypeChart = require("src.battle.TypeChart")
local PokedexMenu = require("src.ui.gen2.PokedexMenu")
local Moves = require("mods.gleaming_moveset.src.Moves")
local Fairy = require("mods.gleaming_moveset.src.Fairy")

local MOD = "mods/gleaming_moveset"
local SPLIT = "mods/gleaming_moveset/tests/fixtures/gleaming_split"

local manifest
do
  local f = assert(io.open(ENGINE .. "/tools/rom_manifest_crystal.json", "r"))
  manifest = Json.decode(f:read("*a"))
  f:close()
end
local crystalTypes = manifest.constants.types
local crystalSpecies = {}
for _, id in ipairs(manifest.constants.speciesOrder) do crystalSpecies[id] = true end
local crystalMoves = {}
for i, id in ipairs(manifest.constants.moveOrder) do crystalMoves[id] = i end

-- A few of Crystal's chart rows, enough to see that none of them changes.
local CRYSTAL_ROWS = {
  { "FIRE", "GRASS", 20 }, { "WATER", "FIRE", 20 }, { "FIGHTING", "NORMAL", 20 },
  { "POISON", "GRASS", 20 }, { "DRAGON", "DRAGON", 20 }, { "DARK", "PSYCHIC_TYPE", 20 },
  { "NORMAL", "GHOST", 0 },
}

local function crystalData()
  local data = T.fixtures.fresh()
  data.moves.generation, data.moves.source = 2, "ROM:Moves"
  local function move(id, type_, power, effect)
    data.moves[id] = { id = id, index = crystalMoves[id], name = id, type = type_, power = power,
      accuracy = 100, accuracyRaw = 255, pp = 15, effect = effect,
      effectChance = 0, effectChanceRaw = 0 }
  end
  move("TAKE_DOWN", "NORMAL", 90, "EFFECT_RECOIL_HIT")
  move("WATERFALL", "WATER", 80, "EFFECT_NORMAL_HIT")
  move("CHARM", "NORMAL", 0, "EFFECT_ATTACK_DOWN_2")
  move("SWEET_KISS", "NORMAL", 0, "EFFECT_CONFUSE")
  move("MOONLIGHT", "NORMAL", 0, "EFFECT_MOONLIGHT")
  move("TACKLE", "NORMAL", 35, "EFFECT_NORMAL_HIT")
  local function mon(id, t1, t2) data.pokemon[id] = { id = id, name = id, types = { t1, t2 }, levelMoves = {} } end
  mon("CLEFABLE", "NORMAL", "NORMAL")
  mon("MARILL", "WATER", "WATER")
  mon("TOGETIC", "NORMAL", "FLYING")
  mon("MR__MIME", "PSYCHIC_TYPE", "PSYCHIC_TYPE")
  mon("JIGGLYPUFF", "NORMAL", "NORMAL")
  mon("DRAGONITE", "DRAGON", "FLYING")
  local types = {}
  for id, index in pairs(crystalTypes) do
    types[id] = { id = id, name = id == "PSYCHIC_TYPE" and "PSYCHIC" or id, index = index,
      category = index >= 20 and "special" or "physical" }
  end
  local rows = {}
  for i, r in ipairs(CRYSTAL_ROWS) do rows[i] = { attacker = r[1], defender = r[2], multiplier = r[3] } end
  data.type_chart = { generation = 2, types = types, matchups = rows, foresightMatchups = {} }
  data.gen2BattleAnims = { moves = { WATERFALL = "pool:waterfall", MOONLIGHT = "pool:moonlight" },
    scripts = {} }
  return data
end

-- ------------------------------------------------------------ the tables

T.check(crystalTypes[Fairy.ID] == nil, "Crystal has no Fairy type of its own")
local bytes = {}
for _, index in pairs(crystalTypes) do bytes[index] = true end
T.check(not bytes[Fairy.TYPE.index], "its type byte is free in Crystal: " .. Fairy.TYPE.index)
T.eq(#Fairy.TYPE.name, 5, "FAIRY, five letters, as gpicart picked")
T.eq(#Fairy.SEARCH_NAME, 8, "the search wheel's name is eight columns, as Crystal's")
for species in pairs(Fairy.SPECIES) do
  T.check(crystalSpecies[species], "a Crystal species: " .. species)
end
for _, id in ipairs(Fairy.MOVES) do T.check(crystalMoves[id] ~= nil, "a Crystal move: " .. id) end
local seenRow = {}
for _, row in ipairs(Fairy.MATCHUPS) do
  local key = row[1] .. ">" .. row[2]
  T.check(not seenRow[key], "one row per pair: " .. key)
  seenRow[key] = true
  T.check(row[1] == Fairy.ID or row[2] == Fairy.ID, "every row has Fairy on a side: " .. key)
  T.check(row[3] == 0 or row[3] == 5 or row[3] == 20, "x0, x0.5 or x2: " .. key)
end
local fairyMoves = 0
for _, id in ipairs(Moves.ORDER) do
  if Moves.LIST[id].type == Fairy.ID then fairyMoves = fairyMoves + 1 end
end
T.eq(fairyMoves, 7, "seven Fairy moves")

-- ------------------------------------------------------------- the loader

local run = T.sdk.loadMods({ SPLIT, MOD }, { data = crystalData(), generation = 2 })
local entry = run.loader.mods.gleaming_moveset
T.eq(entry and entry.state, "loaded", "the mod loads: " .. tostring(entry and (entry.failure or entry.skipReason)))
T.eq(#run.errors, 0, "with no load error: " .. table.concat(run.errors, "; "))
local data = run.data
local chart = data.type_chart

local fairy = chart.types.FAIRY
T.check(fairy ~= nil, "FAIRY is a type of the game")
T.eq(fairy and fairy.name, "FAIRY", "named FAIRY")
T.eq(fairy and fairy.index, 28, "type byte 28")
T.eq(TypeChart.displayName("FAIRY", data), "FAIRY", "the summary and battle box print FAIRY")
T.eq(chart.types.WATER and chart.types.WATER.index, 21, "Crystal's types stay")

local function mult(attacker, defender)
  return Damage.typeMultiplier(attacker, defender, chart.matchups)
end
-- Fairy attacking.
T.eq(mult("FAIRY", { "FIGHTING" }), 20, "Fairy is strong against Fighting")
T.eq(mult("FAIRY", { "DRAGON", "FLYING" }), 20, "against Dragonite's Dragon")
T.eq(mult("FAIRY", { "DARK" }), 20, "against Dark")
T.eq(mult("FAIRY", { "FIRE" }), 5, "resisted by Fire")
T.eq(mult("FAIRY", { "POISON" }), 5, "by Poison")
T.eq(mult("FAIRY", { "STEEL" }), 5, "by Steel")
T.eq(mult("FAIRY", { "WATER" }), 10, "neutral on Water")
-- Fairy defending.
T.eq(mult("DRAGON", { "FAIRY", "FAIRY" }), 0, "Dragon does not affect Fairy")
T.eq(mult("POISON", { "WATER", "FAIRY" }), 20, "Poison is strong against Azumarill")
T.eq(mult("STEEL", { "FAIRY", "FAIRY" }), 20, "Steel is strong against Fairy")
T.eq(mult("FIGHTING", { "FAIRY", "FAIRY" }), 5, "Fairy resists Fighting")
T.eq(mult("BUG", { "FAIRY", "FAIRY" }), 5, "and Bug")
T.eq(mult("DARK", { "FAIRY", "FAIRY" }), 5, "and Dark")
T.eq(mult("FIGHTING", { "NORMAL", "FAIRY" }), 10, "Fighting on Jigglypuff: x2 and x0.5, neutral")
-- Crystal's rows, untouched.
for _, r in ipairs(CRYSTAL_ROWS) do
  T.eq(mult(r[1], { r[2] }), r[3], "Crystal's row stays: " .. r[1] .. ">" .. r[2])
end
T.eq(#chart.matchups, #CRYSTAL_ROWS + #Fairy.MATCHUPS, "Crystal's rows and Fairy's, nothing else")

-- Species and moves.
local function types(id) local t = data.pokemon[id].types return t[1] .. "/" .. t[2] end
T.eq(types("CLEFABLE"), "FAIRY/FAIRY", "Clefable is Fairy")
T.eq(types("MARILL"), "WATER/FAIRY", "Marill is Water/Fairy")
T.eq(types("TOGETIC"), "FAIRY/FLYING", "Togetic is Fairy/Flying")
T.eq(types("MR__MIME"), "PSYCHIC_TYPE/FAIRY", "Mr. Mime is Psychic/Fairy")
T.eq(types("JIGGLYPUFF"), "NORMAL/FAIRY", "Jigglypuff is Normal/Fairy")
T.eq(types("DRAGONITE"), "DRAGON/FLYING", "Dragonite stays")
for _, id in ipairs(Fairy.MOVES) do T.eq(data.moves[id].type, "FAIRY", id .. " is Fairy") end
T.eq(data.moves.TACKLE.type, "NORMAL", "Tackle stays Normal")

local split = run.loader.exports.gleaming_split
local expect = {
  MOONBLAST = { 95, 100, 15, "EFFECT_SP_ATK_DOWN_HIT", 30, "special" },
  PLAY_ROUGH = { 90, 90, 10, "EFFECT_ATTACK_DOWN_HIT", 10, "physical" },
  DAZZLINGLEAM = { 80, 100, 10, "EFFECT_NORMAL_HIT", 0, "special" },
  DISARM_VOICE = { 40, 100, 15, "EFFECT_ALWAYS_HIT", 0, "special" },
  DRAINING_KISS = { 50, 100, 10, "EFFECT_LEECH_HIT", 0, "special" },
  SPIRIT_BREAK = { 75, 100, 15, "EFFECT_SP_ATK_DOWN_HIT", 100, "physical" },
  PIXIE_SLAP = { 40, 100, 30, "EFFECT_NORMAL_HIT", 0, "physical" },
}
for id, e in pairs(expect) do
  local m = data.moves[id]
  T.check(m ~= nil, id .. " is a move of the game")
  if m then
    T.eq(m.type, "FAIRY", id .. ": Fairy")
    T.check(m.index > 251, id .. ": a script index above Crystal's")
    T.eq(m.power, e[1], id .. ": power")
    T.eq(m.accuracy, e[2], id .. ": accuracy")
    T.eq(m.pp, e[3], id .. ": PP")
    T.eq(m.effect, e[4], id .. ": effect")
    T.eq(m.effectChance, e[5], id .. ": effect chance")
    T.eq(split.registered[id], e[6], id .. ": the split's category")
  end
end
T.eq(data.moves.PLAY_ROUGH.accuracyRaw, math.floor(90 * 255 / 100), "Play Rough's accuracy byte")
T.eq(data.moves.SPIRIT_BREAK.effectChanceRaw, 255, "Spirit Break always lowers")
local onHit = require("src.battle.gen2.Effects").STAT_CHANGES_ON_HIT.EFFECT_SP_ATK_DOWN_HIT
T.check(onHit and onHit[1] == "specialAttack" and onHit[2] == -1 and onHit[3] == "foe",
  "the engine lowers the foe's special attack after a hit of EFFECT_SP_ATK_DOWN_HIT")
T.eq(data.moves.MOONBLAST.effect, "EFFECT_SP_ATK_DOWN_HIT", "which Moonblast uses")
T.eq(data.gen2BattleAnims.moves.MOONBLAST, "pool:moonlight", "Moonblast borrows Moonlight's animation")
run.release()

-- ---------------------------------------------------- the Pokedex search

local list = PokedexMenu.SEARCH_TYPES
T.eq(list[#list], "FAIRY", "FAIRY is the wheel's last type")
T.eq(list[#list - 1], "STEEL", "after STEEL")
local count = 0
for _, id in ipairs(list) do if id == "FAIRY" then count = count + 1 end end
T.eq(count, 1, "once")
local function wheel(index)
  local menu = setmetatable({ searchType = { index, 0 } }, { __index = PokedexMenu })
  menu.rom = function(_, label) return "rom:" .. label end
  return menu:searchTypeName(1)
end
T.eq(wheel(#list), " FAIRY  ", "the wheel prints FAIRY, padded as WATER is")
T.check(wheel(1):find("^rom:") ~= nil, "Crystal's types still print the ROM's names")
T.check(wheel(0):find("^rom:") ~= nil, "and so does -----")

-- Loading again adds nothing.
local again = T.sdk.loadMods({ SPLIT, MOD }, { data = crystalData(), generation = 2 })
count = 0
for _, id in ipairs(PokedexMenu.SEARCH_TYPES) do if id == "FAIRY" then count = count + 1 end end
T.eq(count, 1, "a second load does not add FAIRY twice")
T.eq(wheel(#PokedexMenu.SEARCH_TYPES), " FAIRY  ", "nor wraps the name twice")
again.release()

-- ------------------------------------------------------- Draining Kiss

do
  local Drain = require("mods.gleaming_moveset.src.Drain")
  local Patch = require("mods.gleaming_moveset.src.Patch")
  T.eq(Drain.amount("DRAINING_KISS", 100), 75, "Draining Kiss: three quarters of 100")
  T.eq(Drain.amount("DRAINING_KISS", 1), 1, "at least 1")
  T.eq(Drain.amount("GIGA_DRAIN", 100), nil, "Giga Drain is not answered here")
  -- On stand-ins shaped as the engine's: useMove heals through drainAmount.
  local FakeEffects = { drainAmount = function(dealt) return math.max(1, math.floor(dealt / 2)) end }
  local FakeBattle = {}
  function FakeBattle.useMove(_, _, _, moveId)
    if moveId == "BOOM" then error("boom", 0) end
    return FakeEffects.drainAmount(100), moveId
  end
  Drain.install(Patch, FakeBattle, FakeEffects)
  local healed, id = FakeBattle.useMove({}, {}, {}, "DRAINING_KISS")
  T.eq(healed, 75, "used in battle, Draining Kiss heals 75 of 100")
  T.eq(id, "DRAINING_KISS", "useMove's results come back")
  T.eq(FakeBattle.useMove({}, {}, {}, "GIGA_DRAIN"), 50, "Giga Drain keeps Crystal's half")
  T.eq(FakeEffects.drainAmount(100), 50, "outside a move, Crystal's half")
  T.check(not pcall(FakeBattle.useMove, {}, {}, {}, "BOOM"), "an error in a move still raises")
  T.eq(FakeBattle.useMove({}, {}, {}, "GIGA_DRAIN"), 50, "and leaves no move noted behind")
  T.check(not Drain.install(Patch, FakeBattle, FakeEffects), "installing twice wraps nothing again")
end

T.finish("gleaming_moveset fairy")
