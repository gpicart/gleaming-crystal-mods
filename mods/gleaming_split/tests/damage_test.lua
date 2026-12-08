-- The damage formula follows the move's category (src/Damage.lua), driven
-- through the engine's real hook chain (src/mods/Hooks.lua) into the
-- engine's real formula (src/battle/gen2/Damage.lua), with a lopsided
-- attacker (Attack 200, Special Attack 20) so the stat used shows in the
-- number.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. package.path
local EngineDamage = require("src.battle.gen2.Damage")
local Categories = require("mods.gleaming_split.src.Categories")
local FakeMod = dofile("mods/gleaming_split/tests/FakeMod.lua")

local failures, checks = 0, 0
local function check(ok, fmt, ...)
  checks = checks + 1
  if not ok then
    failures = failures + 1
    io.stderr:write("FAIL: " .. fmt:format(...) .. "\n")
  end
end

-- The engine's type chart shape: each type with Crystal's category.
local TYPES = {}
for name, category in pairs(Categories.TYPE) do TYPES[name] = { id = name, category = category } end

-- A battle with only what the hook asks of it.
local function newBattle(screens)
  return {
    screens = screens or {},
    sideOf = function(_, mon) return mon.side end,
    volatile = function(_, mon) return mon.volatile or {} end,
    screenActive = function(self, defender, physical)
      local side = self.screens[defender.side]
      if not side then return false end
      local turns = physical and (side.reflect or 0) or (side.lightScreen or 0)
      return turns > 0
    end,
  }
end

-- The opts Battle.lua builds, by the type rule, for `moveId` of `moveType`.
local function build(battle, user, target, moveId, moveType, extra)
  local physical = EngineDamage.isPhysical(moveType, TYPES)
  local opts = {
    level = 50, power = 80, moveType = moveType,
    attacker = { attack = 200, specialAttack = 20, types = { "BIRD" },
      stages = (extra and extra.stages) or {} },
    defender = { defense = 100, specialDefense = 100, types = { "BIRD" }, stages = {} },
    types = TYPES, matchups = {}, critical = false, noVariation = true,
    reflectOverflowFixed = true,
    screen = battle:screenActive(target, physical),
    attackDoubled = (physical and user.item == "THICK_CLUB"
        and (user.species == "CUBONE" or user.species == "MAROWAK"))
      or (not physical and user.species == "PIKACHU" and user.item == "LIGHT_BALL"),
  }
  return { battle = battle, user = user, target = target,
    move = { id = moveId, type = moveType }, moveId = moveId, opts = opts }
end

local mod = FakeMod.new()
dofile("mods/gleaming_split/main.lua")(mod)

-- Runs battle.damage on the mod's chain; `seen` gets the opts the formula ran on.
local function run(ctx)
  local seen
  local damage, info = mod.hooks:call("battle.damage", function(c)
    seen = c.opts
    return EngineDamage.calc(c.opts)
  end, ctx)
  return damage, info, seen
end

-- The formula run directly, with a type's category forced.
local function direct(ctx, category, changes)
  local opts = {}
  for k, v in pairs(ctx.opts) do opts[k] = v end
  local types = {}
  for k, v in pairs(TYPES) do types[k] = v end
  types[opts.moveType] = { id = opts.moveType, category = category }
  opts.types = types
  for k, v in pairs(changes or {}) do opts[k] = v end
  return (EngineDamage.calc(opts))
end

local user = { side = "player", species = "SNEASEL" }
local target = { side = "enemy", species = "MEW" }
local plain = newBattle()

-- Crunch: Dark is special in Crystal, Crunch is physical: Attack 200 answers.
do
  local ctx = build(plain, user, target, "CRUNCH", "DARK")
  local damage, info, seen = run(ctx)
  check(info.physical == true, "Crunch hits as physical")
  check(damage == direct(ctx, "physical"), "Crunch uses Attack: %d vs %d", damage, direct(ctx, "physical"))
  check(damage > direct(ctx, "special") * 3, "Attack 200 beats Special Attack 20 (%d)", damage)
  check(seen.types ~= TYPES, "the formula got a copy of the type chart")
  check(TYPES.DARK.category == "special", "the engine's own type chart is untouched")
end

-- Shadow Ball: Ghost is physical in Crystal, Shadow Ball is special.
do
  local ctx = build(plain, user, target, "SHADOW_BALL", "GHOST")
  local damage, info = run(ctx)
  check(info.physical == false, "Shadow Ball hits as special")
  check(damage == direct(ctx, "special"), "Shadow Ball uses Special Attack")
end

-- A move whose category is its type's reaches the formula as built.
do
  local ctx = build(plain, user, target, "TACKLE", "NORMAL")
  local damage, info, seen = run(ctx)
  check(info.physical == true and seen.types == TYPES, "Tackle is untouched")
  check(damage == direct(ctx, "physical"), "Tackle's damage is Crystal's")
  ctx = build(plain, user, target, "SURF", "WATER")
  local _, _, seenSurf = run(ctx)
  check(seenSurf.types == TYPES, "Surf is untouched")
end

