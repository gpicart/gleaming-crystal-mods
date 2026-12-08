-- Gleaming Moveset, PR 11 (docs/dev/moveset-plan.md, "The lists"): the egg
-- lists, checked as a table, applied to the game's data with MOVESETS, and
-- read by gen1recomp's own breeding code.
--
-- No ROM: the Crystal egg lists below are stand-ins (made-up moves), so the
-- test only checks that whatever the game had stays, goes or comes back as
-- the rows say.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Json = require("src.link.Json")
local Breeding = require("src.core.gen2.Breeding")
local EggLists = require("mods.gleaming_moveset.src.EggLists")
local Moves = require("mods.gleaming_moveset.src.Moves")

local MOD = "mods/gleaming_moveset"
local SPLIT = "mods/gleaming_moveset/tests/fixtures/gleaming_split"

local manifest
do
  local f = assert(io.open(ENGINE .. "/tools/rom_manifest_crystal.json", "r"))
  manifest = Json.decode(f:read("*a"))
  f:close()
end
local crystalMoves, crystalSpecies = {}, {}
for i, id in ipairs(manifest.constants.moveOrder) do crystalMoves[id] = i end
for i, id in ipairs(manifest.constants.speciesOrder) do crystalSpecies[id] = i end

-- ------------------------------------------------------------- the table

local words = EggLists.words
local named = {}
local UNBREEDABLE = { ARTICUNO = true, ZAPDOS = true, MOLTRES = true, MEWTWO = true, MEW = true,
  RAIKOU = true, ENTEI = true, SUICUNE = true, LUGIA = true, HO_OH = true, CELEBI = true,
  DITTO = true, UNOWN = true }
