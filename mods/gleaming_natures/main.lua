-- Gleaming Natures: the modern games' natures for Pokemon Crystal
-- (docs/dev/natures-plan.md).  Installing the mod is the switch: no option.
--
-- This file only puts the pieces in place:
--   * the 25 natures and where they are kept, inside the `dvs` table
--     (src/Natures.lua);
--   * the stats formula applies them (src/Stats.lua);
--   * new Pokemon roll one, and an Egg whose species another mod changes
--     keeps its own (src/Roll.lua);
--   * the player's Pokemon from before the mod get one from their DVs and
--     trainer ID when a save is loaded or written (src/Saves.lua);
--   * the Everstone passes a parent's nature to a Day-Care Egg, and
--     Synchronize (with Gleaming Abilities) a lead's to a wild Pokemon
--     (src/Breed.lua, put on in src/Roll.lua);
--   * the nature travels in the link packet, and a Pokemon from a trade,
--     a link's or an NPC's, gets one when it joins (src/Link.lua);
--   * rows in the debug menu when gleaming_debug is installed (src/Debug.lua);
--   * the mint tea lady in Goldenrod's Flower Shop (src/Tea.lua);
--   * Crystal's own summary shows it on the stats page (src/Summary.lua;
--     gleaming_party's Gleaming look reads the exports instead);
--   * the exports other mods use: NAMES, STATS, get, set, effect, pick,
--     hasNature, tea.
--
-- The wraps on the engine are put on at `game.ready`, when every mod has
-- loaded, so that they sit outside Gleaming IVs' and Gleaming EVs' own
-- (src/Stats.lua says why).
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  -- Its scrolling menu (src/ListBox.lua) is Gleaming UI's kit.ListBox when
  -- that mod is installed: drawn as its box menus (MENUS).
  require(src .. "ListBox").kit = function()
    local ui = mod.find and mod.find("gleaming_ui")
    local kit = ui and ui.exports
    return kit and (tonumber(kit.KIT) or 0) >= 2 and kit.ListBox or nil
  end
  local Natures = require(src .. "Natures")
  local Patch = require(src .. "Patch")
  local Saves = require(src .. "Saves")
  local Roll = require(src .. "Roll")
  local Breed = require(src .. "Breed")
  local Link = require(src .. "Link")
  local Mon = require("src.battle.gen2.Mon")

  local game
  local function dataOf() return game and game.data end
  local function partyOf()
    local save = game and game.save
    return type(save) == "table" and save.party or nil
  end

  -- A Pokemon's nature as two indexes, written first (the sum) for one of
  -- the player's without one; nil for one nobody owns that has none.
  local function natureOf(mon)
    if type(mon) ~= "table" or type(mon.dvs) ~= "table" then return nil end
    if not Natures.has(mon.dvs) and mon.otId ~= nil then Saves.stamp(Natures, Mon, mon, dataOf()) end
    return Natures.read(mon.dvs)
  end

  -- The lead's ability, through Gleaming Abilities when it is installed and
  -- ABILITIES is on; nil otherwise (Synchronize then does nothing).
  local function abilityOf(mon)
    local found = mod.find and mod.find("gleaming_abilities")
    local x = found and found.exports
    if type(x) ~= "table" or type(x.of) ~= "function" then return nil end
    if type(x.on) == "function" and not x.on() then return nil end
    return (x.of(mon))
  end

  local roll = { Natures = Natures, Mon = Mon, Breed = Breed, natureOf = natureOf, dataOf = dataOf }

  local installed = false
  local function install()
    if installed then return end
    installed = true
    require(src .. "Stats").install(Patch, Mon, Natures)
    Roll.install({ Natures = Natures, Mon = Mon, Patch = Patch, Gift = require("src.core.gen2.Gift"),
      Unown = require("src.core.gen2.Unown"), Breed = Breed, partyOf = partyOf, abilityOf = abilityOf,
      natureOf = natureOf, dataOf = dataOf })
    Link.install({ Natures = Natures, Mon = Mon, Patch = Patch, Saves = Saves,
      Protocol = require("src.link.Protocol"), NpcTrade = require("src.core.gen2.NpcTrade"),
      events = mod.events, dataOf = dataOf })
    require(src .. "Summary").install(Patch, require("src.ui.gen2.SummaryMenu"),
      function(mon, data) return mod.exports.get(mon, data) end, Natures.effect)
  end
  -- A Pokemon that kept a link record in a game without the mod gets the
  -- record's nature, not the sum's.
  Saves.restore = function(mon) return Link.restore(Natures, mon) end

  local debugged = false

  -- Late (low priority): after the mods that build the Egg's table again
  -- (Gleaming IVs, priority 500), so the nature lands on the table it keeps.
  mod.events:on("breeding.egg_created", function(p) Roll.eggCreated(roll, p) end, -200)
  mod.events:on("egg.hatched", function(p) Roll.hatched(roll, p) end, -200)

  local Tea = require(src .. "Tea")

  mod.events:on("game.ready", function(payload)
    game = payload and payload.game
    install()
    if game and game.data then Tea.apply(game.data) end
    -- The debug menu's rows (src/Debug.lua), only when gleaming_debug, a
    -- development tool, is installed.  No manifest entry names it, so a
    -- player's launcher never lists it.
    local debug = mod.find and mod.find("gleaming_debug")
    if not debugged and debug and debug.exports and debug.exports.addPage then
      debugged = true
      local Runtime = require("src.mods.Runtime")
      local trip = { Natures = Natures, Protocol = require("src.link.Protocol"), Json = require("src.link.Json"),
        emit = function(name, p) Runtime.emit(name, p) end }
      require(src .. "Debug").register(debug.exports, {
        Natures = Natures, exports = mod.exports,
        refresh = function(mon, data)
          if not (data and mon.stats ~= nil) then return end
          local hp = mon.hp
          Mon.refreshStats(mon, data)
          if mon.isEgg then mon.hp = hp end
        end,
        trade = function(mon, data, keep) return Link.roundTrip(trip, mon, data, keep) end,
      })
    end
  end)
  mod.events:on("save.loaded", function(payload)
    install()
    Saves.stampDayCareEgg(Natures, Mon, Breed, payload and payload.save, dataOf())
    Saves.stampAll(Natures, Mon, payload and payload.save, dataOf())
  end)
  mod.events:on("save.writing", function(payload)
    install()
    Saves.stampDayCareEgg(Natures, Mon, Breed, payload and payload.save, dataOf())
    Saves.stampAll(Natures, Mon, payload and payload.save, dataOf())
  end)

  local exports = mod.exports or {}
  mod.exports = exports
  exports.NAMES = Natures.NAMES
  exports.STATS = Natures.STATS

  -- Whether a `dvs` table carries a nature.
  exports.hasNature = function(dvs) return Natures.has(dvs) end

  -- A Pokemon's nature, by name ("Adamant").  One of the player's without
  -- one (it has an original trainer) gets it first, from its DVs and
  -- trainer ID (src/Saves.lua).  Nil for a Pokemon that has none and is no
  -- one's (an enemy trainer's, the Battle Tower's): it is neutral.
  exports.get = function(mon, data)
    if type(mon) ~= "table" or type(mon.dvs) ~= "table" then return nil end
    if not Natures.has(mon.dvs) and mon.otId ~= nil then
      Saves.stamp(Natures, Mon, mon, data or dataOf())
    end
    return Natures.name(mon.dvs)
  end

  -- Writes a nature by name, any case, and works the stats out again.
  -- Whatever else the Pokemon's table holds is kept.  Answers the name
  -- written, or nil when `name` is not a nature.
  exports.set = function(mon, name, data)
    local up, down = Natures.indexes(name)
    if type(mon) ~= "table" or up == nil then return nil end
    if type(mon.dvs) ~= "table" then mon.dvs = {} end
    Natures.write(mon.dvs, up, down)
    data = data or dataOf()
    if data then
      local hp = mon.hp
      Mon.refreshStats(mon, data)
      if mon.isEgg then mon.hp = hp end
    end
    return Natures.name(mon.dvs)
  end

  -- The stat a nature raises and the stat it lowers (STATS keys); nil, nil
  -- for a neutral nature or a name that is not one.
  exports.effect = function(name) return Natures.effect(name) end

  -- The name that raises `up` and lowers `down` (STATS keys); the same stat
  -- twice gives the neutral nature of that row.
  exports.pick = function(up, down) return Natures.pick(up, down) end

  -- The mint tea's talk (src/Tea.lua), from a script's mod command inside an
  -- open text box; the price is Gleaming Comforts' when installed (half with
  -- CASUAL).  opts: lines (lines in place of the lady's, by Tea.TEXT key),
  -- price (another base).  Gleaming House's trainer runs it as MINT TEA.
  local function tea(vm, opts)
    return Tea.run({
      game = game, S = require("src.script.gen2.Specials").shared,
      price = function(n)
        local comforts = mod.find and mod.find("gleaming_comforts")
        local x = comforts and comforts.exports
        return x and x.price and x.price(n) or n
      end,
      get = function(mon) return exports.get(mon) end,
      set = function(mon, name) return exports.set(mon, name) end,
      sfx = function(name)
        local w = game and game.world
        if w and w.playSfxNamed then pcall(w.playSfxNamed, w, name) end
      end,
    }, vm, opts)
  end
  -- A cup poured (here or at the house) is remembered: Gleaming Rivals'
  -- Cap keeps his tip about the tea for a player who never had one.
  local function poured(result)
    if result == "changed" and mod.save then mod.save:set("teaUsed", true) end
    return result
  end
  mod.commands:register(Tea.TALK, function(ctx)
    poured(tea(ctx and ctx.vm))
    return nil
  end)
  exports.tea = function(vm, opts) return poured(tea(vm, opts)) end
  -- Has the player ever had a nature changed by the tea?
  exports.teaUsed = function() return mod.save ~= nil and mod.save:get("teaUsed") == true end
  exports.Tea = Tea
end
