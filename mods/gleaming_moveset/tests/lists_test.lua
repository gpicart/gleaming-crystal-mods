-- Gleaming Moveset, PRs 9 and 10 (docs/dev/moveset-plan.md, "The lists"):
-- the level-up lists of Crystal's 251, the review of the lines cut short,
-- MOVESETS switching them whole, and evolution moves taught on evolving
-- through the engine's own Evolution.learnedOnEvolve.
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
local Review = require("mods.gleaming_moveset.src.lists.Review")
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

-- Every species of Crystal's 251 has Gleaming's list but the four whose
-- moves are their gimmick.
local KEEP = { DITTO = true, UNOWN = true, WOBBUFFET = true, SMEARGLE = true }
local count = 0
for i = 1, 251 do
  local species = manifest.constants.speciesOrder[i]
  T.eq(Lists.LEVEL[species] ~= nil, not KEEP[species],
    species .. (KEEP[species] and " keeps Crystal's list" or " has Gleaming's list"))
  if Lists.LEVEL[species] then count = count + 1 end
end
T.eq(count, 247, "247 of Crystal's 251")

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
T.check(has("MILTANK", "MILK_DRINK") and has("ESPEON", "MORNING_SUN") and has("UMBREON", "MOONLIGHT"),
  "Johto's merged moves: Milk Drink, Morning Sun, Moonlight")
T.check(has("SENTRET", "FURY_SWIPES") and has("SKARMORY", "FURY_ATTACK") and has("AIPOM", "DOUBLESLAP"),
  "Fury Swipes, Fury Attack, DoubleSlap")
T.eq(has("FERALIGATR", "WAVE_CRASH"), 54, "Feraligatr's Wave Crash at 54")

-- The review (PR 10), as approved.
T.eq(has("ELECTABUZZ", "THUNDERBOLT"), 40, "Electabuzz: Thunderbolt at 40")
T.eq(has("ELECTABUZZ", "THUNDER"), 55, "Thunder at 55")
T.eq(has("ELECTABUZZ", "WILD_CHARGE"), 43, "Wild Charge moved to 43")
T.eq(has("ELECTABUZZ", "CROSS_CHOP"), 46, "Cross Chop moved to 46")
for species, moves in pairs(Review.EVOLVE) do
  for _, move in ipairs(moves) do
    local found = false
    for _, m in ipairs(Lists.EVOLVE[species] or {}) do found = found or m == move end
    T.check(found, species .. " is taught " .. move .. " on evolving (review)")
  end
end
T.eq(Lists.LEVEL.RHYDON[1][2], "IRON_HEAD", "Rhydon's evolution move comes first")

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
  T.eq(#data.pokemon.FERALIGATR.levelMoves, #Lists.LEVEL.FERALIGATR, "Feraligatr gets its whole list")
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
