-- The Battle Arcade's rules (docs/dev/frontier-plan.md, pull request 7).
-- Pure tables and functions over the mod's saved state; the scenes are
-- src/annex/Scenes.lua's, the board src/annex/ArcadeBoard.lua's.
--
-- Three Pokemon at level 50, seven battles against Crystal's Battle Tower
-- trainers with three of this mod's sets.  Before each battle a roulette
-- of sixteen panels lands on one, and its effect is applied to that battle
-- only: to the two parties' copies before it (HP, status, level, a held
-- berry, the swap), to the battle's field as it opens (weather, a stat
-- stage), or to the challenge's points.
local Arcade = {}

Arcade.BATTLES = 7
Arcade.PARTY = 3
Arcade.LEVEL = 50
Arcade.LEVEL_UP = 55
Arcade.LEVEL_DOWN = 45
Arcade.BP_STEP = 3
Arcade.BERRY = "GOLD_BERRY"
Arcade.MAX_STREAK = 9999
Arcade.MAX_POINTS = 8
Arcade.SLEEP_TURNS = 3

-- The effects.  `who` lists the sides a panel can hit ("player", "foe",
-- "both").  `short` is the CRYSTAL board's label (4 glyphs), `label` the
-- GLEAMING board's (6 at most), `says` the line under the board.
Arcade.EFFECTS = {
  HP_DOWN = { short = "HALF", label = "HP DN", says = "HP HALVED", who = { "player", "foe", "both" }, mons = "halfHp" },
  POISON = { short = "PSN", label = "POISON", says = "POISONED", who = { "player", "foe", "both" },
    mons = "status", status = "poison" },
  BURN = { short = "BRN", label = "BURN", says = "BURNED", who = { "player", "foe", "both" },
    mons = "status", status = "burn" },
  PARALYZE = { short = "PAR", label = "PARA", says = "PARALYZED", who = { "player", "foe", "both" },
    mons = "status", status = "paralyze" },
  SLEEP = { short = "SLP", label = "SLEEP", says = "ASLEEP", who = { "player", "foe", "both" },
    mons = "status", status = "sleep" },
  SUN = { short = "SUN", label = "SUN", says = "HARSH SUNLIGHT", who = { "both" }, weather = "sun" },
  RAIN = { short = "RAIN", label = "RAIN", says = "RAIN", who = { "both" }, weather = "rain" },
  SAND = { short = "SAND", label = "SAND", says = "SANDSTORM", who = { "both" }, weather = "sandstorm" },
  HAIL = { short = "HAIL", label = "HAIL", says = "HAIL", who = { "both" }, weather = "hail", needs = "hail" },
  ATK_UP = { short = "ATK", label = "ATK UP", says = "ATTACK UP", who = { "player", "foe" }, stage = "attack" },
  DEF_UP = { short = "DEF", label = "DEF UP", says = "DEFENSE UP", who = { "player", "foe" }, stage = "defense" },
  SPEED_UP = { short = "SPD", label = "SPD UP", says = "SPEED UP", who = { "player", "foe" }, stage = "speed" },
  BERRY = { short = "ITEM", label = "BERRY", says = "GOLD BERRY", who = { "player", "foe" }, mons = "berry" },
  LEVEL_UP = { short = "LV55", label = "LV UP", says = "LV.55", who = { "player", "foe" }, level = Arcade.LEVEL_UP },
  LEVEL_DOWN = { short = "LV45", label = "LV DN", says = "LV.45", who = { "player", "foe" },
    level = Arcade.LEVEL_DOWN },
  BP_UP = { short = "BP3", label = "BP UP", says = "3 MORE BP", who = { "player" }, bp = Arcade.BP_STEP },
  BP_DOWN = { short = "BP-3", label = "BP DN", says = "3 BP LESS", who = { "player" }, bp = -Arcade.BP_STEP },
  SWAP = { short = "SWAP", label = "SWAP", says = "TEAMS SWAPPED", who = { "both" }, swap = true },
  NOTHING = { short = "NONE", label = "NONE", says = "NOTHING", who = { "both" } },
}
Arcade.ORDER = { "HP_DOWN", "POISON", "BURN", "PARALYZE", "SLEEP", "SUN", "RAIN", "SAND", "HAIL", "ATK_UP",
  "DEF_UP", "SPEED_UP", "BERRY", "LEVEL_UP", "LEVEL_DOWN", "BP_UP", "BP_DOWN", "SWAP", "NOTHING" }

