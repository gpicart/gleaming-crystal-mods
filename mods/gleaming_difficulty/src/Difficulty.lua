-- DIFFICULTY for Pokemon Crystal (docs/dev/ai-scaling-difficulty-plan.md,
-- gleaming_difficulty PR 1): the option, the bosses and their spreads.
--
--   NORMAL  Crystal.
--   HARD    a boss's Pokemon are trained: a share of the full spread that
--           grows with the player's badges (gpicart, 2026-12-08): a third
--           for Falkner and Bugsy (no badge or one), two thirds for Whitney
--           (two), all of it from Morty on (three); and its DVs go up by
--           the same share.  The only boss met with no badge but Falkner is
--           the rival in Cherrygrove, left alone anyway.  Every trainer plays with the
--           SHARP AI (gleaming_ai).
--   ULTRA   the whole spread from the first boss, and SHARP.
--
-- The spread follows Gleaming's rules on modern EVs (gleaming_evs): 510 in
-- all, 252 a stat, never 252 in all six.  Without a hand-written set (the
-- teams of PRs 3 and 4), a boss's Pokemon gets 252 in the side it attacks
-- with, 252 in Speed when it is fast or in HP when it is not, and the six
-- left over; a slow wall with little attack gets HP and its better
-- defence.
--
-- DVs: Crystal gives every trainer's Pokemon 9/8/8/8.  Defense, Speed and
-- Special go up to 15 with the share; Attack stays 9, because in Gen 2 the
-- Attack DV decides a Pokemon's gender (Whitney's Clefairy stays female),
-- and with Attack 9 no trainer's Pokemon can be shiny.
--
-- Nothing is stored: every number is worked out when the team is built,
-- so the option can change in the middle of a game.
local Difficulty = {}

Difficulty.NORMAL, Difficulty.HARD, Difficulty.ULTRA = "normal", "hard", "ultra"
Difficulty.ORDER = { Difficulty.NORMAL, Difficulty.HARD, Difficulty.ULTRA }
Difficulty.DEFAULT = Difficulty.NORMAL
-- The LEVEL SCALING mode ULTRA asks gleaming_scaling for: the bosses always
-- at the reference + 2.  Ordinary trainers keep the option's.
Difficulty.ULTRA_SCALING = "bosses"

local RANK = {}
for i, id in ipairs(Difficulty.ORDER) do RANK[id] = i end

function Difficulty.normalize(value)
  if RANK[value] then return value end
  return Difficulty.DEFAULT
end

-- Hard or Ultra.
function Difficulty.raised(value)
  return Difficulty.normalize(value) ~= Difficulty.NORMAL
end

-- ------------------------------------------------------------ the bosses

-- Crystal's trainer classes (constants/trainer_constants.asm) of the Johto
-- and Kanto leaders, the Elite Four, the Champion, Red, the rival (both of
-- his classes) and Team Rocket's executives: gleaming_scaling's list, kept
-- here too so this mod works without it.
Difficulty.BOSS_CLASSES = {
  FALKNER = true, BUGSY = true, WHITNEY = true, MORTY = true,
  CHUCK = true, JASMINE = true, PRYCE = true, CLAIR = true,
  WILL = true, KOGA = true, BRUNO = true, KAREN = true, CHAMPION = true,
  BROCK = true, MISTY = true, LT_SURGE = true, ERIKA = true,
  JANINE = true, SABRINA = true, BLAINE = true, BLUE = true,
  RED = true,
  RIVAL1 = true, RIVAL2 = true,
  EXECUTIVEM = true, EXECUTIVEF = true,
}

-- Battles DIFFICULTY never touches: the rival's first, in Cherrygrove,
-- before the player can train anything (one member per starter he took).
Difficulty.UNTOUCHED_PREFIXES = { "RIVAL1_1_" }

function Difficulty.isBoss(classId)
  return Difficulty.BOSS_CLASSES[classId] == true
end

function Difficulty.untouched(memberId)
  if type(memberId) ~= "string" then return true end -- the Battle Tower's
  for _, prefix in ipairs(Difficulty.UNTOUCHED_PREFIXES) do
    if memberId:sub(1, #prefix) == prefix then return true end
  end
  return false
end

-- ------------------------------------------------------------ the share

-- The share of the full spread, in thirds: 0 on Normal, 3 on Ultra; on
-- Hard by the player's badges (Difficulty.HARD_SHARES).
-- Hard's share by badges: Falkner and Bugsy a third, Whitney two, Morty on all.
Difficulty.HARD_SHARES = { [0] = 1, [1] = 1, [2] = 2 }

function Difficulty.share(difficulty, badges)
  difficulty = Difficulty.normalize(difficulty)
  if difficulty == Difficulty.ULTRA then return 3 end
  if difficulty == Difficulty.HARD then
    local n = math.max(0, tonumber(badges) or 0)
    return Difficulty.HARD_SHARES[n] or 3
  end
  return 0
end

-- An ordinary trainer's share (src/Trainers.lua), from the first badge:
-- on Hard a third up to three badges, two thirds with four and five, all
-- of it from the sixth (gpicart, 2026-12-15); on Ultra all of it.
Difficulty.ORDINARY_HARD_SHARES = { [0] = 0, [1] = 1, [2] = 1, [3] = 1, [4] = 2, [5] = 2 }

function Difficulty.ordinaryShare(difficulty, badges)
  difficulty = Difficulty.normalize(difficulty)
  local n = math.max(0, tonumber(badges) or 0)
  if n < 1 then return 0 end
  if difficulty == Difficulty.ULTRA then return 3 end
  if difficulty == Difficulty.HARD then return Difficulty.ORDINARY_HARD_SHARES[n] or 3 end
  return 0
end

-- The player's badges, Johto's and Kanto's (save.player.badges and
-- kantoBadges, a flag a badge).
function Difficulty.badges(save)
  local player = type(save) == "table" and save.player
  if type(player) ~= "table" then return 0 end
  local n = 0
  for _, store in ipairs({ player.badges, player.kantoBadges }) do
    if type(store) == "table" then
      for _, on in pairs(store) do if on then n = n + 1 end end
    end
  end
  return n
