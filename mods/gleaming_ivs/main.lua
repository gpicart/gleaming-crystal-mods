-- Gleaming IVs: modern individual values for Pokemon Crystal
-- (docs/dev/ivs-plan.md).  Installing the mod is the switch: no option.
--
-- This file only puts the pieces in place:
--   * the IVs and where they are kept, inside the `dvs` table (src/Ivs.lua);
--   * the stats formula reads them (src/Stats.lua);
--   * the player's Pokemon are converted from Crystal's DVs when a save is
--     loaded or written (src/Saves.lua);
--   * the exports other mods use: MAX, ORDER, get, set, perfect, isIvs.
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Ivs = require(src .. "Ivs")
  local Patch = require(src .. "Patch")
  local Saves = require(src .. "Saves")
  local Mon = require("src.battle.gen2.Mon")

  require(src .. "Stats").install(Patch, Mon, Ivs)

  local game
  local function dataOf() return game and game.data end
  mod.events:on("game.ready", function(payload)
    game = payload and payload.game
  end)
  mod.events:on("save.loaded", function(payload)
    Saves.convertAll(Ivs, Mon, payload and payload.save, dataOf())
  end)
  mod.events:on("save.writing", function(payload)
    Saves.convertAll(Ivs, Mon, payload and payload.save, dataOf())
  end)

  local exports = mod.exports or {}
  mod.exports = exports
  exports.MAX = Ivs.MAX
  exports.ORDER = Ivs.ORDER

  -- The six IVs of a Pokemon, as a new table.  A Pokemon still on Crystal's
  -- DVs is converted first (it gets its new table).  `data` is the game's,
  -- to work its stats out again; the game's own when left out.
  exports.get = function(mon, data)
    if type(mon) ~= "table" then return Ivs.zero() end
    Saves.convert(Ivs, Mon, mon, data or dataOf())
    return Ivs.unpack(mon.dvs) or Ivs.zero()
  end

  -- Writes six IVs, each cut to 0-31 (a missing one is 0), and works the
  -- stats out again.  Whatever else the Pokemon's table holds is kept.
  -- Returns what was written.
  exports.set = function(mon, ivs, data)
    if type(mon) ~= "table" then return nil end
    mon.dvs = Ivs.pack(ivs, Ivs.converted(mon.dvs))
    data = data or dataOf()
    if data then Mon.refreshStats(mon, data) end
    return Ivs.unpack(mon.dvs)
  end

  -- Six IVs of 31, as a new table: set(mon, perfect()).
  exports.perfect = function() return Ivs.perfect() end

  -- Whether a `dvs` table is on IVs (false for Crystal's DVs).
  exports.isIvs = Ivs.isIvs
end