-- Hidden Power is special whatever type it rolled.
do
  local ctx = build(plain, user, target, "HIDDEN_POWER", "FIGHTING")
  local _, info = run(ctx)
  check(info.physical == false, "Hidden Power (Fighting) is special")
  ctx = build(plain, user, target, "HIDDEN_POWER", "FIRE")
  local _, info2, seen = run(ctx)
  check(info2.physical == false and seen.types == TYPES, "Hidden Power (Fire) needs no change")
end

-- Stat stages follow the category: +6 Attack does nothing for Shadow Ball,
-- everything for Crunch.
do
  local boosted = { attack = 6 }
  local ball = build(plain, user, target, "SHADOW_BALL", "GHOST", { stages = boosted })
  local still = build(plain, user, target, "SHADOW_BALL", "GHOST")
  check(run(ball) == run(still), "Attack stages do not touch Shadow Ball")
  local crunch = build(plain, user, target, "CRUNCH", "DARK", { stages = boosted })
  local flat = build(plain, user, target, "CRUNCH", "DARK")
  check(run(crunch) > run(flat), "Attack stages boost Crunch")
end

-- Screens: the defending side's Reflect answers physical moves, its Light
-- Screen special ones, by the move's category.
do
  local reflect = newBattle({ enemy = { reflect = 5 } })
  local light = newBattle({ enemy = { lightScreen = 5 } })
  local _, _, seen = run(build(reflect, user, target, "HYPER_BEAM", "NORMAL"))
  check(seen.screen == false, "Reflect does not halve Hyper Beam")
  _, _, seen = run(build(light, user, target, "HYPER_BEAM", "NORMAL"))
  check(seen.screen == true, "Light Screen halves Hyper Beam")
  _, _, seen = run(build(reflect, user, target, "CRUNCH", "DARK"))
  check(seen.screen == true, "Reflect halves Crunch")
  _, _, seen = run(build(light, user, target, "CRUNCH", "DARK"))
  check(seen.screen == false, "Light Screen does not halve Crunch")
  local ctx = build(reflect, user, target, "CRUNCH", "DARK")
  check(run(ctx) == direct(ctx, "physical", { screen = true }), "the screen is in the number")
end

-- Thick Club and Light Ball, by the move's category.
do
  local marowak = { side = "player", species = "MAROWAK", item = "THICK_CLUB" }
  local _, _, seen = run(build(plain, marowak, target, "CRUNCH", "DARK"))
  check(seen.attackDoubled == true, "Thick Club doubles Crunch")
  _, _, seen = run(build(plain, marowak, target, "ANCIENTPOWER", "ROCK"))
  check(seen.attackDoubled == false, "Thick Club does not double Ancientpower")
  local pikachu = { side = "player", species = "PIKACHU", item = "LIGHT_BALL" }
  _, _, seen = run(build(plain, pikachu, target, "THUNDERPUNCH", "ELECTRIC"))
  check(seen.attackDoubled == false, "Light Ball does not double Thunderpunch")
  _, _, seen = run(build(plain, pikachu, target, "SWIFT", "NORMAL"))
  check(seen.attackDoubled == true, "Light Ball doubles Swift")
  _, _, seen = run(build(plain, pikachu, target, "THUNDERBOLT", "ELECTRIC"))
  check(seen.attackDoubled == true, "Light Ball still doubles Thunderbolt")
  -- A transformed Ditto holding a Thick Club is still a Ditto.
  local ditto = { side = "player", species = "MAROWAK", item = "THICK_CLUB",
    volatile = { preTransform = { species = "DITTO" } } }
  _, _, seen = run(build(plain, ditto, target, "CRUNCH", "DARK"))
  check(seen.attackDoubled == false, "Thick Club ignores a transformed Ditto")
end

-- SPLIT off: every call reaches the formula exactly as Crystal built it.
do
  mod.options:set("split", false)
  check(mod.exports.enabled() == false, "SPLIT off")
  local ctx = build(newBattle({ enemy = { lightScreen = 5 } }), user, target, "CRUNCH", "DARK")
  local before = {}
  for k, v in pairs(ctx.opts) do before[k] = v end
  local damage, info, seen = run(ctx)
  check(info.physical == false, "with SPLIT off Crunch is special again")
  check(damage == direct(ctx, "special"), "with SPLIT off the damage is Crystal's")
  for k, v in pairs(before) do
    check(seen[k] == v, "with SPLIT off opts.%s is untouched", k)
  end
  mod.options:set("split", true)
  local _, info2 = run(build(plain, user, target, "CRUNCH", "DARK"))
  check(info2.physical == true, "turned back on without a restart")
end

-- Another mod further in on the chain sees the move's category.
do
  local saw
  mod.hooks:wrap("battle.damage", function(nextHook, c)
    saw = c.opts.types[c.opts.moveType].category
    return nextHook(c)
  end, 10)
  run(build(plain, user, target, "CRUNCH", "DARK"))
  check(saw == "physical", "a mod at a lower priority sees the split")
end

print(("%d checks, %d failed"):format(checks, failures))
os.exit(failures == 0 and 0 or 1)
