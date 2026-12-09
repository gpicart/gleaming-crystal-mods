-- Gleaming Pokegear: Gleaming Crystal's Pokegear for Pokemon Crystal
-- (docs/dev/ui-plan.md, gleaming_pokegear).
--
-- PR 1: the Pokegear as an app.  A dark title bar takes the place of
-- Crystal's icon strip and its arrow (src/Apps.lua), and the clock card is
-- the gear's home (src/Home.lua): the sky of the time of day, a bar of the
-- day's hours, the clock, and a dock with the apps the player owns (map,
-- phone, radio) that left, right and A open; B on an app comes back home
-- (src/Gear.lua).  POKEGEAR GLEAMING (the default) or CRYSTAL, on the mod's
-- own page under START > MODS, read every frame.  The map, phone and radio
-- cards keep Crystal's look under the bar until their own pull requests.
--
-- Needs gleaming_ui: the home is drawn with its kit (the card, the small
-- font, the draw list).
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Gear = require(src .. "Gear")
  local Patch = require(src .. "Patch")

  mod.options:define({
    { key = "gear", type = "choice", label = "POKEGEAR", default = "gleaming",
      choices = { { "GLEAMING", "gleaming" }, { "CRYSTAL", "crystal" } } },
  })
  local function on() return mod.options:get("gear") ~= "crystal" end
  local function log(fmt, ...) mod.log:info(fmt, ...) end

  local exports = mod.exports or {}
  mod.exports = exports
  exports.on = on
  exports.installed = false
  -- What the driver reads (a mod's love.graphics is its own copy).
  exports.drawn = function() return Gear.drawn end
  exports.failed = function() return Gear.failed end

  -- At game.ready gleaming_ui (a dependency) has loaded and exported its kit.
  mod.events:on("game.ready", function()
    if exports.installed then return end
    local ui = mod.find and mod.find("gleaming_ui")
    local kit = ui and ui.exports
    if not (kit and kit.Draw and kit.SmallFont) then
      log("gleaming_ui's kit is missing: Crystal's Pokegear stays")
      return
    end
    exports.installed = Gear.install(Patch, {
      Pokegear = require("src.ui.gen2.Pokegear"),
      Chrome = require("src.ui.gen2.Chrome"),
      Clock = require("src.core.gen2.Clock"),
    }, kit, on, log)
    log("the Pokegear as an app: the bar and the clock home with its dock")
  end)
end
