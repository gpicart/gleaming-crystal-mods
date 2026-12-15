-- Wild Pokemon that think (docs/dev/ai-gaps-plan.md, PR 2), from Gleaming
-- Crystal's WildAi.
--
-- A wild battle has no trainer, so Crystal's AI word is 0 and the wild
-- Pokemon picks a random move (Battle:vanillaEnemyMove).  Two kinds of wild
-- battle are played like a boss's instead:
--
--   * "alpha": the day's alpha of Gleaming Daily (every DV at 15 or every
--     IV at 31, an item, its hidden ability), on IMPROVED and SHARP;
--   * "static": the one-off battles a script starts with `loadwildmon` on a
--     species of Wild.STATICS (Lugia, Ho-Oh, Suicune, the red Gyarados,
--     Sudowoodo, Snorlax, Celebi), on SHARP only (Hard and Ultra ask for
--     it), so the others keep Crystal's.
--
-- Grass, water, rods, trees, rocks, roamers (never `loadwildmon`), the
-- Rocket base's trap Pokemon and Electrodes (not in the list) and the
-- CRYSTAL level never get one.
--
-- How: the level the battle is played at (src/Level.lua reads Wild.kind)
-- lets the layers run as for a trainer (Works, Clauses, on SHARP Sharp),
-- and the innermost hook hands Crystal's scoring a boss's AI word for the
-- one call.  No switch and no bag: those hooks stop at `b.wild`.
--
-- Never Explosion, Self-Destruct, Memento, Roar, Whirlwind or Teleport while
-- another move is usable: the first three take the catch away, the last
-- three end the battle.  The outer hook takes them out of the list before
-- any layer reads it; a Pokemon with only those still acts.
local Wild = {}

-- Outside PR 2's hook (Moves, 100), so no layer ever sees an avoided move;
-- inside the log (200).
Wild.OUTER_PRIORITY = 150
-- Inside SHARP's (25): only Crystal's own scoring is below it.
Wild.INNER_PRIORITY = 5

Wild.STATICS = {
  LUGIA = true, HO_OH = true, SUICUNE = true, GYARADOS = true,
  SUDOWOODO = true, SNORLAX = true, CELEBI = true,
}

-- A boss's word (Crystal's CHAMPION and ELITE FOUR classes):
-- BASIC SETUP SMART AGGRESSIVE CAUTIOUS STATUS RISKY.
Wild.FLAGS = 0x0001 + 0x0002 + 0x0010 + 0x0040 + 0x0080 + 0x0100 + 0x0200

Wild.AVOID_EFFECTS = { EFFECT_SELFDESTRUCT = true, EFFECT_EXPLOSION = true, EFFECT_MEMENTO = true,
  EFFECT_FORCE_SWITCH = true, EFFECT_ROAR = true, EFFECT_TELEPORT = true }
Wild.AVOID_MOVES = { EXPLOSION = true, SELFDESTRUCT = true, SELF_DESTRUCT = true, MEMENTO = true,
  ROAR = true, WHIRLWIND = true, TELEPORT = true }

Wild.stats = { alphas = 0, statics = 0, avoided = 0 }

