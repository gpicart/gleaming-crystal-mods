-- The move screens drawn as the summary's Moves tab (docs/dev/ui-plan.md,
-- gleaming_party PR 4): src/MovesView.lua draws them, the engine keeps
-- every list's model and input.
--
--   learn     a fifth move: the engine's forget list (Gen2MoveDeleter with
--             layout "forget", pushed by Game2:learnMoveOn) and, in battle,
--             BattleState's own forget list (ForgetMoveList.draw on the
--             "choose-forget" phase); the move being learned is shown as a
--             fifth row
--   deleter   Blackthorn's Move Deleter (World:chooseMoveToDelete)
--   pp        an Ether's or a PP Up's move pick (the same Gen2MoveDeleter)
--   reminder  drawn for another mod's list through exports.drawMoveList
--             (Gleaming Comforts' RELEARN)
--
-- SUMMARY CRYSTAL gives Crystal's boxes back.  An error while drawing is
-- logged once and Crystal's box is drawn for that frame.
local here = (...):gsub("MovesScreen$", "")
local Summary = require(here .. "Summary")
local MovesView = require(here .. "MovesView")
local SummaryScreen = require(here .. "SummaryScreen")
local Party = require(here .. "Party")

local MovesScreen = {}

MovesScreen.TAG = "gleaming_party.moves"
MovesScreen.drawn = 0
MovesScreen.last = nil
-- What the next Gen2MoveDeleter is for, set around the engine's calls.
MovesScreen.pending = nil
MovesScreen.learning = nil

-- A row for each of `list`'s entries ({ id, pp } slots or bare ids).
function MovesScreen.rows(data, list, split, count)
  local Mon = require("src.battle.gen2.Mon")
  local defs = data and data.moves or {}
  local out = {}
  for i = 1, count or #list do
    local entry = list[i]
    if entry then
      local id = type(entry) == "table" and entry.id or entry
      local def = defs[id]
      out[i] = Summary.moveRow(entry, def, function(e)
        if type(e) == "table" and e.pp then return Mon.maxPpOf(e, data) end
        return def and def.pp or 0
      end, split and function(e, d) return SummaryScreen.category(split, data, e, d) end or nil)
    else
      out[i] = false
    end
  end
  return out
end

-- The view for `spec` = { mode, mon, list, cursor, offset, newMove }.
function MovesScreen.view(data, spec, split)
  local mon = spec.mon or {}
  local list = spec.list or {}
  local view = {
    mode = spec.mode, cursor = spec.cursor or 1, offset = spec.offset or 0,
    nickname = Party.mixedCase(mon.nickname or mon.name or mon.species or "?"),
    level = mon.level or 1,
    moves = MovesScreen.rows(data, list, split, spec.mode ~= "reminder" and 4 or #list),
  }
  if spec.newMove then view.newMove = MovesScreen.rows(data, { spec.newMove }, split, 1)[1] end
  return view
end

function MovesScreen.draw(kit, data, spec, split)
  local view = MovesScreen.view(data, spec, split and split() or nil)
  local list = MovesView.layout(kit, view)
  local Font = require("src.render.Font")
  local G = love.graphics
  G.push()
  if spec.dx then G.translate(spec.dx, 0) end
  local wasBattle = Font.useBattleExtra(true)
  local ok, err = pcall(kit.Draw.list, list, { text = SummaryScreen.drawText })
  Font.useBattleExtra(wasBattle)
  G.pop()
  G.setColor(1, 1, 1, 1)
  if not ok then error(err, 0) end
  MovesScreen.drawn = MovesScreen.drawn + 1
  MovesScreen.last = view
end

-- Runs `fn` with MovesScreen.pending = `mode`.
local function during(mode, fn, ...)
  local before = MovesScreen.pending
  MovesScreen.pending = mode
  local results = { pcall(fn, ...) }
  MovesScreen.pending = before
  if not results[1] then error(results[2], 0) end
  return unpack(results, 2)
end

function MovesScreen.install(Patch, kit, on, split, log)
  local failed = false
  local function guarded(original, self, drawMine, ...)
    if failed or not on() then return original(self, ...) end
    local ok, err = pcall(drawMine)
    if ok then return end
    if log then log("move screen: failed, Crystal's drawn: %s", tostring(err)) end
    failed = true
    love.graphics.setColor(1, 1, 1, 1)
    return original(self, ...)
  end

  local okW, World = pcall(require, "src.world.gen2.World")
  if okW and type(World) == "table" and World.chooseMoveToDelete then
    Patch.wrap(World, "chooseMoveToDelete", MovesScreen.TAG, function(original, self, ...)
      return during("deleter", original, self, ...)
    end)
  end
  local okG, Game2 = pcall(require, "src.core.Game2")
  if okG and type(Game2) == "table" and Game2.learnMoveOn then
    Patch.wrap(Game2, "learnMoveOn", MovesScreen.TAG, function(original, self, mon, moveId, onDone, ...)
      local mine = { mon = mon, move = moveId }
      MovesScreen.learning = mine
      return original(self, mon, moveId, function(...)
        if MovesScreen.learning == mine then MovesScreen.learning = nil end
        if onDone then return onDone(...) end
      end, ...)
    end)
  end

  local MoveDeleter = require("src.ui.gen2.MoveDeleter")
  Patch.wrap(MoveDeleter, "new", MovesScreen.TAG, function(original, game, opts, ...)
    local self = original(game, opts, ...)
    local learning = MovesScreen.learning
    if type(self) == "table" then
      -- Over the whole screen, as the summary: nothing of the map behind.
      if on() then self.isOpaque = true end
      if self.forget then
        self.gleamingMode = "learn"
        if learning and opts and learning.mon == opts.mon then self.gleamingNew = learning.move end
      else
        self.gleamingMode = MovesScreen.pending or "pp"
      end
    end
    return self
  end)
  Patch.wrap(MoveDeleter, "draw", MovesScreen.TAG, function(original, self, ...)
    return guarded(original, self, function()
      MovesScreen.draw(kit, self.game and self.game.data, {
        mode = self.gleamingMode or "pp", mon = self.mon, list = self.list, cursor = self.row,
        newMove = self.gleamingNew,
      }, split)
    end, ...)
  end)

  -- In battle the forget list is the battle screen's own.
  local okB, BattleState = pcall(require, "src.ui.gen2.BattleState")
  local ForgetMoveList = require("src.ui.gen2.ForgetMoveList")
  if okB and type(BattleState) == "table" and BattleState.drawBottom then
    Patch.wrap(BattleState, "drawBottom", MovesScreen.TAG, function(original, self, ...)
      local before, beforeDx = MovesScreen.battle, MovesScreen.battleDx
      local ox = ...
      MovesScreen.battle, MovesScreen.battleDx = self, (tonumber(ox) or 0) * 4
      local results = { pcall(original, self, ...) }
      MovesScreen.battle, MovesScreen.battleDx = before, beforeDx
      if not results[1] then error(results[2], 0) end
      return unpack(results, 2)
    end)
  end
  Patch.wrap(ForgetMoveList, "draw", MovesScreen.TAG, function(original, moves, cursor, ...)
    local state = MovesScreen.battle
    if not (state and state.phase == "choose-forget") then return original(moves, cursor, ...) end
    local learn = state.pendingLearn
    local mon = learn and state.battle and state.battle.party and state.battle.party[learn.index]
    return guarded(function(_, ...) return original(moves, cursor, ...) end, nil, function()
      MovesScreen.draw(kit, state.game and state.game.data, {
        mode = "learn", mon = mon, list = moves, cursor = cursor, newMove = learn and learn.move,
        dx = MovesScreen.battleDx,
      }, split)
    end, ...)
  end)
end

return MovesScreen
