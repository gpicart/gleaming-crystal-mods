-- Wave 4: the hard ones and what was left (docs/dev/abilities-plan.md, pull
-- request 7).  Every rule reads abilities through the mod's `active`, so
-- Mold Breaker, Neutralizing Gas (src/Wave4Core.lua) and ABILITIES OFF
-- reach them all.
--
-- On entering (both leads, the faster first; then every switch-in):
--   Mold Breaker, Pressure  their line.
--   Unnerve           its line; the foe's Berries are not eaten while it
--                     stands there.
--   Neutralizing Gas  its line; every other ability does nothing until the
--                     holder leaves ("The neutralizing gas wore off!").  The
--                     other side's entry abilities do not run again then.
--   Cloud Nine        its line; weather does nothing while it stands there.
--   Imposter          transforms into the foe (Crystal's own Transform),
--                     unless the foe is behind a Substitute, out of reach or
--                     transformed.  A transformed Pokemon takes the foe's
--                     ability too, the move Transform's included.
-- During a move:
--   Magic Bounce      a status move aimed at it goes back to the user.
--   Magic Guard       no recoil, crash, poison, burn, Leech Seed, Curse,
--                     Nightmare, trap, Spikes or sandstorm damage.
--   Unaware           ignores the foe's stat stages (Attack, Defense, Sp.
--                     Atk, Sp. Def, accuracy, evasion) in its own sums.
--   Contrary          every stat change on it goes the other way.
--   Sheer Force       moves with an added effect hit 30% harder and lose it.
--   Skill Link        2-5 hit moves hit five times; Triple Kick three.
--   Infiltrator       its moves go through Reflect, Light Screen,
--                     Safeguard, Mist and Substitute.
--   Pressure          a foe's move aimed at it spends one more PP.
--   Stench            a damaging move with no flinch of its own flinches
--                     one time in ten.
--   Liquid Ooze       Absorb's family, Dream Eater and Leech Seed hurt the
--                     drainer instead of healing it.
--   Sticky Hold       Thief and Pickpocket cannot take its item.
-- After a hit:
--   Pickpocket        a contact move takes the attacker's item, if it holds
--                     none (an item a foe takes from the player's Pokemon
--                     comes back after the battle).
--   Anger Point       a critical hit maxes its Attack.
--   Cursed Body       three times in ten, the move that hit it is disabled
--                     for four turns.
--   Moxie             knocking a foe out raises its Attack.
-- Other times:
--   Steadfast         flinching raises its Speed.
--   Unburden          Speed doubles once the item it held is gone.
--   Moody             at each turn's end, one stat up two stages and
--                     another down one (not accuracy or evasion).
--   Harvest           at each turn's end, a Berry it ate grows back half the
--                     time (always in harsh sunlight).
-- Nothing to do in Crystal's single battles, so done as they are:
--   Plus, Friend Guard, Healer, Telepathy (doubles only); Gluttony (no
--   Berry in Crystal waits for a quarter of the HP).
local Wave4 = {}

Wave4.TAG = "gleaming_abilities.wave4"

Wave4.WORKS = {
  "MAGIC_BOUNCE", "MAGIC_GUARD", "MOLD_BREAKER", "NEUTRALIZING_GAS", "IMPOSTER", "UNAWARE",
  "CONTRARY", "SHEER_FORCE", "SKILL_LINK", "MOODY", "HARVEST", "PICKPOCKET", "INFILTRATOR",
  "PRESSURE", "UNBURDEN", "GLUTTONY", "UNNERVE", "STICKY_HOLD", "STENCH", "LIQUID_OOZE",
  "ANGER_POINT", "STEADFAST", "CURSED_BODY", "MOXIE", "CLOUD_NINE",
  "PLUS", "FRIEND_GUARD", "HEALER", "TELEPATHY",
}

Wave4.TEXT = {
  GleamingGasText = "Neutralizing gas\nfilled the area!{PROMPT}",
  GleamingGasGoneText = "The neutralizing\ngas wore off!{PROMPT}",
  GleamingCloudNineText = "The weather's\neffects vanished!{PROMPT}",
  GleamingUnnerveYoursText = "Your team is too\nnervous to eat!{PROMPT}",
  GleamingUnnerveFoesText = "The foes are too\nnervous to eat!{PROMPT}",
  GleamingBouncedText = "{USER}\nbounced back\v{STRBUF}!{PROMPT}",
  GleamingOozeText = "It sucked up the\nliquid ooze!{PROMPT}",
  GleamingAngerPointText = "{USER}\nmaxed its ATTACK!{PROMPT}",
  GleamingHarvestText = "{USER}\nharvested a\v{STRBUF}!{PROMPT}",
  GleamingPickpocketText = "{USER}\nstole {STRBUF}!{PROMPT}",
}

