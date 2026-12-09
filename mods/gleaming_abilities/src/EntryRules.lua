-- Wave 3 (docs/dev/abilities-plan.md, pull request 6): abilities on
-- entering battle and on leaving it.
--
--   Drizzle, Drought, Sand Stream
--                rain, harsh sunlight or a sandstorm for five turns, with
--                Crystal's own line; nothing when that weather is already up.
--   Trace        copies the foe's ability for this battle (not Trace,
--                Imposter or Neutralizing Gas), then that ability's entry.
--   Download     Attack up if the foe's Defense is lower than its Sp. Def,
--                else Sp. Atk up.
--   Frisk        tells the foe's held item.
--   Anticipation shudders when the foe knows a move that is super effective
--                on it, or a one-hit KO move.
--   Forewarn     names the foe's strongest move (one-hit KO 150, Counter and
--                Mirror Coat 120, a move of varying power 80).
--   Natural Cure its status heals when it switches out, and when the battle
--                ends.  Silent, as in the games.
--   Regenerator  a third of its HP back when it switches out.  Silent.
--
-- Both leads, the faster first, after Intimidate's lines (src/FirstRules.lua,
-- which also moves the opening lines behind the send-outs).
local Wave3 = require(((...):gsub("EntryRules$", "Wave3")))

local EntryRules = {}

EntryRules.WEATHER = { DRIZZLE = "rain", DROUGHT = "sun", SAND_STREAM = "sandstorm" }
EntryRules.NO_TRACE = { TRACE = true, IMPOSTER = true, NEUTRALIZING_GAS = true }
EntryRules.WORKS = { "DRIZZLE", "DROUGHT", "SAND_STREAM", "TRACE", "DOWNLOAD", "FRISK",
  "ANTICIPATION", "FOREWARN", "NATURAL_CURE", "REGENERATOR" }

-- Power Forewarn reads, by the games' rule.
function EntryRules.forewarnPower(def)
  if not def then return 0 end
  if def.effect == "EFFECT_OHKO" then return 150 end
  if def.effect == "EFFECT_COUNTER" or def.effect == "EFFECT_MIRROR_COAT" then return 120 end
  local p = def.power or 0
  if p == 1 then return 80 end
  return p
end

local function isStatus(def) return not def or (def.power or 0) == 0 end

-- One ability's entry, by id: fn(b, mon, foe, ctx, depth).
EntryRules.ON_ENTRY = {}
local E = EntryRules.ON_ENTRY

for id, weather in pairs(EntryRules.WEATHER) do
  E[id] = function(b, mon, _, ctx)
    if b.weather == weather then return end
    ctx.say(b, mon, id)
    b.weather = weather
    b.weatherTurns = ctx.Effects.WEATHER_TURNS
    b:emit({ kind = "weather", weather = weather,
      text = ctx.Effects.weatherText(b.data, "start", weather) })
  end
end

E.TRACE = function(b, mon, foe, ctx, depth)
  if (depth or 0) > 0 or not foe then return end
  local theirs = ctx.abilityOf(b, foe)
  if not theirs or EntryRules.NO_TRACE[theirs] then return end
  ctx.say(b, mon, "TRACE")
  b:volatile(mon).gleamingAbility = theirs
  b:emit({ kind = "message", text = b:romText("GleamingTracedText", mon, foe, ctx.nameOf(theirs)) })
  if ctx.entryFirst then ctx.entryFirst(b, mon) end
  EntryRules.entry(b, mon, ctx, (depth or 0) + 1)
end

E.DOWNLOAD = function(b, mon, foe, ctx)
  if not foe then return end
  local s = foe.stats or {}
  local stat = (s.defense or 0) < (s.specialDefense or 0) and "attack" or "specialAttack"
  Wave3.selfStage(b, mon, stat, 1, function() ctx.say(b, mon, "DOWNLOAD") end)
end

E.FRISK = function(b, mon, foe, ctx)
  if not foe or not foe.item then return end
  local def = b:itemDef(foe.item)
  ctx.say(b, mon, "FRISK")
  b:emit({ kind = "message", text = b:romText("GleamingFriskText", mon, foe, (def and def.name) or foe.item) })
end

