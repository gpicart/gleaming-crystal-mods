-- Gleaming AI: a trainer AI for Pokemon Crystal that plays better
-- (docs/dev/ai-scaling-difficulty-plan.md).
--
-- PR 1 is the skeleton: the TRAINER AI option and the level a battle is
-- played at.  No layer is in place yet, so every level still plays as
-- Crystal; the layers come in PRs 2 to 4, each measured with
-- tools/ai_report.sh.
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Level = require(src .. "Level")

  -- TRAINER AI: read when a battle asks, so a change applies at once.
  mod.options:define({
    { key = "trainerAi", type = "choice", label = "TRAINER AI", default = Level.DEFAULT,
      choices = { { "CRYSTAL", Level.CRYSTAL }, { "IMPROVED", Level.IMPROVED }, { "SHARP", Level.SHARP } } },
  })
  local function chosen() return Level.normalize(mod.options:get("trainerAi")) end

  -- Other mods raise the level for a battle with `request`; the difficulty
  -- mod asks for SHARP on Hard and Ultra.
  local requests = {}

  local exports = mod.exports or {}
  mod.exports = exports
  exports.LEVELS = { CRYSTAL = Level.CRYSTAL, IMPROVED = Level.IMPROVED, SHARP = Level.SHARP }
  -- The player's choice in Options.
  exports.chosen = chosen
  -- The level that plays `battle` (Crystal's for wild, Battle Tower and
  -- link battles).
  exports.level = function(battle) return Level.of(battle, chosen(), requests) end
  -- `ask(battle)` answers a level or nil; the highest asked wins.
  exports.request = function(ask)
    if type(ask) == "function" then requests[#requests + 1] = ask end
  end
end
