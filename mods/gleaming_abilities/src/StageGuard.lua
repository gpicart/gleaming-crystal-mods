-- Wave 2 (docs/dev/abilities-plan.md, pull request 5): stat stages.
--
--   Clear Body     a foe cannot lower any of its stats.
--   Hyper Cutter   ... its Attack.
--   Big Pecks      ... its Defense.
--   Keen Eye,
--   Illuminate     ... its accuracy (Illuminate as in the newest games;
--                  Keen Eye's "ignores evasion" half is wave 1's).
--   Defiant        when a foe lowers one of its stats, its Attack rises two
--                  stages.
--   Competitive    ... its Special Attack rises two stages.
--
-- Only a foe's drops: a Pokemon's own (Close Combat, Superpower) pass.
-- A status move aimed at it (Growl, Screech, Intimidate) says so after the
-- ability's line; an added effect (Aurora Beam's Attack drop) just does not
-- happen.  Both read Battle:changeStageAgainstMist, the path every drop a
-- foe aims goes through (moves, Intimidate, Gleaming Moveset's moves); Mist
-- and a Substitute keep their own say first.
local StageGuard = {}

StageGuard.TEXT = {
  GleamingAbilityStatsKeptText = "Its stats were\nnot lowered!{PROMPT}",
  GleamingAbilityStatKeptText = "Its {STRBUF} was\nnot lowered!{PROMPT}",
}

StageGuard.WORKS = { "CLEAR_BODY", "HYPER_CUTTER", "BIG_PECKS", "KEEN_EYE", "ILLUMINATE", "DEFIANT", "COMPETITIVE" }

StageGuard.KEEPS = {
  CLEAR_BODY = true,
  HYPER_CUTTER = { attack = true },
  BIG_PECKS = { defense = true },
  KEEN_EYE = { accuracy = true },
  ILLUMINATE = { accuracy = true },
}
StageGuard.RISE = { DEFIANT = "attack", COMPETITIVE = "specialAttack" }

local function alive(mon) return type(mon) == "table" and (mon.hp or 0) > 0 end

-- The ability that keeps `stat` of `target` from dropping, or nil.
function StageGuard.keeps(ctx, b, target, stat)
  local id = ctx.abilityOf(b, target)
  local keeps = id and StageGuard.KEEPS[id]
  if keeps == true or (keeps and keeps[stat]) then return id end
  return nil
end

-- Whether the refusal is spoken: a status move aimed at the target, or no
-- move at all (an ability like Intimidate).
local function spoken(ctx, b, target)
  local top = ctx.current(b)
  if not top then return true end
  return top.def ~= nil and (top.def.power or 0) == 0 and top.defender == target
end

function StageGuard.install(ctx, Patch, Battle)
  Patch.wrap(Battle, "changeStageAgainstMist", "gleaming_abilities.stages",
    function(original, self, attacker, target, stat, stages)
      if not (ctx.on() and ctx.isBattle(self)) or target == attacker or (stages or 0) >= 0
          or not alive(target) then
        return original(self, attacker, target, stat, stages)
      end
      local state = self:volatile(target)
      local id = not state.mist and not self:statDropBlocked(target) and StageGuard.keeps(ctx, self, target, stat)
      if id then
        if spoken(ctx, self, target) then
          ctx.say(self, target, id)
          if id == "CLEAR_BODY" then
            self:emit({ kind = "message", text = self:romText("GleamingAbilityStatsKeptText", target) })
          else
            self:emit({ kind = "message", text = self:romText("GleamingAbilityStatKeptText", target, nil,
              self:statName(stat)) })
          end
        end
        return false
      end
      local done = original(self, attacker, target, stat, stages)
      if done and alive(target) then
        local mine = ctx.abilityOf(self, target)
        local rise = mine and StageGuard.RISE[mine]
        if rise then
          ctx.say(self, target, mine)
          self:changeStage(target, rise, 2)
        end
      end
      return done
    end)
end

return StageGuard
