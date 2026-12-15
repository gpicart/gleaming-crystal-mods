-- The practice dummy (docs/dev/house-plan.md, decision 3; pull request 8).
--
-- A on the Sudowoodo in the basement: a list of the species the player has
-- seen (the Pokedex's order), then a battle against that species at the
-- level of the party's highest Pokemon:
--
--   * the target: DVs 15 (never shiny in Crystal: a shiny needs Defense,
--     Speed and Special 10), no stat exp, no item;
--   * it never acts: each turn ends with "The dummy stands still." and its
--     HP filled again.  A hit that would knock it out leaves it on 1 HP; the
--     line after each hit gives the damage the hit would have done and its
--     share of the target's HP ("123 damage, 45/100 of its HP");
--   * RUN always works; a ball is refused and kept ("It's only a dummy!");
--   * the battle can be lost (BATTLETYPE_CANLOSE: no white-out);
--   * nothing the game counts changes: the save is copied before the battle
--     and put back after it, every key but the clock's.
--
-- Mechanisms: the engine's World:startBattle with a wild Pokemon marked as
-- the dummy (`gleamingHouseDummy`), and wraps of Battle.takeTurn (the enemy
-- waits: the engine's own enemy-action path with an action that is not a
-- move), Battle.dealDamage (the clamp and the line), Battle.resolveFaints
-- (the end of a turn's damage), Battle.runRoll and
-- BattleState.useItemBody (the ball), each a no-op unless the enemy is the
-- dummy.
local Dummy = {}

Dummy.DV = 15
Dummy.BATTLETYPE_CANLOSE = 1
-- The save's keys a battle against the dummy may change and keeps.
Dummy.KEEP = { playTime = true, rtc = true, meta = true, clock = true, time = true }

Dummy.TEXT = {
  hello = "A practice dummy.\nTrain on it?",
  pick = "Which POKéMON\nshall it be?",
  none = "You haven't seen\nany POKéMON yet.",
  still = "The dummy stands\nstill.",
  -- Crystal's font has no % sign: the share is out of 100.
  hit = "%d damage,\n%d/100 of its HP",
  -- A move of several hits: their sum at the turn's end (Gleaming's).
  total = "In all: %d,\n%d/100 of its HP",
  ball = "It's only a\ndummy!",
  done = "The dummy is as\ngood as new.",
  noParty = "None of your\nPOKéMON can fight!",
}

-- ------------------------------------------------------------ the target

-- The seen species in the Pokedex's order (each species' index).
function Dummy.targets(save, pokemon)
  local seen = type(save) == "table" and type(save.pokedex) == "table" and save.pokedex.seen or {}
  local out = {}
  for id, yes in pairs(seen) do
    local def = pokemon and pokemon[id]
    if yes and type(def) == "table" and def.index then out[#out + 1] = id end
  end
  table.sort(out, function(a, b) return pokemon[a].index < pokemon[b].index end)
  return out
end

-- The party's highest level (eggs left out), nil with no Pokemon.
function Dummy.level(party)
  local best
  for _, mon in ipairs(party or {}) do
    if type(mon) == "table" and not mon.isEgg and mon.level then
      best = math.max(best or 0, mon.level)
    end
  end
  return best
end

function Dummy.dvs()
  return { attack = Dummy.DV, defense = Dummy.DV, speed = Dummy.DV, special = Dummy.DV }
end

-- The line after a hit: the damage it would have done, uncapped, and its
-- share of the target's full HP, rounded down.
function Dummy.line(damage, maxHp, total)
  damage = math.max(0, math.floor(damage or 0))
  local share = (maxHp and maxHp > 0) and math.floor(damage * 100 / maxHp) or 0
  return (total and Dummy.TEXT.total or Dummy.TEXT.hit):format(damage, share)
end

-- Whether a battle (the engine's Battle) is the dummy's.
function Dummy.is(battle)
  return type(battle) == "table" and type(battle.enemy) == "table" and battle.enemy.gleamingHouseDummy == true
end

-- ------------------------------------------------------------ the save

local function deep(v, seen)
  if type(v) ~= "table" then return v end
  seen = seen or {}
  if seen[v] then return seen[v] end
  local out = {}
  seen[v] = out
  for k, x in pairs(v) do out[deep(k, seen)] = deep(x, seen) end
  return setmetatable(out, getmetatable(v))
end
Dummy.deep = deep

-- A copy of `save` to put back after the battle.
function Dummy.snapshot(save)
  local out = {}
  for k, v in pairs(save or {}) do
    if not Dummy.KEEP[k] then out[k] = deep(v) end
  end
  return out
end

-- Puts `snap` back into `save`, in place: a table the game holds (the
-- party, the bag) keeps its identity and gets its old contents back.
local function refill(target, source)
  for k in pairs(target) do if source[k] == nil then target[k] = nil end end
  for k, v in pairs(source) do
    if type(v) == "table" and type(target[k]) == "table" and getmetatable(target[k]) == getmetatable(v) then
      refill(target[k], v)
    else
      target[k] = v
    end
  end
end
function Dummy.restore(save, snap)
  if type(save) ~= "table" or type(snap) ~= "table" then return end
  for k in pairs(save) do
    if not Dummy.KEEP[k] and snap[k] == nil then save[k] = nil end
  end
  for k, v in pairs(snap) do
    if type(v) == "table" and type(save[k]) == "table" then refill(save[k], v) else save[k] = v end
  end
end

-- ------------------------------------------------------------ the battle

-- What the last battles showed, for the drivers: lines of damage, turns
-- it stood still.
Dummy.state = { hits = 0, stills = 0 }

-- The wraps on the engine's battle.  `Patch`: the mod's; `Battle` and
-- `BattleState`: the engine's modules.
function Dummy.install(Patch, Battle, BattleState)
  local TAG = "gleaming_house.dummy"
  -- The enemy waits: the engine's own path for an enemy action that is not
  -- a move (enemyActed), then the line and the HP filled again.
  Patch.wrap(Battle, "takeTurn", TAG, function(original, self, action, ...)
    if not Dummy.is(self) then return original(self, action, ...) end
    Dummy.state.turnHits, Dummy.state.turnDamage = 0, 0
    local events = self:takeLinkTurn(action, { kind = "wait" })
    if not self.over and type(events) == "table" then
      local enemy = self.enemy
      if Dummy.state.turnHits > 1 then
        local maxHp = enemy.maxHp or (enemy.stats and enemy.stats.hp) or enemy.hp
        local text = Dummy.line(Dummy.state.turnDamage, maxHp, true)
        events[#events + 1] = { kind = "message", text = text }
        Dummy.state.lastTotal = Dummy.state.turnDamage
      end
      events[#events + 1] = { kind = "message", text = Dummy.TEXT.still }
      Dummy.state.stills = Dummy.state.stills + 1
      local maxHp = enemy.maxHp or (enemy.stats and enemy.stats.hp) or enemy.hp
      if (enemy.hp or 0) < maxHp then
        local healed = maxHp - (enemy.hp or 0)
        enemy.hp = maxHp
        events[#events + 1] = { kind = "heal", side = "enemy", amount = healed, hp = enemy.hp }
      end
    end
    return events
  end)
  -- A hit never knocks it out; the line says what it would have done.
  Patch.wrap(Battle, "dealDamage", TAG, function(original, self, attacker, defender, damage, opts, ...)
    if not (Dummy.is(self) and defender == self.enemy) then
      return original(self, attacker, defender, damage, opts, ...)
    end
    local raw = math.max(0, math.floor(damage or 0))
    local hp = defender.hp or 0
    local dealt = original(self, attacker, defender, math.min(raw, math.max(0, hp - 1)), opts, ...)
    if raw > 0 then
      local maxHp = defender.maxHp or (defender.stats and defender.stats.hp) or hp
      self:emit({ kind = "message", text = Dummy.line(raw, maxHp) })
      Dummy.state.hits = Dummy.state.hits + 1
      Dummy.state.last = raw
      Dummy.state.turnHits = (Dummy.state.turnHits or 0) + 1
      Dummy.state.turnDamage = (Dummy.state.turnDamage or 0) + raw
    end
    return dealt
  end)
  -- What no hit does, the end of a turn does not either: burn, poison,
  -- the weather or Leech Seed leave it on 1 HP before the faints are read.
  Patch.wrap(Battle, "resolveFaints", TAG, function(original, self, ...)
    if Dummy.is(self) and (self.enemy.hp or 0) <= 0 then self.enemy.hp = 1 end
    return original(self, ...)
  end)
  Patch.wrap(Battle, "runRoll", TAG, function(original, self, ...)
    if Dummy.is(self) then return true end
    return original(self, ...)
  end)
  if BattleState and type(BattleState.useItemBody) == "function" then
    Patch.wrap(BattleState, "useItemBody", TAG, function(original, self, itemId, ...)
      local data = self.game and self.game.data or {}
      local def = data.items and data.items[itemId]
      if Dummy.is(self.battle) and def and def.pocket == "BALL" then
        self.message = Dummy.TEXT.ball:gsub("\n", " ")
        self.messageTimer = 90
        self.phase = "resolving"
        return
      end
      return original(self, itemId, ...)
    end)
  end
end

return Dummy
