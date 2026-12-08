-- Gleaming Moveset: Gleaming Crystal's movesets for Pokemon Crystal, and
-- the moves they need (docs/dev/moveset-plan.md).
--
-- This file only puts the pieces in place:
--   * every new move goes into the engine's `moves` registry (a script
--     index above Crystal's 251; saves keep it by its string id), its
--     category to Gleaming Split, and an animation into `battle_anims`;
--   * the small rules a record cannot carry (src/Rules.lua): high critical
--     moves join Crystal's table, and a two-turn move's own first line;
--   * MOVESETS picks the lists, in the game's data, when the game is ready
--     and again whenever the option is changed (no restart).
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Moves = require(src .. "Moves")
  local Lists = require(src .. "Lists")
  local Movesets = require(src .. "Movesets")
  local Rules = require(src .. "Rules")
  local Patch = require(src .. "Patch")

  -- A hard dependency (manifest): the loader runs the split first, or does
  -- not run this mod at all.
  local split = mod.find("gleaming_split")
  assert(split and split.exports and split.exports.register,
    "gleaming_moveset needs gleaming_split 1.0.0 or newer")

  mod.options:define({
    { key = "movesets", type = "choice", label = "MOVESETS", default = Movesets.GLEAMING,
      choices = { { "GLEAMING", Movesets.GLEAMING }, { "CRYSTAL", Movesets.CRYSTAL } } },
  })
  local function mode()
    return mod.options:get("movesets") == Movesets.CRYSTAL and Movesets.CRYSTAL or Movesets.GLEAMING
  end

  -- The moves.  The animation is borrowed from a Crystal move by name: the
  -- pool's key for that move is read from the registry (the player's own
  -- imported data), never written here.
  -- Effects Crystal lists and never uses are made known first, so the
  -- records that stand on them check out (src/Rules.lua).
  local Effects = require("src.battle.gen2.Effects")
  Rules.installUnusedEffects(Effects, mod.content.move_effects, Moves)

  local anims = mod.content.battle_anims:get("moves")
  local borrowed = {}
  for _, id in ipairs(Moves.ORDER) do
    mod.content.moves:register(id, Moves.record(id))
    split.exports.register(id, Moves.LIST[id].category)
    local key = type(anims) == "table" and anims[Moves.LIST[id].borrowAnim] or nil
    if key then borrowed[id] = key end
  end
  if next(borrowed) then mod.content.battle_anims:patch("moves", borrowed) end

  -- The rules.  The lines are in place from the start; the high critical
  -- table is part of the game's data, so it is filled when the game is
  -- ready, whatever MOVESETS says (the moves exist either way).
  Rules.installChargeLines(Patch, Effects, mod.content.rom_text, Moves)

  -- The lists.
  local switcher
  mod.events:on("game.ready", function(payload)
    local game = payload and payload.game
    Rules.highCritical(game and game.data, Moves)
    switcher = Movesets.new(game and game.data, Lists)
    switcher.apply(mode())
  end)
  mod.events:on("mod.options_changed", function(payload)
    if switcher and payload and payload.mod == "gleaming_moveset" and payload.key == "movesets" then
      switcher.apply(mode())
    end
  end)

  local exports = mod.exports or {}
  mod.exports = exports
  exports.mode = mode
  exports.Moves = Moves
  exports.Rules = Rules
end
