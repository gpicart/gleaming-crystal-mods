-- Gleaming Abilities beside Gleaming Split and Gleaming Moveset
-- (docs/dev/abilities-plan.md, "Tests"): the three wrap the same battle
-- functions (useMove above all), so wave 2's rules are played with both
-- installed, on the moves Gleaming Moveset brings (its Will-O-Wisp, Snarl).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Mon = require("src.battle.gen2.Mon")
local Battle = require("src.battle.gen2.Battle")
local Species = require("mods.gleaming_abilities.src.Species")

local data = require("mods.gleaming_abilities.tests.wave2_data")(T)
data.moves.WILL_O_WISP = nil  -- Gleaming Moveset's own, with its Fairy type
data.type_chart.types.FAIRY = nil

local run = T.sdk.loadMods({ "mods/gleaming_split", "mods/gleaming_moveset", "mods/gleaming_abilities" },
  { data = data, generation = 2 })
data = run.data
for _, id in ipairs({ "gleaming_split", "gleaming_moveset", "gleaming_abilities" }) do
  T.eq(run.mods[id] and run.mods[id].state, "loaded", id .. " loads")
end
T.check(data.moves.WILL_O_WISP and data.moves.SNARL, "Gleaming Moveset's moves are in")

local function mon(id, ability)
  local m = Mon.new(data, id, 30, { dvs = { attack = 15, defense = 15, speed = 15, special = 15 } })
  m.hp = m.maxHp
  m.abilitySlot = 1
  for i, a in ipairs(Species.list(id)) do if a == ability then m.abilitySlot = i break end end
  m.moves = { { id = "TACKLE", pp = 20 } }
  return m
end
local function texts(b)
  local out = {}
  for _, e in ipairs(b:takeEvents()) do if e.text then out[#out + 1] = (e.text:gsub("\n", " ")) end end
  return table.concat(out, " | ")
end
local function battle(player, enemy)
  local b = Battle.new({ data = data, party = { player }, wild = enemy,
    save = { player = { id = 1, badges = {} } },
    random = function(n) return (n or 1) > 1 and 1 or 0 end })
  b:takeEvents()
  return b
end
local function use(b, moveId)
  b.player.moves[#b.player.moves + 1] = { id = moveId, pp = 20 }
  b:useMove(b.player, b.enemy, moveId)
  return texts(b)
end

do
  local b = battle(mon("MEOWTH"), mon("GOLDEEN", "WATER_VEIL"))
  local t = use(b, "WILL_O_WISP")
  T.eq(b.enemy.status, nil, "Water Veil stops Gleaming Moveset's Will-O-Wisp")
  T.check(t:find("Water Veil!", 1, true) ~= nil, "with its line: " .. t)
end

do
  local b = battle(mon("MEOWTH"), mon("VULPIX", "FLASH_FIRE"))
  local t = use(b, "WILL_O_WISP")
  T.eq(b.enemy.status, nil, "Flash Fire drinks it")
  T.check(t:find("FIRE moves powered up!", 1, true) ~= nil, "and powers up: " .. t)
end

do
  local b = battle(mon("MEOWTH"), mon("VOLTORB", "SOUNDPROOF"))
  use(b, "SNARL")
  T.eq(b.enemy.hp, b.enemy.maxHp, "Soundproof stops Snarl (a sound move)")
  T.eq(b.stages.enemy.specialAttack, 0, "and its drop")
end

do
  local b = battle(mon("MEOWTH"), mon("TENTACOOL", "CLEAR_BODY"))
  use(b, "SNARL")
  T.check(b.enemy.hp < b.enemy.maxHp, "Snarl hits a Clear Body Tentacool")
  T.eq(b.stages.enemy.specialAttack, 0, "but its drop does not land")
end

do
  local b = battle(mon("MEOWTH"), mon("JOLTEON", "VOLT_ABSORB"))
  use(b, "THUNDER_WAVE")
  T.eq(b.enemy.status, nil, "Volt Absorb still drinks Thunder Wave")
end

run.release()
T.finish("gleaming_abilities beside split and moveset")