-- Whom a panel hits, as the boards write it.
Arcade.WHO = { player = "YOU", foe = "FOE", both = "ALL" }
Arcade.WHOSE = { player = "YOURS", foe = "FOE'S", both = "ALL" }

-- The types a status cannot touch (Crystal's); sleep has none.
Arcade.IMMUNE = {
  burn = { FIRE = true }, paralyze = { ELECTRIC = true },
  poison = { POISON = true, STEEL = true },
}

-- A panel's id is "EFFECT:who" ("HP_DOWN:foe"); a panel of one side only
-- may leave the side out ("SUN", "BP_UP").
function Arcade.panel(id)
  if type(id) ~= "string" then return nil end
  local effect, who = id:match("^([%u_]+):?(%l*)$")
  local def = effect and Arcade.EFFECTS[effect]
  if not def then return nil end
  if who == "" then who = def.who[1] end
  local fits = false
  for _, w in ipairs(def.who) do if w == who then fits = true end end
  if not fits then return nil end
  return { id = id, effect = effect, who = who, def = def }
end

function Arcade.hits(panel, side)
  return panel ~= nil and (panel.who == side or panel.who == "both")
end

-- Every panel id: each effect with each of its sides.
function Arcade.allPanels()
  local out = {}
  for _, effect in ipairs(Arcade.ORDER) do
    local def = Arcade.EFFECTS[effect]
    for _, who in ipairs(def.who) do
      out[#out + 1] = #def.who == 1 and effect or (effect .. ":" .. who)
    end
  end
  return out
end

-- What a panel does, on one line of 18 glyphs at most ("FOE'S: POISONED").
function Arcade.says(panel)
  if not panel then return "" end
  local def = panel.def
  if def.weather or def.swap or def.bp or panel.effect == "NOTHING" then return def.says end
  return Arcade.WHOSE[panel.who] .. ": " .. def.says
end

-- ------------------------------------------------------------ the numbers

-- The points of the battle (0-based) of a challenge begun on `streak`:
-- 1, 2, 2, 3, 3, 4, 5 in the first challenge (20), one more a battle in
-- each challenge after, 8 at most.
function Arcade.points(streak, battle)
  local sum = (streak or 0) + (battle or 0)
  if sum > 255 then return Arcade.MAX_POINTS end
  local run = math.floor(sum / 7) + 1
  local t = sum % 7 + 1
  if t == 7 then t = 8 end
  return math.min(Arcade.MAX_POINTS, math.floor(t / 2) + run)
end

-- The tiers (src/annex/Sets.lua) of the foes of a challenge begun on
-- `streak`: the first two challenges the small ones, then up.
Arcade.TIERS = { { 0, 1 }, { 0, 1, 2 }, { 1, 2 }, { 2, 3 }, { 3 } }
function Arcade.tiers(streak)
  local c = math.floor((streak or 0) / Arcade.BATTLES) + 1
  return Arcade.TIERS[math.min(#Arcade.TIERS, c)]
end

-- The share (Copy.spread / Copy.dvs) of the foes' training.
function Arcade.share(streak, battle)
  local a = (streak or 0) + (battle or 0)
  return math.min(1, a / 28)
end

-- The levels of the two sides' Pokemon under `panel`.
function Arcade.levels(panel)
  local out = { player = Arcade.LEVEL, foe = Arcade.LEVEL }
  if panel and panel.def.level then out[panel.who] = panel.def.level end
  return out
end

-- ------------------------------------------------------------ the effects

local function alive(mon) return type(mon) == "table" and not mon.isEgg end

local function immune(status, types)
  local list = Arcade.IMMUNE[status]
  if not list then return false end
  for _, t in ipairs(types or {}) do if list[t] then return true end end
  return false
end

-- HP halved as the engine rounds it (down, at least 1).
function Arcade.halfHp(mon)
  local max = mon.maxHp or (mon.stats and mon.stats.hp) or mon.hp or 1
  return math.max(1, math.floor(max / 2))
end

-- The panel on the built copies: `sides` = { player = mons, foe = mons }.
-- `ctx` = { typesOf(mon) -> { t1, t2 }, random(n) -> 0..n-1 }.  Returns
-- how many Pokemon it touched (a Pokemon immune to a status, or holding an
-- item already for the berry, is skipped).
function Arcade.applyMons(panel, sides, ctx)
  local def = panel and panel.def
  if not (def and def.mons) then return 0 end
  ctx = ctx or {}
  local n = 0
  for _, side in ipairs({ "player", "foe" }) do
    if Arcade.hits(panel, side) then
      for _, mon in ipairs(sides[side] or {}) do
        if alive(mon) then
          if def.mons == "halfHp" then
            mon.hp = Arcade.halfHp(mon)
            n = n + 1
          elseif def.mons == "status" then
            local types = ctx.typesOf and ctx.typesOf(mon) or {}
            if not immune(def.status, types) then
              mon.status = def.status
              mon.toxicCounter = nil
              mon.statusTurns = def.status == "sleep"
                and (ctx.random and (ctx.random(Arcade.SLEEP_TURNS) + 1) or Arcade.SLEEP_TURNS) or nil
              n = n + 1
            end
          elseif def.mons == "berry" then
            if mon.item == nil or mon.item == 0 or mon.item == "NO_ITEM" then
              mon.item = Arcade.BERRY
              n = n + 1
            end
          end
        end
      end
    end
  end
  return n
end

-- SWAP: the player fights with the foe's team and the foe with the
-- player's copies.  Returns the two lists in their new places.
function Arcade.swap(panel, mine, foes)
  if panel and panel.def.swap then return foes, mine end
  return mine, foes
end

-- What the battle's field gets as it opens: { weather } or { stages = {
-- side = { stat = 1 } } }, or nil.
function Arcade.field(panel)
  local def = panel and panel.def
  if not def then return nil end
  if def.weather then return { weather = def.weather } end
  if def.stage then
    local side = panel.who == "foe" and "enemy" or "player"
    return { stages = { [side] = { [def.stage] = 1 } } }
  end
  return nil
end

-- BP UP and BP DOWN on the challenge's points so far (never below 0).
-- Returns the change made.
function Arcade.applyPoints(panel, active)
  local d = panel and panel.def.bp
  if not (d and active) then return 0 end
  local before = active.points or 0
  active.points = math.max(0, before + d)
  return active.points - before
end

-- ------------------------------------------------------------ the boards

-- Five boards, by the streak at the challenge's start: 0-6, 7-13, 14-20,
-- 21-41, 42 and up.  The first holds nine panels that help the player (or
-- hit the foe), three that hurt it and four neutral ones; they turn
-- against the player as the bands rise.  HAIL only where the game has hail
-- (Gleaming Moveset); otherwise its panel is SUN.
Arcade.BANDS = { 0, 7, 14, 21, 42 }
Arcade.BOARDS = {
  { "HP_DOWN:foe", "POISON:foe", "PARALYZE:foe", "SLEEP:foe", "LEVEL_DOWN:foe", "ATK_UP:player", "SPEED_UP:player",
    "BERRY:player", "BP_UP", "BURN:player", "DEF_UP:foe", "LEVEL_UP:foe", "NOTHING", "NOTHING", "SUN", "RAIN" },
  { "HP_DOWN:foe", "POISON:foe", "BURN:foe", "SLEEP:foe", "LEVEL_DOWN:foe", "DEF_UP:player", "BERRY:player", "BP_UP",
    "PARALYZE:player", "HP_DOWN:player", "ATK_UP:foe", "BP_DOWN", "NOTHING", "SAND", "HAIL", "SWAP" },
  { "POISON:foe", "PARALYZE:foe", "LEVEL_DOWN:foe", "SPEED_UP:player", "BERRY:player", "BP_UP", "POISON:player",
    "SLEEP:player", "LEVEL_UP:foe", "SPEED_UP:foe", "BERRY:foe", "BP_DOWN", "SUN", "RAIN", "SWAP", "BURN:both" },
  { "HP_DOWN:foe", "SLEEP:foe", "ATK_UP:player", "LEVEL_UP:player", "HP_DOWN:player", "BURN:player",
    "PARALYZE:player", "LEVEL_DOWN:player", "ATK_UP:foe", "DEF_UP:foe", "BERRY:foe", "BP_DOWN", "SAND", "HAIL",
    "SWAP", "POISON:both" },
  { "PARALYZE:foe", "DEF_UP:player", "BERRY:player", "HP_DOWN:player", "POISON:player", "BURN:player",
    "SLEEP:player", "LEVEL_DOWN:player", "ATK_UP:foe", "SPEED_UP:foe", "LEVEL_UP:foe", "BP_DOWN", "SWAP", "HAIL",
    "SLEEP:both", "HP_DOWN:both" },
}

function Arcade.band(streak)
  local band = 1
  for i, from in ipairs(Arcade.BANDS) do if (streak or 0) >= from then band = i end end
  return band
end

-- The board of a challenge begun on `streak`, a copy.
function Arcade.board(streak, hasHail)
  local out = {}
  for i, id in ipairs(Arcade.BOARDS[Arcade.band(streak)]) do
    out[i] = (id == "HAIL" and not hasHail) and "SUN" or id
  end
  return out
end

-- How a panel leans: "good" (helps the player or hits the foe), "bad" or
-- "neutral" (both sides, the weather, SWAP, NOTHING).
function Arcade.lean(panel)
  local def = panel and panel.def
  if not def or panel.who == "both" then return "neutral" end
  if def.bp then return def.bp > 0 and "good" or "bad" end
  local helps = def.stage or def.mons == "berry" or def.level == Arcade.LEVEL_UP
  if panel.who == "player" then return helps and "good" or "bad" end
  return helps and "bad" or "good"
end

-- The roulette's step time in frames, by the challenge's number (1-based):
-- 24, 18, 12, 8 and 5 from the fifth on.
Arcade.SPEEDS = { 24, 18, 12, 8, 5 }
function Arcade.speed(challenge)
  return Arcade.SPEEDS[math.max(1, math.min(#Arcade.SPEEDS, challenge or 1))]
end

function Arcade.challengeOf(streak)
  return math.floor((streak or 0) / Arcade.BATTLES) + 1
end

-- The board in a shuffled order (`random(n)` -> 0..n-1).
function Arcade.shuffle(board, random)
  local out = {}
  for i, id in ipairs(board) do out[i] = id end
  for i = #out, 2, -1 do
    local j = random(i) + 1
    out[i], out[j] = out[j], out[i]
  end
  return out
end

-- ------------------------------------------------------------ the state

function Arcade.state(s)
  s = type(s) == "table" and s or {}
  s.streak = tonumber(s.streak) or 0
  s.record = tonumber(s.record) or 0
  s.challenges = tonumber(s.challenges) or 0
  s.wins = tonumber(s.wins) or 0
  return s
end

-- A challenge begun: `owners` the three entered Pokemon (Hall.ownerOf), to
-- find them in the party again.  `where` as the Hall's.
function Arcade.start(s, slots, owners)
  s.active = {
    battle = 0, points = 0, trainers = {}, last = {}, slots = slots, owners = owners,
    streak = s.streak, where = "room",
  }
  s.challenges = math.min(Arcade.MAX_STREAK, s.challenges + 1)
  return s.active
end

-- A win: the battle's points (by the streak the challenge began on), the
-- streak and its record.  Returns the points and true when it is won.
function Arcade.win(s)
  local a = s.active
  local points = Arcade.points(a and a.streak or s.streak, a and a.battle or 0)
  s.streak = math.min(Arcade.MAX_STREAK, s.streak + 1)
  if s.streak > s.record then s.record = s.streak end
  s.wins = math.min(Arcade.MAX_STREAK, s.wins + 1)
  if a then
    a.battle = a.battle + 1
    a.points = a.points + points
  end
  return points, a ~= nil and a.battle >= Arcade.BATTLES
end

-- The challenge over ("won", "lost", "void"), as the Hall's.
function Arcade.finish(s, how)
  local a = s.active
  local points = (how ~= "void" and a and a.points) or 0
  if how ~= "won" then s.streak = 0 end
  s.active = nil
  s.lastPoints = points
  return points
end

return Arcade
