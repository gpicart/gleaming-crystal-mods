-- The basement's second part in the game (docs/dev/house-plan.md, pull
-- request 9): what the TM man, the Tutor Master and the trainer do when
-- talked to.  The rules are src/TmCounter.lua's and src/Trainer.lua's.
--
--   Counters.install(mod, deps) -> { state, ... }
--
-- deps: game(), services (Services.install's: openMart), find(id) (another
-- mod's exports or nil), kit() (gleaming_ui's exports or nil).
local base = (...):gsub("Counters$", "")
local Services = require(base .. "Services")
local TmCounter = require(base .. "TmCounter")
local Trainer = require(base .. "Trainer")
local ListBox = require(base .. "ListBox")
local Effort = require(base .. "Effort")

local Counters = {}

function Counters.install(mod, deps)
  local self = { state = {} }
  local function game() return deps.game() end
  local function S() return require("src.script.gen2.Specials").shared end
  local function find(id) return deps.find and deps.find(id) or nil end
  local function data() local g = game() return g and g.data or {} end
  local function money()
    local g = game()
    local player = g and g.save and g.save.player
    return player and tonumber(player.money) or 0
  end
  local function spend(n)
    local g = game()
    local player = g and g.save and g.save.player
    if player then player.money = math.max(0, (tonumber(player.money) or 0) - n) end
  end
  local function name(mon)
    local def = data().pokemon and data().pokemon[mon.species]
    return mon.nickname or (def and def.name) or tostring(mon.species)
  end
  local function ask(vm, text, labels, opts)
    return ListBox.ask(game(), S(), vm, text, labels, opts)
  end
  local function yesNo(vm, text)
    S().showRawHeld(vm, text)
    return coroutine.yield({ kind = "yesorno" }) and true or false
  end
  local function pick(vm, text)
    vm:showRaw(text)
    local _, mon = S().selectMon(vm, "choose")
    return mon
  end

  -- ---------------------------------------------------------- TM COUNTER

  function self.tmRows()
    local d = data()
    local lists = d.gen2Marts and d.gen2Marts.lists
    return TmCounter.rows(d.items, lists, function(move)
      local m = d.moves and d.moves[move]
      return m and m.power or 0
    end)
  end

  mod.commands:register(Services.TMS_TALK, function(ctx)
    local vm = ctx and ctx.vm
    local g = game()
    if not (vm and g and g.save) then return nil end
    vm:showRaw(Trainer.TEXT.tmsHello)
    local ids, prices = TmCounter.stock(self.tmRows(), Services.badges(g.save))
    self.state.tms = #ids
    deps.services.openMart(vm, { items = ids, prices = prices })
    return nil
  end)

  -- ---------------------------------------------------------- TUTOR MASTER

  function self.tutorMoves()
    local ms = find("gleaming_moveset")
    local tutors = ms and ms.Places and ms.Places.TUTORS
    local g = game()
    local okF, FieldMoves = pcall(require, "src.world.gen2.FieldMoves")
    return Trainer.tutorMoves(tutors, function(spawn)
      return okF and g and g.save and FieldMoves.hasVisitedSpawn(g.save, spawn) or false
    end)
  end

  local function teach(vm, move)
    local g = game()
    local def = data().moves and data().moves[move]
    local okT, MoveTutor = pcall(require, "src.ui.gen2.MoveTutor")
    if not (g and g.stack and def and okT) then return false end
    return S().block(vm, function(done)
      g.stack:push(MoveTutor.new(g, { move = move, moveName = def.name or move,
        onDone = function(ok) done(ok and true or false) end }))
    end) and true or false
  end

  mod.commands:register(Services.TUTOR_TALK, function(ctx)
    local vm = ctx and ctx.vm
    local g = game()
    if not (vm and g) then return nil end
    vm:showRaw(Trainer.TEXT.tutorHello)
    local moves = self.tutorMoves()
    -- gleaming_moveset's egg-move tutor, free here: the EGG MOVE row.
    local ms = find("gleaming_moveset")
    local eggTutor = ms and ms.eggTutor
    self.state.tutor = { offered = #moves, egg = eggTutor ~= nil }
    if #moves == 0 and not eggTutor then
      vm:showRaw(Trainer.TEXT.tutorNone)
      return nil
    end
    local labels = {}
    for i, m in ipairs(moves) do
      local def = data().moves and data().moves[m.move]
      labels[i] = def and def.name or m.move
    end
    if eggTutor then labels[#labels + 1] = Trainer.EGG_ROW end
    local row = ask(vm, Trainer.TEXT.tutorWhich, labels)
    if row >= 1 and moves[row] then
      self.state.tutor.move = moves[row].move
      self.state.tutor.taught = teach(vm, moves[row].move)
    elseif eggTutor and row == #labels then
      self.state.tutor.eggMove = eggTutor(vm, { price = 0 })
      return nil
    end
    vm:showRaw(Trainer.TEXT.tutorBye)
    return nil
  end)

  -- ---------------------------------------------------------- TRAINER

  -- EFFORT: the price asked, a Pokemon, the editor, then the money.
  function self.effort(vm)
    local evs = find("gleaming_evs")
    local kit = deps.kit and deps.kit()
    local g = game()
    if not (evs and kit and g and g.stack) then return "off" end
    local price = Trainer.EFFORT_PRICE
    if not yesNo(vm, Trainer.line("effort", { PRICE = Trainer.thousands(price) })) then return "no" end
    if money() < price then vm:showRaw(Trainer.TEXT.poor) return "poor" end
    local mon = pick(vm, Trainer.TEXT.effortWhich)
    if not mon then return "none" end
    if mon.isEgg then vm:showRaw(Trainer.TEXT.effortEgg) return "egg" end
    local d = data()
    local function preview(e)
      local copy = {}
      for k, v in pairs(mon) do copy[k] = v end
      copy.stats = nil
      local ok = pcall(evs.set, copy, e, nil, d)
      return ok and copy.stats or mon.stats
    end
    local current = evs.get(mon, d)
    local level = mon.level
    local picked = S().block(vm, function(done)
      g.stack:push(Effort.new(g, { kit = kit, name = name(mon):upper(), level = level, evs = current,
        base = mon.stats, stats = preview, onDone = function(e) done({ evs = e }) end }))
    end) or {}
    if not picked.evs then vm:showRaw(Trainer.TEXT.effortSame) return "same" end
    if money() < price then vm:showRaw(Trainer.TEXT.poor) return "poor" end
    evs.set(mon, picked.evs, nil, d)
    spend(price)
    vm:showRaw(Trainer.line("effortDone", { NAME = name(mon) }))
    return "set"
  end

  -- HYPER TRAIN: one stat or all six, a Pokemon; free.
  function self.hyper(vm)
    local ivs = find("gleaming_ivs")
    if not ivs then return "off" end
    vm:showRaw(Trainer.TEXT.hyperHello)
    local how = ask(vm, Trainer.TEXT.hyperHow, Trainer.HYPER_ROWS)
    if how < 1 then return "no" end
    local mon = pick(vm, Trainer.TEXT.hyperWhich)
    if not mon then return "none" end
    if mon.isEgg then vm:showRaw(Trainer.TEXT.hyperEgg) return "egg" end
    local d = data()
    local now = ivs.get(mon, d) or {}
    local stat
    if how == 1 then
      local labels = {}
      for i, k in ipairs(Trainer.STATS) do
        labels[i] = ("%-8s %2d"):format(Trainer.STAT_NAMES[k], tonumber(now[k]) or 0)
      end
      local row = ask(vm, Trainer.TEXT.hyperStat, labels)
      stat = Trainer.STATS[row]
      if not stat then return "none" end
    end
    local new = Trainer.hyper(now, stat, ivs.MAX or 31)
    if not new then vm:showRaw(Trainer.line("hyperMaxed", { NAME = name(mon) })) return "maxed" end
    ivs.set(mon, new, d)
    vm:showRaw(Trainer.line("hyperDone", { NAME = name(mon) }))
    return stat and ("one:" .. stat) or "all"
  end

  -- MINT TEA: gleaming_natures' Flower Shop talk, in his words.
  function self.tea(vm)
    local natures = find("gleaming_natures")
    if not (natures and natures.tea) then return "off" end
    return natures.tea(vm, { lines = Trainer.TEA_LINES })
  end

  -- NICKNAME: free, the Name Rater's rule.
  function self.nickname(vm)
    local g = game()
    local mon = pick(vm, Trainer.TEXT.nickWhich)
    if not mon then return "none" end
    if mon.isEgg then vm:showRaw(Trainer.TEXT.nickEgg) return "egg" end
    local current = name(mon)
    vm:setStringBuffer(current)
    if Trainer.traded(mon, g and g.save and g.save.player) then vm:showRaw(Trainer.TEXT.nickTraded) return "traded" end
    vm:showRaw(Trainer.TEXT.nickWhat)
    local h = S().hooks(vm)
    local new = h.renameMon and S().block(vm, function(done) h.renameMon(mon, done) end) or nil
    if not new or tostring(new):match("^%s*$") or new == current then
      vm:setStringBuffer(current)
      vm:showRaw(Trainer.TEXT.nickSame)
      return "same"
    end
    mon.nickname = new
    vm:setStringBuffer(new)
    vm:showRaw(Trainer.TEXT.nickDone)
    return "renamed"
  end

  mod.commands:register(Services.TRAINER_TALK, function(ctx)
    local vm = ctx and ctx.vm
    local g = game()
    if not (vm and g and g.save) then return nil end
    local rows = Trainer.rows(function(id) return find(id) ~= nil end)
    local text = Trainer.TEXT.trainerHello
    self.state.trainer = {}
    for _ = 1, 50 do
      local row = rows[ask(vm, text, rows)]
      if not row then break end
      local result
      if row == "EFFORT" then result = self.effort(vm)
      elseif row == "HYPER TRAIN" then result = self.hyper(vm)
      elseif row == "MINT TEA" then result = self.tea(vm)
      else result = self.nickname(vm) end
      self.state.trainer[#self.state.trainer + 1] = row .. ":" .. tostring(result)
      text = Trainer.TEXT.trainerMore
    end
    vm:showRaw(Trainer.TEXT.trainerBye)
    return nil
  end)

  return self
end

return Counters
