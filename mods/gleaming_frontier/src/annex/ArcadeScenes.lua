-- The Battle Arcade's scenes (docs/dev/frontier-plan.md, pull request 7),
-- beside the Hall's in src/annex/Scenes.lua: the desk (three Pokemon, the
-- game saved), the room (before each of seven battles the roulette, its
-- panel on that battle, the battle with level-50 copies), the records.
-- The steps share the Hall's mod command and helpers.
local Hall = require((...):gsub("ArcadeScenes$", "Hall"))

local ArcadeScenes = {}

ArcadeScenes.KEY = "arcade"

-- At most 18 glyphs a line.
ArcadeScenes.TEXT = {
  arcadeHello = "Welcome to the\nBATTLE ARCADE!",
  arcadeRules = "Enter three\nPOKéMON. They\vbattle at Lv.50\nand come back\vunchanged."
    .. "\fBefore each of\nseven battles, the\vroulette spins."
    .. "\fWhere it stops\nchanges that\vbattle, for good\nor for bad!",
  arcadeAsk = "Would you like to\ntry the challenge?",
  arcadeChoose = "Choose POKéMON\nnumber {N}.",
  arcadeEgg = "An EGG can't\nbattle!",
  arcadeTwice = "That POKéMON is\nalready entered!",
  arcadeSave = "Your progress will\nbe saved first.",
  arcadeThisWay = "Right this way!",
  arcadeLater = "Come back any\ntime!",
  arcadeVoid = "You didn't save\nlast time, so your\vchallenge is over.",
  arcadeWaiting = "We've been waiting\nfor you!",
  arcadeGone = "A POKéMON you\nentered isn't in\vyour party.\fYour challenge\nis over.",
  arcadeNext = "Battle {N} of 7\nis next. Go on?",
  arcadeSaveAsk = "Save and end the\nchallenge for now?",
  arcadeSaved = "Your challenge is\nsaved. See you!",
  arcadeSpin = "Battle {N} of 7!\nThe roulette...",
  arcadeLanded = "{SAYS}!",
  arcadeTouched = "It did nothing\nthis time...",
  arcadeBp = "{BP} BP so far.",
  arcadeWin = "+{BP} BP!",
  arcadeLost = "Your POKéMON can't\nbattle any more...",
  arcadeWon = "You won all seven\nbattles!",
  arcadeEarned = "You earned {BP}!",
  records = "BATTLE ARCADE\nStreak: {CUR}\vRecord: {TOP}",
}

-- The room's scripts, into `s` (keyed by Maps.key), `cmd(what, extra)` the
-- mod command's row.
function ArcadeScenes.scripts(Maps, s, cmd)
  local K = Maps.key
  local A = Maps.AT
  local UP = 1
  local function toLobby()
    return { op = "warpfacing", facing = UP, group = Maps.GROUP, map = Maps.LOBBY_MAP,
      x = A.arcadeFront.x, y = A.arcadeFront.y }
  end
  s[K("arcadeDesk")] = {
    { op = "faceplayer" }, { op = "opentext" }, cmd("arcade_desk"),
    { op = "iffalse", script = K("close") }, { op = "closetext" },
    { op = "warpfacing", facing = UP, group = Maps.GROUP, map = Maps.ARCADE_MAP,
      x = A.roomEnter.x, y = A.roomEnter.y },
    { op = "sjump", script = K("arcadeRoom") },
  }
  -- Row 2 is the loop's start (arcade_after answers it).
  s[K("arcadeRoom")] = {
    { op = "applymovement", object = 0, movement = K("playerIn") },
    { op = "opentext" }, cmd("arcade_next"), { op = "iffalse", script = K("arcadeLeave") }, { op = "closetext" },
    { op = "appear", object = Maps.OPPONENT },
    { op = "applymovement", object = Maps.OPPONENT, movement = K("opponentIn") },
    { op = "opentext" }, cmd("arcade_spin"), cmd("arcade_battle"),
    { op = "iffalse", script = K("arcadeLost") }, { op = "closetext" },
    { op = "applymovement", object = Maps.OPPONENT, movement = K("opponentOut") },
    { op = "disappear", object = Maps.OPPONENT },
    { op = "opentext" }, cmd("arcade_after"), { op = "closetext" },
    toLobby(), { op = "opentext" }, cmd("arcade_over", "won"), { op = "closetext" }, { op = "end" },
  }
  ArcadeScenes.LOOP_ROW = 2
  s[K("arcadeLost")] = {
    { op = "closetext" }, toLobby(), { op = "opentext" }, cmd("arcade_over", "lost"),
    { op = "closetext" }, { op = "end" },
  }
  s[K("arcadeLeave")] = {
    { op = "closetext" }, toLobby(), { op = "opentext" }, cmd("arcade_saved"),
    { op = "closetext" }, { op = "end" },
  }
