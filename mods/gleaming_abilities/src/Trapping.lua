-- Wave 2 (docs/dev/abilities-plan.md, pull request 5): trapping and
-- running.
--
--   Shadow Tag    the foe cannot switch out or run (unless it has Shadow
--                 Tag too).
--   Arena Trap    ... a foe on the ground (not Flying, not Levitate).
--   Magnet Pull   ... a Steel foe.
--   Run Away      always gets away from a wild Pokemon, even from Mean
--                 Look, Wrap and the three above.
--
-- A Ghost is never trapped by an ability, as in the newest games.  A trapped
-- Pokemon can still leave by Baton Pass, U-turn or a foe's Roar; a trainer
-- whose Pokemon is trapped does not switch it out; a wild Pokemon held by
-- one does not flee.  Battles that already cannot be run from stay so.
-- Silent, as in the games: the switch and run menus say what Crystal says
-- under Mean Look.
local Trapping = {}

Trapping.WORKS = { "SHADOW_TAG", "ARENA_TRAP", "MAGNET_PULL", "RUN_AWAY" }

local function alive(mon) return type(mon) == "table" and (mon.hp or 0) > 0 end

local function hasType(b, mon, t)
  for _, x in ipairs(b:battlerTypes(mon) or {}) do if x == t then return true end end
  return false
end

-- The ability of `holder` that keeps `foe` on the field, or nil.
function Trapping.traps(ctx, b, holder, foe)
  if not (alive(holder) and alive(foe)) then return nil end
  local id = ctx.abilityOf(b, holder)
  if id ~= "SHADOW_TAG" and id ~= "ARENA_TRAP" and id ~= "MAGNET_PULL" then return nil end
  if hasType(b, foe, "GHOST") then return nil end
  local theirs = ctx.abilityOf(b, foe)
  if id == "SHADOW_TAG" then return theirs ~= "SHADOW_TAG" and id or nil end
  if id == "ARENA_TRAP" then
    if hasType(b, foe, "FLYING") or theirs == "LEVITATE" then return nil end
    return id
  end
  return hasType(b, foe, "STEEL") and id or nil
end

function Trapping.install(ctx, Patch, Battle, hooks)
  Patch.wrap(Battle, "switchLocked", "gleaming_abilities.trapping", function(original, self, ...)
    if original(self, ...) then return true end
    if ctx.on() and ctx.isBattle(self) and Trapping.traps(ctx, self, self.enemy, self.player) then
      return true
    end
    return false
  end)

  Patch.wrap(Battle, "tryRun", "gleaming_abilities.trapping", function(original, self, ...)
    if ctx.on() and ctx.isBattle(self) and self.wild and not self.trainer
        and not self:noEscapeBattleType() then
      if ctx.abilityOf(self, self.player) == "RUN_AWAY" and alive(self.player) then
        self.runRefused = nil
        self.runAttempts = (self.runAttempts or 0) + 1
        self:emit({ kind = "run", text = self:romText("BattleText_GotAwaySafely") })
        self:endBattle("run")
        return true
      end
      if Trapping.traps(ctx, self, self.enemy, self.player) then
        self.runRefused = true
        self:emit({ kind = "message", text = self:romText("BattleText_CantEscape") })
        return false
      end
    end
    return original(self, ...)
  end)

  Patch.wrap(Battle, "tryEnemyFlee", "gleaming_abilities.trapping", function(original, self, ...)
    if ctx.on() and ctx.isBattle(self) and self.wild
        and Trapping.traps(ctx, self, self.player, self.enemy) then
      return false
    end
    return original(self, ...)
  end)

  -- A trainer's own choice to switch (Crystal's AI, Gleaming AI): refused
  -- while its Pokemon is held.  Roar, Baton Pass and U-turn do not go
  -- through this choice.
  Patch.wrap(Battle, "switchEnemy", "gleaming_abilities.trapping", function(original, self, ...)
    if rawget(self, "gleamingHeld") then return false end
    return original(self, ...)
  end)
  hooks:wrap("battle.enemy_switch_or_item", function(next, battle, ...)
    if ctx.on() and ctx.isBattle(battle) and Trapping.traps(ctx, battle, battle.player, battle.enemy) then
      battle.gleamingHeld = true
      local ok, res = pcall(next, battle, ...)
      battle.gleamingHeld = nil
      if not ok then error(res, 0) end
      if type(res) == "table" and res.kind == "switch" then return false end
      return res
    end
    return next(battle, ...)
  end, 900)
end

return Trapping
