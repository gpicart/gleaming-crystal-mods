-- The trainer AI simulator's driver (docs/dev/ai-scaling-difficulty-plan.md,
-- gleaming_ai PR 1), run by tools/ai_report.sh through tools/driver.sh on
-- the player's own Crystal ROM.  Ported from Gleaming Crystal's AI audit,
-- written again on gen1recomp's Crystal battle engine.
--
-- Every trainer of the game, as Crystal builds its team (through the
-- `trainer.party` hook, so an installed mod's teams count), fights a stock
-- player team at the trainer's top level.  Every enemy decision is one TSV
-- row: what it did (move, switch, item), the score of each of its moves,
-- the knock-outs it had, what happened to its move (failed, immune,
-- missed, aimiss: Crystal's own quarter miss for a trainer's status move).
--
-- The player's team: six Pokemon of the level's tier, with the moves
-- Crystal gives them at that level (Mon.new), no stat experience, always
-- using its strongest move (damage times accuracy, nothing that the enemy
-- is immune to).  Badges (their stat and type boosts) are guessed from the
-- trainer's top level.  A battle ends at 80 turns: it stalled.
--
-- Environment:
--   AUDIT_OUT     the TSV (default /tmp/ai_report.tsv)
--   AUDIT_AI      TRAINER AI levels to run, a comma list of crystal,
--                 improved, sharp (default crystal).  Without gleaming_ai
--                 installed only crystal can run.
--   AUDIT_ONLY    a Lua pattern on the class id (FALKNER, RIVAL2...)
--   AUDIT_PLAYER  a fixed player team, "SPECIES[@LEVEL][:MOVE,MOVE];...",
--                 at the trainer's top level without @
--   AUDIT_POLICY  how the player plays: "attack" (default, its strongest
--                 move) or "setup" (a move that raises its own Attack, Sp.
--                 Atk or Speed while that stage is under +6 and its HP is
--                 above half, then its strongest move): the set-up race
--                 SHARP answers (gleaming_ai PR 4)
--   AUDIT_DIFFICULTY  gleaming_difficulty's DIFFICULTY for every battle
--                 (normal, hard, ultra), when that mod is installed
--   DRIVER_SEED   the battles' random stream (default 1)
local Mon = require("src.battle.gen2.Mon")
local Battle = require("src.battle.gen2.Battle")
local Damage = require("src.battle.gen2.Damage")
local EngineAi = require("src.battle.gen2.Ai")
local Effects = require("src.battle.gen2.Effects")
local Trainers = require("src.world.gen2.Trainers")

-- The player's stock team by the trainer's top level.
local TIERS = {
  { 17, { "CYNDAQUIL", "PIDGEY", "GEODUDE", "MAREEP", "BELLSPROUT", "POLIWAG" } },
  { 35, { "QUILAVA", "PIDGEOTTO", "GRAVELER", "FLAAFFY", "WEEPINBELL", "POLIWHIRL" } },
  { 999, { "TYPHLOSION", "PIDGEOT", "GOLEM", "AMPHAROS", "VICTREEBEL", "POLIWRATH" } },
}
-- Crystal's leaders' aces, as top levels: the badges a player has when it
-- meets a trainer of that level.
local BADGES_BY_LEVEL = { { 9, 0 }, { 16, 1 }, { 20, 2 }, { 25, 3 }, { 30, 4 }, { 33, 5 }, { 36, 6 },
  { 40, 7 }, { 47, 8 }, { 52, 10 }, { 58, 13 } }
local function badgesFor(level)
  for _, r in ipairs(BADGES_BY_LEVEL) do if level <= r[1] then return r[2] end end
  return 16
end
-- The game's bosses: leaders, Elite Four, Champion, Red, the rival, the
-- Rocket executives.
local BOSSES = {}
for id in ([[FALKNER BUGSY WHITNEY MORTY CHUCK JASMINE PRYCE CLAIR BROCK MISTY LT_SURGE ERIKA JANINE
  SABRINA BLAINE BLUE WILL KOGA BRUNO KAREN CHAMPION RED RIVAL1 RIVAL2 EXECUTIVEM EXECUTIVEF]]):gmatch("%S+") do
  BOSSES[id] = true
end
local MAX_TURNS = 80

return function(game)
  local function say(fmt, ...) print("[ai_audit] " .. fmt:format(...)) end
  local function finish(ok)
    love.event.quit(ok and 0 or 1)
  end
  local data, save = game.data, game.save
  local chart = data.type_chart or {}
  local seed = tonumber(os.getenv("DRIVER_SEED") or "") or 1
  local gen = love.math.newRandomGenerator(seed)
  -- The player's DVs (Mon.new) and anything else off the battle's stream.
  math.randomseed(seed)
  love.math.setRandomSeed(seed)
  local function random(n)
    if not n or n < 1 then return 0 end
    return gen:random(0, n - 1)
  end

  -- gleaming_ai's option, written where the loader reads it.
  local loader = game.mods
  local ai = loader and loader.exports and loader.exports.gleaming_ai
  local function setLevel(level)
    if level == "crystal" and not ai then return true end
    if not ai then return false end
    loader.modOptions = loader.modOptions or {}
    loader.modOptions.gleaming_ai = loader.modOptions.gleaming_ai or {}
    loader.modOptions.gleaming_ai.trainerAi = level
    return ai.chosen() == level
  end
  local wantDifficulty = os.getenv("AUDIT_DIFFICULTY")
  if wantDifficulty and wantDifficulty ~= "" then
    local difficulty = loader and loader.exports and loader.exports.gleaming_difficulty
    if not difficulty then
      say("ERROR AUDIT_DIFFICULTY %s: gleaming_difficulty is not installed", wantDifficulty)
      love.event.quit(1)
      return
    end
    loader.modOptions = loader.modOptions or {}
    loader.modOptions.gleaming_difficulty = loader.modOptions.gleaming_difficulty or {}
    loader.modOptions.gleaming_difficulty.difficulty = wantDifficulty
    say("mods DIFFICULTY %s", difficulty.difficulty())
  end
  local installed = {}
  for id, entry in pairs(loader and loader.mods or {}) do
    if type(entry) == "table" and entry.state == "loaded" then installed[#installed + 1] = id end
  end
  table.sort(installed)
  say("mods loaded: %s", #installed > 0 and table.concat(installed, ", ") or "none")

  -- What the AI saw on its last free choice.
  local last
  local choose = EngineAi.choose
  EngineAi.choose = function(context)
    local id, scores = choose(context)
    local moves = {}
    for _, move in ipairs(context.moves or {}) do
      if (move.pp or 0) > 0 then moves[#moves + 1] = move.id end
    end
    last = { id = id, scores = scores or {}, moves = moves, flags = context.flags }
    return id, scores
  end
  -- What it did instead of a move, and the move it used.
  local acted, chosenMove
  local trySwitchOrItem, useItem, switchEnemy, enemyMove =
    Battle.enemyTrySwitchOrItem, Battle.enemyUseItem, Battle.switchEnemy, Battle.enemyMove
  local inTry = false
  Battle.enemyTrySwitchOrItem = function(self)
    inTry = true
    local ok, r = pcall(trySwitchOrItem, self)
    inTry = false
    if not ok then error(r, 0) end
    return r
  end
  Battle.enemyUseItem = function(self, item)
    local r = useItem(self, item)
    if r and inTry then acted = { kind = "item", item = item } end
    return r
  end
  Battle.switchEnemy = function(self, index)
    local r = switchEnemy(self, index)
    if r and inTry then acted = { kind = "switch" } end
    return r
  end
  -- A free choice that never reached Crystal's scoring is recorded too: a
  -- class with no AI flags picks at random among every usable move (all
  -- tied), and a move a mod's hook returned on its own is the only one
  -- (gleaming_ai's knock-out, PR 3).  A locked move (a charge, a rampage,
  -- Encore, Bide, a recharge) is no choice.
  local vanillaEnemyMove, vanillaRan = Battle.vanillaEnemyMove, false
  Battle.vanillaEnemyMove = function(self)
    vanillaRan = true
    return vanillaEnemyMove(self)
  end
  local function lockedNow(self)
    local state = self:volatile(self.enemy)
    return state.chargeMove ~= nil or state.recharge ~= nil or state.bideTurns ~= nil
      or (self.forcedMove and self:forcedMove(self.enemy) ~= nil)
  end
  Battle.enemyMove = function(self)
    local locked = lockedNow(self)
    local usable = {}
    for _, m in ipairs(self:usableMoves(self.enemy)) do usable[#usable + 1] = m.id end
    vanillaRan = false
    local id = enemyMove(self)
    chosenMove = id
    if not last and not locked and id then
      local scores = {}
      if vanillaRan then
        for i in ipairs(usable) do scores[i] = 0 end
        last = { id = id, scores = scores, moves = usable, flags = 0 }
      else
        last = { id = id, scores = { 0 }, moves = { id }, flags = "hook" }
      end
    end
    return id
  end
  -- Crystal's own handicap: a trainer's status and stat-down moves miss a
  -- quarter of the time (BattleCommand_StatDown, the status commands).
  -- Counted apart, as it is the game's rule and not the AI's choice.
  local aiRandomFail, aiMissed = Battle.aiRandomFail, false
  Battle.aiRandomFail = function(self, attacker, defender)
    local r = aiRandomFail(self, attacker, defender)
    if r then aiMissed = true end
    return r
  end
  -- A missed accuracy roll of the enemy's move.  Disable, Foresight, Spite,
  -- Attract and others answer a miss with "But it failed!" too, so a miss is
  -- told apart here and not counted as a move that did nothing.
  local accuracyRoll, rollMissed = Battle.accuracyRoll, false
  Battle.accuracyRoll = function(self, def, attacker, ...)
    local r = accuracyRoll(self, def, attacker, ...)
    if not r and attacker == self.enemy then rollMissed = true end
    return r
  end

  local function setBadges(n)
    local johto, kanto = {}, {}
    for i, name in ipairs(Battle.JOHTO_BADGE_ORDER) do if i <= n then johto[name] = true end end
    for i, name in ipairs(Battle.KANTO_BADGE_ORDER) do if i + 8 <= n then kanto[name] = true end end
    save.player.badges, save.player.kantoBadges = johto, kanto
  end

  local function withMoves(m, ids)
    m.moves = {}
    for _, id in ipairs(ids) do
      local d = data.moves[id]
      m.moves[#m.moves + 1] = { id = id, pp = d and d.pp or 20, maxPp = d and d.pp or 20 }
    end
  end
  local fixed = os.getenv("AUDIT_PLAYER")
  if fixed == "" then fixed = nil end
  local function playerTeam(level)
    local party = {}
    if fixed then
      for entry in fixed:gmatch("[^;]+") do
        local sp, at, moves = entry:match("^%s*([%w_]+)@?(%d*)%s*:?%s*(.*)$")
        local m = Mon.new(data, sp, tonumber(at) or level)
        if m then
          if moves ~= "" then
            local ids = {}
            for id in moves:gmatch("[%w_]+") do ids[#ids + 1] = id end
            withMoves(m, ids)
          end
          party[#party + 1] = m
        end
      end
      return party
    end
    local species
    for _, tier in ipairs(TIERS) do if level <= tier[1] then species = tier[2] break end end
    for _, sp in ipairs(species) do
      local m = Mon.new(data, sp, level)
      if m then party[#party + 1] = m end
    end
    return party
  end

  local function maxHp(m) return math.max(1, m.maxHp or (m.stats and m.stats.hp) or 1) end
  local function pctHp(m) return math.floor(100 * (m.hp or 0) / maxHp(m)) end
  local function aliveCount(party)
    local n = 0
    for _, m in ipairs(party) do if (m.hp or 0) > 0 and not m.isEgg then n = n + 1 end end
    return n
  end
  local function stagesStr(b, side)
    local s, t = b.stages[side] or {}, {}
    for k, v in pairs(s) do if v ~= 0 then t[#t + 1] = k .. "=" .. v end end
    table.sort(t)
    return table.concat(t, ",")
  end

  -- Damage at the lowest roll, no critical; 0 for a status move or an
  -- immune target.  Fixed-damage moves (Seismic Toss, Dragon Rage...) read
  -- as their listed power, so they are seldom counted as knock-outs.
  local function damage(b, attacker, defender, id)
    local def = b:moveDef(id)
    if not def or (def.power or 0) <= 0 then return 0 end
    -- Dream Eater misses an awake target; Future Sight lands two turns on.
    if def.effect == "EFFECT_DREAM_EATER" and defender.status ~= "sleep" then return 0 end
    if def.effect == "EFFECT_FUTURE_SIGHT" then return 0 end
    -- A move that charges first (Dig, Fly, Sky Attack...) hits next turn.
    if Effects.CHARGE[def.effect] and not (def.effect == "EFFECT_SOLARBEAM" and b.weather == "sun") then
      return 0
    end
    local aTypes, dTypes = b:battlerTypes(attacker), b:battlerTypes(defender)
    if Damage.typeMultiplier(def.type, dTypes, chart.matchups) == 0 then return 0 end
    local aSide = attacker == b.player and "player" or "enemy"
    local dSide = aSide == "player" and "enemy" or "player"
    local as, ds = attacker.stats or {}, defender.stats or {}
    local ok, d = pcall(Damage.calc, {
      level = attacker.level or 1, power = def.power, moveType = def.type,
      attacker = { attack = as.attack, specialAttack = as.specialAttack, types = aTypes, stages = b.stages[aSide] },
      defender = { defense = ds.defense, specialDefense = ds.specialDefense, types = dTypes, stages = b.stages[dSide] },
      types = chart.types, matchups = chart.matchups,
      defenseHalved = def.effect == "EFFECT_SELFDESTRUCT", critical = false,
      random = function() return 0 end,
    })
    return ok and tonumber(d) or 0
  end
  local policy = os.getenv("AUDIT_POLICY")
  if policy == nil or policy == "" then policy = "attack" end
  local RAISES = {
    EFFECT_ATTACK_UP = "attack", EFFECT_ATTACK_UP_2 = "attack",
    EFFECT_SP_ATK_UP = "specialAttack", EFFECT_SP_ATK_UP_2 = "specialAttack",
    EFFECT_SPEED_UP = "speed", EFFECT_SPEED_UP_2 = "speed",
  }
  local function playerPick(b)
    if policy == "setup" and (b.player.hp or 0) * 2 > maxHp(b.player) then
      for _, mv in ipairs(b.player.moves or {}) do
        local def = (mv.pp or 0) > 0 and b:moveDef(mv.id)
        local stat = def and RAISES[def.effect]
        if stat and ((b.stages.player or {})[stat] or 0) < 6 then return mv.id end
      end
    end
    local bestId, bestD = nil, -1
    for _, mv in ipairs(b.player.moves or {}) do
      if (mv.pp or 0) > 0 then
        local def = b:moveDef(mv.id)
        local acc = def and def.accuracy and def.accuracy > 0 and math.min(100, def.accuracy) or 100
        local d = damage(b, b.player, b.enemy, mv.id) * acc / 100
        if d > bestD then bestId, bestD = mv.id, d end
      end
    end
    return bestId or (b.player.moves[1] and b.player.moves[1].id)
  end

  local out = assert(io.open(os.getenv("AUDIT_OUT") or "/tmp/ai_report.tsv", "w"))
  local function row(t)
    for i = 1, #t do t[i] = tostring(t[i] == nil and "" or t[i]) end
    out:write(table.concat(t, "\t"), "\n")
  end
  row({ "ai", "badges", "class", "member", "boss", "turn", "act", "eSpecies", "eLevel", "eHp", "eStatus", "eItem",
    "pSpecies", "pHp", "pStatus", "pAlive", "eAlive", "chosen", "effect", "power", "score", "tied", "scores",
    "koMoves", "result", "eStages", "pStages", "weather", "flags", "eMoves", "pMove", "pTeam", "eTeam" })

  local battles, errors = 0, 0
  local function fight(level, classId, record)
    local roster = Trainers.party(data, record)
    if type(roster) ~= "table" or #roster == 0 then return end
    local top = 0
    for _, m in ipairs(roster) do top = math.max(top, m.level or 0) end
    local badges = badgesFor(top)
    setBadges(badges)
    save.party = playerTeam(top)
    local b = Battle.new({ data = data, party = save.party, save = save, random = random,
      trainer = { class = record.class, classId = record.classId, memberId = record.id, name = record.name,
        party = roster, baseMoney = record.baseMoney, items = { unpack(record.items or {}) },
        attributes = record.attributes } })
    battles = battles + 1
    local boss = BOSSES[classId] and 1 or 0
    local member = tostring(record.id or record.member)
    local turn = 0
    while not b.over and turn < MAX_TURNS do
      if aliveCount(b.party) == 0 or aliveCount(b.enemyParty) == 0 then break end
      turn = turn + 1
      local e, p = b.enemy, b.player
      local em, kos = {}, {}
      for _, mv in ipairs(e.moves or {}) do
        em[#em + 1] = mv.id
        if (mv.pp or 0) > 0 and damage(b, e, p, mv.id) >= (p.hp or 0) then kos[#kos + 1] = mv.id end
      end
      local snap = { eSpecies = e.species, eLevel = e.level, eHp = pctHp(e), eStatus = e.status or "",
        eItem = e.item or "", pSpecies = p.species, pHp = pctHp(p), pStatus = p.status or "",
        pAlive = aliveCount(b.party), eAlive = aliveCount(b.enemyParty), eStages = stagesStr(b, "enemy"),
        pStages = stagesStr(b, "player"), weather = b.weather or "" }
      last, acted, chosenMove, aiMissed, rollMissed = nil, nil, nil, false, false
      local pMove = playerPick(b)
      local okTurn, events = pcall(b.takeTurn, b, { kind = "move", move = pMove })
      if not okTurn then
        errors = errors + 1
        say("ERROR %s %s %s: %s", level, classId, member, tostring(events))
        break
      end
      local act = acted and acted.kind or "move"
      -- what the enemy's own move did
      local result, mine = {}, false
      for _, ev in ipairs(events or {}) do
        if ev.kind == "move" then mine = ev.side == "enemy" end
        if mine and ev.kind == "message" and ev.text then
          local t = tostring(ev.text):lower()
          -- "It doesn't affect" is an immunity, "It didn't affect" a refusal
          if t:find("doesn't affect") then result.immune = true end
          if t:find("failed") or t:find("nothing happened") or t:find("no effect")
              or t:find("didn't affect") then result.failed = true end
          if t:find("missed") or t:find("avoid") then result.missed = true end
        end
      end
      if aiMissed then result.failed, result.aimiss = nil, true end
      if rollMissed and result.failed and not result.immune then result.failed, result.missed = nil, true end
      local rs = {}
      for k in pairs(result) do rs[#rs + 1] = k end
      table.sort(rs)
      local chosen, effect, power, score, tied, scores = "", "", "", "", "", ""
      if act == "move" then
        chosen = chosenMove or ""
        local def = chosen ~= "" and b:moveDef(chosen)
        effect, power = def and def.effect or "", def and def.power or 0
        if last then
          local lowest, parts, ties = math.huge, {}, {}
          for i in ipairs(last.moves) do lowest = math.min(lowest, last.scores[i] or 0) end
          for i, id in ipairs(last.moves) do
            local sc = last.scores[i] or 0
            local d = b:moveDef(id)
            parts[#parts + 1] = ("%s:%d:%d"):format(id, sc, d and d.power or 0)
            if sc == lowest then ties[#ties + 1] = id end
          end
          if lowest ~= math.huge then score = lowest end
          tied, scores = table.concat(ties, ","), table.concat(parts, "|")
        end
      elseif act == "item" then
        chosen = acted.item or ""
      end
      row({ level, badges, classId, member, boss, turn, act, snap.eSpecies, snap.eLevel, snap.eHp, snap.eStatus,
        snap.eItem, snap.pSpecies, snap.pHp, snap.pStatus, snap.pAlive, snap.eAlive, chosen, effect, power, score,
        tied, scores, table.concat(kos, ","), table.concat(rs, ","), snap.eStages, snap.pStages, snap.weather,
        last and last.flags or "", table.concat(em, ","), pMove or "", #b.party, #b.enemyParty })
      if b.pendingSwitch and not b.over then
        local idx = Battle.firstHealthy(b.party)
        if not idx then break end
        pcall(b.forcedReplacement, b, "player", idx)
      end
    end
    row({ level, badges, classId, member, boss, turn, "END", "", "", "", "", "", "", "", "",
      aliveCount(b.party), aliveCount(b.enemyParty), "", "", "", "", "", "", "", "", "", "", "", "", "", "",
      #b.party, #b.enemyParty })
  end

  local saved = { party = save.party, badges = save.player.badges, kanto = save.player.kantoBadges }
  local only = os.getenv("AUDIT_ONLY")
  if only == "" then only = nil end
  local ids = {}
  for classId in pairs(data.trainers.classes) do ids[#ids + 1] = classId end
  table.sort(ids)
  local levels = {}
  for l in (os.getenv("AUDIT_AI") or "crystal"):gmatch("[^,%s]+") do levels[#levels + 1] = l end
  local ok = true
  for _, level in ipairs(levels) do
    if not setLevel(level) then
      say("ERROR TRAINER AI %s: gleaming_ai is not installed or did not take it", level)
      ok = false
    else
      gen:setSeed(seed)
      math.randomseed(seed)
      love.math.setRandomSeed(seed)
      for _, classId in ipairs(ids) do
        if not only or classId:find(only) then
          local class = data.trainers.classes[classId]
          local members = {}
          for m in pairs(class.trainers or {}) do members[#members + 1] = m end
          table.sort(members, function(a, c)
            if type(a) == type(c) then return a < c end
            return tostring(a) < tostring(c)
          end)
          for _, m in ipairs(members) do
            local record = Trainers.lookup(data.trainers, class.index, m)
            if record then
              local okF, err = pcall(fight, level, classId, record)
              if not okF then
                errors = errors + 1
                say("ERROR %s %s %s: %s", level, classId, tostring(m), tostring(err))
              end
            end
          end
        end
      end
      say("TRAINER AI %s done: %d battles so far, %d errors", level, battles, errors)
      local stats = ai and ai.stats
      if stats then
        local parts = {}
        for reason, n in pairs(stats.dismissed or {}) do parts[#parts + 1] = reason .. " " .. n end
        table.sort(parts)
        say("stats %s: %d switches because nothing worked; moves set aside: %s", level,
          stats.stuckSwitches or 0, #parts > 0 and table.concat(parts, ", ") or "none")
        stats.stuckSwitches, stats.dismissed = 0, {}
        if stats.notNow then
          local nn = {}
          for reason, n in pairs(stats.notNow) do nn[#nn + 1] = reason .. " " .. n end
          table.sort(nn)
          local held = {}
          for reason, n in pairs(stats.held or {}) do held[#held + 1] = reason .. " " .. n end
          table.sort(held)
          say("stats %s: %d knock-outs taken first; not for now: %s; switches held: %s", level,
            stats.finished or 0, #nn > 0 and table.concat(nn, ", ") or "none",
            #held > 0 and table.concat(held, ", ") or "none")
          stats.finished, stats.notNow = 0, {}
          for k in pairs(stats.held or {}) do stats.held[k] = 0 end
        end
        if stats.sharp then
          local sp = {}
          for reason, n in pairs(stats.sharp) do sp[#sp + 1] = reason .. " " .. n end
          table.sort(sp)
          say("stats %s: SHARP %s", level, table.concat(sp, ", "))
          for k in pairs(stats.sharp) do stats.sharp[k] = 0 end
        end
      end
    end
  end
  out:close()
  save.party, save.player.badges, save.player.kantoBadges = saved.party, saved.badges, saved.kanto
  EngineAi.choose = choose
  Battle.enemyTrySwitchOrItem, Battle.enemyUseItem, Battle.switchEnemy, Battle.enemyMove =
    trySwitchOrItem, useItem, switchEnemy, enemyMove
  Battle.aiRandomFail = aiRandomFail
  Battle.accuracyRoll = accuracyRoll
  if ok and errors == 0 and battles > 0 then
    say("PASS %d battles", battles)
  else
    say("FAIL %d battles, %d errors", battles, errors)
    ok = false
  end
  finish(ok)
end