-- Whether a move of the foe's makes Anticipation shudder.
function EntryRules.dangerous(b, mon, def, Damage)
  if isStatus(def) then return false end
  if def.effect == "EFFECT_OHKO" then return true end
  local x = Damage.typeMultiplier(def.type, b:battlerTypes(mon), b:matchupsAgainst(mon))
  return (x or 0) > 10
end

E.ANTICIPATION = function(b, mon, foe, ctx)
  if not foe then return end
  for _, m in ipairs(foe.moves or {}) do
    local def = m and m.id and b:moveDef(m.id)
    if def and EntryRules.dangerous(b, mon, def, ctx.Damage) then
      ctx.say(b, mon, "ANTICIPATION")
      b:emit({ kind = "message", text = b:romText("GleamingShudderText", mon, mon) })
      return
    end
  end
end

-- The foe's strongest move by Forewarn's reading, ties at random.
function EntryRules.strongest(b, foe)
  local best, power, ties = nil, 0, 0
  for _, m in ipairs(foe.moves or {}) do
    local def = m and m.id and b:moveDef(m.id)
    local p = EntryRules.forewarnPower(def)
    if p > power then
      best, power, ties = def, p, 0
    elseif p > 0 and p == power then
      ties = ties + 1
      if Wave3.roll(b, ties + 1) == 0 then best = def end
    end
  end
  return best
end

E.FOREWARN = function(b, mon, foe, ctx)
  local best = foe and EntryRules.strongest(b, foe)
  if not best then return end
  ctx.say(b, mon, "FOREWARN")
  b:emit({ kind = "message", text = b:romText("GleamingForewarnText", mon, foe, best.name or best.id) })
end

-- ctx: { abilityOf, nameOf, say(b, mon, id), entryFirst(b, mon) (Intimidate),
-- Effects, Damage }
function EntryRules.entry(b, mon, ctx, depth)
  if not Wave3.alive(mon) then return end
  local id = ctx.abilityOf(b, mon)
  local fn = id and E[id]
  if not fn then return end
  local foe = Wave3.foeOf(b, mon)
  if not Wave3.alive(foe) then foe = nil end
  fn(b, mon, foe, ctx, depth)
end

function EntryRules.entryBoth(b, ctx)
  local first, second = Wave3.bySpeed(b)
  EntryRules.entry(b, first, ctx)
  EntryRules.entry(b, second, ctx)
end

-- The Pokemon walking out (its volatile already cleared by the engine, so
-- this is its own ability, or another mod's answer for it).
function EntryRules.leaving(b, mon, abilityOf)
  if not Wave3.alive(mon) then return end
  local id = abilityOf(b, mon)
  if id == "NATURAL_CURE" and mon.status then
    mon.status, mon.statusTurns, mon.toxicCounter = nil, nil, nil
  elseif id == "REGENERATOR" then
    local max = Wave3.maxHp(mon)
    mon.hp = math.min(max, mon.hp + math.floor(max / 3))
  end
end

-- The battle's end: Natural Cure heals the player's battler.
function EntryRules.ended(b, abilityOf)
  for _, mon in ipairs({ b.player, b.enemy }) do
    if Wave3.alive(mon) and mon.status and abilityOf(b, mon) == "NATURAL_CURE" then
      mon.status, mon.statusTurns, mon.toxicCounter = nil, nil, nil
    end
  end
end

-- events: the mod's bus.  The opening runs from the engine's battle.started
-- (Battle.new); FirstRules' listener (priority 0, before these at -10: the
-- bus sorts by priority only) runs Intimidate.
function EntryRules.install(events, on, isBattle, ctx)
  events:on("battle.started", function(p)
    if not on() then return end
    local b = p and p.battle
    if isBattle(b) then EntryRules.entryBoth(b, ctx) end
  end, -10)
  events:on("battle.battler_switched", function(p)
    if not on() then return end
    local b = p and p.battle
    if not isBattle(b) or not p.battler then return end
    if p.previous and p.previous ~= p.battler then EntryRules.leaving(b, p.previous, ctx.abilityOf) end
    EntryRules.entry(b, p.battler, ctx)
  end, -10)
  events:on("battle.ended", function(p)
    if not on() then return end
    local b = p and p.battle
    if isBattle(b) then EntryRules.ended(b, ctx.abilityOf) end
  end)
end

return EntryRules
