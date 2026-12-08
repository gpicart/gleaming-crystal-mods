-- Gleaming Moveset: Gleaming Crystal's movesets for Pokemon Crystal, and
-- the moves they need (docs/dev/moveset-plan.md).
--
-- This file only puts the pieces in place:
--   * every new move goes into the engine's `moves` registry (a script
--     index above Crystal's 251; saves keep it by its string id), its
--     category to Gleaming Split, and an animation into `battle_anims`;
--   * the small rules a record cannot carry (src/Rules.lua): high critical
--     moves join Crystal's table, and a two-turn move's own first line;
--   * the effects Crystal lacks go into `move_effects` (src/MechanicsI.lua);
--   * MOVESETS picks the lists and the numbers of Crystal's own moves
--     (src/ModernNumbers.lua), in the game's data, when the game is ready
--     and again whenever the option is changed (no restart).
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Moves = require(src .. "Moves")
  local Lists = require(src .. "Lists")
  local Movesets = require(src .. "Movesets")
  local Rules = require(src .. "Rules")
  local Patch = require(src .. "Patch")
  local MechanicsI = require(src .. "MechanicsI")
  local Modern = require(src .. "ModernNumbers")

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

  -- The rules Crystal has no effect for (src/MechanicsI.lua): their
  -- effects and lines first, as the moves name them.
  MechanicsI.registerContent(mod, split.exports)
  MechanicsI.install(mod)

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

  -- PR 7, Mechanics II: Hail, Toxic Spikes and Trick Room, each in its own
  -- module (effect, texts, the engine seams it needs, its AI layer).
  do
    local Battle = require("src.battle.gen2.Battle")
    local mechanics = {}
    for _, name in ipairs({ "Hail", "ToxicSpikes", "TrickRoom" }) do
      local module = require(src .. name)
      module.install(mod, Patch, Battle)
      mechanics[#mechanics + 1] = module
    end
    -- The trainer AI's view carries no battle; the one being fought is
    -- kept here from battle.started to battle.ended.
    local current
    mod.events:on("battle.started", function(payload) current = payload and payload.battle end)
    mod.events:on("battle.ended", function(payload)
      if payload and payload.battle == current then current = nil end
    end)
    mod.content.ai_classes:register("GLEAMING_MOVESET_FIELD", { kind = "layer",
      score = function(view, def, score)
        for _, module in ipairs(mechanics) do score = module.score(view, def, score, current) end
        return score
      end })
  end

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

  -- Crystal's own moves on modern numbers (PR 4), switched with MOVESETS
  -- like the lists: CRYSTAL gives Crystal's numbers back.
  local modern
  mod.events:on("game.ready", function(payload)
    local game = payload and payload.game
    modern = Modern.new(game and game.data)
    modern.apply(mode())
  end)
  mod.events:on("mod.options_changed", function(payload)
    if modern and payload and payload.mod == "gleaming_moveset" and payload.key == "movesets" then
      modern.apply(mode())
    end
  end)

  local exports = mod.exports or {}
  mod.exports = exports
  exports.mode = mode
  exports.Moves = Moves
  exports.Rules = Rules
  exports.MechanicsI = MechanicsI
end
