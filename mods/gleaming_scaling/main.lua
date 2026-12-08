-- Gleaming Scaling: trainers' and wild Pokemon's levels follow the
-- player's team (docs/dev/ai-scaling-difficulty-plan.md).
--
-- This file only puts the pieces in place:
--   * the options: LEVEL SCALING (OFF / BOSSES / ALL) and SCALE FROM
--     (PARTY / PARTY+BOX), read when each team is built, so a change
--     counts from the next battle, with no restart;
--   * the `trainer.party` hook: the team Crystal built goes up as
--     src/Scaling.lua says, before the battle reads its stats.
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Scaling = require(src .. "Scaling")
  local Mon = require("src.battle.gen2.Mon")

  mod.options:define({
    { key = "levelScaling", type = "choice", label = "LEVEL SCALING", default = Scaling.BOSSES,
      choices = { { "OFF", Scaling.OFF }, { "BOSSES", Scaling.BOSSES }, { "ALL", Scaling.ALL } } },
    { key = "scaleFrom", type = "choice", label = "SCALE FROM", default = Scaling.PARTY,
      choices = { { "PARTY", Scaling.PARTY }, { "PARTY+BOX", Scaling.BOXES } } },
  })

  local game
  mod.events:on("game.ready", function(payload) game = payload and payload.game end)

  -- A Pokemon at its new level: its experience, the level's moves unless
  -- the trainer was given its own, and full health at the new stats.
  local function rebuild(data, mon, level, keepMoves)
    local def = data.pokemon and data.pokemon[mon.species]
    if not def then return end
    mon.level = level
    mon.experience = Mon.experienceForLevel(Mon.growthFor(data, def.growthRate), level)
    if not keepMoves then mon.moves = Mon.movesAtLevel(def, level, data.moves) end
    mon.hp = nil
    Mon.refreshStats(mon, data)
  end

  mod.hooks:wrap("trainer.party", function(nextFn, classId, memberId, party)
    party = nextFn(classId, memberId, party)
    local data = game and game.data
    local save = game and game.save
    if not (data and save and type(party) == "table") then return party end
    local rows = Scaling.roster(data, classId, memberId)
    if not rows then return party end
    Scaling.trainerParty(classId, memberId, party, {
      mode = mod.options:get("levelScaling"),
      scaleFrom = mod.options:get("scaleFrom"),
      save = save,
      rows = rows,
      rebuild = function(mon, level, keepMoves) rebuild(data, mon, level, keepMoves) end,
    })
    return party
  end)

  local exports = mod.exports or {}
  mod.exports = exports
  exports.Scaling = Scaling
  -- The reference as the options read it now (the debug rows, later mods).
  exports.reference = function()
    return Scaling.reference(game and game.save, mod.options:get("scaleFrom"))
  end
  exports.mode = function() return mod.options:get("levelScaling") end
end