end

-- The steps, into the Hall's `steps`; `h` the Hall's helpers.
function ArcadeScenes.install(mod, deps, steps, h)
  local Copy, Maps, Points = deps.Copy, deps.Maps, deps.Points
  local Arcade = deps.Arcade
  local S, say, ask = h.S, h.say, h.ask
  local T = ArcadeScenes.TEXT
  local field -- the panel's weather or stage, for the battle about to open

  local function state()
    local store = deps.store()
    local s = Arcade.state(store and store:get(ArcadeScenes.KEY))
    if store then store:set(ArcadeScenes.KEY, s) end
    return s
  end
  ArcadeScenes.state = state

  local slotsOf = ArcadeScenes.slotsOf

  -- The desk.  scriptVar 1: into the room.
  function steps.arcade_desk(vm)
    local s = state()
    local game = deps.game()
    local a = s.active
    vm.scriptVar = 0
    if a and a.where == "room" then
      say(vm, T.arcadeVoid)
      Arcade.finish(s, "void")
      return
    end
    if a and a.where == "saved" then
      say(vm, T.arcadeWaiting)
      local slots = slotsOf(a.owners, game.save.party)
      if not slots then
        say(vm, T.arcadeGone)
        Arcade.finish(s, "void")
        return
      end
      a.slots, a.where = slots, "room"
      h.silentSave(vm)
      say(vm, T.arcadeThisWay)
      vm.scriptVar = 1
      return
    end
    say(vm, T.arcadeHello)
    if not ask(vm, T.arcadeAsk) then
      say(vm, T.arcadeRules)
      if not ask(vm, T.arcadeAsk) then return say(vm, T.arcadeLater) end
    end
    local slots, owners = {}, {}
    while #slots < Arcade.PARTY do
      say(vm, T.arcadeChoose, { N = #slots + 1 })
      local slot = S.block(vm, function(done)
        if not game.world:selectPartyMon("choose", function(index) done(index or false) end) then done(false) end
      end)
      local mon = slot and game.save.party[slot]
      if not mon then return say(vm, T.arcadeLater) end
      local twice = false
      for _, x in ipairs(slots) do if x == slot then twice = true end end
      if mon.isEgg then
        say(vm, T.arcadeEgg)
      elseif twice then
        say(vm, T.arcadeTwice)
      else
        slots[#slots + 1], owners[#owners + 1] = slot, Hall.ownerOf(mon)
      end
    end
    say(vm, T.arcadeSave)
    local before = Copy.deep(s)
    Arcade.start(s, slots, owners)
    if not h.quickSave(vm) then
      local store = deps.store()
      if store then store:set(ArcadeScenes.KEY, before) end
      return say(vm, T.arcadeLater)
    end
    say(vm, T.arcadeThisWay)
    vm.scriptVar = 1
  end

  -- Before a battle: go on, or save and leave.  scriptVar 1: go on.  The
  -- opponent is drawn here so it walks in wearing its class.
  local function prepare(s)
    local a = s.active
    local r = h.roster()
    local count = r and #r.trainers or 0
    local index = count > 0 and Hall.pickTrainer(a, count, deps.random) or nil
    local picks = ArcadeScenes.pickTeam(deps.sets(), Arcade.tiers(a.streak), a.last, deps.random)
    a.next = { trainer = index, sets = picks }
    local trainer = index and r.trainers[index + 1]
    local sprite = trainer and r.classSprites and r.classSprites[trainer.classId] or "SPRITE_YOUNGSTER"
    local world = deps.game().world
    if world.setObjectSprite then pcall(world.setObjectSprite, world, Maps.OPPONENT, sprite) end
    return #picks > 0
  end

  function steps.arcade_next(vm)
    local s = state()
    local a = s.active
    vm.scriptVar = 0
    if not a then return end
    a.where = "room"
    if a.battle > 0 and not ask(vm, T.arcadeNext, { N = a.battle + 1 }) then
      if ask(vm, T.arcadeSaveAsk) then
        a.where = "saved"
        a.next = nil
        local saved = h.quickSave(vm)
        vm.scriptVar = 0
        if saved then return end
        a.where = "room"
      end
    end
    if prepare(s) then vm.scriptVar = 1 end
  end

  -- The roulette: the board, shuffled, the cursor stopped by A; the panel
  -- kept for the battle.
  function steps.arcade_spin(vm)
    local s = state()
    local a = s.active
    if not (a and a.next) then return end
    say(vm, T.arcadeSpin, { N = a.battle + 1 })
    local board = Arcade.shuffle(Arcade.board(a.streak, deps.hasHail()), deps.random)
    local game = deps.game()
    local id = S.block(vm, function(done)
      local Screens = require("src.ui.Screens")
      local stack = game.stack
      local ok = pcall(Screens.push, game, deps.ArcadeBoard.ID, {
        board = board, speed = Arcade.speed(Arcade.challengeOf(a.streak)), battle = a.battle + 1,
        start = deps.random(#board) + 1, kit = deps.kit(),
        onStop = function(panelId) if stack then stack:pop() end done(panelId) end,
      })
      if not ok then done(board[deps.random(#board) + 1]) end
    end)
    a.next.panel = id
    local panel = Arcade.panel(id) or Arcade.panel("NOTHING")
    say(vm, T.arcadeLanded, { SAYS = Arcade.says(panel) })
    if panel.def.bp then
      Arcade.applyPoints(panel, a)
      say(vm, T.arcadeBp, { BP = a.points })
    end
  end

  -- The two teams of the next battle under its panel: the copies at the
  -- panel's levels, swapped, then hit.
  local function teams(vm, a, n, panel)
    local game = deps.game()
    local data, env = game.data, deps.env()
    local levels = Arcade.levels(panel)
    local share = Arcade.share(a.streak, a.battle)
    local all = deps.sets()
    local foes, mine = {}, {}
    for _, i in ipairs(n.sets or {}) do
      local foe = all[i] and Copy.foe(all[i], levels.foe, share, env)
      if foe then foes[#foes + 1] = foe end
      a.last[#a.last + 1] = i
    end
    while #a.last > Arcade.PARTY * 3 do table.remove(a.last, 1) end
    for _, slot in ipairs(a.slots or {}) do
      local mon = game.save.party[slot]
      local copy = mon and Copy.entrant(mon, levels.player, env)
      if copy then mine[#mine + 1] = copy end
    end
    if #foes == 0 or #mine == 0 then return nil end
    mine, foes = Arcade.swap(panel, mine, foes)
    local touched = Arcade.applyMons(panel, { player = mine, foe = foes }, {
      typesOf = function(mon) local d = data.pokemon[mon.species] return d and d.types end,
      random = deps.random,
    })
    if panel.def.mons and touched == 0 then say(vm, T.arcadeTouched) end
    return mine, foes
  end

  -- The trainer's record and its lines (Crystal's Battle Tower texts).
  local function lines(trainer)
    local r = h.roster()
    local BattleTowerText = require("src.script.gen2.BattleTowerText")
    local line = 0
    if r and r.text and trainer.index then
      local set = BattleTowerText.set(r.text, trainer)
      if set and set.mask then line = BattleTowerText.roll(set, function(m) return deps.random(m) + 1 end) end
    end
    return function(kind)
      local ok, t = pcall(BattleTowerText.pick, r, trainer.index, kind, line)
      if ok and type(t) == "string" then return (t:gsub("{DONE}", ""):gsub("{PROMPT}", "")) end
      return nil
    end, BattleTowerText
  end

  -- The battle.  scriptVar 1: won.
  function steps.arcade_battle(vm)
    local s = state()
    local a = s.active
    vm.scriptVar = 0
    local n = a and a.next
    if not n then return end
    local game = deps.game()
    local panel = Arcade.panel(n.panel) or Arcade.panel("NOTHING")
    local mine, foes = teams(vm, a, n, panel)
    if not mine then return end
    if n.trainer then a.trainers[#a.trainers + 1] = n.trainer end
    field = Arcade.field(panel)
    local r = h.roster()
    local trainer = r and n.trainer and r.trainers[n.trainer + 1] or { name = "?", classId = "COOLTRAINERM" }
    local lineOf, BattleTowerText = lines(trainer)
    local greeting = lineOf(BattleTowerText.INTRO)
    if greeting then vm:showRaw(greeting) end
    local classes = game.data.trainers and game.data.trainers.classes or {}
    local class = classes[trainer.classId] or {}
    local className = class.name or trainer.classId
    local outcome = S.block(vm, function(done)
      local ok = game.world:startBattle({
        battleTower = true,
        party = mine,
        trainer = {
          class = class.index or trainer.class, classId = trainer.classId, className = className,
          name = className and (className .. " " .. trainer.name) or trainer.name, trainerName = trainer.name,
          party = foes, baseMoney = 0, attributes = class.attributes, items = class.items,
          winText = lineOf(BattleTowerText.LOSS), lossText = lineOf(BattleTowerText.WIN),
          gleamingFrontier = "arcade",
        },
      }, function(result) done(result or "lose") end)
      if not ok then done("lose") end
    end)
    field = nil
    a.next = nil
    vm.scriptVar = outcome == "win" and 1 or 0
  end

  -- After a win: the points; the loop again unless all seven are won.
  function steps.arcade_after(vm)
    local s = state()
    if not s.active then return nil end
    local points, done = Arcade.win(s)
    say(vm, T.arcadeWin, { BP = points })
    if done then return nil end
    return ArcadeScenes.LOOP_ROW
  end

  function steps.arcade_over(vm, how)
    local s = state()
    local points = Arcade.finish(s, how == "won" and "won" or "lost")
    deps.give(points)
    say(vm, how == "won" and T.arcadeWon or T.arcadeLost)
    say(vm, T.arcadeEarned, { BP = Points.text(points) })
    h.silentSave(vm)
  end

  function steps.arcade_saved(vm)
    say(vm, T.arcadeSaved)
  end

  -- The board: the Hall's lines, then the Arcade's.
  local hallRecords = steps.records
  function steps.records(vm)
    if hallRecords then hallRecords(vm) end
    local s = state()
    say(vm, T.records, { CUR = s.streak, TOP = s.record })
  end

  -- The weather or the stat stage of the panel on the battle as it opens.
  ArcadeScenes.STAT_NAMES = { attack = "ATTACK", defense = "DEFENSE", speed = "SPEED" }
  mod.events:on("battle.started", function(p)
    local b = p and p.battle
    if type(b) == "table" and b.battle then b = b.battle end
    if not (field and type(b) == "table" and b.stages) then return end
    local f = field
    field = nil
    pcall(ArcadeScenes.applyField, b, f)
  end)
end

function ArcadeScenes.applyField(b, f)
  local Effects = require("src.battle.gen2.Effects")
  if f.weather then
    b.weather = f.weather
    b.weatherTurns = Effects.WEATHER_TURNS or 5
    local label = (Effects.WEATHER_START_TEXT or {})[f.weather]
    local text = label and b.romText and b:romText(label) or nil
    if b.emit then b:emit({ kind = "weather", weather = f.weather, text = text }) end
  end
  for side, stats in pairs(f.stages or {}) do
    local mon = side == "enemy" and b.enemy or b.player
    for stat, n in pairs(stats) do
      b.stages[side][stat] = math.min(6, (b.stages[side][stat] or 0) + n)
      local name = mon and b.battlerName and b:battlerName(mon) or "?"
      if b.emit then
        b:emit({ kind = "message",
          text = ("%s's\n%s rose!"):format(name, ArcadeScenes.STAT_NAMES[stat] or stat) })
      end
    end
  end
end

-- The party slots of the entered three (`owners`, Hall.ownerOf's), or nil
-- when one is missing.
function ArcadeScenes.slotsOf(owners, party)
  local slots, used = {}, {}
  for i, o in ipairs(owners or {}) do
    for j, mon in ipairs(party or {}) do
      if not used[j] and not (type(mon) == "table" and mon.isEgg) and Hall.isOwner({ owner = o }, mon) then
        slots[i], used[j] = j, true
        break
      end
    end
    if not slots[i] then return nil end
  end
  return #slots == 3 and slots or nil
end

-- Three sets (their indexes in `sets`) of `tiers`, none of `last` while
-- others are left, no species twice.  `random(n)` -> 0..n-1.
function ArcadeScenes.pickTeam(sets, tiers, last, random)
  local want = {}
  for _, t in ipairs(tiers or {}) do want[t] = true end
  local skip = {}
  for _, i in ipairs(last or {}) do skip[i] = true end
  local function pool(rule)
    local out = {}
    for i, set in ipairs(sets or {}) do
      if want[set.tier] and not (rule and skip[i]) then out[#out + 1] = i end
    end
    return out
  end
  local picks, species = {}, {}
  for _, rule in ipairs({ true, false }) do
    local p = pool(rule)
    while #picks < 3 and #p > 0 do
      local k = random(#p) + 1
      local i = table.remove(p, k)
      local sp = sets[i].species
      if not species[sp] then
        picks[#picks + 1], species[sp] = i, true
      end
    end
    if #picks >= 3 then break end
  end
  return picks
end

return ArcadeScenes