end

-- ------------------------------------------------------------ the spread

Difficulty.MAX_EV, Difficulty.TOTAL_EV = 252, 510
Difficulty.STATS = { "hp", "attack", "defense", "speed", "specialAttack", "specialDefense" }
-- Base Speed from which the second 252 goes to Speed rather than HP.
Difficulty.FAST = 80
-- A wall: its better attack below this, its better defence at least WALL_DEFENCE.
Difficulty.WALL_ATTACK, Difficulty.WALL_DEFENCE = 70, 90

-- The side a Pokemon attacks with: "attack" or "specialAttack".  Its
-- damaging moves vote by category (`categoryOf(moveDef)` answers
-- "physical", "special" or "status"); a tie, or no damaging move, goes to
-- its higher base stat.
function Difficulty.side(moves, base, categoryOf, moveDefs)
  local physical, special = 0, 0
  for _, m in ipairs(moves or {}) do
    local id = type(m) == "table" and m.id or m
    local def = moveDefs and moveDefs[id]
    if def and (def.power or 0) > 1 then
      local cat = categoryOf and categoryOf(id, def)
      if cat == "physical" then physical = physical + 1
      elseif cat == "special" then special = special + 1 end
    end
  end
  if physical > special then return "attack" end
  if special > physical then return "specialAttack" end
  base = base or {}
  if (base.specialAttack or 0) > (base.attack or 0) then return "specialAttack" end
  return "attack"
end

