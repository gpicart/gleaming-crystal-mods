-- Gleaming Moveset, PR 4 (docs/dev/moveset-plan.md, "Crystal's own
-- moves"): Crystal's moves on modern numbers with MOVESETS GLEAMING, and
-- Crystal's own back with CRYSTAL, loaded by gen1recomp's own loader.
--
-- No ROM and no Crystal number: every Crystal record below is a stand-in
-- with made-up values, so the test only checks that whatever the game had
-- comes back exactly.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Json = require("src.link.Json")
local Mon = require("src.battle.gen2.Mon")
local Modern = require("mods.gleaming_moveset.src.ModernNumbers")

local MOD = "mods/gleaming_moveset"
local SPLIT = "mods/gleaming_moveset/tests/fixtures/gleaming_split"

local manifest
do
  local f = assert(io.open(ENGINE .. "/tools/rom_manifest_crystal.json", "r"))
  manifest = Json.decode(f:read("*a"))
  f:close()
end
local crystalMoves, crystalEffects = {}, {}
for i, id in ipairs(manifest.constants.moveOrder) do crystalMoves[id] = i end
for _, id in ipairs(manifest.constants.moveEffectOrder) do crystalEffects[id] = true end

-- ------------------------------------------------------------- the table

local count = 0
for id, values in pairs(Modern.MOVES) do
  count = count + 1
  T.check(crystalMoves[id] ~= nil, id .. " is one of Crystal's moves")
  T.check(next(values) ~= nil, id .. " changes something")
  for key, value in pairs(values) do
    T.check(Modern.FIELDS[key], id .. ": a field this module may change: " .. key)
    if key == "power" then
      T.check(value >= 10 and value <= 250, id .. ": power in range: " .. value)
    elseif key == "accuracy" or key == "effectChance" then
      T.check(value >= 1 and value <= 100, id .. ": " .. key .. " is a percentage: " .. value)
    elseif key == "pp" then
      T.check(value >= 5 and value <= 40 and value % 5 == 0, id .. ": PP in Crystal's range: " .. value)
    elseif key == "effect" then
      T.check(crystalEffects[value], id .. ": one of Crystal's move effects: " .. value)
    elseif key == "description" then
      local lines = {}
      for line in (value .. "<NEXT>"):gmatch("(.-)<NEXT>") do lines[#lines + 1] = line end
      T.eq(#lines, 2, id .. ": the description is two lines")
      for _, line in ipairs(lines) do
        T.check(#line >= 1 and #line <= 18, id .. ": a description line fits the box (18): " .. line)
      end
    end
  end
  T.check(values.effect == nil or values.description ~= nil,
    id .. ": a new effect comes with a description that says it")
end
T.eq(count, 40, "the 40 moves of the approved table")

-- ------------------------------------------------------------ the loader

-- Crystal's records as stand-ins: odd values no table row uses.
local STANDIN = { power = 7, accuracy = 33, accuracyRaw = 84, pp = 35, effect = "EFFECT_NORMAL_HIT",
  effectChance = 0, effectChanceRaw = 0, description = "STAND-IN<NEXT>TEXT" }

local function crystalData()
  local data = T.fixtures.fresh()
  data.moves.generation, data.moves.source = 2, "ROM:Moves"
  for id in pairs(Modern.MOVES) do
    local rec = { id = id, index = crystalMoves[id], name = id, type = "NORMAL" }
    for key, value in pairs(STANDIN) do rec[key] = value end
    data.moves[id] = rec
  end
  -- A move the table does not list stays as it is.
  data.moves.QUICK_ATTACK = { id = "QUICK_ATTACK", index = crystalMoves.QUICK_ATTACK, name = "QUICK_ATTACK",
    type = "NORMAL", power = 7, accuracy = 33, accuracyRaw = 84, pp = 35, effect = "EFFECT_PRIORITY_HIT",
    effectChance = 0, effectChanceRaw = 0 }
  -- Wave Crash's effect, so the mod's own move resolves.
  data.moves.TAKE_DOWN = { id = "TAKE_DOWN", index = crystalMoves.TAKE_DOWN, name = "TAKE_DOWN",
    type = "NORMAL", power = 7, accuracy = 33, accuracyRaw = 84, pp = 35, effect = "EFFECT_RECOIL_HIT",
    effectChance = 0, effectChanceRaw = 0 }
  data.gen2BattleAnims = { moves = { WATERFALL = "pool:waterfall" }, scripts = {} }
  return data
end

local function isStandin(def)
  for key, value in pairs(STANDIN) do
    if def[key] ~= value then return false, key end
  end
  return true
end

do
  local data = crystalData()
  local run = T.sdk.loadMods({ SPLIT, MOD }, { data = data, generation = 2 })
  local mod = run.loader.mods.gleaming_moveset
  T.eq(mod and mod.state, "loaded", "the mod loads: " .. tostring(mod and (mod.failure or mod.skipReason)))
  data = run.data
  local loader = run.loader

  T.check(isStandin(data.moves.LEECH_LIFE), "nothing changes before the game is ready")
  loader.events:emit("game.ready", { game = { data = data } })

  -- GLEAMING (default): the table's numbers, and the cart's bytes follow.
  for id, values in pairs(Modern.MOVES) do
    local def = data.moves[id]
    for key, value in pairs(values) do
      T.eq(def[key], value, "GLEAMING: " .. id .. " " .. key)
    end
    if values.accuracy then
      T.eq(def.accuracyRaw, math.floor(values.accuracy * 255 / 100), id .. ": accuracy byte follows")
    else
      T.eq(def.accuracy, 33, id .. ": accuracy it does not list stays")
    end
    if not values.power then T.eq(def.power, 7, id .. ": power it does not list stays") end
  end
  T.eq(data.moves.LEECH_LIFE.power, 80, "Leech Life hits for 80")
  T.eq(data.moves.TACKLE.accuracyRaw, 255, "Tackle at 100% accuracy (the byte is 255)")
  T.eq(data.moves.WATERFALL.effectChanceRaw, 51, "Waterfall's 20% flinch as the cart's byte (51/255)")
  T.eq(data.moves.QUICK_ATTACK.power, 7, "a move not in the table is untouched")
  T.eq(data.moves.QUICK_ATTACK.effect, "EFFECT_PRIORITY_HIT", "and keeps its effect")

  -- The engine reads the base PP from the data: a heal gives the new PP.
  local mon = { moves = { { id = "GIGA_DRAIN", pp = 3, maxPp = 35 } } }
  Mon.restoreAllPp(mon, data)
  T.eq(mon.moves[1].maxPp, 10, "a heal gives Giga Drain its modern 10 PP")

  local function setOption(value)
    loader.modOptions = loader.modOptions or {}
    loader.modOptions.gleaming_moveset = { movesets = value }
    loader.events:emit("mod.options_changed", { mod = "gleaming_moveset", key = "movesets", value = value })
  end

  -- CRYSTAL: every record exactly as the game had it, bytes included.
  setOption("CRYSTAL")
  for id in pairs(Modern.MOVES) do
    local ok, key = isStandin(data.moves[id])
    T.check(ok, "CRYSTAL: " .. id .. " is Crystal's again (" .. tostring(key) .. ")")
  end

  -- And back, as many times as wanted.
  setOption("GLEAMING")
  setOption("GLEAMING")
  T.eq(data.moves.OUTRAGE.power, 120, "GLEAMING again: Outrage 120")
  setOption("CRYSTAL")
  T.check(isStandin(data.moves.OUTRAGE), "CRYSTAL again: Outrage as the game had it")
  setOption("GLEAMING")
  run.release()
end

-- A game whose data lacks a listed move does not fail.
do
  local data = crystalData()
  data.moves.LEECH_LIFE = nil
  local m = Modern.new(data)
  T.check(m.apply("GLEAMING"), "applies with a move missing")
  T.eq(data.moves.LEECH_LIFE, nil, "and does not invent it")
  T.check(not Modern.new(nil).apply("GLEAMING"), "no data, nothing done")
end

T.finish("gleaming_moveset modern numbers")
