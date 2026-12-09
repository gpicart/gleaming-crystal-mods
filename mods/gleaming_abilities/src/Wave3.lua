-- What the third wave's rules share (docs/dev/abilities-plan.md, pull
-- request 6): the lines they add to Crystal's text, and small helpers.
--
-- Every rule reads a battler's ability through the mod's active()
-- (`abilityOf(battle, mon)`), never the species table, so Trace, Mold
-- Breaker and Neutralizing Gas reach them.
local Wave3 = {}

Wave3.TEXT = {
  GleamingTracedText = "{USER}\ntraced the foe's\v{STRBUF}!{PROMPT}",
  GleamingFriskText = "{TARGET}\nis holding\v{STRBUF}!{PROMPT}",
  GleamingShudderText = "{USER}\nshuddered!{PROMPT}",
  GleamingForewarnText = "It was alerted to\n{TARGET}'s\v{STRBUF}!{PROMPT}",
  GleamingStatusHealedText = "{USER}'s\nstatus was healed!{PROMPT}",
  GleamingHurtText = "{USER}\nwas hurt!{PROMPT}",
  GleamingFellInLoveText = "{USER}\nfell in love!{PROMPT}",
}

function Wave3.register(romText)
  for label, line in pairs(Wave3.TEXT) do romText:register(label, line) end
end

function Wave3.alive(mon) return type(mon) == "table" and (mon.hp or 0) > 0 end

function Wave3.maxHp(mon)
  return mon.maxHp or (mon.stats and mon.stats.hp) or 1
end

function Wave3.foeOf(b, mon) return mon == b.player and b.enemy or b.player end

function Wave3.hasType(b, mon, kind)
  for _, t in ipairs(b:battlerTypes(mon) or {}) do
    if t == kind then return true end
  end
  return false
end

-- 0 .. n-1 from the battle's own dice.
function Wave3.roll(b, n) return b:roller()(n) end

-- The weather as the abilities see it: none while a battler has Cloud Nine
-- (its rule is wave 4's; reading its name here costs nothing).
function Wave3.weather(b, abilityOf)
  local w = b.weather
  if not w then return nil end
  for _, mon in ipairs({ b.player, b.enemy }) do
    if Wave3.alive(mon) and abilityOf(b, mon) == "CLOUD_NINE" then return nil end
  end
  return w
end

-- The two battlers, the faster first (a tie: the player's).
function Wave3.bySpeed(b)
  local first, second = b.player, b.enemy
  if type(b.effectiveSpeed) == "function" and Wave3.alive(first) and Wave3.alive(second) then
    local ok1, s1 = pcall(b.effectiveSpeed, b, first)
    local ok2, s2 = pcall(b.effectiveSpeed, b, second)
    if ok1 and ok2 and (s2 or 0) > (s1 or 0) then first, second = second, first end
  end
  return first, second
end

-- HP lost to an ability (Aftermath, Solar Power, Dry Skin in the sun), with
-- Crystal's bar and the line.  Magic Guard (wave 4) takes none.
function Wave3.hurt(b, mon, amount, abilityOf)
  if not Wave3.alive(mon) or abilityOf(b, mon) == "MAGIC_GUARD" then return 0 end
  amount = math.min(mon.hp, math.max(1, math.floor(amount)))
  mon.hp = mon.hp - amount
  b:emit({ kind = "damage", side = b:sideOf(mon), amount = amount, hp = mon.hp, anim = false })
  b:emit({ kind = "message", text = b:romText("GleamingHurtText", mon, mon) })
  return amount
end

-- A stage up or down on the holder itself, only when it can move (an
-- ability at +6 says nothing, as in the games).  Announces first.
function Wave3.selfStage(b, mon, stat, stages, say)
  local side = b.stages and b.stages[b:sideOf(mon)]
  local now = side and side[stat] or 0
  if (stages > 0 and now >= 6) or (stages < 0 and now <= -6) then return false end
  if say then say() end
  return b:changeStage(mon, stat, stages)
end

-- Its major status healed, with the line.
function Wave3.cure(b, mon)
  mon.status, mon.statusTurns, mon.toxicCounter = nil, nil, nil
  b:emit({ kind = "status", side = b:sideOf(mon), status = nil,
    text = b:romText("GleamingStatusHealedText", mon, mon) })
end

return Wave3
