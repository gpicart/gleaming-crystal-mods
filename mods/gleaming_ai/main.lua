-- Gleaming AI: a trainer AI for Pokemon Gold, Silver and Crystal that plays
-- better (docs/dev/ai-scaling-difficulty-plan.md; Gold and Silver:
-- docs/dev/gold-silver-ai-plan.md).
--
-- The TRAINER AI option and the level a battle is played at (src/Level.lua),
-- then the layers, each measured with tools/ai_report.sh:
--   IMPROVED  moves that cannot work (src/Works.lua, PR 2)
--             finish first and the clauses (src/Clauses.lua, src/Switches.lua,
--             PR 3), on what the battle remembers (src/Record.lua)
--   SHARP     the damage race (src/Value.lua, src/Sharp.lua, PR 4)
--   both      the day's alpha and, on SHARP, the one-off legendaries
--             played like a boss (src/Wild.lua, ai-gaps PR 2),
--             the Pokemon sent in after a faint (src/Replace.lua, PR 5),
--             Gleaming Split's categories when it is installed
--             (src/Category.lua), and Gleaming Abilities' abilities when
--             it is installed (src/Ability.lua)
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Level = require(src .. "Level")
  local Moves = require(src .. "Moves")
  local Choices = require(src .. "Choices")
  local Record = require(src .. "Record")
  local Sharp = require(src .. "Sharp")
  local Replace = require(src .. "Replace")
  local Category = require(src .. "Category")
  local Ability = require(src .. "Ability")
  local Patch = require(src .. "Patch")
  local Log = require(src .. "Log")
  local Wild = require(src .. "Wild")
  Category.find = mod.find
  Wild.find = mod.find
  Moves.stats.wild = Wild.stats
  Ability.find = mod.find

  -- TRAINER AI: read when a battle asks, so a change applies at once.  The
  -- game's own AI reads CRYSTAL on Crystal and ORIGINAL on Gold and Silver
  -- (its value stays "crystal").
  local okVersion, GameVersion = pcall(require, "src.core.GameVersion")
  local version = okVersion and GameVersion.get and GameVersion.get() or "crystal"
  mod.options:define({
    { key = "trainerAi", type = "choice", label = "TRAINER AI", default = Level.DEFAULT,
      choices = { { Level.originalLabel(version), Level.CRYSTAL }, { "IMPROVED", Level.IMPROVED },
        { "SHARP", Level.SHARP } } },
  })
  local function chosen() return Level.normalize(mod.options:get("trainerAi")) end

  -- Other mods raise the level for a battle with `request`; the difficulty
  -- mod asks for SHARP on Hard and Ultra.
  local requests = {}

  local function level(battle) return Level.of(battle, chosen(), requests, Wild) end

  -- IMPROVED and above: no move that cannot work, and out when nothing works.
  local function improved(battle) return Level.atLeast(level(battle), Level.IMPROVED) end
  mod.hooks:wrap("battle.enemy_action", Moves.actionHook(improved), Moves.PRIORITY)
  mod.hooks:wrap("battle.enemy_switch_or_item", Moves.switchHook(improved), Moves.PRIORITY)
  -- A knock-out first, the clauses, and Crystal's switch with guards
  -- (inside PR 2's hooks).
  local function sharp(battle) return Level.atLeast(level(battle), Level.SHARP) end
  -- Gleaming Abilities, when installed: what the trainer knows of the
  -- player's ability depends on the level (src/Ability.lua).
  Ability.sharp = sharp
  mod.hooks:wrap("battle.enemy_action", Choices.actionHook(improved), Choices.PRIORITY)
  mod.hooks:wrap("battle.enemy_switch_or_item", Choices.switchHook(improved, sharp), Choices.PRIORITY)
  -- SHARP: the damage race (inside PR 3's hook).
  mod.hooks:wrap("battle.enemy_action", Sharp.actionHook(sharp), Sharp.PRIORITY)
  -- Wild Pokemon that think: the moves that end the battle or the catch out
  -- before any layer reads the list, and a boss's AI word for Crystal's
  -- scoring, innermost.
  mod.hooks:wrap("battle.enemy_action", Wild.outerHook(improved), Wild.OUTER_PRIORITY)
  mod.hooks:wrap("battle.enemy_action", Wild.innerHook(improved), Wild.INNER_PRIORITY)
  mod.hooks:wrap("script.command", Wild.commandHook(), Wild.OUTER_PRIORITY)
  -- The replacement after a faint: no hook reaches it, so the engine's
  -- method is wrapped.
  Replace.install(Patch, require("src.battle.gen2.Battle"), improved, sharp)
  -- What the trainer did and why, outside every layer (the debug rows).
  mod.hooks:wrap("battle.enemy_action", Log.actionHook(level), Log.PRIORITY)
  mod.hooks:wrap("battle.enemy_switch_or_item", Log.switchHook(level), Log.PRIORITY)
  if mod.events then
    mod.events:on("battle.move_used", Record.moveUsed)
    mod.events:on("battle.status_inflicted", Record.statusInflicted)
    mod.events:on("battle.started", Wild.started)
    mod.events:on("battle.ended", Wild.ended)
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
  -- "alpha", "static" or nil: a wild battle played like a boss's.
  exports.wildKind = Wild.kind
  -- The last trainer battle's decisions: { turn, kind (move, switch, item,
  -- sent), species, move, into, item, why = { reasons } }.
  exports.log = Log.entries
  -- `ask(battle)` answers a level or nil; the highest asked wins.
  exports.request = function(ask)
    if type(ask) == "function" then requests[#requests + 1] = ask end
  end

  -- The debug menu's rows (src/Debug.lua), only when gleaming_debug, a
  -- development tool, is installed.  Asked when the game is ready, when
  -- every mod has run: no manifest entry names it, so a player's launcher
  -- never lists it.
  if mod.events then
    mod.events:on("game.ready", function()
      local debug = mod.find and mod.find("gleaming_debug")
      if debug and debug.exports and debug.exports.addPage then
        require(src .. "Debug").register(debug.exports, { Log = Log, stats = Moves.stats })
      end
    end)
  end
end
