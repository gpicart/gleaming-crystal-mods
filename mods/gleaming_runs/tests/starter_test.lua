-- Gleaming Runs, PR 5: ANY STARTER.
--
--   * src/Starter.lua: the list (first stages of lines that evolve, babies
--     skipped to their second stage, no legendaries), the step along it, the
--     rival's counter and the event it implies;
--   * src/Rules.lua: the pick kept only under Any, held with the starter;
--   * src/Screen.lua: the POKeMON row under Any, its step, the first pick;
--   * src/Lab.lua with the pick: every ball gives it and sets one event.
--
-- No ROM: a few species records typed by hand in the import's shape; the lab
-- in the game is the driver's (tests/drivers/any_starter.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")

local MOD = "mods/gleaming_runs"
package.path = MOD .. "/?.lua;" .. package.path
local Rules = require("src.Rules")
local Screen = require("src.Screen")
local Starter = require("src.Starter")
local Lab = require("src.Lab")

local function mon(index, types, eggs, into)
  local evolutions = {}
  for _, id in ipairs(into or {}) do evolutions[#evolutions + 1] = { into = id } end
  return { index = index, name = nil, types = types, eggGroups = eggs, evolutions = evolutions,
    baseStats = { hp = 1 } }
end
local FIELD, NONE, MONSTER = { "EGG_GROUND", "EGG_FAIRY" }, { "EGG_NONE", "EGG_NONE" }, { "EGG_MONSTER", "EGG_PLANT" }
local pokemon = {
  BULBASAUR = mon(1, { "GRASS", "POISON" }, MONSTER, { "IVYSAUR" }),
  IVYSAUR = mon(2, { "GRASS", "POISON" }, MONSTER, { "VENUSAUR" }),
  VENUSAUR = mon(3, { "GRASS", "POISON" }, MONSTER),
  CHARMANDER = mon(4, { "FIRE", "FIRE" }, MONSTER, { "CHARMELEON" }),
  CHARMELEON = mon(5, { "FIRE", "FIRE" }, MONSTER),
  PIKACHU = mon(25, { "ELECTRIC", "ELECTRIC" }, FIELD, { "RAICHU" }),
  RAICHU = mon(26, { "ELECTRIC", "ELECTRIC" }, FIELD),
  DITTO = mon(132, { "NORMAL", "NORMAL" }, { "EGG_DITTO", "EGG_DITTO" }),
  MEWTWO = mon(150, { "PSYCHIC", "PSYCHIC" }, NONE),
  CHIKORITA = mon(152, { "GRASS", "GRASS" }, MONSTER, { "BAYLEEF" }),
  BAYLEEF = mon(153, { "GRASS", "GRASS" }, MONSTER),
  CYNDAQUIL = mon(155, { "FIRE", "FIRE" }, FIELD, { "QUILAVA" }),
  QUILAVA = mon(156, { "FIRE", "FIRE" }, FIELD),
  TOTODILE = mon(158, { "WATER", "WATER" }, MONSTER, { "CROCONAW" }),
  CROCONAW = mon(159, { "WATER", "WATER" }, MONSTER),
  PICHU = mon(172, { "ELECTRIC", "ELECTRIC" }, NONE, { "PIKACHU" }),
  TYROGUE = mon(236, { "FIGHTING", "FIGHTING" }, NONE, { "HITMONLEE" }),
  HITMONLEE = mon(106, { "FIGHTING", "FIGHTING" }, { "EGG_HUMANSHAPE", "EGG_HUMANSHAPE" }),
  SQUIRTLE = mon(7, { "WATER", "WATER" }, MONSTER, { "WARTORTLE" }),
  WARTORTLE = mon(8, { "WATER", "WATER" }, MONSTER),
}
for id, def in pairs(pokemon) do def.name = id end

-- ------------------------------------------------------------ the list
local list = Starter.list(pokemon)
T.eq(table.concat(list, ","), "BULBASAUR,CHARMANDER,SQUIRTLE,PIKACHU,HITMONLEE,CHIKORITA,CYNDAQUIL,TOTODILE",
  "first stages in Pokedex order: Pikachu not Pichu, Hitmonlee from Tyrogue's line")
T.check(not Starter.offered(pokemon, "MEWTWO"), "no legendaries")
T.check(not Starter.offered(pokemon, "DITTO"), "no Pokemon that never evolves")
T.check(not Starter.offered(pokemon, "IVYSAUR"), "no middle stages")
T.eq(Starter.list(pokemon), list, "kept per table")
T.eq(Starter.step(pokemon, "BULBASAUR", 1), "CHARMANDER", "right steps on")
T.eq(Starter.step(pokemon, "BULBASAUR", -1), "TOTODILE", "left wraps to the end")
T.eq(Starter.step(pokemon, "VENUSAUR", 1), "BULBASAUR", "a species off the list steps to the first")
T.eq(Starter.types(pokemon, "BULBASAUR"), "GRASS/POISON", "two types")
T.eq(Starter.types(pokemon, "PIKACHU"), "ELECTRIC", "one type")

-- ------------------------------------------------------------ the rival
T.eq(Starter.rival(pokemon, "BULBASAUR"), "CYNDAQUIL", "Grass: the rival takes Cyndaquil")
T.eq(Starter.rival(pokemon, "CHARMANDER"), "TOTODILE", "Fire: Totodile")
T.eq(Starter.rival(pokemon, "SQUIRTLE"), "CHIKORITA", "Water: Chikorita")
T.eq(Starter.rival(pokemon, "PIKACHU"), "TOTODILE", "no counter: Totodile")
T.eq(Starter.taken(pokemon, "BULBASAUR"), "CHIKORITA", "rival Cyndaquil: the player 'took' Chikorita")
T.eq(Starter.taken(pokemon, "PIKACHU"), "CYNDAQUIL", "rival Totodile: Cyndaquil")
T.eq(Starter.taken(pokemon, "SQUIRTLE"), "TOTODILE", "rival Chikorita: Totodile")

-- ------------------------------------------------------------ the rules
local r = Rules.normalize({ starter = "any", species = "PIKACHU" })
T.eq(r.species, "PIKACHU", "Any keeps the pick")
T.eq(Rules.normalize({ starter = "classic", species = "PIKACHU" }).species, nil, "Classic drops it")
T.eq(Rules.normalize({ starter = "any", species = "PIKACHU", randomizer = "all", seed = 1 }).species, nil,
  "All holds Classic, so no pick")
T.eq(Rules.normalize({ starter = "any", species = "PIKACHU" }, { starter = "starter_picker" }).species, nil,
  "another starter mod holds Classic")
T.eq(Rules.heldBy(r, { starter = "starter_picker" }, "species"), "starter_picker", "the POKeMON row locks with it")
T.check(table.concat(Rules.summary(r), ","):find("ANY STARTER PIKACHU", 1, true) ~= nil, "the summary names the pick")

-- ------------------------------------------------------------ the screen
local d = Rules.normalize(nil)
T.check(table.concat(Screen.keys(d), ","):find("species") == nil, "no POKeMON row under Classic")
local any = Screen.stepRule(d, {}, "starter", 1, nil, pokemon)
T.eq(any.starter, "any", "STARTER steps to Any")
T.eq(any.species, "BULBASAUR", "... and the pick starts on the list's first")
T.check(table.concat(Screen.keys(any), ","):find("starter,species") ~= nil, "the POKeMON row comes under STARTER")
local next_ = Screen.stepRule(any, {}, "species", 1, nil, pokemon)
T.eq(next_.species, "CHARMANDER", "the POKeMON row steps the list")
T.eq(Screen.valueText(next_, "species", nil, nil, pokemon), "CHARMANDER", "and shows the name")
local back = Screen.stepRule(next_, {}, "starter", 1, nil, pokemon)
T.eq(back.starter, "classic", "back to Classic")
T.eq(Screen.stepRule(back, {}, "starter", 1, nil, pokemon).species, "CHARMANDER", "Any again finds the pick")

-- ------------------------------------------------------------ the lab
local function ball(n, event, textKey)
  return {
    { op = "checkevent", event = 26 },
    { op = "pokepic", species = n, object = n, args = { n } },
    { op = "cry", id = n },
    { op = "writetext", text = textKey },
    { op = "yesorno" },
    { op = "disappear", species = 4, object = 4, args = { 4 } },
    { op = "setevent", event = event },
    { op = "getmonname", species = n, buffer = 0 },
    { op = "givepoke", species = n, level = 5, item = 173, trainer = 0 },
  }
end
local data = {
  pokemon = pokemon,
  gen2Scripts = { a = ball(155, 27, "t1"), b = ball(158, 28, "t2"), c = ball(152, 29, "t3") },
  gen2Text = {
    t1 = "ELM: You'll take\nCYNDAQUIL, the\vfire POKéMON?{DONE}",
    t2 = "ELM: Do you want\nTOTODILE, the\vwater POKéMON?{DONE}",
    t3 = "ELM: So, you like\nCHIKORITA, the\vgrass POKéMON?{DONE}",
  },
}
local lab = Lab.collect(data)
local map = { CHIKORITA = "PIKACHU", CYNDAQUIL = "PIKACHU", TOTODILE = "PIKACHU" }
Lab.apply(lab, map, data, { event = Starter.taken(pokemon, "PIKACHU") })
for _, key in ipairs({ "a", "b", "c" }) do
  local rows = data.gen2Scripts[key]
  T.eq(rows[9].species, 25, key .. ": the ball gives Pikachu")
  T.eq(rows[2].species, 25, key .. ": and shows it")
  T.eq(rows[6].object, 4, key .. ": the ball's own object untouched")
  T.eq(rows[7].event, 27, key .. ": every ball marks Cyndaquil taken (the rival takes Totodile)")
end
T.check(data.gen2Text.t3:find("PIKACHU, the\velectric POKéMON", 1, true) ~= nil, "Elm asks about Pikachu")
Lab.apply(lab, nil, data)
T.eq(data.gen2Scripts.c[9].species, 152, "put back: Chikorita again")
T.eq(data.gen2Scripts.c[7].event, 29, "... marking Chikorita")
T.check(data.gen2Text.t3:find("CHIKORITA", 1, true) ~= nil, "... and Elm's own question")

T.finish("gleaming_runs any starter")
