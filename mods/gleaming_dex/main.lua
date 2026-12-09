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
-- With another author's Pokedex mod installed (`gen3_dex`, `useful_dex`)
-- this one stands down and Crystal's (or that mod's) screen is drawn.
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Screen = require(src .. "Screen")
  local Patch = require(src .. "Patch")

  -- Other Pokedex mods: ours stands down while one is installed.
  local OTHERS = { "gen3_dex", "useful_dex" }

  mod.options:define({
    { key = "dex", type = "choice", label = "POKEDEX", default = "gleaming",
      choices = { { "GLEAMING", "gleaming" }, { "CRYSTAL", "crystal" } } },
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

  mod.events:on("game.ready", function()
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
    -- Gleaming Pokegear's map drawing on Area, when it is installed and
    -- its MAP is GLEAMING; Crystal's map otherwise.
    Screen.mapArt = function(region, data)
      local gear = mod.find and mod.find("gleaming_pokegear")
      local art = gear and gear.exports and gear.exports.mapArt
      return art and art(region, data) or nil
    end
    installed = true
    log("pokedex: Gleaming's list")
  end)
end
