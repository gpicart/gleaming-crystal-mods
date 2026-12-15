-- Gleaming Dex: Gleaming Crystal's Pokedex for Pokemon Crystal
-- (docs/dev/dex-dexnav-box-plan.md, gleaming_dex).
--
-- PR 1: the list (src/Screen.lua): a row per species with Crystal's icon,
-- its number and name and a ball once caught, and a card for the picked
-- one, drawn with gleaming_ui's kit.  POKEDEX GLEAMING (the default) or
-- CRYSTAL, on the mod's own page under START > MODS; it changes at once.
-- Crystal's three orders, its search and its option screen stay the
-- engine's; the option and search screens and the Unown dex are still
-- Crystal's look.
--
-- PR 2: the entry (src/Entry.lua, src/EntryView.lua): tabs on a bar,
-- Info and Area; left and right go round the tabs, A cries, SELECT
-- switches the area's region, B goes back.
--
-- PR 3: Stats (base stats, the EVs it gives with Gleaming EVs, the
-- abilities with Gleaming Abilities) and Bio (catch rate, growth, eggs,
-- gender, the evolution line, wild items), once caught; up and down go
-- to the seen species before and after.
--
-- PR 4: Moves (the level-up moves, SELECT the TMs and HMs, A the next
-- page), and the option screen, the search and the Unown dex in the look.
--
-- PR 5: the debug menu's Dex tab (src/Debug.lua), with gleaming_debug.
--
-- Helpers (docs/dev/helpers-plan.md, src/Helpers.lua): START on a
-- Pokemon's summary opens its entry on Moves, B comes back; a new entry
-- opens after evolving into a species not caught before.  Both work with
-- POKEDEX GLEAMING and CRYSTAL.
--
-- With another author's Pokedex mod installed (`gen3_dex`, `useful_dex`)
-- this one stands down and Crystal's (or that mod's) screen is drawn.
return function(mod)
  -- The choice that keeps the game's own screen reads CRYSTAL on Crystal
  -- and ORIGINAL on Gold and Silver (its value stays "crystal").
  local okVersion, GameVersion = pcall(require, "src.core.GameVersion")
  local version = okVersion and GameVersion.get and GameVersion.get() or "crystal"
  local ORIGINAL = (version == "gold" or version == "silver") and "ORIGINAL" or "CRYSTAL"
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Screen = require(src .. "Screen")
  local Patch = require(src .. "Patch")
  local Helpers = require(src .. "Helpers")

  -- Other Pokedex mods: ours stands down while one is installed.
  local OTHERS = { "gen3_dex", "useful_dex" }

  mod.options:define({
    { key = "dex", type = "choice", label = "POKEDEX", default = "gleaming",
      choices = { { "GLEAMING", "gleaming" }, { ORIGINAL, "crystal" } } },
  })
  local installed, other = false, nil
  local function on() return installed and not other and mod.options:get("dex") ~= "crystal" end
  local function log(fmt, ...) mod.log:info(fmt, ...) end

  local exports = mod.exports or {}
  mod.exports = exports
  exports.on = on
  exports.installed = function() return installed end
  -- How many times the list was drawn, and the last view (the driver's).
  exports.drawn = function() return Screen.drawn end
  exports.last = function() return Screen.last end
  -- How many times the entry (Info or Area) was drawn.
  exports.entryDrawn = function() return Screen.entryDrawn end
  -- Whether the last Area drawn used Gleaming Pokegear's map.
  exports.artDrawn = function() return Screen.artDrawn end
  -- How many times the option, search or Unown screen was drawn.
  exports.menuDrawn = function() return Screen.menuDrawn end
  -- Whether START on this summary (an engine SummaryMenu) opens the
  -- Pokedex now: Gleaming Party's "START Dex" at the summary's foot.
  exports.summaryDex = function(menu)
    if not (installed and Helpers.ctxOf) then return false end
    local ok, can = pcall(Helpers.canOpen, menu, Helpers.ctxOf(menu and menu.game))
    return ok and can or false
  end
  -- How many times START on a summary and an evolution opened the Pokedex.
  exports.fromSummary = function() return Helpers.fromSummary end
  exports.afterEvolution = function() return Helpers.afterEvolution end

  mod.events:on("game.ready", function()
    -- Gleaming Comforts' TRADE EVOS: the evolution line reads its rule.
    local comforts = mod.find and mod.find("gleaming_comforts")
    local ce = comforts and comforts.exports
    if ce and type(ce.tradeEvos) == "function" and ce.TradeEvos then
      require(src .. "Facts").tradeLevel = function() return ce.tradeEvos() and ce.TradeEvos.LEVEL or nil end
    end
    if installed then return end
    for _, id in ipairs(OTHERS) do
      if mod.find and mod.find(id) then other = id end
    end
    if other then log("%s is installed: the Pokedex stays that mod's", other) end
    local ui = mod.find and mod.find("gleaming_ui")
    local kit = ui and ui.exports
    if not (kit and kit.Draw and kit.Palette and kit.SmallFont) then
      log("gleaming_ui's kit is missing: the Pokedex stays Crystal's")
      return
    end
    Screen.install(Patch, require("src.ui.gen2.PokedexMenu"), kit, on, log)
    -- The helpers, after the screen's wraps so B on an entry opened from
    -- the summary is theirs first.
    local EngineFlags = require("src.core.gen2.EngineFlags")
    local BattleState = require("src.ui.gen2.BattleState")
    local okFlag, flagId = pcall(EngineFlags.id, "ENGINE_POKEDEX")
    Helpers.install({
      Patch = Patch, Screens = require("src.ui.Screens"),
      SummaryMenu = require("src.ui.gen2.SummaryMenu"),
      PokedexMenu = require("src.ui.gen2.PokedexMenu"),
      EvolutionAnim = require("src.ui.gen2.EvolutionAnim"),
      on = on, log = log, flagId = okFlag and flagId or nil,
      isBattle = function(state) return type(state) == "table" and getmetatable(state) == BattleState end,
    })
    -- Gleaming Pokegear's map drawing on Area, when it is installed and
    -- its MAP is GLEAMING; Crystal's map otherwise.
    Screen.mapArt = function(region, data)
      local gear = mod.find and mod.find("gleaming_pokegear")
      local art = gear and gear.exports and gear.exports.mapArt
      return art and art(region, data) or nil
    end
    -- Gleaming EVs' yield (the gold "+n" on Stats) and Gleaming Abilities'
    -- list (the pills on Stats, while ABILITIES is on).
    Screen.evYield = function(species)
      local evs = mod.find and mod.find("gleaming_evs")
      local yield = evs and evs.exports and evs.exports.yield
      return yield and yield(species) or nil
    end
    -- Gleaming Unlocks' gates (EVO CHIP, MOVE CHIP), when it is installed.
    Screen.unlocks = function()
      local u = mod.find and mod.find("gleaming_unlocks")
      return u and u.exports and u.exports.has or nil
    end
    Screen.abilities = function(species)
      local ab = mod.find and mod.find("gleaming_abilities")
      local x = ab and ab.exports
      if not (x and x.list and x.name) then return nil end
      if x.on and not x.on() then return nil end
      local ids = x.list(species)
      if not ids then return nil end
      local out, seen = {}, {}
      for slot = 1, 3 do
        local id = ids[slot]
        if id and not seen[id] then
          seen[id] = true
          out[#out + 1] = { id = id, name = x.name(id) or id, text = x.text and x.text(id) or nil, hidden = slot == 3 }
        end
      end
      return out
    end
    -- Gleaming Split's category (Moves), while SPLIT is on.
    Screen.categoryOf = function(moveId, moveType)
      local split = mod.find and mod.find("gleaming_split")
      local x = split and split.exports
      if not (x and x.categoryOf) then return nil end
      if x.enabled and not x.enabled() then return nil end
      return x.categoryOf(moveId, moveType)
    end
    -- Gleaming Moveset's full level-up list (the pre-evolutions' moves
    -- too), for the Moves tab.
    Screen.lineMoves = function(species)
      local moveset = mod.find and mod.find("gleaming_moveset")
      local x = moveset and moveset.exports
      if not (x and x.lineMoves) then return nil end
      return x.lineMoves(species)
    end
    installed = true
    log("pokedex: Gleaming's list")
    -- The debug menu's Dex tab, only when gleaming_debug, a development
    -- tool, is installed.  Asked here, when every mod has run: no manifest
    -- entry names it, so a player's launcher never lists it.
    local debug = mod.find and mod.find("gleaming_debug")
    if debug and debug.exports and debug.exports.addPage then
      require(src .. "Debug").register(debug.exports)
    end
  end)
end
