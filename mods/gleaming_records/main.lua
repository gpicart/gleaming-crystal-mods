-- Gleaming Records: Gleaming Crystal's records for Pokemon Crystal
-- (docs/dev/events-plan.md, gleaming_records).
--
-- This file only puts the pieces in place:
--   * the counters (src/Counters.lua): trainer battles won, wild Pokemon
--     knocked out, Pokemon caught, Eggs hatched, shiny wild Pokemon met and
--     steps walked, kept in the mod's own save data and counted from the
--     day the mod is installed; the play time is the save's own;
--   * the RECORDS page of the trainer card, after the badge pages
--     (src/CardPage.lua); no hook reaches the card, so it wraps three of
--     the card's functions (src/Patch.lua, permission engine_internals);
--   * the exports other mods read and add rows to.
--
-- The counts are heard through public notices (`battle.started`,
-- `battle.ended`, `pokemon.caught`, `egg.hatched`, `world.stepped`).
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Counters = require(src .. "Counters")

  local game
  mod.events:on("game.ready", function(payload) game = payload and payload.game end)

  -- The store the counts live in: the mod's own save data, one per save
  -- file (nil until a game is up).
  local function store()
    if not (game and game.save) then return nil end
    return mod.save
  end

  Counters.listen(mod.events, store)

  require(src .. "CardPage").install(require("src.ui.gen2.TrainerCard"), require("src.ui.gen2.Chrome"),
    require(src .. "Patch"), function() return Counters.rows(store(), game and game.save) end)

  local exports = mod.exports or {}
  mod.exports = exports
  exports.Counters = Counters
  -- An own counter's value now (0 when nothing was counted yet).
  exports.get = function(key) return Counters.get(store(), key) end
  -- Every row, in the page's order: { key, label, value } (value as text).
  exports.rows = function() return Counters.rows(store(), game and game.save) end
  -- Another mod's row: { key, label, value = function(save) -> text,
  -- after = an own key or nil }.  True when added.
  exports.register = Counters.register
end
