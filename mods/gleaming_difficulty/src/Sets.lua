-- Better moves for an ordinary trainer's Pokemon on HARD and ULTRA
-- (docs/dev/ai-scaling-difficulty-plan.md, gleaming_difficulty PR 2).
--
-- Only a Pokemon Crystal built from the level-up list (a roster row with
-- no moves of its own): Crystal hands it the last four moves it learned,
-- often a Tail Whip or a Growl beside one attack.  A row the trainer was
-- given moves for keeps them: Game Freak chose those.
--
-- The moves it may get are the legal ones (src/Legal.lua): the level-up
-- moves of its line up to its level, and from two badges on ONE attack
-- from its line's TMs (an ordinary trainer is not a TM collection: no
-- Toxic on everyone, no HM moves).  No egg or tutor moves: an ordinary
-- trainer did not breed it.  A move it does not already know follows the
-- stage cap (the plan's rule for every team): power 60 with one badge, 65
-- with two, 80 with three, 90 up to seven, free from eight.
--
-- The set:
--   1. its best attack;
--   2. the best attack of another type;
--   3. the best attack of a third type, when it is worth at least half the
--      first;
--   4. one move that is not an attack, the first of Sets.STATUS it can
--      have (sleep, paralysis, confusion, Toxic, Leech Seed, a set-up, a
--      recovery, a screen);
-- and any slot still free takes the next best attack, then the moves it
-- had (Spite, Disable, Growl and the like last: a Ghost keeps its Curse
-- before them).  An attack's worth: power (Sets.WORTH for the odd ones) times
-- accuracy, times 1.5 for its own type, times how strong the Pokemon is on
-- the side the move hits with (Crystal's: by type; gleaming_split's when
-- installed).  Moves that play on luck (evasion, accuracy drops, one-hit
-- knock-outs) and moves that cost the Pokemon or depend on the foe
-- (Self-Destruct, Counter, Dream Eater...) are never handed out.
local Sets = {}

-- The stage cap by badges (a move the Pokemon did not know already).
Sets.CAPS = { [0] = 60, [1] = 60, [2] = 65, [3] = 80, [4] = 90, [5] = 90, [6] = 90, [7] = 90 }
-- Badges from which one TM attack may be handed out.
Sets.TM_BADGES = 2
-- The HM moves: never handed out.
Sets.HM = { CUT = true, FLY = true, SURF = true, STRENGTH = true, FLASH = true, WHIRLPOOL = true,
  WATERFALL = true }

function Sets.cap(badges)
  return Sets.CAPS[math.max(0, tonumber(badges) or 0)] or math.huge
end

-- Effects never handed out.
Sets.NEVER = {
  EFFECT_SELFDESTRUCT = true, EFFECT_DREAM_EATER = true, EFFECT_OHKO = true, EFFECT_RETURN = true,
  EFFECT_FRUSTRATION = true, EFFECT_HIDDEN_POWER = true, EFFECT_PRESENT = true, EFFECT_COUNTER = true,
  EFFECT_MIRROR_COAT = true, EFFECT_BIDE = true, EFFECT_REVERSAL = true, EFFECT_SNORE = true,
  EFFECT_SLEEP_TALK = true, EFFECT_BEAT_UP = true, EFFECT_RAGE = true, EFFECT_FALSE_SWIPE = true,
  EFFECT_STATIC_DAMAGE = true, EFFECT_PSYWAVE = true, EFFECT_SUPER_FANG = true,
  EFFECT_EVASION_UP = true, EFFECT_ACCURACY_DOWN = true, EFFECT_EVASION_DOWN = true,
  EFFECT_METRONOME = true, EFFECT_MIMIC = true, EFFECT_MIRROR_MOVE = true, EFFECT_TRANSFORM = true,
  EFFECT_SKETCH = true, EFFECT_SPLASH = true, EFFECT_TELEPORT = true, EFFECT_PAY_DAY = true,
}

-- How much of its power an odd attack is worth (a factor), or a fixed
-- power (`power`), or the Pokemon's level times a factor (`level`).
Sets.WORTH = {
  EFFECT_MULTI_HIT = { factor = 3 }, EFFECT_DOUBLE_HIT = { factor = 2 },
  EFFECT_POISON_MULTI_HIT = { factor = 2 }, EFFECT_TRIPLE_KICK = { power = 47 },
  EFFECT_MAGNITUDE = { power = 71 }, EFFECT_LEVEL_DAMAGE = { level = 1.5 },
  EFFECT_HYPER_BEAM = { factor = 0.6 }, EFFECT_RAZOR_WIND = { factor = 0.5 },
  EFFECT_SKY_ATTACK = { factor = 0.5 }, EFFECT_SOLARBEAM = { factor = 0.5 },
  EFFECT_SKULL_BASH = { factor = 0.5 }, EFFECT_FLY = { factor = 0.8 },
  EFFECT_RAMPAGE = { factor = 0.85 }, EFFECT_ROLLOUT = { factor = 0.5 },
  EFFECT_FURY_CUTTER = { factor = 0.6 }, EFFECT_RECOIL_HIT = { factor = 0.9 },
  EFFECT_JUMP_KICK = { factor = 0.85 }, EFFECT_FUTURE_SIGHT = { factor = 0.6 },
  EFFECT_TRAP_TARGET = { factor = 0.9 },
}

-- The moves that are not attacks, in the order one is chosen.
Sets.STATUS = {
  "SPORE", "SLEEP_POWDER", "LOVELY_KISS", "HYPNOSIS", "SING",
  "THUNDER_WAVE", "GLARE", "STUN_SPORE",
  "CONFUSE_RAY", "TOXIC", "LEECH_SEED",
  "SWORDS_DANCE", "BELLY_DRUM", "CURSE", "AMNESIA", "BARRIER", "ACID_ARMOR",
  "RECOVER", "SOFTBOILED", "MILK_DRINK", "MOONLIGHT", "MORNING_SUN", "SYNTHESIS",
  "REFLECT", "LIGHT_SCREEN",
}

-- Moves that fill a slot last, after the Pokemon's other moves: they
-- rarely do anything in a trainer's hands.
Sets.WEAK = {
  EFFECT_SPITE = true, EFFECT_DISABLE = true, EFFECT_FORESIGHT = true, EFFECT_MEAN_LOOK = true,
  EFFECT_ATTACK_DOWN = true, EFFECT_DEFENSE_DOWN = true, EFFECT_SPEED_DOWN = true, EFFECT_FOCUS_ENERGY = true,
  EFFECT_LOCK_ON = true, EFFECT_MIST = true, EFFECT_DEFENSE_CURL = true, EFFECT_PSYCH_UP = true,
  EFFECT_ENDURE = true, EFFECT_DEFENSE_UP = true,
}

-- A Ghost's Curse costs half its HP: not for a trainer's set.
local function statusFits(id, types)
  if id == "CURSE" then
    for _, t in ipairs(types or {}) do if t == "GHOST" then return false end end
  end
  return true
end

local function moveId(m) return type(m) == "table" and m.id or m end

local function hasType(types, t)
  for _, x in ipairs(types or {}) do if x == t then return true end end
  return false
end

-- An attack's power as Sets.WORTH reads it, and whether it is a fixed
-- damage by level (no type or stat counts then); nil for no attack.
local function effectivePower(def, level)
  local power = tonumber(def.power) or 0
  local w = Sets.WORTH[def.effect]
  if w and w.level then return (level or 1) * w.level, true end
  if power <= 1 then return nil end
  if w and w.power then return w.power, false end
  if w and w.factor then return power * w.factor, false end
  return power, false
end

-- An attack's worth for this Pokemon (0 for a move that is not one).
--   ctx.level, ctx.types, ctx.base (base stats), ctx.categoryOf(id, def)
function Sets.worth(id, def, ctx)
  if type(def) ~= "table" or Sets.NEVER[def.effect] then return 0 end
  local power, fixed = effectivePower(def, ctx.level)
  if not power then return 0 end
  local accuracy = tonumber(def.accuracy) or 100
  if accuracy <= 0 then accuracy = 100 end
  local value = power * accuracy / 100
  if fixed then return value end
  if hasType(ctx.types, def.type) then value = value * 1.5 end
  local base = ctx.base or {}
  local best = math.max(base.attack or 0, base.specialAttack or 0)
  if best > 0 then
    local cat = ctx.categoryOf and ctx.categoryOf(id, def)
    local stat = cat == "special" and base.specialAttack or base.attack
    value = value * (stat or best) / best
  end
  return value
end

-- The moves this Pokemon may get: { [id] = "known" | "level" | "tm" }.
-- `known` are kept whatever their power; new ones follow the cap; a TM
-- only when it is an attack and `tms` is true.
--   pokemon (species table), species, level, known (list of ids), cap,
--   moves (move records), tms
function Sets.candidates(pokemon, Legal, species, level, known, cap, moves, tms)
  local out = {}
  local function add(id, how)
    local def = moves and moves[id]
    if type(def) ~= "table" or Sets.NEVER[def.effect] or out[id] then return end
    if how ~= "known" then
      if (tonumber(def.power) or 0) > cap then return end
      if how == "tm" and (Sets.HM[id] or (tonumber(def.power) or 0) <= 1) then return end
    end
    out[id] = how
  end
  for _, id in ipairs(known or {}) do add(id, "known") end
  local line = Legal.line(pokemon, species)
  for _, s in ipairs(line) do
    local def = pokemon[s]
    for _, row in ipairs(def and def.levelMoves or {}) do
      if (row.level or 0) <= level then add(row.move, "level") end
    end
  end
  if tms then
    for _, s in ipairs(line) do
      for _, id in ipairs(pokemon[s] and pokemon[s].tmhm or {}) do add(id, "tm") end
    end
  end
  return out
end

-- The attacks among the candidates, best first.
local function rankedAttacks(cands, moves, ctx)
  local ids, attacks = {}, {}
  for id in pairs(cands) do ids[#ids + 1] = id end
  table.sort(ids)
  for _, id in ipairs(ids) do
    local v = Sets.worth(id, moves[id], ctx)
    if v > 0 then attacks[#attacks + 1] = { id = id, value = v, type = moves[id].type } end
  end
  table.sort(attacks, function(a, b)
    if a.value ~= b.value then return a.value > b.value end
    return a.id < b.id
  end)
  return attacks
end

-- The set being filled: four slots, one TM at most.
local function newSet(cands)
  local set = { list = {}, used = {}, types = {}, tm = false }
  function set.free(id)
    return not set.used[id] and not (set.tm and cands[id] == "tm")
  end
  function set.take(id, t)
    if cands[id] == "tm" then set.tm = true end
    set.list[#set.list + 1] = id
    set.used[id] = true
    if t then set.types[t] = true end
  end
  function set.full() return #set.list >= 4 end
  function set.newType(attacks, minimum)
    for _, a in ipairs(attacks) do
      if set.free(a.id) and not set.types[a.type] and a.value >= minimum then return a end
    end
    return nil
  end
  return set
end

-- The last free slots: the moves it had, the weak ones last.
local function fillKnown(set, known, cands, moves)
  for pass = 1, 2 do
    for _, id in ipairs(known) do
      if set.full() then return end
      local weak = Sets.WEAK[moves[id] and moves[id].effect or ""] == true
      if set.free(id) and cands[id] and (pass == 2 or not weak) then set.take(id) end
    end
  end
end

-- The set: a list of up to four move ids.
--   env.pokemon, env.moves, env.Legal, env.badges, env.categoryOf
function Sets.build(mon, env)
  local pokemon, moves = env.pokemon or {}, env.moves or {}
  local def = pokemon[mon.species]
  if not def then return nil end
  local known = {}
  for _, m in ipairs(mon.moves or {}) do known[#known + 1] = moveId(m) end
  local badges = tonumber(env.badges) or 0
  local cands = Sets.candidates(pokemon, env.Legal, mon.species, mon.level or 1, known, Sets.cap(badges), moves,
    badges >= Sets.TM_BADGES)
  local attacks = rankedAttacks(cands, moves,
    { level = mon.level, types = def.types, base = def.baseStats, categoryOf = env.categoryOf })
  local set = newSet(cands)
  local first = attacks[1]
  if first then set.take(first.id, first.type) end
  local second = set.newType(attacks, 0)
  if second then set.take(second.id, second.type) end
  local third = first and set.newType(attacks, first.value / 2)
  if third then set.take(third.id, third.type) end
  for _, id in ipairs(Sets.STATUS) do
    if set.full() then break end
    if cands[id] and set.free(id) and statusFits(id, def.types) then set.take(id) break end
  end
  for _, a in ipairs(attacks) do
    if set.full() then break end
    if set.free(a.id) then set.take(a.id, a.type) end
  end
  fillKnown(set, known, cands, moves)
  return set.list
end

return Sets
