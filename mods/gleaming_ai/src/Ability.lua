-- Gleaming Abilities, as IMPROVED and SHARP read it (docs/dev/abilities-plan.md,
-- pull request 11).  Nothing here when that mod is not installed or its
-- ABILITIES option is OFF: every question answers "no ability".
--
-- What the trainer knows:
--   * its own Pokemon's abilities, always;
--   * the player's Pokemon's ability: SHARP knows it (a player can look a
--     species' abilities up too); IMPROVED once the ability's line has
--     been shown in this battle (Gleaming Abilities' `seen`), so the
--     first time it can still walk into it, as a person would.
--
-- What it reads, each in the rule that already decides the thing:
--   * a move the player's ability stops or drinks (Volt Absorb, Levitate,
--     Soundproof, Insomnia, Clear Body...) does not work (src/Works.lua),
--     and its own ability's stops count against the player's threat
--     (src/Hits.lua): a Lanturn does not fear Thunderbolt;
--   * Intimidate on a switch or a replacement: the player's Attack a stage
--     lower when the Pokemon comes in (src/Value.lua, src/Works.lua);
--   * the weather as abilities see it (Cloud Nine), and a weather move
--     with a Cloud Nine Pokemon out does nothing;
--   * trapping: a trainer whose Pokemon the player's Shadow Tag, Arena
--     Trap or Magnet Pull holds does not plan a switch, and Mean Look is
--     not used while its own ability already holds the player.
--
-- Every call goes through pcall: a newer or older Gleaming Abilities that
-- lacks an export answers "no ability" for that question.
local Ability = {}

-- main.lua sets these: the mod's `mod.find`, and `sharp(battle)`.
Ability.find = nil
Ability.sharp = nil

-- The abilities that keep the Attack Intimidate lowers (Gleaming Abilities'
-- FirstRules.NO_INTIMIDATE and StageGuard), and the two that turn it
-- against the trainer.
Ability.NO_INTIMIDATE = { INNER_FOCUS = true, OWN_TEMPO = true, OBLIVIOUS = true, SCRAPPY = true,
  CLEAR_BODY = true, HYPER_CUTTER = true }
Ability.PUNISHES_DROP = { DEFIANT = true, COMPETITIVE = true }

-- What a damaging move of a type does nothing to: for the player's assumed
-- moves (src/Value.lua), which have no move id to ask Gleaming Abilities
-- about.
Ability.DRINKS = { VOLT_ABSORB = "ELECTRIC", LIGHTNING_ROD = "ELECTRIC", WATER_ABSORB = "WATER",
  SAP_SIPPER = "GRASS", FLASH_FIRE = "FIRE", LEVITATE = "GROUND", DRY_SKIN = "WATER" }

-- Gleaming Abilities' exports with ABILITIES ON, or nil.
function Ability.exports()
  local find = Ability.find
  if type(find) ~= "function" then return nil end
  local ok, entry = pcall(find, "gleaming_abilities")
  local ex = ok and type(entry) == "table" and entry.exports
  if type(ex) ~= "table" or type(ex.active) ~= "function" then return nil end
  if type(ex.on) == "function" then
    local okOn, on = pcall(ex.on)
    if okOn and not on then return nil end
  end
  return ex
end

local function call(ex, name, ...)
  local fn = ex and ex[name]
  if type(fn) ~= "function" then return nil end
  local ok, a, c = pcall(fn, ...)
  if not ok then return nil end
  return a, c
end

local function onField(b, mon) return mon ~= nil and (mon == b.player or mon == b.enemy) end

-- A Pokemon's ability in this battle: on the field, as Gleaming Abilities
-- reads it (Trace, Mold Breaker, Neutralizing Gas); on the bench, its own.
function Ability.of(b, mon)
  local ex = Ability.exports()
  if not ex or type(mon) ~= "table" then return nil end
  if onField(b, mon) then return (call(ex, "active", b, mon)) end
  return (call(ex, "of", mon))
end

-- Whether the trainer knows `mon`'s ability: its own always; the player's
-- on SHARP, or once it has been shown.
function Ability.knows(b, mon)
  if mon == nil then return false end
  if mon ~= b.player then
    for _, m in ipairs(b.enemyParty or {}) do if m == mon then return true end end
    if mon == b.enemy then return true end
  end
  if Ability.sharp and Ability.sharp(b) then return true end
  local ex = Ability.exports()
  return call(ex, "seen", b, mon) == true
end

-- The player's ability as the trainer knows it, or nil.
function Ability.known(b, mon)
  if not Ability.knows(b, mon) then return nil end
  return Ability.of(b, mon)
end

-- The ability that makes `moveId` from `attacker` do nothing against
-- `defender` (absorbed, stopped, refused), as far as the trainer knows; nil
-- when it may work.  The attacker's own ability (Rest under Insomnia) is
-- always known.
function Ability.stops(b, attacker, defender, moveId)
  local ex = Ability.exports()
  if not ex or not moveId then return nil end
  local id = call(ex, "useless", b, attacker, defender, moveId)
  if not id then return nil end
  local own = Ability.of(b, attacker)
  if own == id and Ability.knows(b, attacker) then return id end
  local holder = defender
  -- Damp stops an explosion from either side.
  if id == "DAMP" and Ability.of(b, defender) ~= "DAMP" then holder = attacker end
  if Ability.knows(b, holder) then return id end
  return nil
end

-- The same for a move record with no id (an assumed move of the player's):
-- a damaging move of a type the defender drinks.
function Ability.stopsDef(b, defender, def)
  if not def or (def.power or 0) <= 0 then return nil end
  local id = Ability.known(b, defender)
  if id and Ability.DRINKS[id] == def.type then return id end
  return nil
end

-- The weather as moves and abilities see it (none under Cloud Nine).
function Ability.weather(b)
  local ex = Ability.exports()
  if ex and type(ex.weather) == "function" then
    local ok, w = pcall(ex.weather, b)
    if ok then return w end
  end
  return b.weather
end

-- A Cloud Nine Pokemon the trainer knows of stands on the field.
function Ability.cloudNine(b)
  for _, m in ipairs({ b.enemy, b.player }) do
    if m and (m.hp or 0) > 0 and Ability.known(b, m) == "CLOUD_NINE" then return true end
  end
  return false
end

-- Whether `holder`'s ability keeps `foe` from switching out.  Being held is
-- felt, not guessed: the switch menu says so; no `knows` here.
function Ability.traps(b, holder, foe)
  local ex = Ability.exports()
  if not ex then return false end
  return call(ex, "traps", b, holder, foe) ~= nil
end

-- Whether `mon` (on the trainer's bench) lowers the player's Attack as it
-- comes in: Intimidate, and the player's Pokemon does not keep its Attack
-- (as far as the trainer knows), has no Substitute and no Mist.
function Ability.intimidates(b, mon)
  if Ability.of(b, mon) ~= "INTIMIDATE" then return false end
  local p = b.player
  if not p or (p.hp or 0) <= 0 then return false end
  local theirs = Ability.known(b, p)
  if theirs and (Ability.NO_INTIMIDATE[theirs] or Ability.PUNISHES_DROP[theirs]) then return false end
  local okV, state = pcall(b.volatile, b, p)
  if okV and type(state) == "table" and ((state.substitute or 0) > 0 or state.mist) then return false end
  if ((b.stages.player or {}).attack or 0) <= -6 then return false end
  return true
end

-- Whether the player's Pokemon hits mostly physically: its Attack over its
-- Special Attack (what Intimidate is worth against).
function Ability.physicalPlayer(b)
  local s = b.player and b.player.stats or {}
  return (s.attack or 0) > (s.specialAttack or 0)
end

return Ability