-- The full spread for one Pokemon (six keys, 510 in all) and the order its
-- stats keep their EVs in (gleaming_evs' `legal` `first`).
function Difficulty.fullSpread(base, side)
  base = base or {}
  local spread = {}
  for _, key in ipairs(Difficulty.STATS) do spread[key] = 0 end
  local offence = math.max(base.attack or 0, base.specialAttack or 0)
  local bulk = ((base.defense or 0) >= (base.specialDefense or 0)) and "defense" or "specialDefense"
  local first
  if offence < Difficulty.WALL_ATTACK and (base[bulk] or 0) >= Difficulty.WALL_DEFENCE then
    first = { "hp", bulk, side }
  elseif (base.speed or 0) >= Difficulty.FAST then
    first = { side, "speed", "hp" }
  else
    first = { side, "hp", bulk }
  end
  spread[first[1]] = Difficulty.MAX_EV
  spread[first[2]] = Difficulty.MAX_EV
  spread[first[3]] = Difficulty.TOTAL_EV - 2 * Difficulty.MAX_EV
  return spread, first
end

-- A hand-written spread (src/Teams.lua): six keys, and its stats in the
-- order they keep their EVs, the biggest first.
function Difficulty.ownSpread(evs)
  local spread, first = {}, {}
  for _, key in ipairs(Difficulty.STATS) do
    spread[key] = math.max(0, math.min(Difficulty.MAX_EV, tonumber(evs[key]) or 0))
    if spread[key] > 0 then first[#first + 1] = key end
  end
  table.sort(first, function(a, b)
    if spread[a] ~= spread[b] then return spread[a] > spread[b] end
    return a < b
  end)
  return spread, first
end

-- The spread at a share (thirds of the full one).
function Difficulty.atShare(spread, share)
  local out = {}
  for _, key in ipairs(Difficulty.STATS) do
    out[key] = math.floor((spread[key] or 0) * share / 3)
  end
  return out
end

-- ------------------------------------------------------------ the nature

-- With Gleaming Natures installed, on HARD and ULTRA, a nature that fits
-- its spread: a boss's Pokemon from the first battle (gpicart, 2026-12-14),
-- an ordinary trainer's from this many badges (Gleaming Crystal's rule).
-- Before, they stay neutral, as Crystal's.
Difficulty.NATURE_BADGES = 3

-- The other attacking stat.
local OTHER = { attack = "specialAttack", specialAttack = "attack" }

-- The stat a Pokemon's nature raises and the one it lowers, from the side
-- it attacks with and its spread (the full one or a written one):
--   * fast (252 in Speed): Speed up, the other attack down (Jolly, Timid);
--   * a wall (252 in HP and a defence, less in its attack): that defence
--     up, the other attack down (Bold, Impish, Calm, Careful);
--   * else its attack up, the other down (Adamant, Modest).
-- Answers two of Gleaming Natures' STATS keys.
function Difficulty.natureFor(side, spread)
  side = OTHER[side] and side or "attack"
  local down = OTHER[side]
  spread = spread or {}
  local function full(key) return (spread[key] or 0) >= Difficulty.MAX_EV end
  if full("speed") then return "speed", down end
  if full("hp") and not full(side) then
    local bulk = (spread.defense or 0) >= (spread.specialDefense or 0) and "defense" or "specialDefense"
    if full(bulk) then return bulk, down end
  end
  return side, down
end

-- Does a team's Pokemon get natures now?  `boss`: a boss's team.
function Difficulty.naturesOn(difficulty, badges, memberId, boss)
  if not Difficulty.raised(difficulty) or Difficulty.untouched(memberId) then return false end
  if boss then return true end
  return (tonumber(badges) or 0) >= Difficulty.NATURE_BADGES
end

-- Gives every Pokemon of a team without a nature one (Difficulty.natureFor).
-- A Pokemon that already has one (a rival's written nature) keeps it.
--   env.natures         Gleaming Natures' exports (hasNature, pick, set)
--   env.base(species), env.categoryOf, env.moves   as trainTeam's
--   env.data            the game's data (for `set`'s stats)
-- Returns how many got one.
function Difficulty.giveNatures(party, env)
  local x = env and env.natures
  if type(party) ~= "table" or not (x and x.hasNature and x.pick and x.set) then return 0 end
  local n = 0
  for _, mon in ipairs(party) do
    if type(mon) == "table" and not mon.isEgg and not x.hasNature(mon.dvs) then
      local base = env.base(mon.species) or {}
      local side = Difficulty.side(mon.moves, base, env.categoryOf, env.moves)
      local spread = Difficulty.fullSpread(base, side)
      local row = mon.gleamingTeamRow
      if type(row) == "table" and type(row.evs) == "table" then spread = Difficulty.ownSpread(row.evs) end
      local name = x.pick(Difficulty.natureFor(side, spread))
      if name and x.set(mon, name, env.data) then n = n + 1 end
    end
  end
  return n
end

-- ------------------------------------------------------------ the DVs

Difficulty.CRYSTAL_DVS = { attack = 9, defense = 8, speed = 8, special = 8 }
Difficulty.MAX_DV = 15
Difficulty.RAISED_DVS = { "defense", "speed", "special" }

-- Gen 2's HP DV: the low bit of each of the other four.
function Difficulty.hpDV(dvs)
  local function bit(v) return (tonumber(v) or 0) % 2 end
  return bit(dvs.attack) * 8 + bit(dvs.defense) * 4 + bit(dvs.speed) * 2 + bit(dvs.special)
end

-- Raises a Pokemon's DVs (in place) by the share: Defense, Speed and
-- Special towards 15, never down; Attack as it is.
function Difficulty.raiseDVs(dvs, share)
  if type(dvs) ~= "table" or share <= 0 then return dvs end
  for _, key in ipairs(Difficulty.RAISED_DVS) do
    local from = tonumber(dvs[key]) or Difficulty.CRYSTAL_DVS[key]
    local to = from + math.floor((Difficulty.MAX_DV - from) * share / 3)
    dvs[key] = math.max(from, math.min(Difficulty.MAX_DV, to))
  end
  dvs.hp = Difficulty.hpDV(dvs)
  return dvs
end

-- ------------------------------------------------------------ the team

-- Trains a boss's team as built (a list of Pokemon) for the difficulty.
--   env.difficulty, env.badges
--   env.base(species)          its base stats
--   env.categoryOf(id, def)    "physical", "special" or "status"
--   env.moves                  the game's move records
--   env.setEvs(mon, evs, first)   gleaming_evs' `set` (stats worked out again)
-- Returns how many Pokemon were trained.
function Difficulty.trainTeam(classId, memberId, party, env)
  if type(party) ~= "table" or #party == 0 then return 0 end
  if not Difficulty.isBoss(classId) or Difficulty.untouched(memberId) then return 0 end
  local share = Difficulty.share(env.difficulty, env.badges)
  if share <= 0 then return 0 end
  local n = 0
  for _, mon in ipairs(party) do
    if type(mon) == "table" and not mon.isEgg then
      local base = env.base(mon.species) or {}
      local side = Difficulty.side(mon.moves, base, env.categoryOf, env.moves)
      local full, first = Difficulty.fullSpread(base, side)
      local row = mon.gleamingTeamRow
      if type(row) == "table" and type(row.evs) == "table" then full, first = Difficulty.ownSpread(row.evs) end
      Difficulty.raiseDVs(mon.dvs, share)
      mon.hp = nil
      env.setEvs(mon, Difficulty.atShare(full, share), first)
      mon.gleamingDifficulty = Difficulty.normalize(env.difficulty)
      n = n + 1
    end
  end
  return n
end

return Difficulty
