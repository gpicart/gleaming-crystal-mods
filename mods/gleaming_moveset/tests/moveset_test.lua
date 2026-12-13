-- Gleaming Moveset, PR 1 (docs/dev/moveset-plan.md): the mod loaded by
-- gen1recomp's own loader as if Crystal were running (tests/modkit, the
-- engine's headless harness), Wave Crash end to end, MOVESETS, and a save
-- carrying the new move, with the mod and without it.
--
-- No ROM: the few Crystal records the mod reads are typed below, in the
-- shape gen1recomp's import writes them.  The real game is the driver's
-- (tests/drivers/moveset.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Json = require("src.link.Json")
local SaveSerializer = require("src.core.SaveSerializer")
local EngineBattle = require("src.battle.gen2.Battle")
local Moves = require("mods.gleaming_moveset.src.Moves")
local Lists = require("mods.gleaming_moveset.src.Lists")
local Fairy = require("mods.gleaming_moveset.src.Fairy")

local MOD = "mods/gleaming_moveset"
local SPLIT = "mods/gleaming_moveset/tests/fixtures/gleaming_split"

-- Crystal's names, from gen1recomp's own manifest (constants, not ROM data).
local manifest
do
  local f = assert(io.open(ENGINE .. "/tools/rom_manifest_crystal.json", "r"))
  manifest = Json.decode(f:read("*a"))
  f:close()
end
local crystalMoves, crystalEffects = {}, {}
for i, id in ipairs(manifest.constants.moveOrder) do crystalMoves[id] = i end
for _, id in ipairs(manifest.constants.moveEffectOrder) do crystalEffects[id] = true end
local crystalTypes = manifest.constants.types

-- The Crystal records the mod touches, in the import's shape.
local function crystalData()
  local data = T.fixtures.fresh()
  data.moves.generation, data.moves.source = 2, "ROM:Moves"
  -- Crystal's types: the fixture is Red's chart, with no Dark or Steel.
  data.type_chart = data.type_chart or {}
  data.type_chart.types = data.type_chart.types or {}
  for name, index in pairs(crystalTypes) do
    data.type_chart.types[name] = data.type_chart.types[name] or { index = index, name = name }
  end
  local function move(id, index, type_, power, effect)
    data.moves[id] = { id = id, index = index, name = id, type = type_, power = power,
      accuracy = 100, accuracyRaw = 255, pp = 15, effect = effect,
      effectChance = 0, effectChanceRaw = 0 }
  end
  -- Every type Crystal has, and one Crystal move per effect the new moves
  -- stand on (the game has them all; the fixture only what is asked).
  data.type_chart = data.type_chart or {}
  data.type_chart.types = data.type_chart.types or {}
  for name, index in pairs(crystalTypes) do
    data.type_chart.types[name] = data.type_chart.types[name] or { index = index, name = name }
  end
  local used = {}
  for _, id in ipairs(Moves.ORDER) do
    local effect = Moves.LIST[id].effect
    if crystalEffects[effect] and effect ~= "EFFECT_SP_ATK_UP_2" and not used[effect] then
      used[effect] = true
      local stand = "STAND_IN_" .. effect
      data.moves[stand] = { id = stand, index = 0, name = stand, type = "NORMAL", power = 0,
        accuracy = 100, accuracyRaw = 255, pp = 10, effect = effect, effectChance = 0, effectChanceRaw = 0 }
    end
  end
  move("TAKE_DOWN", crystalMoves.TAKE_DOWN, "NORMAL", 90, "EFFECT_RECOIL_HIT")
  move("WATERFALL", crystalMoves.WATERFALL, "WATER", 80, "EFFECT_NORMAL_HIT")
  -- One Crystal move per effect the new moves use (the registry knows an
  -- effect from the moves that carry it), and Crystal's types and its table
  -- of high critical moves, as the import writes them.
  local stand = { EFFECT_DEFENSE_DOWN_HIT = "CRUNCH", EFFECT_BURN_HIT = "FLAMETHROWER",
    EFFECT_SPEED_DOWN_HIT = "ICY_WIND", EFFECT_POISON_HIT = "SLUDGE_BOMB",
    EFFECT_PARALYZE_HIT = "THUNDERBOLT", EFFECT_PRIORITY_HIT = "QUICK_ATTACK",
    EFFECT_DOUBLE_HIT = "DOUBLE_KICK",
    EFFECT_CONFUSE_HIT = "PSYBEAM", EFFECT_ACCURACY_DOWN_HIT = "OCTAZOOKA",
    EFFECT_TRIPLE_KICK = "TRIPLE_KICK", EFFECT_FLY = "FLY",
    -- PR 3's modern moves.
    EFFECT_ALWAYS_HIT = "SWIFT", EFFECT_FLINCH_HIT = "BITE", EFFECT_SP_DEF_DOWN_HIT = "PSYCHIC_M",
    EFFECT_LEECH_HIT = "GIGA_DRAIN", EFFECT_HYPER_BEAM = "HYPER_BEAM", EFFECT_MULTI_HIT = "SPIKE_CANNON",
    EFFECT_HEAL = "RECOVER" }
  for effect, id in pairs(stand) do
    if not data.moves[id] then move(id, crystalMoves[id] or 0, "NORMAL", 50, effect) end
  end
  data.type_chart.types = data.type_chart.types or {}
  for id in pairs(crystalTypes) do
    data.type_chart.types[id] = data.type_chart.types[id] or { name = id }
  end
  data.type_chart.battleRules = { highCriticalMoves = { SLASH = true, KARATE_CHOP = true } }
  local levels = {
    { 1, "SCRATCH" }, { 1, "LEER" }, { 1, "RAGE" }, { 1, "WATER_GUN" }, { 7, "RAGE" },
    { 13, "WATER_GUN" }, { 21, "BITE" }, { 28, "SCARY_FACE" }, { 38, "SLASH" },
    { 47, "SCREECH" }, { 58, "HYDRO_PUMP" },
  }
  local rows = {}
  for i, r in ipairs(levels) do rows[i] = { level = r[1], move = r[2] } end
  data.pokemon.FERALIGATR = { id = "FERALIGATR", name = "FERALIGATR", levelMoves = rows }
  -- The pool's keys are the import's ROM pointers; any string stands in.
  data.gen2BattleAnims = { moves = { WATERFALL = "pool:waterfall", TAKE_DOWN = "pool:take_down" },
    scripts = {} }
  return data
end

local function load(paths, data)
  return T.sdk.loadMods(paths, { data = data or crystalData(), generation = 2 })
end

-- ---------------------------------------------------------- the move table

local seen = {}
for _, id in ipairs(Moves.ORDER) do
  T.check(not seen[id], "listed once in ORDER: " .. id)
  seen[id] = true
  local m = Moves.LIST[id]
  T.check(m ~= nil, "every move in ORDER has a record: " .. id)
  if m then
    T.check(crystalMoves[id] == nil, id .. " is not one of Crystal's moves")
    T.check(type(m.name) == "string" and #m.name <= 12 and m.name == m.name:upper(),
      id .. ": name in capitals, at most 12 characters: " .. tostring(m.name))
    T.check(crystalTypes[m.type] ~= nil or m.type == Fairy.ID,
      id .. ": a Crystal type or Fairy: " .. tostring(m.type))
    T.check(crystalEffects[m.effect] or Moves.OWN_EFFECTS[m.effect] ~= nil
      or EngineBattle.MOVE_EFFECT_RECORDS[m.effect] ~= nil,
      id .. ": one of Crystal's move effects, this mod's own, or one the engine has a record for: "
      .. tostring(m.effect))
    T.check(m.category == "physical" or m.category == "special" or m.category == "status",
      id .. ": a category for the split")
    T.check((m.category == "status") == (m.power == 0), id .. ": status moves, and only they, have no power")
    T.check(m.accuracy >= 0 and m.accuracy <= 100 and m.pp >= 1 and m.pp <= 40 and m.pp % 5 == 0,
      id .. ": accuracy and PP in Crystal's range")
    T.check(crystalMoves[m.borrowAnim] ~= nil, id .. ": borrows a Crystal move's animation: "
      .. tostring(m.borrowAnim))
    local lines = {}
    for line in (m.description .. "<NEXT>"):gmatch("(.-)<NEXT>") do lines[#lines + 1] = line end
    T.check(#lines == 2, id .. ": the description is two lines")
    for _, line in ipairs(lines) do
      T.check(#line >= 1 and #line <= 18, id .. ": a description line fits the box (18): " .. line)
    end
    local record = Moves.record(id)
    T.check(record.category == nil and record.borrowAnim == nil and record.id == id,
      id .. ": the registry record carries none of the mod's own fields")
  end
end
for id in pairs(Moves.LIST) do T.check(seen[id], "every record is in ORDER: " .. id) end

-- Every list row names a move the game has (Crystal's or this mod's) and a
-- level the game reaches, never above 65 (plan, "The lists").
-- (tests/lists_test.lua checks every row.)
T.check(Lists.LEVEL.FERALIGATR ~= nil, "Feraligatr has a list of its own")

-- ------------------------------------------------------------- the loader

do
  local run = load({ SPLIT, MOD })
  local mod = run.loader.mods.gleaming_moveset
  T.eq(mod and mod.state, "loaded", "the mod loads on Crystal after the split: "
    .. tostring(mod and (mod.failure or mod.skipReason)))
  T.eq(#run.errors, 0, "with no load error: " .. table.concat(run.errors, "; "))
  local data = run.data

  local wave = data.moves.WAVE_CRASH
  T.check(wave ~= nil, "Wave Crash is in the game's moves")
  if wave then
    T.check(type(wave.index) == "number" and wave.index > 251,
      "with a script index above Crystal's 251: " .. tostring(wave.index))
    T.eq(wave.type, "WATER", "Water")
    T.eq(wave.power, 120, "120 power")
    T.eq(wave.accuracy, 100, "100 accuracy")
    T.eq(wave.accuracyRaw, 255, "the cart's out-of-256 accuracy byte follows (100% = 255)")
    T.eq(wave.pp, 10, "10 PP")
    T.eq(wave.effect, "EFFECT_RECOIL_HIT", "Crystal's recoil effect")
    T.eq(wave.name, "WAVE CRASH", "named as Crystal names its moves")
    T.eq(wave.description, Moves.LIST.WAVE_CRASH.description, "with its description")
  end
  T.eq(data.moves.WATERFALL.index, crystalMoves.WATERFALL, "Crystal's own moves keep their index")

  local split = run.loader.exports.gleaming_split
  T.eq(split.registered.WAVE_CRASH, "physical", "the split is told Wave Crash is physical")
  T.eq(data.gen2BattleAnims.moves.WAVE_CRASH, "pool:waterfall",
    "Wave Crash plays Waterfall's animation, by the player's own pool key")
  T.eq(data.gen2BattleAnims.moves.WATERFALL, "pool:waterfall", "and Waterfall keeps it")

  -- MOVESETS: applied when the game is ready, switched with no restart.
  local loader = run.loader
  T.eq(run.loader.exports.gleaming_moveset.mode(), "GLEAMING", "MOVESETS is GLEAMING by default")
  local function levelOf(species, moveId)
    for _, row in ipairs(data.pokemon[species].levelMoves) do
      if row.move == moveId then return row.level end
    end
  end
  T.eq(levelOf("FERALIGATR", "WAVE_CRASH"), nil, "nothing changes before the game is ready")
  loader.events:emit("game.ready", { game = { data = data } })
  T.eq(levelOf("FERALIGATR", "WAVE_CRASH"), 54, "GLEAMING: Feraligatr learns Wave Crash at 54")
  local rows = data.pokemon.FERALIGATR.levelMoves
  T.eq(#rows, #Lists.LEVEL.FERALIGATR, "Gleaming's whole list")
  for i = 2, #rows do
    T.check(rows[i - 1].level <= rows[i].level, "the list stays in level order at row " .. i)
  end
  T.eq(levelOf("FERALIGATR", "HYDRO_PUMP"), nil, "Crystal's Hydro Pump is not in it")

  local function setOption(value)
    loader.modOptions = loader.modOptions or {}
    loader.modOptions.gleaming_moveset = { movesets = value }
    loader.events:emit("mod.options_changed", { mod = "gleaming_moveset", key = "movesets", value = value })
  end
  setOption("CRYSTAL")
  T.eq(levelOf("FERALIGATR", "WAVE_CRASH"), nil, "CRYSTAL: Feraligatr's list is Crystal's again")
  T.eq(#data.pokemon.FERALIGATR.levelMoves, 11, "all 11 rows of it")
  T.eq(levelOf("FERALIGATR", "HYDRO_PUMP"), 58, "Hydro Pump still at 58")
  setOption("GLEAMING")
  setOption("GLEAMING")
  T.eq(#data.pokemon.FERALIGATR.levelMoves, #Lists.LEVEL.FERALIGATR,
    "GLEAMING again, the same list (switching twice adds nothing)")
  loader.events:emit("mod.options_changed", { mod = "other_mod", key = "movesets", value = "CRYSTAL" })
  T.eq(levelOf("FERALIGATR", "WAVE_CRASH"), 54, "another mod's option of the same name changes nothing")
  run.release()
end

-- A Crystal boot whose data lacks a species or an animation does not fail.
do
  local data = crystalData()
  data.pokemon.FERALIGATR = nil
  data.gen2BattleAnims.moves.WATERFALL = nil
  local run = load({ SPLIT, MOD }, data)
  local mod = run.loader.mods.gleaming_moveset
  T.eq(mod and mod.state, "loaded", "loads with no Waterfall animation and no Feraligatr")
  T.eq(data.gen2BattleAnims.moves.WAVE_CRASH, nil, "no animation borrowed then")
  run.loader.events:emit("game.ready", { game = { data = data } })
  run.release()
end

-- The split is a hard dependency: without it the mod does not run.
do
  local data = crystalData()
  local run = load({ MOD }, data)
  local mod = run.loader.mods.gleaming_moveset
  T.check(mod == nil or mod.state ~= "loaded", "without Gleaming Split the mod does not load: "
    .. tostring(mod and mod.state))
  T.eq(data.moves.WAVE_CRASH, nil, "and adds no move")
  run.release()
end

-- The debug menu's Moveset tab: added when the game is ready, and only
-- with gleaming_debug installed (a stand-in here); the rows themselves are
-- debug_test.lua's.
do
  local DEBUG = "mods/gleaming_moveset/tests/fixtures/gleaming_debug"
  local run = load({ SPLIT, DEBUG, MOD })
  T.eq(run.loader.mods.gleaming_moveset.state, "loaded", "loads beside the debug mod")
  local api = run.loader.exports.gleaming_debug
  T.eq(api.pages.gleaming_moveset, nil, "no tab before the game is ready")
  run.loader.events:emit("game.ready", { game = { data = run.data } })
  local page = api.pages.gleaming_moveset
  T.check(page ~= nil and page.title == "Moveset", "the Moveset tab when the game is ready")
  T.eq(page and #page.rows, 4, "four rows (the egg-move tutor last)")
  run.release()
end

-- ---------------------------------------------------------------- the save

-- Saves keep moves by string id (gen1recomp, "Mod script indices"), so the
-- index the registry gave is not written: a save made with the mod reads
-- back the same, whatever other mods change the order.
do
  local save = { version = "crystal", party = { {
    species = "FERALIGATR", level = 54,
    moves = { { id = "WAVE_CRASH", pp = 7, maxPp = 10 }, { id = "HYDRO_PUMP", pp = 5, maxPp = 5 } },
  } } }
  local back = SaveSerializer.decode(SaveSerializer.encode(save))
  local moves = back.party[1].moves
  T.eq(moves[1].id, "WAVE_CRASH", "the save keeps Wave Crash by its id")
  T.eq(moves[1].pp, 7, "and its PP")
  T.eq(moves[2].id, "HYDRO_PUMP", "and Crystal's moves beside it")
  T.check(not SaveSerializer.encode(save):find("252", 1, true), "no script index is written")
end

T.finish("gleaming_moveset")
