-- Gleaming Menus: Gleaming Crystal's menus for Pokemon Crystal
-- (docs/dev/ui-plan.md, gleaming_menus).
--
-- PR 1: START as a phone (src/PhoneMenu.lua).  START MENU PHONE (the
-- default) or LIST, on the mod's own page under START > MODS; read every
-- time START opens, so a change shows the next time.  SELECT on the phone
-- picks an icon up to move it; the order is kept in this mod's save data.
--
-- PR 2: the bag as cards (src/Pack.lua, src/BagView.lua): a bar of pocket
-- tiles, a card a row with the item's kind drawn (src/ItemIcons.lua), its
-- name, quantity and description.  BAG GLEAMING (the default) or CRYSTAL,
-- read on every frame.  The engine's PackMenu changes through src/Patch.lua
-- (permission engine_internals).
--
-- Needs gleaming_ui (the base every Gleaming UI mod stands on: its cards
-- frame the phone's yes/no and messages).  With `pokegear_menu` (another
-- author's START grid) installed this mod's phone stands down and its row
-- shows LIST.
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local PhoneMenu = require(src .. "PhoneMenu")
  local Pack = require(src .. "Pack")
  local Patch = require(src .. "Patch")

  -- Another START menu mod: ours stands down while it is installed.
  local OTHER_START = "pokegear_menu"

  local schema = {
    { key = "startMenu", type = "choice", label = "START MENU", default = "phone",
      choices = { { "PHONE", "phone" }, { "LIST", "list" } } },
    { key = "bag", type = "choice", label = "BAG", default = "gleaming",
      choices = { { "GLEAMING", "gleaming" }, { "CRYSTAL", "crystal" } } },
  }
  mod.options:define(schema)
  local function log(fmt, ...) mod.log:info(fmt, ...) end

  local broken = false
  local bagBroken, bagInstalled = false, false
  local function bagOn() return bagInstalled and not bagBroken and mod.options:get("bag") ~= "crystal" end
  local function phoneOn()
    if broken then return false end
    if mod.find and mod.find(OTHER_START) then return false end
    return mod.options:get("startMenu") ~= "list"
  end

  PhoneMenu.store = {
    get = function()
      local order = mod.save:get("order")
      return type(order) == "table" and order or nil
    end,
    set = function(order) mod.save:set("order", order) end,
  }
  PhoneMenu.onBroken = function(why)
    broken = true
    mod.log:error("the phone failed to draw, START is the list for this session: %s", tostring(why))
  end

  mod.content.screens:register("Gen2StartMenu", {
    new = function(game, opts)
      if phoneOn() then return PhoneMenu.new(game, opts) end
      return require("src.ui.gen2.StartMenu").new(game, opts)
    end,
  })

  local exports = mod.exports or {}
  mod.exports = exports
  exports.phoneOn = phoneOn
  exports.PhoneMenu = PhoneMenu
  -- How many phones have been drawn (the driver's count: a mod's
  -- love.graphics is its own copy).
  exports.drawn = function() return PhoneMenu.drawn end
  exports.bagOn = bagOn
  exports.bagsDrawn = function() return Pack.drawn end

  mod.events:on("game.ready", function()
    -- The bag: drawn with gleaming_ui's small font.
    local ui = mod.find and mod.find("gleaming_ui")
    local kit = ui and ui.exports
    -- (Loaded twice, the patches are already on.)
    if not bagInstalled and kit and kit.SmallFont then
      Pack.install(Patch, require("src.ui.gen2.PackMenu"), require("src.ui.gen2.Chrome"), kit,
        bagOn, log, function(why)
          bagBroken = true
          mod.log:error("the bag failed to draw, it is Crystal's for this session: %s", tostring(why))
        end)
      bagInstalled = true
      log("the bag: the pocket bar and the cards (BAG CRYSTAL for Crystal's)")
    elseif not bagInstalled then
      log("gleaming_ui's kit is missing: the bag stays Crystal's")
    end
    if mod.find and mod.find(OTHER_START) then
      -- The row keeps the player's stored value (for the day the other mod
      -- goes) but shows "LIST: OTHER MOD", one choice writing it back.
      local stored = mod.options:get("startMenu")
      schema[1].choices = { { "LIST: OTHER MOD", stored } }
      schema[1].lockedBy = OTHER_START
      log("%s is installed: START keeps its menu", OTHER_START)
    elseif not (mod.find and mod.find("gleaming_ui")) then
      log("gleaming_ui is missing: the phone draws, its boxes keep Crystal's frame")
    else
      log("START menu: the phone (START MENU LIST for Crystal's)")
    end
  end)
end
