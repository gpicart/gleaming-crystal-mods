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
--   AUDIT_PLAYER  a fixed player team, "SPECIES[/SLOT][@LEVEL][:MOVE,MOVE];...",
--                 at the trainer's top level without @; /SLOT (1, 2 or 3)
--                 is the ability's slot, with Gleaming Abilities installed.
--                 "abilities" names ABILITY_TEAMS (abilities PR 11): six
--                 Pokemon whose abilities stop moves, by tier
--   AUDIT_POLICY  how the player plays: "attack" (default, its strongest
--                 move) or "setup" (a move that raises its own Attack, Sp.
--                 Atk or Speed while that stage is under +6 and its HP is
--                 above half, then its strongest move): the set-up race
--                 SHARP answers (gleaming_ai PR 4), or "human" (PR 5):
--                 a player that switches, heals, puts to sleep and sets
--                 up, with its own team (HUMAN_TEAMS) unless AUDIT_PLAYER
--                 names one; see humanAct below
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
-- The human player's teams by the same tiers (--policy human): the stock
-- species, with moves a player picks for them, a sleep or paralysis move,
-- a set-up move and coverage on each team.
local HUMAN_TEAMS = {
  { 17, {
    "CYNDAQUIL:EMBER,QUICK_ATTACK,SMOKESCREEN,TACKLE",
    "PIDGEY:GUST,QUICK_ATTACK,SAND_ATTACK,TACKLE",
    "GEODUDE:ROCK_THROW,MAGNITUDE,DEFENSE_CURL,TACKLE",
    "MAREEP:THUNDERSHOCK,THUNDER_WAVE,TACKLE,GROWL",
    "BELLSPROUT:VINE_WHIP,SLEEP_POWDER,GROWTH,WRAP",
    "POLIWAG:WATER_GUN,HYPNOSIS,BUBBLE,POUND",
  } },
  { 35, {
    "QUILAVA:FLAME_WHEEL,QUICK_ATTACK,SWIFT,SMOKESCREEN",
    "PIDGEOTTO:WING_ATTACK,QUICK_ATTACK,STEEL_WING,SAND_ATTACK",
    "GRAVELER:ROCK_SLIDE,MAGNITUDE,DEFENSE_CURL,ROLLOUT",
    "FLAAFFY:THUNDERPUNCH,THUNDER_WAVE,HEADBUTT,COTTON_SPORE",
    "WEEPINBELL:RAZOR_LEAF,SLEEP_POWDER,GROWTH,SLUDGE_BOMB",
    "POLIWHIRL:BUBBLEBEAM,HYPNOSIS,BELLY_DRUM,BODY_SLAM",
  } },
  { 999, {
    "TYPHLOSION:FLAMETHROWER,THUNDERPUNCH,EARTHQUAKE,SWIFT",
    "PIDGEOT:WING_ATTACK,RETURN,STEEL_WING,SAND_ATTACK",
    "GOLEM:EARTHQUAKE,ROCK_SLIDE,CURSE,BODY_SLAM",
    "AMPHAROS:THUNDERBOLT,THUNDER_WAVE,FIRE_PUNCH,IRON_TAIL",
    "VICTREEBEL:RAZOR_LEAF,SLEEP_POWDER,SWORDS_DANCE,SLUDGE_BOMB",
    "POLIWRATH:SURF,HYPNOSIS,BELLY_DRUM,SUBMISSION",
  } },
}
-- The player's teams for the abilities' measure (--player abilities,
-- gleaming_abilities PR 11): an ability that stops a kind of move on each
-- (Volt Absorb, Levitate, Flash Fire, Water Absorb, Insomnia, Soundproof),
-- by the same tiers, with the moves Crystal gives them.
local ABILITY_TEAMS = {
  { 17, "CHINCHOU/1;GASTLY/1;GROWLITHE/2;WOOPER/2;DROWZEE/1;VOLTORB/1" },
  { 35, "LANTURN/1;HAUNTER/1;GROWLITHE/2;QUAGSIRE/2;HYPNO/1;ELECTRODE/1" },
  { 999, "LANTURN/1;MISDREAVUS/1;ARCANINE/2;QUAGSIRE/2;HYPNO/1;ELECTRODE/1" },
}
-- The human player's potions per battle, by the same tiers.
local HUMAN_POTIONS = { { 17, "POTION", 20 }, { 35, "SUPER_POTION", 50 }, { 999, "HYPER_POTION", 200 } }
local HUMAN_HEALS = 2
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
  -- Gleaming Abilities, when installed: the slots of AUDIT_PLAYER and what
  -- the player's ability stopped (abilities PR 11).
  local abilities = loader and loader.exports and loader.exports.gleaming_abilities
  local function abilityCall(name, ...)
    local fn = abilities and abilities[name]
    if type(fn) ~= "function" then return nil end
    local ok, r = pcall(fn, ...)
    return ok and r or nil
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
  local policy = os.getenv("AUDIT_POLICY")
  if policy == nil or policy == "" then policy = "attack" end
  local fixed = os.getenv("AUDIT_PLAYER")
  if fixed == "" then fixed = nil end
  local abilityTeams = fixed == "abilities"
  local function tierOf(list, level)
    for _, tier in ipairs(list) do if level <= tier[1] then return tier end end
    return list[#list]
  end
  local function playerTeam(level)
    local party = {}
    if not fixed and policy == "human" then
      local spec = table.concat(tierOf(HUMAN_TEAMS, level)[2], ";")
      for entry in spec:gmatch("[^;]+") do
        local sp, moves = entry:match("^([%w_]+):(.*)$")
        local m = assert(Mon.new(data, sp, level), "no species " .. sp)
        local ids = {}
        for id in moves:gmatch("[%w_]+") do
          assert(data.moves[id], "HUMAN_TEAMS: no move " .. id)
          ids[#ids + 1] = id
        end
        withMoves(m, ids)
        party[#party + 1] = m
      end
      return party
    end
    if fixed then
      local spec = abilityTeams and tierOf(ABILITY_TEAMS, level)[2] or fixed
      for entry in spec:gmatch("[^;]+") do
        local sp, slot, at, moves = entry:match("^%s*([%w_]+)/?(%d?)@?(%d*)%s*:?%s*(.*)$")
        local m = Mon.new(data, sp, tonumber(at) or level)
        if m and slot ~= "" then
          if not abilityCall("setSlot", m, tonumber(slot)) then
            error("AUDIT_PLAYER " .. entry .. ": Gleaming Abilities is not installed or refused the slot")
          end
        end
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

  -- ------------------------------------------------ the human player
  -- What a player who knows the game does (--policy human), reading only
  -- what a player sees: the trainer's Pokemon, its types, its HP and
  -- status, and the moves it has used.  In this order, each turn:
  --   1. a potion (HUMAN_HEALS per battle) at a third of HP or less;
  --   2. a switch, at most twice against the same trainer Pokemon and not
  --      two turns running, when the Pokemon out sleeps (more than one
  --      turn left is not known: any sleep), or when a type of the
  --      trainer's Pokemon hits it super effectively and a bench Pokemon
  --      above half HP takes both types at neutral or better;
  --   3. a sleep or paralysis move, once per trainer Pokemon with no status
  --      and above half HP, when its type does not refuse it;
  --   4. a set-up move (Attack, Sp. Atk, Speed, Curse, Belly Drum) to +2,
  --      above two thirds of HP;
  --   5. its strongest attack.
  -- After a faint it sends the Pokemon that hits the trainer's hardest.
  local SLEEPS = { EFFECT_SLEEP = true }
  local PARALYZES = { EFFECT_PARALYZE = true }
  local HUMAN_RAISES = { EFFECT_CURSE = "attack", EFFECT_BELLY_DRUM = "attack" }
  for k, v in pairs(RAISES) do HUMAN_RAISES[k] = v end
  local function typesOf(b, mon)
    if mon == b.player or mon == b.enemy then return b:battlerTypes(mon) end
    local def = b:speciesDef(mon)
    return (def and def.types) or mon.types or {}
  end
  local function worstAgainst(b, mon, fromTypes)
    local worst = 0
    for _, t in ipairs(fromTypes) do
      worst = math.max(worst, Damage.typeMultiplier(t, typesOf(b, mon), chart.matchups) or 10)
    end
    return worst
  end
  local function bestDamageFrom(b, mon)
    local best = 0
    for _, mv in ipairs(mon.moves or {}) do
      if (mv.pp or 0) > 0 then
        local def = b:moveDef(mv.id)
        if def and (def.power or 0) > 0 then
          local mult = Damage.typeMultiplier(def.type, typesOf(b, b.enemy), chart.matchups) or 10
          local d = def.power * mult
          for _, t in ipairs(typesOf(b, mon)) do if t == def.type then d = d * 1.5 end end
          if d > best then best = d end
        end
      end
    end
    return best
  end
  -- The bench Pokemon to send in: above `minShare` of its HP, taking the
  -- trainer's types at `maxTaken` or better, hitting hardest.
  local function humanBench(b, minShare, maxTaken)
    local pick, pickD
    for i, m in ipairs(b.party) do
      if m ~= b.player and (m.hp or 0) > 0 and not m.isEgg and (m.hp or 0) > maxHp(m) * minShare
          and worstAgainst(b, m, typesOf(b, b.enemy)) <= maxTaken then
        local d = bestDamageFrom(b, m)
        if not pickD or d > pickD then pick, pickD = i, d end
      end
    end
    return pick
  end
  local function humanAct(b, st)
    local p, e = b.player, b.enemy
    local pv = b:volatile(p)
    local locked = pv.chargeMove or pv.recharge or pv.rampageMove or pv.rolloutLock or pv.bideTurns
      or (b.forcedMove and b:forcedMove(p))
    if locked then return { kind = "move", move = playerPick(b) } end
    -- 1. a potion
    if st.heals > 0 and (p.hp or 0) * 3 <= maxHp(p) then
      st.heals = st.heals - 1
      p.hp = math.min(maxHp(p), (p.hp or 0) + st.potion[3])
      return { kind = "item", item = st.potion[2] }
    end
    -- 2. a switch
    local n = st.switchesVs[e] or 0
    if n < 2 and st.lastSwitch ~= st.turn and not (b.trapped and b:trapped(p)) then
      local index
      if p.status == "sleep" then
        index = humanBench(b, 0.5, 10)
      elseif worstAgainst(b, p, typesOf(b, e)) > 10 then
        index = humanBench(b, 0.5, 10)
      end
      if index then
        st.switchesVs[e] = n + 1
        st.lastSwitch = st.turn + 1
        return { kind = "switch", index = index }
      end
    end
    -- 3. sleep or paralysis
    if not e.status and (e.hp or 0) * 2 > maxHp(e) and not st.statused[e] then
      for _, mv in ipairs(p.moves or {}) do
        local def = (mv.pp or 0) > 0 and b:moveDef(mv.id)
        if def and (SLEEPS[def.effect] or PARALYZES[def.effect])
            and Damage.typeMultiplier(def.type, typesOf(b, e), chart.matchups) ~= 0
            and not (PARALYZES[def.effect] and def.type == "ELECTRIC"
              and worstAgainst(b, e, { "ELECTRIC" }) == 0) then
          st.statused[e] = true
          return { kind = "move", move = mv.id }
        end
      end
    end
    -- 4. a set-up move
    if (p.hp or 0) * 3 > maxHp(p) * 2 then
      for _, mv in ipairs(p.moves or {}) do
        local def = (mv.pp or 0) > 0 and b:moveDef(mv.id)
        local stat = def and HUMAN_RAISES[def.effect]
        if stat and ((b.stages.player or {})[stat] or 0) < 2 then return { kind = "move", move = mv.id } end
      end
    end
    -- 5. the strongest attack
    return { kind = "move", move = playerPick(b) }
  end
  local function humanReplacement(b)
    return humanBench(b, 0, 40) or Battle.firstHealthy(b.party)
  end

  local out = assert(io.open(os.getenv("AUDIT_OUT") or "/tmp/ai_report.tsv", "w"))
  local function row(t)
    for i = 1, #t do t[i] = tostring(t[i] == nil and "" or t[i]) end
    out:write(table.concat(t, "\t"), "\n")
  end
  row({ "ai", "badges", "class", "member", "boss", "turn", "act", "eSpecies", "eLevel", "eHp", "eStatus", "eItem",
    "pSpecies", "pHp", "pStatus", "pAlive", "eAlive", "chosen", "effect", "power", "score", "tied", "scores",
    "koMoves", "result", "eStages", "pStages", "weather", "flags", "eMoves", "pMove", "pTeam", "eTeam",
    "pAct", "pBenchAsleep", "pSleptBefore", "fresh", "baited", "pAbility", "eAbility", "pAbilitySeen",
    "stoppedBy" })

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
    -- The human player's memory of this battle, and what the report reads
    -- about the battle's past: the player's Pokemon put to sleep, the
    -- trainer's replacement on its first turn, the Pokemon that made
    -- Sucker Punch fail.
    local st = { heals = HUMAN_HEALS, potion = tierOf(HUMAN_POTIONS, top), switchesVs = {}, statused = {} }
    local sleptOnce, baited, fresh = {}, {}, false
    while not b.over and turn < MAX_TURNS do
      if aliveCount(b.party) == 0 or aliveCount(b.enemyParty) == 0 then break end
      turn = turn + 1
      -- The human player's action first: a potion is applied before the
      -- trainer chooses (as the game's bag does), so the snapshot reads
      -- the healed HP.
      local action
      if policy == "human" then
        st.turn = turn
        action = humanAct(b, st)
      else
        action = { kind = "move", move = playerPick(b) }
      end
      local e, p = b.enemy, b.player
      local em, kos = {}, {}
      -- What an ability would stop, read before the turn (abilities PR 11).
      local stops = {}
      local pAbility = abilityCall("active", b, p) or ""
      local eAbility = abilityCall("active", b, e) or ""
      local pSeen = abilityCall("seen", b, p) and 1 or 0
      -- A recharge turn is no move: what Crystal's AI scored is not used.
      local recharging = b:volatile(e).recharge ~= nil
      for _, mv in ipairs(e.moves or {}) do
        em[#em + 1] = mv.id
        stops[mv.id] = abilityCall("useless", b, e, p, mv.id)
        -- A move the player's ability stops is no knock-out.
        if (mv.pp or 0) > 0 and not stops[mv.id] and damage(b, e, p, mv.id) >= (p.hp or 0) then
          kos[#kos + 1] = mv.id
        end
      end
      local snap = { eSpecies = e.species, eLevel = e.level, eHp = pctHp(e), eStatus = e.status or "",
        eItem = e.item or "", pSpecies = p.species, pHp = pctHp(p), pStatus = p.status or "",
        pAlive = aliveCount(b.party), eAlive = aliveCount(b.enemyParty), eStages = stagesStr(b, "enemy"),
        pStages = stagesStr(b, "player"), weather = b.weather or "" }
      -- The player's bench asleep (the sleep clause), and whether the one
      -- out was asleep before and woke.
      local benchAsleep = 0
      for _, m in ipairs(b.party) do
        if m ~= p and (m.hp or 0) > 0 and m.status == "sleep" then benchAsleep = benchAsleep + 1 end
      end
      local sleptBefore = (sleptOnce[p] and p.status ~= "sleep") and 1 or 0
      local wasBaited = baited[p] and 1 or 0
      local isFresh = fresh and 1 or 0
      fresh = false
      last, acted, chosenMove, aiMissed, rollMissed = nil, nil, nil, false, false
      local pMove = action.kind == "move" and action.move or action.kind
      local okTurn, events = pcall(b.takeTurn, b, action)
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
      -- The trainer's Pokemon fell this turn (on a replacement's first turn:
      -- the pick was a poor one).
      if (e.hp or 0) <= 0 then result.fell = true end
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
        last and last.flags or "", table.concat(em, ","), pMove or "", #b.party, #b.enemyParty,
        action.kind, benchAsleep, sleptBefore, isFresh, wasBaited, pAbility, eAbility, pSeen,
        act == "move" and not recharging and stops[chosen] or "" })
      for _, m in ipairs(b.party) do if m.status == "sleep" then sleptOnce[m] = true end end
      if chosen == "SUCKER_PUNCH" and result.failed then baited[p] = true end
      if b.pendingSwitch and not b.over then
        local idx = policy == "human" and humanReplacement(b) or Battle.firstHealthy(b.party)
        if not idx then break end
        pcall(b.forcedReplacement, b, "player", idx)
      end
      if (e.hp or 0) <= 0 and b.enemy ~= e and (b.enemy.hp or 0) > 0 then fresh = true end
    end
    row({ level, badges, classId, member, boss, turn, "END", "", "", "", "", "", "", "", "",
      aliveCount(b.party), aliveCount(b.enemyParty), "", "", "", "", "", "", "", "", "", "", "", "", "", "",
      #b.party, #b.enemyParty, "", "", "", "", "", "", "", "", "" })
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
        if stats.replaced then
          local rp = stats.replaced
          say("stats %s: replacements after a faint: IMPROVED %d, SHARP %d, other than the engine's %d", level,
            rp.improved or 0, rp.sharp or 0, rp.changed or 0)
          rp.improved, rp.sharp, rp.changed = 0, 0, 0
        end
        if stats.items then
          local it = stats.items
          say("stats %s: heals by the last Pokemon %d, heals skipped as wasted %d, heals skipped with no danger %d",
            level, it.last or 0, it.wasted or 0, it.calm or 0)
          it.last, it.wasted, it.calm = 0, 0, 0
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
