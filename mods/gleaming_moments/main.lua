-- Gleaming Moments: Gleaming Crystal's story moments for Pokemon Gold,
-- Silver and Crystal (docs/dev/screens-rest-plan.md, PRs 8-10).
--
-- PR 8: an evolution (src/Evolution.lua) and an egg hatching
-- (src/Hatch.lua) play Crystal's animation on a stage under a bar
-- (src/Stage.lua) and close on a card of the new Pokemon, while MOMENTS is
-- GLEAMING (the default; CRYSTAL gives Crystal's own screens back, at
-- once), on the mod's own page under START > MODS.  If a screen ever fails
-- to draw, Crystal's takes over for the session and the log says why.
--
-- PR 9: the Hall of Fame (src/Hall.lua, src/HallScreen.lua): the
-- induction's slides on the stage with each Pokemon's card, and the team's
-- photo; the PC's viewer opens each team on its photo.  The photo's
-- caption (name, time, badges, Pokedex, day) is kept in this mod's save
-- bucket (`photos`, by win count).
--
-- PR 10: the debug menu's Moments tab (src/Debug.lua), with
-- gleaming_debug.
--
-- Needs gleaming_ui (its kit draws the bar and the cards).  Gleaming
-- Abilities, Gleaming Natures and Gleaming IVs are optional: their exports
-- put the ability, the nature and the IVs on the cards.  With Gleaming Dex
-- the new entry after an evolution opens after the card.
return function(mod)
  local okVersion, GameVersion = pcall(require, "src.core.GameVersion")
  local version = okVersion and GameVersion.get and GameVersion.get() or "crystal"
  local ORIGINAL = (version == "gold" or version == "silver") and "ORIGINAL" or "CRYSTAL"
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Patch = require(src .. "Patch")
  local Evolution = require(src .. "Evolution")
  local Hatch = require(src .. "Hatch")
  local Hall = require(src .. "Hall")

  mod.options:define({
    { key = "moments", type = "choice", label = "MOMENTS", default = "gleaming",
      choices = { { "GLEAMING", "gleaming" }, { ORIGINAL, "crystal" } } },
  })
  local function log(fmt, ...) mod.log:info(fmt, ...) end
  local installed = false
  local function on() return installed and mod.options:get("moments") ~= "crystal" end

  local exports = mod.exports or {}
  mod.exports = exports
  exports.on = on
  exports.installed = function() return installed end
  -- How many times each screen was drawn, and the last card's view (the
  -- drivers': a mod's love.graphics is its own copy).
  exports.drawn = function()
    return { evolution = Evolution.drawn.stage, evolutionCard = Evolution.drawn.card,
      hatch = Hatch.drawn.stage, hatchCard = Hatch.drawn.card,
      hall = Hall.drawn.stage, hallCard = Hall.drawn.card, hallPhoto = Hall.drawn.photo }
  end
  exports.lastHall = function() return Hall.last end
  exports.lastEvolution = function() return Evolution.last end
  exports.lastHatch = function() return Hatch.last end
  exports.Stage = require(src .. "Stage")
  exports.Evolution = Evolution
  exports.Hatch = Hatch
  exports.Hall = Hall

  -- Another mod's exports, when it is installed.
  local function other(id)
    local found = mod.find and mod.find(id)
    return found and found.exports or nil
  end

  local game = nil
  -- The ability, the nature, the IVs and where it hatched, for the cards.
  local extras = {
    ability = function(mon)
      local ab = other("gleaming_abilities")
      if not (ab and ab.on and ab.of and ab.name and ab.on()) then return nil end
      local ok, id = pcall(ab.of, mon)
      return ok and id and (ab.name(id) or id) or nil
    end,
    nature = function(mon)
      local n = other("gleaming_natures")
      if not (n and n.get and n.effect) then return nil end
      local ok, name = pcall(n.get, mon, game and game.data)
      if not ok or not name then return nil end
      local up, down = n.effect(name)
      return { name = name, up = up, down = down }
    end,
    ivs = function(mon)
      local iv = other("gleaming_ivs")
      if not (iv and iv.get) then return nil end
      local ok, values = pcall(iv.get, mon, game and game.data)
      return ok and values or nil
    end,
    -- Crystal's caught data: the landmark it hatched at (Gold and Silver
    -- keep none).
    place = function(mon)
      local world = game and game.world
      local at = tonumber(mon.caughtLocation) or 0
      if at <= 0 or at == 0x7e or not (world and world.landmarkName) then return nil end
      local ok, name = pcall(world.landmarkName, world, at)
      if not (ok and name) then return nil end
      return exports.Stage.mixed((tostring(name):gsub("¯", " ")))
    end,
  }

  -- After every other mod's game.ready (priority below theirs), so the
  -- evolution's card is drawn before Gleaming Dex's new entry opens.
  mod.events:on("game.ready", function(payload)
    game = payload and payload.game or game
    if installed then return end
    local kit = other("gleaming_ui")
    if not (kit and kit.Draw and kit.Draw.list and kit.Draw.bar and kit.SmallFont and kit.Palette) then
      log("gleaming_ui's kit is missing: the moments stay Crystal's")
      return
    end
    local deps = {
      Patch = Patch, Chrome = require("src.ui.gen2.Chrome"), kit = kit, paint = require(src .. "Paint"),
      on = function() return mod.options:get("moments") ~= "crystal" end,
      extras = extras,
      log = function(fmt, ...) mod.log:error(fmt, ...) end,
    }
    deps.EvolutionAnim = require("src.ui.gen2.EvolutionAnim")
    Evolution.install(deps)
    deps.EggHatchAnim = require("src.ui.gen2.EggHatchAnim")
    Hatch.install(deps)
    deps.HallOfFame = require("src.ui.gen2.HallOfFame")
    deps.Core = require("src.core.gen2.HallOfFame")
    deps.Save = require("src.core.gen2.Save")
    deps.Palettes = require("src.world.gen2.Palettes")
    deps.Assets = require("src.render.Assets")
    deps.GbcPalette = require("src.render.GbcPalette")
    -- The photos' captions, by win count, in this save's bucket.
    deps.captions = {
      get = function(winCount)
        local photos = mod.save and mod.save:get("photos")
        return type(photos) == "table" and photos[tostring(winCount)] or nil
      end,
      set = function(winCount, caption)
        if not (mod.save and caption) then return end
        local photos = mod.save:get("photos")
        if type(photos) ~= "table" then photos = {} end
        photos[tostring(winCount)] = caption
        mod.save:set("photos", photos)
      end,
    }
    deps.now = function()
      local ok, now = pcall(os.date, "*t")
      return ok and now or nil
    end
    require(src .. "HallScreen").install(deps)
    -- The debug menu's Moments tab, only when gleaming_debug, a
    -- development tool, is installed.  No manifest entry names it, so a
    -- player's launcher never lists it.
    local debug = other("gleaming_debug")
    if debug and debug.addPage then
      require(src .. "Debug").register(debug, {
        Screens = require("src.ui.Screens"), Mon = require("src.battle.gen2.Mon"), Core = deps.Core })
    end
    installed = true
    log("moments: the evolution, the hatching and the Hall of Fame on a stage (MOMENTS CRYSTAL for Crystal's)")
  end, -10)
end
