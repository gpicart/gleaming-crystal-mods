-- Gleaming Moveset, PR 9 (docs/dev/moveset-plan.md, "The lists"): Kanto's
-- level-up lists, MOVESETS switching them whole, and evolution moves taught
-- on evolving through the engine's own Evolution.learnedOnEvolve.
--
-- No ROM: species and move names come from gen1recomp's manifest
-- (constants, not ROM data); Crystal's own lists are stand-ins.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Json = require("src.link.Json")
local Evolution = require("src.core.gen2.Evolution")
local Moves = require("mods.gleaming_moveset.src.Moves")
local Lists = require("mods.gleaming_moveset.src.Lists")
local Hold = require("mods.gleaming_moveset.src.lists.Hold")
local Kanto = require("mods.gleaming_moveset.src.lists.Kanto")
local Movesets = require("mods.gleaming_moveset.src.Movesets")
local Patch = require("mods.gleaming_moveset.src.Patch")

local manifest
do
  local f = assert(io.open(ENGINE .. "/tools/rom_manifest_crystal.json", "r"))
  manifest = Json.decode(f:read("*a"))
  f:close()
end
local crystalMoves, dex = {}, {}
for i, id in ipairs(manifest.constants.moveOrder) do crystalMoves[id] = i end
for i, id in ipairs(manifest.constants.speciesOrder) do dex[id] = i end

-- ------------------------------------------------------------- the data

-- Every Kanto species has Gleaming's list, but Ditto and the lines held for
-- review (PR 10).
local count = 0
for i = 1, 151 do
  local species = manifest.constants.speciesOrder[i]
  local held = Hold.SPECIES[species] or species == "DITTO"
  T.eq(Kanto.LEVEL[species] ~= nil, not held,
    species .. (held and " keeps Crystal's list for now" or " has Gleaming's list"))
  if not held then count = count + 1 end
end
T.eq(count, 140, "140 of Kanto's 151 (Ditto and ten held for review keep Crystal's)")

