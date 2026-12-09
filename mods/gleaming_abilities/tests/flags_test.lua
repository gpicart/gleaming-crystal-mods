-- Gleaming Abilities, PR 3 (docs/dev/abilities-plan.md): the move marks
-- (src/Flags.lua) against gen1recomp's own Crystal manifest, a few moves
-- against the later games, and the exports flags, hasFlag and addFlags with
-- the mod loaded by gen1recomp's own loader (tests/modkit).  No rule reads
-- the marks yet.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Json = dofile(ENGINE .. "/src/link/Json.lua")
local Flags = require("mods.gleaming_abilities.src.Flags")

local MOD = "mods/gleaming_abilities"

local f = assert(io.open(ENGINE .. "/tools/rom_manifest_crystal.json", "rb"))
local order = Json.decode(f:read("*a"), 64 * 1024 * 1024).constants.moveOrder
f:close()
T.eq(#order, 251, "(the manifest lists Crystal's 251 moves)")
local crystal = {}
for _, id in ipairs(order) do crystal[id] = true end

-- ---------------------------------------------------------- the tables

do
  local bad = {}
  for _, name in ipairs({ "CRYSTAL", "MOVESET" }) do
    local tbl = Flags[name]
    for mark, ids in pairs(tbl) do
      if not Flags.KNOWN[mark] then bad[#bad + 1] = name .. " mark " .. mark end
      local seen = {}
      for _, id in ipairs(ids) do
        if seen[id] then bad[#bad + 1] = name .. "." .. mark .. " twice: " .. id end
        seen[id] = true
        if name == "CRYSTAL" and not crystal[id] then bad[#bad + 1] = "not a Crystal move: " .. id end
        if name == "MOVESET" and crystal[id] then bad[#bad + 1] = "a Crystal move in MOVESET: " .. id end
      end
    end
    for _, mark in ipairs(Flags.NAMES) do
      if not tbl[mark] then bad[#bad + 1] = name .. " has no list for " .. mark end
    end
  end
  T.eq(table.concat(bad, " "), "", "every id is a real move of its table, no repeats, every mark listed")
end

local function count(tbl)
  local out = {}
  for _, mark in ipairs(Flags.NAMES) do out[#out + 1] = mark .. "=" .. #tbl[mark] end
  return table.concat(out, " ")
end
T.eq(count(Flags.CRYSTAL), "contact=85 sound=8 punch=8 bite=3 pulse=0 powder=5 ball=6", "Crystal's counts")
T.eq(count(Flags.MOVESET), "contact=42 sound=4 punch=2 bite=4 pulse=4 powder=0 ball=6", "Gleaming Moveset's counts")

-- What the later games keep true: every punch and bite touches; no powder,
-- sound, pulse or ball move does, except Gyro Ball (a spinning body).
do
  local bad = {}
  for move, row in pairs(Flags.BY_MOVE) do
    if (row.punch or row.bite) and not row.contact then bad[#bad + 1] = move .. " punch/bite without contact" end
    if row.contact and (row.powder or row.sound or row.pulse or (row.ball and move ~= "GYRO_BALL")) then
      bad[#bad + 1] = move .. " touches"
    end
  end
  table.sort(bad)
  T.eq(table.concat(bad, " "), "", "punches and bites touch; powders, sounds, pulses and balls do not")
end

-- A few moves against the games.
local function marks(id)
  local set, out = Flags.of(id), {}
  for _, m in ipairs(Flags.NAMES) do if set[m] then out[#out + 1] = m end end
  return table.concat(out, ",")
end
T.eq(marks("TACKLE"), "contact", "Tackle touches")
T.eq(marks("FIRE_PUNCH"), "contact,punch", "Fire Punch")
T.eq(marks("CRUNCH"), "contact,bite", "Crunch")
T.eq(marks("SUPER_FANG"), "contact", "Super Fang is no bite")
T.eq(marks("SPORE"), "powder", "Spore")
T.eq(marks("PERISH_SONG"), "sound", "Perish Song")
T.eq(marks("SHADOW_BALL"), "ball", "Shadow Ball")
T.eq(marks("SLUDGE_BOMB"), "ball", "Sludge Bomb")
T.eq(marks("THUNDERBOLT"), "", "Thunderbolt: nothing")
T.eq(marks("SKY_ATTACK"), "", "Sky Attack does not touch")
T.eq(marks("PRESENT"), "", "nor Present")
T.eq(marks("DIG"), "contact", "Dig does")
T.eq(marks("PETAL_DANCE"), "contact", "and Petal Dance")
T.eq(marks("FIRE_FANG"), "contact,bite", "Fire Fang")
T.eq(marks("DRAIN_PUNCH"), "contact,punch", "Drain Punch")
T.eq(marks("VACUUM_WAVE"), "", "Vacuum Wave is no punch")
T.eq(marks("AURA_SPHERE"), "pulse,ball", "Aura Sphere: pulse and ball")
T.eq(marks("GYRO_BALL"), "contact,ball", "Gyro Ball")
T.eq(marks("HYPER_VOICE"), "sound", "Hyper Voice")
T.eq(marks("WAVE_CRASH"), "contact", "Wave Crash")
T.eq(marks("PIXIE_SLAP"), "contact", "Pixie Slap")
T.eq(marks("NOT_A_MOVE"), "", "a move it does not know: nothing")
T.eq(marks({ id = "MACH_PUNCH", power = 40 }), "contact,punch", "a move record reads its id")

-- of hands out a copy.
do
  local s = Flags.of("TACKLE")
  s.sound = true
  T.eq(Flags.has("TACKLE", "sound"), false, "changing what of gave changes nothing")
end

-- ---------------------------------------------------------- the exports

local run = T.sdk.loadMods({ MOD }, { data = T.fixtures.fresh(), generation = 2 })
local entry = run.mods.gleaming_abilities
T.check(entry ~= nil and entry.state == "loaded", "the mod loaded (" .. tostring(entry and entry.error) .. ")")
local exports = run.loader.exports.gleaming_abilities

T.eq(exports.flags("BITE").bite, true, "flags")
T.eq(exports.hasFlag("ICE_PUNCH", "punch"), true, "hasFlag")
T.eq(exports.hasFlag("ICE_PUNCH", "sound"), false, "hasFlag: a mark it has not")
T.eq(exports.hasFlag("TESTMOVE", "contact"), false, "a move nobody marked")
T.check(exports.addFlags("TESTMOVE", { "contact", "punch" }), "addFlags with a list")
T.eq(marks("TESTMOVE"), "contact,punch", "and the move has them")
exports.addFlags("TESTMOVE", { punch = false, sound = true })
T.eq(marks("TESTMOVE"), "contact,sound", "a set adds and takes off")
exports.addFlags("SWIFT", { "ball" })
T.eq(marks("SWIFT"), "ball", "a Crystal move can be given one")
T.check(not pcall(exports.addFlags, "TESTMOVE", { "kick" }), "an unknown mark is an error")
T.check(not pcall(exports.addFlags, "", { "contact" }), "and so is no move id")
Flags.BY_MOVE.TESTMOVE = nil
Flags.add("SWIFT", { ball = false })

run.release()
T.finish("gleaming_abilities flags")
