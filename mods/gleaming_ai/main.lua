-- Gleaming AI: a trainer AI for Pokemon Crystal that plays better
-- (docs/dev/ai-scaling-difficulty-plan.md).
--
-- The TRAINER AI option and the level a battle is played at (src/Level.lua),
-- then the layers, each measured with tools/ai_report.sh:
--   IMPROVED  moves that cannot work (src/Works.lua, PR 2)
--             finish first and the clauses (src/Clauses.lua, src/Switches.lua,
--             PR 3), on what the battle remembers (src/Record.lua)
--   SHARP     the damage race (src/Value.lua, src/Sharp.lua, PR 4)
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Level = require(src .. "Level")
  local Moves = require(src .. "Moves")
  local Choices = require(src .. "Choices")
  local Record = require(src .. "Record")
  local Sharp = require(src .. "Sharp")

  -- TRAINER AI: read when a battle asks, so a change applies at once.
  mod.options:define({
    { key = "trainerAi", type = "choice", label = "TRAINER AI", default = Level.DEFAULT,
      choices = { { "CRYSTAL", Level.CRYSTAL }, { "IMPROVED", Level.IMPROVED }, { "SHARP", Level.SHARP } } },
  })
  local function chosen() return Level.normalize(mod.options:get("trainerAi")) end

  -- Other mods raise the level for a battle with `request`; the difficulty
  -- mod asks for SHARP on Hard and Ultra.
  local requests = {}

  local function level(battle) return Level.of(battle, chosen(), requests) end

  -- IMPROVED and above: no move that cannot work, and out when nothing works.
  local function improved(battle) return Level.atLeast(level(battle), Level.IMPROVED) end
  mod.hooks:wrap("battle.enemy_action", Moves.actionHook(improved), Moves.PRIORITY)
  mod.hooks:wrap("battle.enemy_switch_or_item", Moves.switchHook(improved), Moves.PRIORITY)
  -- A knock-out first, the clauses, and Crystal's switch with guards
  -- (inside PR 2's hooks).
  local function sharp(battle) return Level.atLeast(level(battle), Level.SHARP) end
  mod.hooks:wrap("battle.enemy_action", Choices.actionHook(improved), Choices.PRIORITY)
  mod.hooks:wrap("battle.enemy_switch_or_item", Choices.switchHook(improved, sharp), Choices.PRIORITY)
  -- SHARP: the damage race (inside PR 3's hook).
  mod.hooks:wrap("battle.enemy_action", Sharp.actionHook(sharp), Sharp.PRIORITY)
  if mod.events then
    mod.events:on("battle.move_used", Record.moveUsed)
    mod.events:on("battle.status_inflicted", Record.statusInflicted)
  end

  local exports = mod.exports or {}
  mod.exports = exports
  exports.LEVELS = { CRYSTAL = Level.CRYSTAL, IMPROVED = Level.IMPROVED, SHARP = Level.SHARP }
  -- The player's choice in Options.
  exports.chosen = chosen
  -- The level that plays `battle` (Crystal's for wild, Battle Tower and
  -- link battles).
  exports.level = level
  -- What the layers did since the game started (the simulator prints it).
  exports.stats = Moves.stats
  -- `ask(battle)` answers a level or nil; the highest asked wins.
  exports.request = function(ask)
    if type(ask) == "function" then requests[#requests + 1] = ask end
  end
end
