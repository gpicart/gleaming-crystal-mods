-- The annex's scenes (docs/dev/frontier-plan.md, pull request 6): the
-- Battle Hall's desk, its room and the records, as Crystal's scripts (op
-- lists) whose steps the mod commands below take.
--
-- The desk: a challenge voided (a reset in the room) or resumed (saved
-- between two battles), or a new one: the rules, one Pokemon chosen from
-- the party, the game saved, the room.  The room: the type list, the
-- opponent walks in, the battle with the level-50 copies, the rank up,
-- until ten wins, a loss, or the challenge saved and left (B on the list).
-- Then the lobby and the points.
--
-- `deps` (main.lua): game(), store() (the mod's save), Hall, Copy, Pool,
-- Maps, HallTypes, Points, give(n), env() (Copy's env), kit() (Gleaming
-- UI's exports or nil), random(n) -> 0..n-1, types().
local Scenes = {}
local ArcadeScenesName = (...):gsub("Scenes$", "ArcadeScenes")

Scenes.VERB = "gleaming_frontier:annex"
Scenes.KEY = "hall"

-- At most 18 glyphs a line.
Scenes.TEXT = {
  hallHello = "Welcome to the\nBATTLE HALL!",
  hallRules = "Enter one POKéMON.\nIt battles at\vLv.50 and comes\nback unchanged."
    .. "\fBefore each of ten\nbattles, pick a\vtype to face."
    .. "\fEach win raises\nthat type's rank,\vand the foes get\ntougher.",
  hallAsk = "Would you like to\ntry the challenge?",
  hallChoose = "Which POKéMON will\nyou enter?",
  hallEgg = "An EGG can't\nbattle!",
  hallReset = "The ranks belong\nto another one.\f{MON} would\nstart them over.\vIs that OK?",
  hallSave = "Your progress will\nbe saved first.",
  hallThisWay = "Right this way!",
  hallLater = "Come back any\ntime!",
  hallVoid = "You didn't save\nlast time, so your\vchallenge is over.",
  hallWaiting = "We've been waiting\nfor you!",
  hallGone = "The POKéMON you\nentered isn't in\vyour party.\fYour challenge\nis over.",
  hallSaveAsk = "Save and end the\nchallenge for now?",
  hallSaved = "Your challenge is\nsaved. See you!",
  hallNext = "Battle {N} of 10:\n{TYPE}, Lv.{LV}!",
  hallRankUp = "{TYPE} rank {RANK}!\n+{BP} BP!",
  hallLost = "Your POKéMON can't\nbattle any more...",
  hallWon = "You won all ten\nbattles!",
  hallBp = "You earned {BP}!",
  hallNone = "No trainer for\nthat type today...",
  records = "BATTLE HALL\nStreak: {CUR}\vRecord: {TOP}\fThe ranks belong\nto {MON}.",
  recordsNone = "BATTLE HALL\nStreak: {CUR}\vRecord: {TOP}",
}

local function fill(text, values)
  return (text:gsub("{(%u+)}", function(k)
    local v = values and values[k]
    return v ~= nil and tostring(v) or "{" .. k .. "}"
  end))
end
Scenes.fill = fill

local function cmd(what, extra)
  local row = { op = "modcommand", verb = Scenes.VERB, args = { what } }
  if extra then row.args[2] = extra end
  return row
end

-- The scripts, keyed by Maps.key(name).  `Maps` gives the keys and cells.
function Scenes.scripts(Maps)
  local K = Maps.key
  local A = Maps.AT
  local s = {}
  local UP = 1
  local function toLobby()
    return { op = "warpfacing", facing = UP, group = Maps.GROUP, map = Maps.LOBBY_MAP,
      x = A.hallFront.x, y = A.hallFront.y }
  end
  s[K("close")] = { { op = "closetext" }, { op = "end" } }
  s[K("hallDesk")] = {
    { op = "faceplayer" }, { op = "opentext" }, cmd("hall_desk"),
    { op = "iffalse", script = K("close") }, { op = "closetext" },
    { op = "warpfacing", facing = UP, group = Maps.GROUP, map = Maps.HALL_MAP,
      x = A.roomEnter.x, y = A.roomEnter.y },
    { op = "sjump", script = K("hallRoom") },
  }
  -- Row 2 is the loop's start (hall_after answers it).
  s[K("hallRoom")] = {
    { op = "applymovement", object = 0, movement = K("playerIn") },
    { op = "opentext" }, cmd("hall_pick"), { op = "iffalse", script = K("hallLeave") }, { op = "closetext" },
    { op = "appear", object = Maps.OPPONENT },
    { op = "applymovement", object = Maps.OPPONENT, movement = K("opponentIn") },
    { op = "opentext" }, cmd("hall_battle"), { op = "iffalse", script = K("hallLost") }, { op = "closetext" },
    { op = "applymovement", object = Maps.OPPONENT, movement = K("opponentOut") },
    { op = "disappear", object = Maps.OPPONENT },
    { op = "opentext" }, cmd("hall_after"), { op = "closetext" },
    toLobby(), { op = "opentext" }, cmd("hall_over", "won"), { op = "closetext" }, { op = "end" },
  }
  Scenes.LOOP_ROW = 2
  s[K("hallLost")] = {
    { op = "closetext" }, toLobby(), { op = "opentext" }, cmd("hall_over", "lost"),
    { op = "closetext" }, { op = "end" },
  }
  s[K("hallLeave")] = {
    { op = "closetext" }, toLobby(), { op = "opentext" }, cmd("hall_saved"),
    { op = "closetext" }, { op = "end" },
  }
  s[K("records")] = { { op = "opentext" }, cmd("records"), { op = "closetext" }, { op = "end" } }
  require(ArcadeScenesName).scripts(Maps, s, cmd)
  return s
end

-- ------------------------------------------------------------ the steps

function Scenes.install(mod, deps)
  local Hall, Copy, Maps, Points = deps.Hall, deps.Copy, deps.Maps, deps.Points
  local S = require("src.script.gen2.Specials").shared

  local function state()
    local store = deps.store()
    local s = Hall.state(store and store:get(Scenes.KEY))
    if store then store:set(Scenes.KEY, s) end
    return s
  end
  local function say(vm, text, values) vm:showRaw(fill(text, values)) end
  local function ask(vm, text, values)
    S.showRawHeld(vm, fill(text, values))
    return coroutine.yield({ kind = "yesorno" }) and true or false
  end
  local function speciesName(species)
    local game = deps.game()
    local def = game and game.data.pokemon[species]
    return def and def.name or tostring(species)
  end
  local function monName(mon)
    return (mon and (mon.nickname or mon.name)) or speciesName(mon and mon.species)
  end
  -- Crystal's TryQuickSave (the overwrite question, then the save); it
  -- leaves its answer in scriptVar, which the caller sets again after.
  local function quickSave(vm)
    local H = require("src.script.gen2.Specials").HANDLERS or {}
    if not H.TryQuickSave then return true end
    H.TryQuickSave(vm)
    local saved = (vm.scriptVar or 0) ~= 0
    vm.scriptVar = 0
    return saved
  end
  local function silentSave(vm)
    local h = S.hooks(vm)
    if h.writeSave then return h.writeSave() ~= false end
    return false
  end
  local function roster()
    local game = deps.game()
    return require("src.core.gen2.BattleTower").roster(game and game.data)
  end

  local steps = {}

  -- The desk.  scriptVar 1: into the room.
  function steps.hall_desk(vm)
    local s = state()
    local game = deps.game()
    local a = s.active
    vm.scriptVar = 0
    if a and a.where == "room" then
      say(vm, Scenes.TEXT.hallVoid)
      Hall.finish(s, "void")
      return
    end
    if a and a.where == "saved" then
      say(vm, Scenes.TEXT.hallWaiting)
      local slot = Hall.ownerSlot(s, game.save.party)
      if not slot then
        say(vm, Scenes.TEXT.hallGone)
        Hall.finish(s, "void")
        return
      end
      a.slot, a.where = slot, "room"
      silentSave(vm)
      say(vm, Scenes.TEXT.hallThisWay)
      vm.scriptVar = 1
      return
    end
    say(vm, Scenes.TEXT.hallHello)
    if not ask(vm, Scenes.TEXT.hallAsk) then
      say(vm, Scenes.TEXT.hallRules)
      if not ask(vm, Scenes.TEXT.hallAsk) then return say(vm, Scenes.TEXT.hallLater) end
    end
    say(vm, Scenes.TEXT.hallChoose)
    local slot = S.block(vm, function(done)
      if not game.world:selectPartyMon("choose", function(index) done(index or false) end) then done(false) end
    end)
    local mon = slot and game.save.party[slot]
    if not mon then return say(vm, Scenes.TEXT.hallLater) end
    if mon.isEgg then return say(vm, Scenes.TEXT.hallEgg) end
    if s.owner and not Hall.isOwner(s, mon) and Hall.hasRanks(s) then
      if not ask(vm, Scenes.TEXT.hallReset, { MON = monName(mon) }) then return say(vm, Scenes.TEXT.hallLater) end
    end
    say(vm, Scenes.TEXT.hallSave)
    local before = Copy.deep(s)
    Hall.enter(s, mon)
    Hall.start(s, slot)
    if not quickSave(vm) then
      local store = deps.store()
      if store then store:set(Scenes.KEY, before) end
      return say(vm, Scenes.TEXT.hallLater)
    end
    say(vm, Scenes.TEXT.hallThisWay)
    vm.scriptVar = 1
  end

  -- The opponent of the next battle on `typeId`: a trainer of Crystal's
  -- Battle Tower and a set of the type, kept on the challenge.
  local function prepare(s, typeId)
    local a = s.active
    local r = roster()
    local count = r and #r.trainers or 0
    local index = count > 0 and Hall.pickTrainer(a, count, deps.random) or nil
    local rank = Hall.rank(s, typeId)
    local set = Hall.pickSet(deps.byType(), typeId, rank, a.last, deps.random)
    a.next = { type = typeId, trainer = index, set = set, rank = rank }
    local trainer = index and r.trainers[index + 1]
    local sprite = trainer and r.classSprites and r.classSprites[trainer.classId] or "SPRITE_YOUNGSTER"
    local world = deps.game().world
    if world.setObjectSprite then pcall(world.setObjectSprite, world, Maps.OPPONENT, sprite) end
    return set ~= nil
  end

  -- The type list.  scriptVar 1: a battle; 0: saved and leaving.
  function steps.hall_pick(vm)
    local s = state()
    local a = s.active
    vm.scriptVar = 0
    if not a then return end
    a.where = "room"
    local types = deps.types()
    while true do
      local last = 1
      for i, t in ipairs(types) do if t == a.lastType then last = i end end
      local picked = S.block(vm, function(done)
        local game = deps.game()
        local Screens = require("src.ui.Screens")
        local stack = game.stack
        local ok = pcall(Screens.push, game, deps.HallTypes.ID, {
          types = types, ranks = s.ranks, index = last, kit = deps.kit(),
          onChoose = function(id) if stack then stack:pop() end done(id) end,
          onCancel = function() if stack then stack:pop() end done(false) end,
        })
        if not ok then done(types[last]) end
      end)
      if picked then
        if prepare(s, picked) then
          a.lastType = picked
          vm.scriptVar = 1
          return
        end
        say(vm, Scenes.TEXT.hallNone)
      elseif ask(vm, Scenes.TEXT.hallSaveAsk) then
        a.where = "saved"
        a.next = nil
        local saved = quickSave(vm)
        vm.scriptVar = 0
        if saved then return end
        a.where = "room"
      end
    end
  end

  -- The battle.  scriptVar 1: won.
  function steps.hall_battle(vm)
    local s = state()
    local a = s.active
    vm.scriptVar = 0
    local n = a and a.next
    if not n then return end
    local game = deps.game()
    local data = game.data
    local env = deps.env()
    local set = deps.sets()[n.set]
    local level = Hall.level(n.rank)
    local foe = set and Copy.foe(set, level, Hall.share(n.rank, a.battle), env)
    local mine = Copy.entrant(game.save.party[a.slot], Hall.PLAYER_LEVEL, env)
    if not (foe and mine) then return end
    Hall.remember(a, n.set)
    if n.trainer then a.trainers[#a.trainers + 1] = n.trainer end
    say(vm, Scenes.TEXT.hallNext, { N = a.battle + 1, TYPE = deps.HallTypes.name(n.type), LV = level })
    local r = roster()
    local trainer = r and n.trainer and r.trainers[n.trainer + 1] or { name = "?", classId = "COOLTRAINERM" }
    local BattleTowerText = require("src.script.gen2.BattleTowerText")
    local line = 0
    local text = r and r.text
    if text and trainer.index then
      local set_ = BattleTowerText.set(text, trainer)
      if set_ and set_.mask then line = BattleTowerText.roll(set_, function(m) return deps.random(m) + 1 end) end
    end
    local function lineOf(kind)
      local ok, t = pcall(BattleTowerText.pick, r, trainer.index, kind, line)
      if ok and type(t) == "string" then return (t:gsub("{DONE}", ""):gsub("{PROMPT}", "")) end
      return nil
    end
    local greeting = lineOf(BattleTowerText.INTRO)
    if greeting then vm:showRaw(greeting) end
    local classes = data.trainers and data.trainers.classes or {}
    local class = classes[trainer.classId] or {}
    local className = class.name or trainer.classId
    local outcome = S.block(vm, function(done)
      local ok = game.world:startBattle({
        battleTower = true,
        party = { mine },
        trainer = {
          class = class.index or trainer.class, classId = trainer.classId, className = className,
          name = className and (className .. " " .. trainer.name) or trainer.name, trainerName = trainer.name,
          party = { foe }, baseMoney = 0, attributes = class.attributes, items = class.items,
          winText = lineOf(BattleTowerText.LOSS), lossText = lineOf(BattleTowerText.WIN),
          gleamingFrontier = "hall",
        },
      }, function(result) done(result or "lose") end)
      if not ok then done("lose") end
    end)
    a.next = nil
    vm.scriptVar = outcome == "win" and 1 or 0
  end

  -- After a win: the rank up; the loop again unless all ten are won.
  function steps.hall_after(vm)
    local s = state()
    local typeId = s.active and s.active.lastType
    if not typeId then return nil end
    local rank, points, done = Hall.win(s, typeId)
    say(vm, Scenes.TEXT.hallRankUp, { TYPE = deps.HallTypes.name(typeId), RANK = rank, BP = points })
    if done then return nil end
    return Scenes.LOOP_ROW
  end

  -- Back in the lobby: the challenge over and its points.
  function steps.hall_over(vm, how)
    local s = state()
    local points = Hall.finish(s, how == "won" and "won" or "lost")
    deps.give(points)
    say(vm, how == "won" and Scenes.TEXT.hallWon or Scenes.TEXT.hallLost)
    say(vm, Scenes.TEXT.hallBp, { BP = Points.text(points) })
    silentSave(vm)
  end

  function steps.hall_saved(vm)
    say(vm, Scenes.TEXT.hallSaved)
  end

  function steps.records(vm)
    local s = state()
    local values = { CUR = s.streak, TOP = s.record }
    if s.owner then
      values.MON = speciesName(s.owner.species)
      say(vm, Scenes.TEXT.records, values)
    else
      say(vm, Scenes.TEXT.recordsNone, values)
    end
  end

  local helpers = {
    S = S, say = say, ask = ask, quickSave = quickSave, silentSave = silentSave, roster = roster,
    speciesName = speciesName, monName = monName, fill = fill,
  }
  require(ArcadeScenesName).install(mod, deps, steps, helpers)

  Scenes.steps = steps
  mod.commands:register(Scenes.VERB, function(ctx, what, extra)
    local vm = ctx and ctx.vm
    local step = steps[what]
    if not (vm and step and deps.game()) then return nil end
    return step(vm, extra)
  end)
  return steps
end

return Scenes