for species, rows in pairs(Lists.LEVEL) do
  T.check(dex[species] ~= nil, species .. " is one of Crystal's species")
  T.check(#rows >= 1, species .. ": a list with rows")
  for i, row in ipairs(rows) do
    T.check(crystalMoves[row[2]] ~= nil or Moves.LIST[row[2]] ~= nil,
      species .. " learns a move the game has: " .. tostring(row[2]))
    T.check(row[1] >= 1 and row[1] <= 65, species .. ": level 1 to 65: " .. tostring(row[1]))
    if i > 1 then T.check(rows[i - 1][1] <= row[1], species .. ": rows in level order at " .. i) end
  end
end
for species, moves in pairs(Lists.EVOLVE) do
  local atOne = {}
  for _, row in ipairs(Lists.LEVEL[species] or {}) do
    if row[1] == 1 then atOne[row[2]] = true end
  end
  for _, move in ipairs(moves) do
    T.check(atOne[move], species .. ": its evolution move " .. move .. " is a level-1 row of its list")
  end
end
T.eq(Lists.EVOLVE.CHARIZARD and #Lists.EVOLVE.CHARIZARD, 7, "Charizard gets its seven evolution moves")
T.eq(Lists.LEVEL.DITTO, nil, "Ditto keeps Crystal's list")

-- The merged moves under Crystal's names (tools/lists_from_gleaming.lua).
local function has(species, move)
  for _, row in ipairs(Lists.LEVEL[species]) do
    if row[2] == move then return row[1] end
  end
end
T.check(has("CLEFAIRY", "MOONLIGHT"), "Clefairy's healing move is Moonlight")
T.check(has("BULBASAUR", "SYNTHESIS"), "Bulbasaur's is Synthesis")
T.check(has("CHANSEY", "SOFTBOILED"), "Chansey's snack is Softboiled")
T.check(has("SPEAROW", "FURY_ATTACK") and has("BEEDRILL", "FURY_ATTACK"),
  "Fury Strikes is Fury Attack for beaks and stingers")
T.check(has("VENUSAUR", "SOLARBEAM") and has("MEOWTH", "FAINT_ATTACK"), "renamed moves carry Crystal's ids")

-- ------------------------------------------------------- the switcher

do
  local data = { pokemon = {
    PIKACHU = { levelMoves = { { level = 1, move = "THUNDERSHOCK" }, { level = 6, move = "TAIL_WHIP" } } },
    DITTO = { levelMoves = { { level = 1, move = "TRANSFORM" } } },
    FERALIGATR = { levelMoves = { { level = 1, move = "SCRATCH" }, { level = 58, move = "HYDRO_PUMP" } } },
  } }
  local switcher = Movesets.new(data, Lists)
  switcher.apply(Movesets.GLEAMING)
  local rows = data.pokemon.PIKACHU.levelMoves
  T.eq(#rows, #Lists.LEVEL.PIKACHU, "GLEAMING: Pikachu's whole list is Gleaming's")
  T.eq(rows[#rows].move, "THUNDER", "ending on Thunder at 50")
  T.eq(rows[#rows].level, 50, "at 50")
  T.eq(#data.pokemon.DITTO.levelMoves, 1, "Ditto is left alone")
  T.eq(#data.pokemon.FERALIGATR.levelMoves, 3, "Feraligatr still gets Wave Crash added")
  rows[1].move = "CHANGED"
  switcher.apply(Movesets.GLEAMING)
  T.eq(data.pokemon.PIKACHU.levelMoves[1].move, "THUNDERSHOCK", "applying again writes a fresh copy")
  switcher.apply(Movesets.CRYSTAL)
  T.eq(#data.pokemon.PIKACHU.levelMoves, 2, "CRYSTAL: Crystal's two rows back")
  T.eq(data.pokemon.PIKACHU.levelMoves[2].move, "TAIL_WHIP", "Tail Whip at 6")
  switcher.apply(Movesets.GLEAMING)
  switcher.apply(Movesets.CRYSTAL)
  T.eq(#data.pokemon.PIKACHU.levelMoves, 2, "back and forth keeps Crystal's list")
end

-- ---------------------------------------------- evolution moves (engine)

do
  local mode = Movesets.GLEAMING
  local owner = { learnedOnEvolve = Evolution.learnedOnEvolve }
  T.check(Movesets.installEvolution(Patch, owner, Lists, function() return mode end), "the wrap goes on")
  T.check(not Movesets.installEvolution(Patch, owner, Lists, function() return mode end), "and only once")
  local data = { moves = {}, pokemon = { ARBOK = { levelMoves = {
    { level = 1, move = "CRUNCH" }, { level = 1, move = "FIRE_FANG" }, { level = 1, move = "THUNDER_FANG" },
    { level = 1, move = "WRAP" }, { level = 22, move = "SUCKER_PUNCH" },
  } } } }
  for _, id in ipairs({ "CRUNCH", "FIRE_FANG", "THUNDER_FANG", "WRAP", "SUCKER_PUNCH" }) do
    data.moves[id] = { id = id }
  end
  local mon = { moves = { { id = "WRAP" }, { id = "FIRE_FANG" } } }
  local got = owner.learnedOnEvolve(data, "ARBOK", 22, mon)
  T.eq(table.concat(got, ","), "CRUNCH,THUNDER_FANG,SUCKER_PUNCH",
    "Ekans into Arbok at 22: the evolution moves it lacks first, then the level's row")
  got = owner.learnedOnEvolve(data, "ARBOK", 23, mon)
  T.eq(table.concat(got, ","), "CRUNCH,THUNDER_FANG", "at 23: only the evolution moves")
  mode = Movesets.CRYSTAL
  got = owner.learnedOnEvolve(data, "ARBOK", 22, mon)
  T.eq(table.concat(got, ","), "SUCKER_PUNCH", "CRYSTAL: only what Crystal teaches")
  mode = Movesets.GLEAMING
  data.moves.THUNDER_FANG = nil
  got = owner.learnedOnEvolve(data, "ARBOK", 30, mon)
  T.eq(table.concat(got, ","), "CRUNCH", "a move the game lacks is never taught")
  got = owner.learnedOnEvolve(data, "RAICHU", 30, mon)
  T.eq(#got, 0, "a species with no evolution moves gets the engine's answer")
end

T.finish("gleaming_moveset lists")