for i, row in ipairs(EggLists.LINES) do
  local species = words(row[1])
  T.check(#species >= 1, "row " .. i .. " names a line")
  for _, s in ipairs(species) do
    T.check(crystalSpecies[s] ~= nil, "row " .. i .. ": a Crystal species: " .. s)
    T.check(not named[s], s .. " is in one row only")
    T.check(not UNBREEDABLE[s], s .. " can breed")
    named[s] = true
  end
  local adds, any = {}, false
  for _, field in ipairs({ "add", "ours" }) do
    for _, move in ipairs(words(row[field])) do
      any = true
      T.check(crystalMoves[move] ~= nil or Moves.LIST[move] ~= nil,
        species[1] .. ": " .. field .. " names a move the game has: " .. move)
      T.check(not adds[move], species[1] .. ": " .. move .. " is added once")
      adds[move] = true
    end
  end
  for _, move in ipairs(words(row.drop)) do
    any = true
    T.check(crystalMoves[move] ~= nil, species[1] .. ": a drop is one of Crystal's moves: " .. move)
    T.check(not adds[move], species[1] .. ": " .. move .. " is not added and dropped")
  end
  for key in pairs(row) do
    T.check(key == 1 or key == "add" or key == "ours" or key == "drop", species[1] .. ": a known field: "
      .. tostring(key))
  end
  T.check(any, species[1] .. ": the row changes something")
end
-- Gleaming's role cuts, as its CHANGELOG says them.
local function rowOf(first)
  for _, row in ipairs(EggLists.LINES) do
    if words(row[1])[1] == first then return row end
  end
end
T.eq(rowOf("CYNDAQUIL").ours, "CALM_MIND EXTRASENSORY FLARE_BLITZ",
  "Typhlosion's line: Extrasensory, Flare Blitz and Calm Mind")
T.check(rowOf("MAGBY").drop:find("MEGA_PUNCH") ~= nil, "Magmortar's line loses Crystal's Mega Punch")
T.eq(rowOf("YANMA").ours, "BATON_PASS", "Yanma's line gets Baton Pass")

-- --------------------------------------------------------- the switcher

-- A small Crystal: two lines with stand-in egg lists, one line with none.
local function crystalData()
  local data = T.fixtures.fresh()
  data.moves.generation, data.moves.source = 2, "ROM:Moves"
  data.pokemon = data.pokemon or {}
  local function mon(id, evolvesInto, eggMoves)
    data.pokemon[id] = { id = id, name = id, levelMoves = {}, tmhm = {},
      evolutions = evolvesInto and { { into = evolvesInto, method = "LEVEL", level = 1 } } or {},
      eggMoves = eggMoves or {} }
  end
  -- Typhlosion's line: a Crystal list where some moves are dropped and one stays.
  mon("CYNDAQUIL", "QUILAVA", { "THRASH", "SUBMISSION", "SMOKESCREEN", "QUICK_ATTACK" })
  mon("QUILAVA", "TYPHLOSION")
  mon("TYPHLOSION")
  -- Pikachu's line: the row names Pichu, Pikachu and Raichu; the egg is Pichu.
  mon("PICHU", "PIKACHU", { "BIDE", "SING" })
  mon("PIKACHU", "RAICHU")
  mon("RAICHU")
  -- Caterpie's line has no Crystal egg moves.
  mon("CATERPIE", "METAPOD")
  mon("METAPOD", "BUTTERFREE")
  mon("BUTTERFREE")
  data.gen2BattleAnims = { moves = {}, scripts = {} }
  return data
end

local function same(a, b)
  if #a ~= #b then return false end
  for i = 1, #a do if a[i] ~= b[i] then return false end end
  return true
end
local function has(list, move)
  for _, m in ipairs(list) do if m == move then return true end end
  return false
end

do
  local data = crystalData()
  local eggs = EggLists.new(data)
  T.check(eggs.apply("GLEAMING"), "applies to the game's data")
  local p = data.pokemon
  T.check(same(p.CYNDAQUIL.eggMoves, { "SMOKESCREEN", "CALM_MIND", "EXTRASENSORY", "FLARE_BLITZ" }),
    "Cyndaquil: Crystal's kept move first, the drops gone, the row's moves after: "
    .. table.concat(p.CYNDAQUIL.eggMoves, " "))
  T.eq(#p.QUILAVA.eggMoves, 0, "the list goes to the first stage only (Quilava)")
  T.eq(#p.TYPHLOSION.eggMoves, 0, "the list goes to the first stage only (Typhlosion)")
  T.check(same(p.PICHU.eggMoves, { "BIDE", "SING", "EXTREMESPEED", "MUD_SLAP", "PETAL_DANCE" }),
    "Pichu, the egg of a row that names Pikachu first, gets it once, Sing not twice: "
    .. table.concat(p.PICHU.eggMoves, " "))
  T.eq(#p.PIKACHU.eggMoves, 0, "and Pikachu none")
  T.check(same(p.CATERPIE.eggMoves, { "AGILITY", "HYPNOSIS" }), "Caterpie: a line Crystal gave none")
  T.eq(data.pokemon.BULBASAUR, nil, "a species the data lacks is not invented")

  -- gen1recomp's breeding reads them (GetEggMove's first way in).
  local ok, why = Breeding.canInheritMove(data, "CYNDAQUIL", "FLARE_BLITZ", {})
  T.check(ok and why == "eggMove", "the engine's breeding passes Flare Blitz down to a Cyndaquil egg")
  T.check(not Breeding.canInheritMove(data, "CYNDAQUIL", "THRASH", {}), "and no longer Thrash")
  T.check(Breeding.canInheritMove(data, "CYNDAQUIL", "SMOKESCREEN", {}), "a Crystal move no row drops stays")
  local egg = Breeding.initEggMoves(data, "PICHU", {}, { { id = "EXTREMESPEED" }, { id = "TACKLE" } }, {})
  T.eq(egg[1] and egg[1].id, "EXTREMESPEED", "a Pichu egg hatches knowing its father's Extremespeed")
  T.eq(#egg, 1, "and nothing that is not an egg move")

  T.check(eggs.apply("CRYSTAL"), "CRYSTAL")
  T.check(same(p.CYNDAQUIL.eggMoves, { "THRASH", "SUBMISSION", "SMOKESCREEN", "QUICK_ATTACK" }),
    "CRYSTAL: Cyndaquil's list is the game's again")
  T.check(same(p.PICHU.eggMoves, { "BIDE", "SING" }), "CRYSTAL: Pichu's too")
  T.eq(#p.CATERPIE.eggMoves, 0, "CRYSTAL: Caterpie's empty again")
  eggs.apply("GLEAMING")
  eggs.apply("GLEAMING")
  T.eq(#p.CYNDAQUIL.eggMoves, 4, "GLEAMING twice: nothing doubles")
  eggs.apply("CRYSTAL")
  T.eq(#p.CYNDAQUIL.eggMoves, 4, "and back to Crystal's four")
  T.check(not has(p.CYNDAQUIL.eggMoves, "FLARE_BLITZ"), "with no Flare Blitz")
  T.check(not EggLists.new(nil).apply("GLEAMING"), "no data, nothing done")
end

-- A first stage with no eggMoves table at all gets one.
do
  local data = crystalData()
  data.pokemon.CATERPIE.eggMoves = nil
  EggLists.new(data).apply("GLEAMING")
  T.check(same(data.pokemon.CATERPIE.eggMoves, { "AGILITY", "HYPNOSIS" }), "a missing list is made")
end

-- ------------------------------------------------------------ the loader

do
  local data = crystalData()
  data.moves.TAKE_DOWN = { id = "TAKE_DOWN", index = crystalMoves.TAKE_DOWN, name = "TAKE_DOWN",
    type = "NORMAL", power = 90, accuracy = 85, accuracyRaw = 216, pp = 20, effect = "EFFECT_RECOIL_HIT",
    effectChance = 0, effectChanceRaw = 0 }
  local run = T.sdk.loadMods({ SPLIT, MOD }, { data = data, generation = 2 })
  local mod = run.loader.mods.gleaming_moveset
  T.eq(mod and mod.state, "loaded", "the mod loads: " .. tostring(mod and (mod.failure or mod.skipReason)))
  data = run.data
  local loader = run.loader
  T.eq(#data.pokemon.CYNDAQUIL.eggMoves, 4, "nothing changes before the game is ready")
  loader.events:emit("game.ready", { game = { data = data } })
  T.check(has(data.pokemon.CYNDAQUIL.eggMoves, "FLARE_BLITZ"), "GLEAMING when the game is ready")
  local function setOption(value)
    loader.modOptions = loader.modOptions or {}
    loader.modOptions.gleaming_moveset = { movesets = value }
    loader.events:emit("mod.options_changed", { mod = "gleaming_moveset", key = "movesets", value = value })
  end
  setOption("CRYSTAL")
  T.check(same(data.pokemon.CYNDAQUIL.eggMoves, { "THRASH", "SUBMISSION", "SMOKESCREEN", "QUICK_ATTACK" }),
    "MOVESETS CRYSTAL: Crystal's egg list, with no restart")
  setOption("GLEAMING")
  T.check(has(data.pokemon.CYNDAQUIL.eggMoves, "CALM_MIND"), "MOVESETS GLEAMING again")
  run.release()
end

T.finish("gleaming_moveset egg lists")