-- Status moves aimed at the foe that Magic Bounce sends back (the later
-- games' list, Crystal's and Gleaming Moveset's ids).
Wave4.BOUNCE = {}
for _, id in ipairs({
  "ATTRACT", "CHARM", "CONFUSE_RAY", "COTTON_SPORE", "ENCORE", "FLASH", "GLARE", "GROWL",
  "HYPNOSIS", "KINESIS", "LEECH_SEED", "LEER", "LOVELY_KISS", "MEAN_LOOK", "POISON_GAS",
  "POISONPOWDER", "ROAR", "SAND_ATTACK", "SCARY_FACE", "SCREECH", "SING", "SLEEP_POWDER",
  "SMOKESCREEN", "SPIDER_WEB", "SPIKES", "SPORE", "STRING_SHOT", "STUN_SPORE", "SUPERSONIC",
  "SWAGGER", "SWEET_KISS", "SWEET_SCENT", "TAIL_WHIP", "THUNDER_WAVE", "TOXIC", "WHIRLWIND",
  "WILL_O_WISP", "TOXIC_SPIKES",
}) do Wave4.BOUNCE[id] = true end

-- Status moves aimed at the foe for Pressure, beside the bounced ones.
Wave4.AIMED = {}
for _, id in ipairs({ "DISABLE", "SPITE", "MIMIC", "TRANSFORM", "NIGHTMARE", "FORESIGHT",
  "LOCK_ON", "MIND_READER", "PAIN_SPLIT", "PSYCH_UP", "SKETCH", "TRICK" }) do
  Wave4.AIMED[id] = true
end

Wave4.MOODY_STATS = { "attack", "defense", "speed", "specialAttack", "specialDefense" }

-- What is moving now, across battles: { battle, mon } frames.  Effects'
-- functions (recoil, hit count) are not given the battle.
Wave4.stack = {}
local function top() return Wave4.stack[#Wave4.stack] end

local function alive(mon) return type(mon) == "table" and (mon.hp or 0) > 0 end

-- A Berry: Crystal's are all called ...BERRY (Berry Juice is not one).
function Wave4.isBerry(item)
  return type(item) == "string" and item:match("BERRY$") ~= nil
end

-- Whether the move had an added effect Sheer Force takes away.
function Wave4.sheerForceMove(b, def, Effects, Battle)
  if type(def) ~= "table" or (def.power or 0) <= 0 then return false end
  local chance = def.effectChanceRaw or def.effectChance or 0
  if chance <= 0 then return false end
  local e = def.effect
  if Effects.STAT_CHANGES_ON_HIT[e] or e == "EFFECT_ALL_UP_HIT" or e == "EFFECT_TRI_ATTACK" then return true end
  local rec = Battle.moveEffectRecordFor(b.data, e)
  if rec and rec.kind == "secondary" and rec.status then return true end
  return b:moveScriptHas(e, "flinchtarget")
end

-- Removes the events emitted from index `from` on that `keep` refuses.
local function strip(b, from, drop)
  local out, n = {}, 0
  for i = from, #b.events do
    local e = b.events[i]
    if not drop(e, i) then n = n + 1; out[n] = e end
  end
  for i = #b.events, from, -1 do b.events[i] = nil end
  for i = 1, n do b.events[from + i - 1] = out[i] end
end
Wave4.strip = strip

-- ctx: events, hooks, on, active, of, Core, Announce, nameOf, romText,
-- Patch, Battle, Effects, Flags.
function Wave4.install(ctx)
  local Battle, Effects, Patch, Core = ctx.Battle, ctx.Effects, ctx.Patch, ctx.Core
  local on, active, of = ctx.on, ctx.active, ctx.of
  local TAG = Wave4.TAG

  for label, text in pairs(Wave4.TEXT) do ctx.romText:register(label, text) end

  local function live(b) return on() and Core.isBattle(b) end
  local function ab(b, mon) return type(mon) == "table" and active(b, mon) or nil end
  local function say(b, mon, id) ctx.Announce.say(b, mon, id, ctx.nameOf(id)) end
  local function line(b, label, user, target, value)
    b:emit({ kind = "message", text = b:romText(label, user, target, value) })
  end
  local function foeOf(b, mon) return mon == b.player and b.enemy or b.player end
  local function guarded(b, mon) return live(b) and ab(b, mon) == "MAGIC_GUARD" end
  local function itemName(b, item)
    local def = b:itemDef(item)
    return (def and def.name) or item
  end
  local function markHeld(b, mon)
    if type(mon) == "table" and mon.item and mon.item ~= "" then b:volatile(mon).gleamingHeld = true end
  end
  local function random(b, n) return b:roller()(n) end

  ------------------------------------------------------------ on entering

  -- Imposter: the Ditto is shown as itself first (a stand-in for the screen,
  -- reading everything else from the real record), then transforms.
  local function standIn(mon)
    return setmetatable({ species = mon.species }, { __index = mon })
  end

  local function imposter(b, mon)
    local foe = foeOf(b, mon)
    if not alive(foe) or not alive(mon) then return false end
    local fs, ms = b:volatile(foe), b:volatile(mon)
    if ms.transformed or fs.transformed or fs.vanished or (fs.substitute or 0) > 0 then return false end
    say(b, mon, "IMPOSTER")
    local copied = Core.own(foe, of)
    Battle.MOVE_EFFECTS.EFFECT_TRANSFORM(b, mon, foe)
    if ms.transformed then ms.gleamingAbility = copied or false end
    return true
  end

  local function entry(b, mon)
    if not alive(mon) then return end
    markHeld(b, mon)
    local id = ab(b, mon)
    if id == "MOLD_BREAKER" or id == "PRESSURE" then
      say(b, mon, id)
    elseif id == "UNNERVE" then
      say(b, mon, id)
      line(b, mon == b.enemy and "GleamingUnnerveYoursText" or "GleamingUnnerveFoesText", mon)
    elseif id == "NEUTRALIZING_GAS" then
      say(b, mon, id)
      line(b, "GleamingGasText", mon)
      b.gleamingGas = true
    elseif id == "CLOUD_NINE" then
      say(b, mon, id)
      line(b, "GleamingCloudNineText", mon)
    end
  end

  local function ordered(b)
    local first, second = b.player, b.enemy
    if alive(first) and alive(second) then
      local ok1, s1 = pcall(b.effectiveSpeed, b, first)
      local ok2, s2 = pcall(b.effectiveSpeed, b, second)
      if ok1 and ok2 and (s2 or 0) > (s1 or 0) then first, second = second, first end
    end
    return first, second
  end

  -- The gas wore off: said once, when its last holder leaves or faints.
  local function gasCheck(b)
    if not b.gleamingGas then return end
    if Core.gasOut(b, of) then return end
    b.gleamingGas = false
    line(b, "GleamingGasGoneText", b.player)
  end

  -- Imposter at the start waits for the screen to queue the send-outs (or,
  -- with no screen, for the first turn).
  local function runPending(b, screen)
    local pending = b.gleamingImposter
    if not pending then return end
    b.gleamingImposter = nil
    for _, mon in ipairs(pending) do
      if screen and type(screen.shownMon) == "table" then
        local side = b:sideOf(mon)
        local shown = standIn(mon)
        if screen.shownMon[side] == mon then screen.shownMon[side] = shown end
        for _, e in ipairs(screen.queue or {}) do
          if e.kind == "send" and e.mon == mon then e.mon = shown end
        end
      end
      imposter(b, mon)
    end
  end

  ctx.events:on("battle.started", function(p)
    if not on() then return end
    local b = p and p.battle
    if Core.isBattle(b) then
      local first, second = ordered(b)
      for _, mon in ipairs({ first, second }) do
        if ab(b, mon) == "IMPOSTER" then
          b.gleamingImposter = b.gleamingImposter or {}
          table.insert(b.gleamingImposter, mon)
        end
        entry(b, mon)
      end
    elseif type(b) == "table" and Core.isBattle(b.battle) then
      runPending(b.battle, b)
    end
  end, 10)

  ctx.events:on("battle.turn_started", function(p)
    local b = p and p.battle
    if live(b) then runPending(b) end
  end, 10)

  ctx.events:on("battle.battler_switched", function(p)
    local b = p and p.battle
    if not live(b) or not p.battler then return end
    gasCheck(b)
    local mon = p.battler
    if ab(b, mon) == "IMPOSTER" then
      local from = #b.events
      local shown = standIn(mon)
      for i = from, 1, -1 do
        local e = b.events[i]
        if e.kind == "send" and e.mon == mon then e.mon = shown break end
      end
      imposter(b, mon)
    end
    entry(b, mon)
  end, 10)

  ctx.events:on("battle.fainted", function(p)
    local b = p and p.battle
    if live(b) then gasCheck(b) end
  end, 10)

  ------------------------------------------------------------ the move

  local function infiltrate(b, attacker, defender)
    if attacker == defender or ab(b, attacker) ~= "INFILTRATOR" then return nil end
    local st = b:volatile(defender)
    local side = b.screens and b.screens[b:sideOf(defender)] or {}
    local stash = { st = st, sub = st.substitute, mist = st.mist, side = side,
      reflect = side.reflect, lightScreen = side.lightScreen, safeguard = side.safeguard }
    st.substitute, st.mist = nil, nil
    side.reflect, side.lightScreen, side.safeguard = nil, nil, nil
    return stash
  end

  local function restore(stash)
    if not stash then return end
    local st, side = stash.st, stash.side
    if st.substitute == nil then st.substitute = stash.sub end
    if st.mist == nil then st.mist = stash.mist end
    if side.reflect == nil then side.reflect = stash.reflect end
    if side.lightScreen == nil then side.lightScreen = stash.lightScreen end
    if side.safeguard == nil then side.safeguard = stash.safeguard end
  end

  local function aimedAtFoe(moveId, def)
    return (def and (def.power or 0) > 0) or Wave4.BOUNCE[moveId] or Wave4.AIMED[moveId]
  end

  -- Magic Bounce: the user's turn is spent (PP, last move), its line is a
  -- plain message (no animation), then the holder uses the move back,
  -- through every rule, as a called move.
  local function bounce(self, attacker, defender, moveId, def, move)
    local called = (self.copyDepth or 0) > 0
    if not called and move then move.pp = (move.pp or 1) - 1 end
    if not called then self:volatile(attacker).lastMove = moveId end
    self.moveEvent = nil
    self:emit({ kind = "message", text = self:usedMoveText(attacker, def.name or moveId) })
    say(self, defender, "MAGIC_BOUNCE")
    self.gleamingBouncing = true
    self.copyDepth = (self.copyDepth or 0) + 1
    local from = #self.events + 1
    local ok, err = pcall(self.useMove, self, defender, attacker, moveId)
    self.copyDepth = self.copyDepth - 1
    self.gleamingBouncing = nil
    if not ok then error(err, 0) end
    for i = from, #self.events do
      local e = self.events[i]
      if e.kind == "move" then
        e.text = self:romText("GleamingBouncedText", defender, attacker, def.name or moveId)
        break
      end
    end
  end

  -- Pressure: one more PP for a move aimed at it.
  local function pressure(self, attacker, defender, moveId, def, move, ppBefore)
    if move and ppBefore and move.pp == ppBefore - 1 and move.pp > 0 and attacker ~= defender
        and aimedAtFoe(moveId, def) and ab(self, defender) == "PRESSURE" then
      move.pp = move.pp - 1
    end
  end

  -- Stench: a tenth of the damaging moves that have no flinch of their own.
  local function stench(self, attacker, defender, def, hpBefore)
    if not def or (def.power or 0) <= 0 or attacker == defender or not alive(defender) then return end
    if (defender.hp or 0) >= hpBefore or ab(self, attacker) ~= "STENCH" then return end
    if self:moveScriptHas(def.effect, "flinchtarget") or ab(self, defender) == "SHIELD_DUST" then return end
    if random(self, 10) == 0 then self:flinch(defender) end
  end

  -- Magic Guard: the recoil line goes with the recoil (made 0 below).
  local function guardRecoil(self, attacker, defender, from)
    if ab(self, attacker) ~= "MAGIC_GUARD" or (attacker.hp or 0) <= 0 then return end
    local recoilText = self:romText("RecoilText", attacker, defender)
    local side = self:sideOf(attacker)
    local dropNext = false
    strip(self, from, function(e)
      if dropNext then
        dropNext = false
        if e.kind == "message" and e.text == recoilText then return true end
      end
      dropNext = e.kind == "damage" and e.side == side and e.amount == 0 and e.anim == false
      return dropNext
    end)
  end

  -- Liquid Ooze: the drain line goes; the ooze said its own.
  local function oozeLines(self, attacker, defender, from)
    if not self.gleamingOozed then return end
    local sucked = self:romText("SuckedHealthText", attacker, defender)
    local dream = self:romText("DreamEatenText", attacker, defender)
    strip(self, from, function(e) return e.kind == "message" and (e.text == sucked or e.text == dream) end)
  end

  local function bounces(self, attacker, defender, moveId, def, move)
    return def and Wave4.BOUNCE[moveId] and not self.gleamingBouncing and attacker ~= defender
      and alive(defender) and ab(self, defender) == "MAGIC_BOUNCE"
      and (not move or (move.pp or 0) > 0 or (self.copyDepth or 0) > 0)
  end

  local function body(orig, self, attacker, defender, moveId, def)
    local move = self:findMove(attacker, moveId)
    if bounces(self, attacker, defender, moveId, def, move) then
      return bounce(self, attacker, defender, moveId, def, move)
    end
    local ppBefore = move and move.pp
    local st = self:volatile(attacker)
    local wasTransformed = st.transformed
    local hpBefore = defender.hp or 0
    local from = #self.events + 1
    local ooze = def and Effects.DRAIN[def.effect] and attacker ~= defender
      and ab(self, defender) == "LIQUID_OOZE"
    if ooze then self.gleamingOoze, self.gleamingOozeFrom = attacker, defender end
    self.gleamingOozed = nil
    local ok, err = pcall(orig, self, attacker, defender, moveId)
    self.gleamingOoze, self.gleamingOozeFrom = nil, nil
    if not ok then error(err, 0) end
    pressure(self, attacker, defender, moveId, def, move, ppBefore)
    -- Transform copies the ability.
    st = self:volatile(attacker)
    if not wasTransformed and st.transformed and st.gleamingAbility == nil then
      st.gleamingAbility = Core.own(defender, of) or false
    end
    stench(self, attacker, defender, def, hpBefore)
    guardRecoil(self, attacker, defender, from)
    if ooze then oozeLines(self, attacker, defender, from) end
    self.gleamingOozed = nil
  end

  Patch.wrap(Battle, "useMove", TAG .. ".useMove", function(orig, self, attacker, defender, moveId)
    if not live(self) or type(attacker) ~= "table" or type(defender) ~= "table" then
      return orig(self, attacker, defender, moveId)
    end
    local def = self:moveDef(moveId)
    Wave4.stack[#Wave4.stack + 1] = { battle = self, mon = attacker, def = def }
    local prevBreaker = self.gleamingBreaker
    if ab(self, attacker) == "MOLD_BREAKER" then self.gleamingBreaker = attacker end
    markHeld(self, attacker)
    markHeld(self, defender)
    local hidden
    if self.weather and Core.cloudOut(self, active) then
      hidden = self.weather
      self.weather = nil
    end
    local stash = infiltrate(self, attacker, defender)
    local ok, err = pcall(body, orig, self, attacker, defender, moveId, def)
    restore(stash)
    if hidden and self.weather == nil then self.weather = hidden end
    self.gleamingBreaker = prevBreaker
    Wave4.stack[#Wave4.stack] = nil
    if not ok then error(err, 0) end
  end)

  -- Cloud Nine hides the weather from the turn order's chain too.
  ctx.hooks:wrap("battle.turn_order", function(nextFn, ...)
    local c = select(5, ...)
    local b = type(c) == "table" and c.battle or nil
    if not (live(b) and b.weather and Core.cloudOut(b, active)) then return nextFn(...) end
    local hidden = b.weather
    b.weather = nil
    local ok, r = pcall(nextFn, ...)
    if b.weather == nil then b.weather = hidden end
    if not ok then error(r, 0) end
    return r
  end, 1000)

  -- Magic Guard: no recoil (Struggle's too).
  Patch.wrap(Effects, "recoilDamage", TAG .. ".recoil", function(orig, dealt, ...)
    local t = top()
    if t and guarded(t.battle, t.mon) then return 0 end
    return orig(dealt, ...)
  end)

  Patch.wrap(Battle, "jumpKickCrash", TAG .. ".crash", function(orig, self, attacker, ...)
    if guarded(self, attacker) then return end
    return orig(self, attacker, ...)
  end)

  for _, name in ipairs({ "tickStatus", "spikesDamage" }) do
    Patch.wrap(Battle, name, TAG .. "." .. name, function(orig, self, mon, ...)
      if guarded(self, mon) then return end
      return orig(self, mon, ...)
    end)
  end

  -- Leech Seed, Nightmare, Curse: nothing for a Magic Guard Pokemon (the
  -- seeder gets nothing either); Liquid Ooze turns the seeder's heal.
  Patch.wrap(Battle, "tickSeedAndCurse", TAG .. ".seed", function(orig, self, mon, ...)
    if not live(self) then return orig(self, mon, ...) end
    if guarded(self, mon) then return end
    local other = foeOf(self, mon)
    local st = self:volatile(mon)
    if st.leechSeed and ab(self, mon) == "LIQUID_OOZE" then
      self.gleamingOoze, self.gleamingOozeFrom = other, mon
    end
    local ok, err = pcall(orig, self, mon, ...)
    self.gleamingOoze, self.gleamingOozeFrom, self.gleamingOozed = nil, nil, nil
    if not ok then error(err, 0) end
  end)

  -- A trap's tick: the count still runs; the hurt goes.
  Patch.wrap(Battle, "tickWrap", TAG .. ".wrap", function(orig, self, mon, ...)
    if not guarded(self, mon) then return orig(self, mon, ...) end
    local hp, from = mon.hp, #self.events + 1
    orig(self, mon, ...)
    if (mon.hp or 0) < (hp or 0) then
      mon.hp = hp
      strip(self, from, function() return true end)
    end
  end)

  -- Sandstorm: no chip on a Magic Guard Pokemon, nor on anyone under Cloud
  -- Nine (the storm still counts down and says so).
  Patch.wrap(Battle, "tickWeather", TAG .. ".weather", function(orig, self, ...)
    if not live(self) then return orig(self, ...) end
    local cloud = Core.cloudOut(self, active)
    local kept = {}
    for _, m in ipairs({ self.player, self.enemy }) do
      if type(m) == "table" and (cloud or guarded(self, m)) then kept[self:sideOf(m)] = { mon = m, hp = m.hp } end
    end
    local from = #self.events + 1
    orig(self, ...)
    if not next(kept) then return end
    local dropNext = false
    strip(self, from, function(e)
      if dropNext then dropNext = false return e.kind == "message" end
      local k = e.kind == "damage" and kept[e.side]
      if k and e.anim == "ANIM_IN_SANDSTORM" then dropNext = true return true end
      return false
    end)
    for _, k in pairs(kept) do k.mon.hp = math.max(k.mon.hp or 0, k.hp or 0) end
  end)

  -- A mod's own residual rows (battle.field_residual) skip Magic Guard.
  ctx.hooks:wrap("battle.field_residual", function(nextFn, c)
    local rows = nextFn(c)
    if not on() or type(rows) ~= "table" or type(c) ~= "table" then return rows end
    local b = c.battle
    if not Core.isBattle(b) then return rows end
    local out = {}
    for _, row in ipairs(rows) do
      local mon = type(row) == "table" and (row.side == "player" and b.player or row.side == "enemy" and b.enemy)
      if not (mon and guarded(b, mon)) then out[#out + 1] = row end
    end
    return out
  end, 1000)

  -- Liquid Ooze: the drainer's heal becomes the same damage.
  Patch.wrap(Battle, "heal", TAG .. ".heal", function(orig, self, mon, amount, opts)
    if not (live(self) and self.gleamingOoze == mon) then return orig(self, mon, amount, opts) end
    local from = self.gleamingOozeFrom
    self.gleamingOoze = nil
    self.gleamingOozed = true
    say(self, from, "LIQUID_OOZE")
    if not guarded(self, mon) then
      local lost = math.min(mon.hp or 0, math.max(1, math.floor(amount or 0)))
      mon.hp = (mon.hp or 0) - lost
      self:emit({ kind = "damage", side = self:sideOf(mon), amount = lost, hp = mon.hp, anim = false })
    end
    line(self, "GleamingOozeText", mon)
    return 0
  end)

  -- Unaware: the foe's stages left out of its sums.
  local function zeroed(stages, keys)
    local copy = {}
    for k, v in pairs(stages or {}) do copy[k] = v end
    for _, k in ipairs(keys) do copy[k] = 0 end
    return copy
  end

  ctx.hooks:wrap("battle.damage", function(nextFn, c)
    local b, user, target, opts = c.battle, c.user, c.target, c.opts
    if live(b) and type(opts) == "table" and type(user) == "table" and type(target) == "table" then
      if ab(b, user) == "UNAWARE" and opts.defender then
        opts.defender.stages = zeroed(opts.defender.stages, { "defense", "specialDefense" })
      end
      if ab(b, target) == "UNAWARE" and opts.attacker then
        opts.attacker.stages = zeroed(opts.attacker.stages, { "attack", "specialAttack" })
      end
      local def = c.move
      if ab(b, user) == "SHEER_FORCE" and (opts.power or 0) > 0
          and Wave4.sheerForceMove(b, def, Effects, Battle) then
        opts.power = math.floor(opts.power * 13 / 10)
      end
    end
    return nextFn(c)
  end, 350)

  Patch.wrap(Battle, "vanillaAccuracyRoll", TAG .. ".accuracy", function(orig, self, accuracy, attacker, defender, ...)
    if not (live(self) and type(attacker) == "table" and type(defender) == "table") then
      return orig(self, accuracy, attacker, defender, ...)
    end
    local mine, theirs = self.stages[self:sideOf(attacker)], self.stages[self:sideOf(defender)]
    local acc, eva = mine.accuracy, theirs.evasion
    if ab(self, attacker) == "UNAWARE" then theirs.evasion = 0 end
    if ab(self, defender) == "UNAWARE" then mine.accuracy = 0 end
    local ok, r = pcall(orig, self, accuracy, attacker, defender, ...)
    mine.accuracy, theirs.evasion = acc, eva
    if not ok then error(r, 0) end
    return r
  end)

  -- Contrary.
  Patch.wrap(Battle, "changeStage", TAG .. ".contrary", function(orig, self, target, stat, stages, ...)
    if live(self) and type(stages) == "number" and stages ~= 0 and ab(self, target) == "CONTRARY" then
      stages = -stages
    end
    return orig(self, target, stat, stages, ...)
  end)

  -- Sheer Force: the added effect never comes.
  Patch.wrap(Battle, "effectChanceFailed", TAG .. ".sheerForce", function(orig, self, def, defender, ...)
    local t = top()
    if t and t.battle == self and live(self) and ab(self, t.mon) == "SHEER_FORCE"
        and Wave4.sheerForceMove(self, def, Effects, Battle) then
      return true
    end
    return orig(self, def, defender, ...)
  end)

  -- Skill Link.
  Patch.wrap(Effects, "hitCount", TAG .. ".skillLink", function(orig, effect, rnd, ...)
    local t = top()
    if t and live(t.battle) and ab(t.battle, t.mon) == "SKILL_LINK" then
      if effect == "EFFECT_MULTI_HIT" then return 5 end
      if effect == "EFFECT_TRIPLE_KICK" then
        -- The very next roll is Triple Kick's own 1-3: make it 3.
        local b = t.battle
        local real = b.random
        b.random = function(n)
          b.random = real
          if n == 3 then return 2 end
          return real(n)
        end
      end
    end
    return orig(effect, rnd, ...)
  end)

  -- Sticky Hold against Thief.
  Patch.wrap(Battle, "thief", TAG .. ".stickyHold", function(orig, self, attacker, defender, def, ...)
    if live(self) and defender.item and ab(self, defender) == "STICKY_HOLD" then return end
    return orig(self, attacker, defender, def, ...)
  end)

  -- Steadfast.
  Patch.wrap(Battle, "canAct", TAG .. ".steadfast", function(orig, self, mon, moveId, ...)
    local st = type(mon) == "table" and self:volatile(mon) or nil
    local flinched = st and st.flinched
    local r = orig(self, mon, moveId, ...)
    if flinched and not r and st.flinched == nil and live(self) and ab(self, mon) == "STEADFAST" then
      say(self, mon, "STEADFAST")
      self:changeStage(mon, "speed", 1)
    end
    return r
  end)

  -- Unburden.
  Patch.wrap(Battle, "effectiveSpeed", TAG .. ".unburden", function(orig, self, mon, ...)
    local speed = orig(self, mon, ...)
    if live(self) and type(mon) == "table" and type(mon.volatile) == "table" and mon.volatile.gleamingHeld
        and (mon.item == nil or mon.item == "") and ab(self, mon) == "UNBURDEN" then
      speed = speed * 2
    end
    return speed
  end)

  -- Unnerve: the foe's Berries wait.
  ctx.hooks:wrap("held_item.trigger", function(nextFn, c)
    local b, mon = c and c.battle, c and c.mon
    if live(b) and type(mon) == "table" and Wave4.isBerry(c.item)
        and (c.trigger == "residual" or c.trigger == "status" or c.trigger == "pp") then
      local foe = foeOf(b, mon)
      if alive(foe) and ab(b, foe) == "UNNERVE" then return nil, 0 end
    end
    return nextFn(c)
  end, 300)

  -- Harvest: which Berry each Pokemon ate, for this battle.
  local function eaten(b)
    b.gleamingEaten = b.gleamingEaten or setmetatable({}, { __mode = "k" })
    return b.gleamingEaten
  end
  for _, name in ipairs({ "tickHeldItem", "cureHeldStatus", "tickMysteryBerry" }) do
    Patch.wrap(Battle, name, TAG .. "." .. name, function(orig, self, mon, ...)
      local before = type(mon) == "table" and mon.item or nil
      local r = orig(self, mon, ...)
      if before and Wave4.isBerry(before) and (mon.item == nil or mon.item == "") then
        eaten(self)[mon] = before
      end
      return r
    end)
  end

  local function moody(self, mon)
    local stages = self.stages[self:sideOf(mon)]
    local ups, downs = {}, {}
    for _, s in ipairs(Wave4.MOODY_STATS) do
      if (stages[s] or 0) < Effects.MAX_STAGE then ups[#ups + 1] = s end
    end
    local up = #ups > 0 and ups[random(self, #ups) + 1] or nil
    for _, s in ipairs(Wave4.MOODY_STATS) do
      if s ~= up and (stages[s] or 0) > -Effects.MAX_STAGE then downs[#downs + 1] = s end
    end
    local down = #downs > 0 and downs[random(self, #downs) + 1] or nil
    if not (up or down) then return end
    say(self, mon, "MOODY")
    if up then self:changeStage(mon, up, 2) end
    if down then self:changeStage(mon, down, -1) end
  end

  local function harvest(self, mon)
    if mon.item ~= nil and mon.item ~= "" then return end
    local berry = self.gleamingEaten and self.gleamingEaten[mon]
    if not berry then return end
    if Core.weather(self, active) ~= "sun" and random(self, 2) ~= 0 then return end
    self.gleamingEaten[mon] = nil
    mon.item = berry
    say(self, mon, "HARVEST")
    line(self, "GleamingHarvestText", mon, mon, itemName(self, berry))
  end

  -- Moody and Harvest at the turn's end, after Crystal's own.
  Patch.wrap(Battle, "betweenTurnEffects", TAG .. ".turnEnd", function(orig, self, ...)
    local r = orig(self, ...)
    if not live(self) or self.over then return r end
    local order = { self.player, self.enemy }
    if self.mirrored then order = { self.enemy, self.player } end
    for _, mon in ipairs(order) do
      local id = alive(mon) and ab(self, mon) or nil
      if id == "MOODY" then moody(self, mon) elseif id == "HARVEST" then harvest(self, mon) end
    end
    return r
  end)

  ------------------------------------------------------------ after a hit

  local function angerPoint(b, target)
    say(b, target, "ANGER_POINT")
    local stages = b.stages[b:sideOf(target)]
    local was = stages.attack or 0
    stages.attack = Effects.MAX_STAGE
    b:emit({ kind = "stage", side = b:sideOf(target), stat = "attack",
      stages = Effects.MAX_STAGE - was, text = b:romText("GleamingAngerPointText", target) })
  end

  local function cursedBody(b, user, target, moveId)
    local st = b:volatile(user)
    if st.disabled or not b:findMove(user, moveId) or random(b, 10) >= 3 then return end
    st.disabled, st.disabledTurns = moveId, 4
    say(b, target, "CURSED_BODY")
    local def = b:moveDef(moveId)
    b:moveText("WasDisabledText", target, user, (def and def.name) or moveId)
  end

  local function canPick(b, user, target, moveId)
    return alive(target) and (target.item == nil or target.item == "")
      and user.item and user.item ~= "" and ctx.Flags.has(moveId, "contact")
      and not tostring(user.item):match("MAIL$") and ab(b, user) ~= "STICKY_HOLD"
  end

  local function pickpocket(b, user, target)
    local item = user.item
    user.item, target.item = nil, item
    if b:sideOf(user) == "player" then
      b.gleamingLent = b.gleamingLent or {}
      b.gleamingLent[#b.gleamingLent + 1] = { mon = user, item = item, thief = target }
    end
    say(b, target, "PICKPOCKET")
    line(b, "GleamingPickpocketText", target, user, itemName(b, item))
  end

  ctx.events:on("battle.damage_dealt", function(p)
    local b = p and p.battle
    if not live(b) or not p.move then return end
    local user, target, moveId = p.user, p.target, p.moveId
    if type(user) ~= "table" or type(target) ~= "table" or user == target then return end
    local tid = ab(b, target)
    if tid == "ANGER_POINT" and p.crit and alive(target) then
      angerPoint(b, target)
    elseif tid == "CURSED_BODY" and alive(user) and moveId and moveId ~= "STRUGGLE" then
      cursedBody(b, user, target, moveId)
    elseif tid == "PICKPOCKET" and canPick(b, user, target, moveId) then
      pickpocket(b, user, target)
    end
    if (target.hp or 0) <= 0 and alive(user) and ab(b, user) == "MOXIE" then
      say(b, user, "MOXIE")
      b:changeStage(user, "attack", 1)
    end
  end, 10)

  -- What a foe's Pickpocket took from the player's Pokemon comes back
  -- (unless that foe was caught with it).
  ctx.events:on("battle.ended", function(p)
    local b = p and p.battle
    if type(b) ~= "table" or not b.gleamingLent then return end
    for _, row in ipairs(b.gleamingLent) do
      local caught = b.outcome == "caught" and row.thief == b.enemy
      if not caught and (row.mon.item == nil or row.mon.item == "") then row.mon.item = row.item end
    end
    b.gleamingLent = nil
  end)
end

return Wave4
