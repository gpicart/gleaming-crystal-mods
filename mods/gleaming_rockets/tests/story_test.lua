-- Gleaming Rockets PR 4 (docs/dev/events-plan.md, decision 11): ROCKET
-- TEAMS, the story's Rocket teams written again with Crystal's 251.
-- Checks the rows against Crystal's (the levels below, the manifest's
-- names), the rewrite on the `trainer.party` hook as main.lua wraps it,
-- and the executives' HARD sets handed to Gleaming Difficulty.  With
-- CRYSTAL_DATA (the player's imported data) it also checks every row
-- against Crystal's own and every move with Gleaming Difficulty's Legal.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Json = dofile(ENGINE .. "/src/link/Json.lua")
local Story = require("mods.gleaming_rockets.src.Story")

local f = assert(io.open(ENGINE .. "/tools/rom_manifest_crystal.json", "rb"))
local manifest = Json.decode(f:read("*a"), 64 * 1024 * 1024)
f:close()
local constants = manifest.constants
local function set(list) local out = {} for _, v in ipairs(list) do out[v] = true end return out end
local SPECIES, MOVES, ITEMS = set(constants.speciesOrder), set(constants.moveOrder), set(constants.itemOrder)

-- Crystal's levels, slot by slot (data/trainers/parties.asm).
local CRYSTAL = {
  GRUNTM_1 = { 14 },
  GRUNTM_2 = { 7, 9, 9 },
  GRUNTM_3 = { 24, 24 },
  GRUNTM_4 = { 23, 23, 25 },
  GRUNTM_5 = { 21, 21, 23, 23, 23 },
  GRUNTM_6 = { 26, 26 },
  GRUNTM_7 = { 23, 23, 23, 23 },
  GRUNTM_8 = { 26 },
  GRUNTM_9 = { 24, 26 },
  GRUNTM_10 = { 22, 24, 22 },
  GRUNTM_11 = { 23, 23, 25 },
  GRUNTM_12 = { 33 },
  GRUNTM_13 = { 27 },
  GRUNTM_14 = { 24, 24 },
  GRUNTM_15 = { 26, 23 },
  GRUNTM_16 = { 16, 16, 16, 16 },
  GRUNTM_17 = { 18 },
  GRUNTM_18 = { 17, 17, 17 },
  GRUNTM_19 = { 18, 18 },
  GRUNTM_20 = { 17, 19 },
  GRUNTM_21 = { 16, 17, 18 },
  GRUNTM_22 = { 36 },
  GRUNTM_23 = { 30 },
  GRUNTM_24 = { 25, 25 },
  GRUNTM_25 = { 24, 24 },
  GRUNTM_26 = { 15, 15 },
  GRUNTM_27 = { 22 },
  GRUNTM_28 = { 19 },
  GRUNTM_29 = { 9, 9 },
  GRUNTM_30 = { 25, 25, 30 },
  GRUNTM_31 = { 30 },
  GRUNTF_1 = { 9, 11 },
  GRUNTF_2 = { 26 },
  GRUNTF_3 = { 25, 25 },
  GRUNTF_4 = { 21, 23, 21, 24 },
  GRUNTF_5 = { 18, 18 },
  EXECUTIVEM_1 = { 33, 33, 35 },
  EXECUTIVEM_2 = { 36 },
  EXECUTIVEM_3 = { 30, 30, 30, 32, 30, 30 },
  EXECUTIVEM_4 = { 22, 24, 22 },
  EXECUTIVEF_1 = { 32, 32, 32 },
  EXECUTIVEF_2 = { 23, 23, 25 },
}
-- The rows nobody fights in Crystal (no map object, no script loads them).
local UNUSED = set({ "GRUNTM_12", "GRUNTM_22", "GRUNTM_23", "GRUNTM_26", "GRUNTM_27", "GRUNTM_30" })

-- ---------------------------------------------------------- the rows

do
  local members = {}
  for _, class in ipairs({ "GRUNTM", "GRUNTF", "EXECUTIVEM", "EXECUTIVEF" }) do
    for _, id in ipairs(constants.trainerClassMembers[class]) do members[#members + 1] = id end
  end
  T.eq(#members, 42, "Crystal's four Rocket classes have 42 rows")
  local written = 0
  for _, id in ipairs(members) do
    local rows = Story.rows(id)
    if UNUSED[id] then
      T.eq(rows, nil, id .. " (never fought) stays Crystal's")
    else
      T.check(rows ~= nil, id .. " is written again")
      written = written + 1
      T.eq(#rows, #CRYSTAL[id], id .. ": as many Pokemon as Crystal's")
      for i, row in ipairs(rows or {}) do
        T.check(SPECIES[row.species] == true, id .. ": " .. tostring(row.species) .. " is one of the 251")
        if id:match("^EXECUTIVE") then
          T.eq(#row.moves, 4, id .. " slot " .. i .. ": four moves")
        else
          T.eq(row.moves, nil, id .. " slot " .. i .. ": a grunt's Pokemon knows its level's moves")
        end
      end
    end
  end
  T.eq(written, 36, "36 battles written again")

  -- The classics are about a third.
  local classic = set({ "RATTATA", "RATICATE", "ZUBAT", "GOLBAT", "EKANS", "ARBOK", "KOFFING", "WEEZING",
    "GRIMER", "MUK" })
  local total, old = 0, 0
  for id in pairs(CRYSTAL) do
    for _, row in ipairs(Story.rows(id) or {}) do
      total = total + 1
      if classic[row.species] then old = old + 1 end
    end
  end
  T.check(old * 100 / total <= 36, ("the classics are %d of %d"):format(old, total))

  -- HARD's sets.
  for id in pairs(Story.EXECUTIVES) do
    local hard = Story.hard(id)
    T.eq(#hard, #CRYSTAL[id], id .. ": HARD has the same Pokemon")
    for i, row in ipairs(hard) do
      T.eq(row.species, Story.rows(id)[i].species, id .. " slot " .. i .. ": HARD's species is the same")
      T.check(ITEMS[row.item] == true, id .. ": " .. tostring(row.item) .. " is an item")
      T.eq(#row.moves, 4, id .. " slot " .. i .. ": HARD has four moves")
      local sum, top = 0, 0
      for _, v in pairs(row.evs) do sum, top = sum + v, math.max(top, v) end
      T.check(sum <= 510 and top <= 252, id .. " slot " .. i .. ": legal EVs")
    end
    for _, row in ipairs(Story.EXECUTIVES[id]) do
      for _, m in ipairs(row.moves) do T.check(MOVES[m] == true, id .. ": " .. m .. " is a move") end
      for _, m in ipairs(row.hard.moves) do T.check(MOVES[m] == true, id .. ": " .. m .. " is a move") end
    end
  end
  T.eq(Story.hard("GRUNTM_1"), nil, "a grunt has no HARD set (Difficulty trains it as any trainer)")
end

-- ---------------------------------------------------------- the rewrite

do
  local built = {}
  local function build(species, level, moves)
    built[#built + 1] = species
    return { species = species, level = level, moves = moves }
  end
  local party = { { species = "HOUNDOUR", level = 33 }, { species = "KOFFING", level = 33 },
    { species = "HOUNDOOM", level = 35 } }
  T.check(Story.rewrite("EXECUTIVEM_1", party, build), "the director's office is written again")
  T.eq(party[1].species, "HAUNTER", "slot 1 is the new species")
  T.eq(party[3].level, 35, "each slot keeps Crystal's level")
  T.eq(party[2].moves[1], "THUNDERSHOCK", "an executive's own moves")

  local short = { { species = "KOFFING", level = 14 }, { species = "KOFFING", level = 14 } }
  T.check(not Story.rewrite("GRUNTM_1", short, build), "a team another mod changed in size stays")
  T.eq(short[1].species, "KOFFING", "and is left as it was")
  T.check(not Story.rewrite("GLEAMING_ROCKETS_GRUNTM_1", { { level = 5 } }, build),
    "the heists' rows are not the story's")
  T.check(not Story.rewrite("FALKNER1", { { level = 9 } }, build), "other trainers are not touched")
end

-- ---------------------------------------------------------- main.lua

do
  local handlers, options, wraps = {}, {}, {}
  local teams = { WAVES = {}, ABILITIES = { ARBOK = "INTIMIDATE" } }
  function teams.register(rows) teams.WAVES[#teams.WAVES + 1] = rows end
  local mod = {
    path = "mods/gleaming_rockets",
    exports = {},
    events = { on = function(_, name, fn) handlers[name] = fn end },
    options = {
      define = function(_, rows) options.rows = rows end,
      get = function(_, key) return options[key] end,
    },
    save = { get = function() return nil end, set = function() end },
    commands = { register = function() end },
    hooks = { wrap = function(_, name, fn, priority) wraps[name] = { fn = fn, priority = priority } end },
  }
  mod.find = function(id) if id == "gleaming_difficulty" then return { exports = { Teams = teams } } end end
  dofile("mods/gleaming_rockets/main.lua")(mod)
  T.eq(options.rows[2].label, "ROCKET TEAMS", "the option row")
  T.eq(options.rows[2].default, "gleaming", "GLEAMING by default")
  local hook = wraps["trainer.party"]
  T.check(hook ~= nil and hook.priority < 0, "the hook runs before Scaling and Difficulty")

  local data = { moves = { THUNDERSHOCK = { pp = 30 } }, pokemon = {} }
  handlers["game.ready"]({ game = { data = data } })
  T.eq(#teams.WAVES, 1, "the executives' HARD sets go to Gleaming Difficulty")
  T.eq(teams.ABILITIES.WEEPINBELL, "CHLOROPHYLL", "with the ability Difficulty has none for")
  T.eq(teams.ABILITIES.ARBOK, "INTIMIDATE", "Difficulty's own abilities stay")
  handlers["game.ready"]({ game = { data = data } })
  T.eq(#teams.WAVES, 1, "once")
  local wave = teams.WAVES[1]
  T.eq(wave.EXECUTIVEF_1[1].species, "ARIADOS", "GLEAMING: Difficulty is handed this mod's set")
  T.eq(wave.FALKNER1, nil, "and nothing for other bosses")
  options.teams = "crystal"
  T.eq(wave.EXECUTIVEF_1, nil, "CRYSTAL: Difficulty's own Crystal teams")
  options.teams = nil

  -- The hook over a party Crystal built (the engine's Mon.new builds the new one).
  local Mon = require("src.battle.gen2.Mon")
  local seen
  local ok = pcall(function()
    seen = hook.fn(function(_, _, party) return party end, 31, "GRUNTM_3",
      { { species = "RATICATE", level = 24 }, { species = "RATICATE", level = 24 } })
  end)
  T.check(ok and Mon ~= nil, "the hook runs")
  T.eq(seen and #seen, 2, "two Pokemon still")
  options.teams = "crystal"
  local kept = hook.fn(function(_, _, party) return party end, 31, "GRUNTM_3",
    { { species = "RATICATE", level = 24 }, { species = "RATICATE", level = 24 } })
  T.eq(kept[2].species, "RATICATE", "CRYSTAL keeps Crystal's team")
end

-- ---------------------------------------------------------- CRYSTAL_DATA

local dir = os.getenv("CRYSTAL_DATA")
local tf = dir and io.open(dir .. "/trainers.lua", "rb")
if tf then
  tf:close()
  local classes = dofile(dir .. "/trainers.lua").classes
  local pokemon = dofile(dir .. "/pokemon.lua")
  pokemon = pokemon.pokemon or pokemon
  local Legal = dofile("mods/gleaming_difficulty/src/Legal.lua")
  for _, class in ipairs({ "GRUNTM", "GRUNTF", "EXECUTIVEM", "EXECUTIVEF" }) do
    for _, row in ipairs(classes[class].trainers) do
      local levels = {}
      for i, m in ipairs(row.party) do levels[i] = m.level end
      T.eq(table.concat(levels, ","), table.concat(CRYSTAL[row.id], ","), row.id .. ": the levels are Crystal's")
    end
  end
  for id, rows in pairs(Story.EXECUTIVES) do
    for i, row in ipairs(rows) do
      local level = CRYSTAL[id][i]
      for _, list in ipairs({ row.moves, row.hard.moves }) do
        for _, m in ipairs(list) do
          T.check(Legal.how(pokemon, row.species, level, m) ~= nil,
            ("%s: %s %d can have %s"):format(id, row.species, level, m))
        end
      end
    end
  end
else
  print("CRYSTAL_DATA not set: Crystal's own rows not checked")
end

T.finish("gleaming_rockets story")
