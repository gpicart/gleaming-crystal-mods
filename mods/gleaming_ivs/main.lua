-- Gleaming IVs: modern individual values for Pokemon Crystal
-- (docs/dev/ivs-plan.md).  Installing the mod is the switch: no option.
--
-- This file only puts the pieces in place:
--   * the IVs and where they are kept, inside the `dvs` table (src/Ivs.lua);
--   * the stats formula reads them (src/Stats.lua);
--   * the player's Pokemon are converted from Crystal's DVs when a save is
--     loaded or written (src/Saves.lua);
--   * new Pokemon roll IVs, and the shiny, the gender and Unown's letter are
--     kept apart from them (src/Identity.lua);
--   * a Day-Care Egg inherits three IVs from its parents, is shiny 1 in 64
--     with a shiny parent, and Crystal's "too alike" rule is gone
--     (src/Breeding.lua);
--   * Hidden Power takes the modern type from the six IVs, power 60
--     (src/HiddenPower.lua);
--   * the stats screen shows them, SELECT on the blue page (src/Summary.lua);
--   * links and trades: what leaves, what comes back, NPC trades
--     (src/Link.lua);
--   * BOTTLE CAP and GOLD CAP, and the Hyper Trainer in Goldenrod's Pokemon
--     Center who takes them (src/Caps.lua, src/HyperTrainer.lua,
--     src/Goldenrod.lua), and sells them with CASUAL;
--   * rows in the debug menu when gleaming_debug is installed (src/Debug.lua);
--   * the exports other mods use: MAX, ORDER, get, set, perfect, isIvs,
--     isShiny, setShiny, gender, setGender, hiddenPower, hyperTrain,
--     BOTTLE_CAP, GOLD_CAP.
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  -- Its scrolling menu (src/ListBox.lua) is Gleaming UI's kit.ListBox when
  -- that mod is installed: drawn as its box menus (MENUS).
  require(src .. "ListBox").kit = function()
    local ui = mod.find and mod.find("gleaming_ui")
    local kit = ui and ui.exports
    return kit and (tonumber(kit.KIT) or 0) >= 2 and kit.ListBox or nil
  end
  local Ivs = require(src .. "Ivs")
  local Patch = require(src .. "Patch")
  local Saves = require(src .. "Saves")
  local Mon = require("src.battle.gen2.Mon")

  require(src .. "Stats").install(Patch, Mon, Ivs)
  local HiddenPower = require(src .. "HiddenPower")
  local Battle = require("src.battle.gen2.Battle")
  HiddenPower.install(Patch, Battle, Ivs)

  local game
  local function dataOf() return game and game.data end

  local Identity = require(src .. "Identity")
  local Unown = require("src.core.gen2.Unown")
  local e = { Ivs = Ivs, Mon = Mon, Unown = Unown, Patch = Patch, hooks = mod.hooks,
    Catalog = require("src.box.Catalog"), Gift = require("src.core.gen2.Gift"), dataOf = dataOf }
  Identity.install(e)
  require(src .. "Breeding").install({ Ivs = Ivs, Mon = Mon, hooks = mod.hooks, events = mod.events,
    Engine = require("src.core.gen2.Breeding"), dataOf = dataOf,
    random = function(a, b) return Identity.random(a, b) end })
  -- A Pokemon converted from Crystal's DVs gets its marks as it shows them.
  Saves.stamp = function(mon, data) return Identity.stamp(e, mon, data) end
  local summary = false

  local Link = require(src .. "Link")
  local l = { Ivs = Ivs, Mon = Mon, Unown = Unown, Patch = Patch, Saves = Saves,
    Protocol = require("src.link.Protocol"), NpcTrade = require("src.core.gen2.NpcTrade"),
    events = mod.events, dataOf = dataOf }
  Link.install(l)
  -- A Pokemon back from a trade with its record gets its IVs back.
  Saves.restore = function(mon, data) return Link.restore(l, mon, data) end
  mod.events:on("game.ready", function(payload)
    game = payload and payload.game
    -- Put on when every mod has loaded, so it sits outside Gleaming EVs'
    -- own SELECT on the same page (src/Summary.lua).
    if summary then return end
    summary = true
    local TypeChart = require("src.battle.TypeChart")
    require(src .. "Summary").install(Patch, require("src.ui.gen2.SummaryMenu"), Ivs,
      function() return mod.find ~= nil and mod.find("gleaming_evs") ~= nil end,
      function(id, data) return TypeChart.displayName(id, data) end,
      function(mon) return select(2, Battle.hiddenPower(nil, mon)) end,
      -- Gleaming Unlocks' `has` (STAT SCOPE, TYPE PRISM), when installed.
      function()
        local u = mod.find and mod.find("gleaming_unlocks")
        return u and u.exports and u.exports.has or nil
      end)
    -- The debug menu's rows (src/Debug.lua), only when gleaming_debug, a
    -- development tool, is installed.  No manifest entry names it, so a
    -- player's launcher never lists it.
    local debug = mod.find and mod.find("gleaming_debug")
    if debug and debug.exports and debug.exports.addPage then
      require(src .. "Debug").register(debug.exports, mod.exports)
    end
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
    -- A Pokemon a link lent for a battle is read, not converted.
    if Saves.borrowed[mon] and not Ivs.isIvs(mon.dvs) then return Ivs.fromDvs(mon.dvs) end
    return Ivs.unpack(mon.dvs) or Ivs.zero()
  end

  -- Writes six IVs, each cut to 0-31 (a missing one is 0), and works the
  -- stats out again.  Whatever else the Pokemon's table holds is kept.
  -- Returns what was written.
  exports.set = function(mon, ivs, data)
    if type(mon) ~= "table" or Saves.borrowed[mon] then return nil end
    Saves.convert(Ivs, Mon, mon, data or dataOf())
    mon.dvs = Ivs.pack(ivs, Ivs.converted(mon.dvs))
    data = data or dataOf()
    if data then Mon.refreshStats(mon, data) end
    return Ivs.unpack(mon.dvs)
  end

  -- Six IVs of 31, as a new table: set(mon, perfect()).
  exports.perfect = function() return Ivs.perfect() end

  -- Whether a `dvs` table is on IVs (false for Crystal's DVs).
  exports.isIvs = Ivs.isIvs

  -- The shiny mark, apart from the IVs.  Both convert a Pokemon still on
  -- Crystal's DVs first.
  exports.isShiny = function(mon, data)
    if type(mon) ~= "table" then return false end
    Saves.convert(Ivs, Mon, mon, data or dataOf())
    local mark = Ivs.shinyMark(mon.dvs)
    if mark == nil then return mon.shiny == true end
    return mark
  end
  exports.setShiny = function(mon, yes, data)
    if type(mon) ~= "table" then return nil end
    Saves.convert(Ivs, Mon, mon, data or dataOf())
    if not Ivs.isIvs(mon.dvs) then return nil end
    mon.shiny = Ivs.setShinyMark(mon.dvs, yes)
    return mon.shiny
  end

  -- The kept gender ("male", "female" or "unknown").  setGender writes it
  -- within what the species allows (a genderless species stays "unknown",
  -- an all-female one "female") and answers what was written.
  exports.gender = function(mon, data)
    if type(mon) ~= "table" then return nil end
    Saves.convert(Ivs, Mon, mon, data or dataOf())
    return Ivs.genderMark(mon.dvs) or mon.gender
  end
  exports.setGender = function(mon, gender, data)
    if type(mon) ~= "table" then return nil end
    data = data or dataOf()
    Saves.convert(Ivs, Mon, mon, data)
    if not Ivs.isIvs(mon.dvs) then return nil end
    local def = data and data.pokemon and data.pokemon[mon.species]
    local wrote = def and Ivs.genderFor(def.genderRatio, gender)
      or (not def and (gender == "male" or gender == "female" or gender == "unknown") and gender)
      or Ivs.genderMark(mon.dvs) or mon.gender
    Ivs.setGenderMark(mon.dvs, wrote)
    mon.gender = wrote
    return wrote
  end

  -- Hidden Power's type and power for a Pokemon, as the battle works them
  -- out: the modern rule for one on IVs, Crystal's for one on DVs.  Answers
  -- type, power (nil, nil for a Pokemon without DVs).
  exports.hiddenPower = function(mon)
    if type(mon) ~= "table" then return nil, nil end
    local power, type_ = Battle.hiddenPower(nil, mon)
    return type_, power
  end

  -- Hyper Training (src/Caps.lua): `stat` one of ORDER's six sets that IV
  -- to 31, nil sets all six.  No cap is asked for or taken: the caller
  -- (the Hyper Trainer, the house's trainer) decides what it costs.
  -- Answers the new IVs, or nil when nothing changed (already 31, an Egg,
  -- a Pokemon a link lent, a stat that is not one).
  local Caps = require(src .. "Caps")
  exports.BOTTLE_CAP, exports.GOLD_CAP = Caps.BOTTLE, Caps.GOLD
  exports.hyperTrain = function(mon, stat, data)
    if type(mon) ~= "table" or mon.isEgg or Saves.borrowed[mon] then return nil end
    local new = Caps.train(exports.get(mon, data), stat, Ivs.MAX)
    if not new then return nil end
    return exports.set(mon, new, data)
  end

  local goldenrod = require(src .. "Goldenrod").install(mod, { Patch = Patch, exports = exports,
    game = function() return game end,
    -- Gleaming Frontier's BP shop sells caps; without it the Game Corner
    -- does (src/Prize.lua).  Gold and Silver never load Gleaming Frontier.
    capsElsewhere = function() return mod.find ~= nil and mod.find("gleaming_frontier") ~= nil end,
    -- Gleaming Comforts' CASUAL: he sells the caps too.
    casual = function()
      local c = mod.find and mod.find("gleaming_comforts")
      return c and c.exports and c.exports.casual and c.exports.casual() or false
    end })
  exports.hyperTrainer = function() return goldenrod.last end
  -- The Goldenrod call (src/Call.lua): who rang, or nil; ring() tries now.
  exports.hyperCall = function() return goldenrod.called end
  exports.ringHyperCall = function() return goldenrod.ring() end
end
