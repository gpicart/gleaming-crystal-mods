-- The first rules (docs/dev/abilities-plan.md, pull request 2), to have
-- something to show:
--
--   Intimidate   on entering battle (both leads, the faster first) and on
--                every switch-in: the foe's Attack drops one stage through
--                Crystal's own stat rules (Mist stops it).  A foe behind a
--                Substitute is not reached; Inner Focus, Own Tempo,
--                Oblivious and Scrappy keep their Attack, as in the newest
--                games.
--   Overgrow, Blaze, Torrent, Swarm
--                at a third of its HP or less, its Grass, Fire, Water or Bug
--                moves hit half again as hard.  Silent, as in the games.
--
-- The opening: the engine raises battle.started from Battle.new, before the
-- screen has queued the send-outs; the screen raises its own after them.
-- The lines queued at the first are moved behind the send-outs at the
-- second, so "Enemy GYARADOS's Intimidate!" comes after "Go! CYNDAQUIL!".
local FirstRules = {}

FirstRules.PINCH = { OVERGROW = "GRASS", BLAZE = "FIRE", TORRENT = "WATER", SWARM = "BUG" }
FirstRules.NO_INTIMIDATE = { INNER_FOCUS = true, OWN_TEMPO = true, OBLIVIOUS = true, SCRAPPY = true }
FirstRules.WORKS = { "INTIMIDATE", "OVERGROW", "BLAZE", "TORRENT", "SWARM" }

local function alive(mon) return type(mon) == "table" and (mon.hp or 0) > 0 end

-- An engine battle (Gen 2's Battle), not the screen or a link stub.
function FirstRules.isBattle(b)
  return type(b) == "table" and type(b.emit) == "function" and type(b.changeStageAgainstMist) == "function"
    and type(b.volatile) == "function" and b.player ~= nil
end

local function foeOf(b, mon) return mon == b.player and b.enemy or b.player end

-- `abilityOf(battle, mon)` -> id or nil (the mod's active()).
function FirstRules.entry(b, mon, abilityOf, Announce, nameOf)
  if not alive(mon) then return end
  local id = abilityOf(b, mon)
  if id ~= "INTIMIDATE" then return end
  local foe = foeOf(b, mon)
  if not alive(foe) then return end
  local theirs = abilityOf(b, foe)
  if theirs and FirstRules.NO_INTIMIDATE[theirs] then
    Announce.say(b, mon, id, nameOf(id))
    Announce.say(b, foe, theirs, nameOf(theirs))
    b:emit({ kind = "message", text = b:romText("GleamingAbilityAttackKeptText", foe, foe) })
    return
  end
  Announce.say(b, mon, id, nameOf(id))
  if (b:volatile(foe).substitute or 0) > 0 then
    b:emit({ kind = "message", text = b:romText("ButItFailedText", mon, foe) })
    return
  end
  local dropped = b:changeStageAgainstMist(mon, foe, "attack", -1)
  -- Rattled (wave 3): a Speed stage up after Intimidate's drop.
  if dropped and alive(foe) and abilityOf(b, foe) == "RATTLED" then
    local now = b.stages and b.stages[b:sideOf(foe)] and b.stages[b:sideOf(foe)].speed or 0
    if now < 6 then
      Announce.say(b, foe, "RATTLED", nameOf("RATTLED"))
      b:changeStage(foe, "speed", 1)
    end
  end
end

-- Both leads, the faster first (a tie: the player's).
function FirstRules.entryBoth(b, abilityOf, Announce, nameOf)
  local first, second = b.player, b.enemy
  if type(b.effectiveSpeed) == "function" and alive(first) and alive(second) then
    local ok1, s1 = pcall(b.effectiveSpeed, b, first)
    local ok2, s2 = pcall(b.effectiveSpeed, b, second)
    if ok1 and ok2 and (s2 or 0) > (s1 or 0) then first, second = second, first end
  end
  FirstRules.entry(b, first, abilityOf, Announce, nameOf)
  FirstRules.entry(b, second, abilityOf, Announce, nameOf)
end

-- The battle.damage link for the pinch abilities.
function FirstRules.damageHook(on, abilityOf)
  return function(next, c)
    local b, user, opts = c.battle, c.user, c.opts
    if on() and opts and FirstRules.isBattle(b) and type(user) == "table" then
      local wanted = FirstRules.PINCH[abilityOf(b, user) or ""]
      local kind = opts.moveType or (c.move and c.move.type)
      local maxHp = user.maxHp or (user.stats and user.stats.hp) or 0
      if wanted and kind == wanted and maxHp > 0 and (user.hp or 0) * 3 <= maxHp and (opts.power or 0) > 0 then
        opts.power = math.floor(opts.power * 3 / 2)
      end
    end
    return next(c)
  end
end

-- events: the mod's event bus; hooks: its hook chains.
function FirstRules.install(events, hooks, on, abilityOf, Announce, nameOf)
  events:on("battle.started", function(p)
    if not on() then return end
    local b = p and p.battle
    if FirstRules.isBattle(b) then
      FirstRules.entryBoth(b, abilityOf, Announce, nameOf)
    elseif type(b) == "table" and FirstRules.isBattle(b.battle) and type(b.pushAll) == "function" then
      local queued = b.battle:takeEvents()
      if #queued > 0 then b:pushAll(queued) end
    end
  end)
  events:on("battle.battler_switched", function(p)
    if not on() then return end
    local b = p and p.battle
    if not FirstRules.isBattle(b) or not p.battler then return end
    FirstRules.entry(b, p.battler, abilityOf, Announce, nameOf)
  end)
  hooks:wrap("battle.damage", FirstRules.damageHook(on, abilityOf), 300)
end

return FirstRules
