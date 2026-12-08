-- Gleaming Split: the physical/special split for Pokemon Crystal
-- (docs/dev/split-plan.md).
--
-- This file only loads the modules, in order, and gives other mods the
-- category of a move through `mod.find("gleaming_split").exports`.
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Categories = require(src .. "Categories")
  local Damage = require(src .. "Damage")
  local Counter = require(src .. "Counter")
  local Ai = require(src .. "Ai")
  local Ui = require(src .. "Ui")
  local Patch = require(src .. "Patch")

  -- SPLIT: on by default, read on every damage call.
  mod.options:define({
    { key = "split", type = "toggle", label = "SPLIT", default = true },
  })
  local function enabled() return mod.options:get("split") ~= false end

  -- Outermost on battle.damage, so a mod further in sees the formula's
  -- opts with the move's category already in place.
  local PRIORITY = 1000
  mod.hooks:wrap("battle.damage", Damage.hook(Categories, enabled), PRIORITY)

  -- Counter and Mirror Coat: no hook reaches them (src/Counter.lua).
  Counter.install(Patch, require("src.battle.gen2.Battle"), require("src.battle.gen2.Damage"),
    Categories, enabled)
  -- What the trainer AI reads about the player's moves (src/Ai.lua).
  Ai.install(Patch, require("src.battle.gen2.Battle"), Categories, enabled)

  -- The category mark in the battle move box (src/Ui.lua), drawn last.
  mod.hooks:wrap("battle.overlay", Ui.hook(Categories, enabled, function()
    return rawget(_G, "love") and love.graphics
  end), PRIORITY)

  local exports = mod.exports or {}
  mod.exports = exports
  exports.enabled = enabled
  exports.categoryOf = function(moveId, moveType, types)
    return Categories.of(moveId, moveType, types)
  end
  exports.register = Categories.register
  exports.Categories = Categories

  -- The debug menu's rows (src/Debug.lua), only when gleaming_debug, a
  -- development tool, is installed.  Asked when the game is ready, when
  -- every mod has run: no manifest entry names it, so a player's launcher
  -- never lists it.
  mod.events:on("game.ready", function()
    local debug = mod.find and mod.find("gleaming_debug")
    if debug and debug.exports and debug.exports.addPage then
      require(src .. "Debug").register(debug.exports, Categories)
    end
  end)
end