-- mod.find, set by main.lua (Gleaming Daily's export).
Wild.find = nil

local weak = { __mode = "k" }
local kinds = setmetatable({}, weak)
-- A script's `loadwildmon` ran since the last battle.
local pending = false

local function wildBattle(b)
  return type(b) == "table" and b.wild == true and not b.inBattleTowerBattle
    and not (b.link or b.linkBattle)
end

-- Is `mon` the day's alpha?  Gleaming Daily marks the one it builds.
function Wild.isAlpha(mon)
  if type(mon) ~= "table" then return false end
  local daily = Wild.find and Wild.find("gleaming_daily")
  local ex = daily and daily.exports
  if ex and type(ex.isAlpha) == "function" then
    local ok, yes = pcall(ex.isAlpha, mon)
    if ok then return yes == true end
  end
  return mon.gleamingDailyAlpha == true
end

-- "alpha", "static" or nil for battle `b`, decided once per battle.
function Wild.kind(b)
  if not wildBattle(b) then return nil end
  local known = kinds[b]
  if known == nil then
    local enemy = b.enemy
    known = false
    if Wild.isAlpha(enemy) then
      known = "alpha"
      Wild.stats.alphas = Wild.stats.alphas + 1
    elseif pending and enemy and Wild.STATICS[enemy.species] then
      known = "static"
      Wild.stats.statics = Wild.stats.statics + 1
    end
    pending = false
    kinds[b] = known
  end
  return known or nil
end

-- The level a marked wild battle plays at, from the level the player's
-- option and the requests give (`raised`); nil for one left as Crystal's.
function Wild.level(kind, raised, Level)
  if kind == "alpha" then return raised end
  if kind == "static" and raised == Level.SHARP then return raised end
  return nil
end

function Wild.avoided(def, id)
  if Wild.AVOID_MOVES[id] then return true end
  return type(def) == "table" and Wild.AVOID_EFFECTS[def.effect] == true
end

-- `moves` without the avoided ones; nil when none is avoided or nothing
-- else would be left.
function Wild.kept(b, moves)
  local kept = {}
  for _, m in ipairs(moves) do
    if not Wild.avoided(b:moveDef(m.id), m.id) then kept[#kept + 1] = m end
  end
  if #kept == 0 or #kept == #moves then return nil end
  return kept
end

-- Narrows battle:usableMoves(enemy) to `list` for one call of `next`.
local function narrowed(next, battle, list)
  local enemy = battle.enemy
  local own = rawget(battle, "usableMoves")
  local method = battle.usableMoves
  battle.usableMoves = function(self, mon)
    if mon == enemy then return list end
    return method(self, mon)
  end
  local done, chosen = pcall(next, battle)
  battle.usableMoves = own
  if not done then error(chosen, 0) end
  return chosen
end

-- Outer hook: the moves that end the battle or the catch are out.
-- `enabled(battle)`: the battle plays at IMPROVED or above.
function Wild.outerHook(enabled)
  return function(next, battle)
    if not (Wild.kind(battle) and enabled(battle)) then return next(battle) end
    local kept = Wild.kept(battle, battle:usableMoves(battle.enemy))
    if not kept then return next(battle) end
    Wild.stats.avoided = Wild.stats.avoided + 1
    return narrowed(next, battle, kept)
  end
end

-- Inner hook: Crystal's scoring reads the AI word off `battle.trainer`; a
-- stand-in with a boss's word is there for this one call only.
function Wild.innerHook(enabled)
  return function(next, battle)
    if not (Wild.kind(battle) and enabled(battle)) then return next(battle) end
    if rawget(battle, "trainer") ~= nil then return next(battle) end
    battle.trainer = { attributes = { 0, 0, 0, Wild.FLAGS % 256, math.floor(Wild.FLAGS / 256), 0, 0, 0 },
      items = {}, wildAi = true }
    local done, chosen = pcall(next, battle)
    battle.trainer = nil
    if not done then error(chosen, 0) end
    return chosen
  end
end

-- script.command: a `loadwildmon` marks the next battle as a script's; a
-- `randomwildmon` or a trainer load clears the mark.
function Wild.commandHook()
  return function(nextFn, ctx, op, args, cmd)
    if op == "loadwildmon" then
      pending = true
    elseif op == "randomwildmon" or op == "loadtrainer" or op == "loadtemptrainer" then
      pending = false
    end
    return nextFn(ctx, op, args, cmd)
  end
end

-- battle.started: the kind is decided while the mark is fresh.  Gen 2's
-- BattleState emits it with itself as `battle`; the battle is inside.
function Wild.started(payload)
  local b = type(payload) == "table" and payload.battle
  if type(b) == "table" and type(b.battle) == "table" then b = b.battle end
  if wildBattle(b) then Wild.kind(b) end
end

function Wild.ended() pending = false end

-- For the tests: as if a script had just run `loadwildmon`.
function Wild.markScript(on) pending = on ~= false end

return Wild
