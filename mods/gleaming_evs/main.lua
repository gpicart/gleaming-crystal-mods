-- Gleaming EVs: modern effort values for Pokemon Crystal
-- (docs/dev/evs-plan.md).  Installing the mod is the switch: no option.
--
-- This file only puts the pieces in place:
--   * the stats formula reads EVs (src/Stats.lua);
--   * the player's Pokemon are converted from Crystal's stat experience
--     when a save is loaded or written (src/Saves.lua);
--   * what leaves for a link battle or a trade carries Crystal's words worth
--     the same stats (src/Link.lua);
--   * a defeated Pokemon gives its species' yield (src/Yields.lua) and the
--     stats are worked out again when the battle ends (src/Gain.lua);
--   * the vitamins give EVs, Calcium to Special Attack, and the new Zinc
--     to Special Defense, sold beside Calcium (src/Vitamins.lua);
--   * FRESH MOCHI clears a Pokemon's EVs, sold after the vitamins
--     (src/Clear.lua);
--   * the stats screen shows them: the total on the blue page, SELECT for
--     the six (src/Summary.lua);
--   * Mr. Efficient, Gleaming Crystal's EV editor for ¥500, in Goldenrod's
--     Pokemon Center when Gleaming UI is installed (src/Efficient.lua,
--     src/Goldenrod.lua);
--   * the exports other mods use: MAX, TOTAL, get, set, legal, yield;
--   * rows in the debug menu when gleaming_debug is installed (src/Debug.lua).
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Evs = require(src .. "Evs")
  local Patch = require(src .. "Patch")
  local Saves = require(src .. "Saves")
  local Mon = require("src.battle.gen2.Mon")

  require(src .. "Stats").install(Patch, Mon, Evs)
  require(src .. "Link").install(Patch, require("src.link.Protocol"), Evs)
  require(src .. "Summary").install(Patch, require("src.ui.gen2.SummaryMenu"), Evs, function()
    -- Gleaming Unlocks' `has` (STAT SCOPE), when it is installed.
    local u = mod.find and mod.find("gleaming_unlocks")
    return u and u.exports and u.exports.has or nil
  end)

  -- The vitamins: ZINC as an item, CALCIUM's words, the six uses.
  local Vitamins = require(src .. "Vitamins")
  local ItemEffects = require("src.core.gen2.ItemEffects")
  local vitamins = Vitamins.records({ Evs = Evs, Mon = Mon, Saves = Saves, ItemEffects = ItemEffects,
    Happiness = require("src.core.gen2.Happiness") })
  local calcium = mod.content.items:get(Vitamins.TEMPLATE)
  mod.content.items:register(Vitamins.ZINC, Vitamins.zincItem(calcium))
  mod.content.items:patch(Vitamins.TEMPLATE, { description = Vitamins.DESCRIPTION.CALCIUM })
  Vitamins.installRecords(ItemEffects, vitamins)

  -- FRESH MOCHI: clears the six EVs, sold after the vitamins.
  local Clear = require(src .. "Clear")
  mod.content.items:register(Clear.ID, Clear.item(calcium))
  local clear = { [Clear.ID] = Clear.record({ Evs = Evs, Mon = Mon, Saves = Saves, ItemEffects = ItemEffects }) }
  Vitamins.installRecords(ItemEffects, clear)

  local game
  local function dataOf() return game and game.data end
  mod.events:on("game.ready", function(payload)
    game = payload and payload.game
    Vitamins.installRecords(ItemEffects, vitamins, dataOf())
    Vitamins.stockMarts(dataOf())
    Vitamins.installRecords(ItemEffects, clear, dataOf())
    Clear.stockMarts(dataOf())
    -- The debug menu's rows (src/Debug.lua), only when gleaming_debug, a
    -- development tool, is installed.  No manifest entry names it, so a
    -- player's launcher never lists it.
    local debug = mod.find and mod.find("gleaming_debug")
    if debug and debug.exports and debug.exports.addPage then
      require(src .. "Debug").register(debug.exports, { Evs = Evs, Yields = require(src .. "Yields"),
        get = function(mon, data) return mod.exports.get(mon, data) end,
        set = function(mon, evs, first, data) return mod.exports.set(mon, evs, first, data) end })
    end
  end)

  local Yields = require(src .. "Yields")
  local Gain = require(src .. "Gain")
  Gain.install(Patch, Mon, require("src.battle.gen2.Battle"), Evs, Yields, Saves, dataOf)
  -- Raised by the battle (Battle:endBattle) and again by its screen
  -- (BattleState:completeBattle); the first one settles, the second finds
  -- nothing left.
  mod.events:on("battle.ended", function(payload)
    local battle = payload and payload.battle
    local data = battle and (battle.data or (battle.battle and battle.battle.data)) or dataOf()
    Gain.settle(Mon, data)
  end)
  mod.events:on("save.loaded", function(payload)
    Saves.convertAll(Evs, Mon, payload and payload.save, dataOf())
  end)
  mod.events:on("save.writing", function(payload)
    Saves.convertAll(Evs, Mon, payload and payload.save, dataOf())
  end)

  local exports = mod.exports or {}
  mod.exports = exports
  exports.MAX = Evs.MAX
  exports.TOTAL = Evs.TOTAL
  exports.ORDER = Evs.ORDER
  exports.Evs = Evs

  -- The six EVs of a Pokemon, as a new table.  A Pokemon still on Crystal's
  -- stat experience is converted first (its own table is rewritten).
  -- `data` is the game's, to work its stats out again; the game's own when
  -- left out.
  exports.get = function(mon, data)
    if type(mon) ~= "table" then return Evs.zero() end
    Saves.convert(Evs, Mon, mon, data or dataOf())
    return Evs.copy(mon.statExp)
  end

  -- Writes six EVs, made legal (Evs.legal: 252 a stat, 510 in all, the
  -- stats in `first` kept before the rest), and works the stats out again.
  -- Returns what was written.
  exports.set = function(mon, evs, first, data)
    if type(mon) ~= "table" then return nil end
    mon.statExp = Evs.legal(evs, first)
    data = data or dataOf()
    if data then Mon.refreshStats(mon, data) end
    return Evs.copy(mon.statExp)
  end

  -- A spread cut to 252 a stat and 510 in all, the stats in `first` (a list
  -- of keys) kept before the rest.  For a boss's Pokemon: set it on
  -- mon.statExp and the stats formula reads it as EVs.
  exports.legal = function(evs, first) return Evs.legal(evs, first) end
  exports.isEvs = Evs.isEvs

  -- What a species gives when defeated (src/Yields.lua), as a new table
  -- with six keys.
  exports.yield = function(species) return Evs.copy(Yields.of(species)) end

  -- Mr. Efficient (src/Efficient.lua), Gleaming Crystal's EV man.
  local function find(id)
    local m = mod.find and mod.find(id)
    return m and m.exports or nil
  end
  local goldenrod = require(src .. "Goldenrod").install(mod, { Patch = Patch, exports = exports,
    game = function() return game end,
    kit = function() return find("gleaming_ui") end,
    -- CASUAL's price (Gleaming Comforts).
    price = function(n)
      local c = find("gleaming_comforts")
      return c and c.price and c.price(n) or n
    end,
    casual = function()
      local c = find("gleaming_comforts")
      return c and c.casual and c.casual() or false
    end,
    -- Gleaming IVs rings the call that names him.
    ivs = function() return find("gleaming_ivs") ~= nil end,
    -- Gleaming Unlocks' STAT SCOPE: without the mod, nothing to wait for.
    scope = function()
      local u = find("gleaming_unlocks")
      if not (u and u.has) then return true end
      return u.has("STAT_SCOPE") and true or false
    end })
  exports.mrEfficient = function() return goldenrod.last end
  exports.efficientCall = function() return goldenrod.called end
  exports.ringEfficientCall = function() return goldenrod.ring() end
end
