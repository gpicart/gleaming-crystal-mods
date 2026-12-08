-- Gleaming Comforts: small comforts for Pokemon Crystal, one OPTIONS row
-- each (docs/dev/options-plan.md).
--
-- This file puts the pieces in place:
--   * the options, in the mod's own OPTIONS group, read when each comfort
--     happens, so a change counts at once, with no restart;
--   * REPEL AGAIN: World:repelWoreOff asks for another Repel
--     (src/RepelAgain.lua), World:useRepel remembers the kind used;
--   * QUICK HEAL: the nurse's std script gets a dispatcher and a short list
--     (src/QuickHeal.lua), and the `modcommand` it asks the option with;
--   * RIDE MUSIC: with it OFF, World:playBikeMusic plays nothing new and
--     Music.playMap is told the player is not surfing, so the map's own
--     music keeps playing;
--   * AUTOSAVE: two autosaves in the mod's storage after a map change or a
--     battle (src/Autosave.lua, written from the `core.update` hook), and
--     the title's AUTOSAVE row (`ui.title_menu.items`) when one is newer
--     than the save; the row's choice is a wrap of MainMenu:choose.
--
-- Every engine function changed here goes through src/Patch.lua (permission
-- engine_internals): no public hook reaches them.
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Patch = require(src .. "Patch")
  local RepelAgain = require(src .. "RepelAgain")
  local QuickHeal = require(src .. "QuickHeal")
  local Autosave = require(src .. "Autosave")

  mod.options:define({
    { key = "repelAgain", type = "toggle", label = "REPEL AGAIN", default = true },
    { key = "quickHeal", type = "toggle", label = "QUICK HEAL", default = false },
    { key = "rideMusic", type = "toggle", label = "RIDE MUSIC", default = true },
    { key = "autosave", type = "toggle", label = "AUTOSAVE", default = true },
  })

  local function on(key) return mod.options:get(key) == true end

  local game
  mod.events:on("game.ready", function(payload) game = payload and payload.game end)

  -- ------------------------------------------------------------ REPEL AGAIN

  local World = require("src.world.gen2.World")

  -- The kind used last, kept in the save by the mod.
  Patch.wrap(World, "useRepel", "gleaming_comforts.repel", function(original, self, itemId, ...)
    local result = original(self, itemId, ...)
    if result == "repel_used" and RepelAgain.isKind(itemId) then mod.save:set("lastRepel", itemId) end
    return result
  end)

  -- RepelWoreOffScript, with the question: Crystal's line, then "Use
  -- another <kind>?" with YES/NO.  YES runs the engine's own World:useRepel
  -- (the steps, the bag) and prints the bag's "<PLAYER> used the <item>."
  Patch.wrap(World, "repelWoreOff", "gleaming_comforts.repel", function(original, self, ...)
    local g = self.game
    local save = g and g.save
    local id = on("repelAgain") and RepelAgain.pick(save, mod.save:get("lastRepel"))
    if not (id and g.data) then return original(self, ...) end
    local data = g.data
    self:showText(self:romLine("_RepelWoreOffText"), function()
      self:showText(RepelAgain.question(data, id), function()
        self:askYesNo(function(yes)
          if yes and self:useRepel(id) == "repel_used" then
            self:showText(self:romLine("_ItemUsedText", RepelAgain.name(data, id)))
          end
        end)
      end, true)
    end)
  end)

  -- ------------------------------------------------------------- QUICK HEAL

  -- The dispatcher's first row: wScriptVar = QUICK HEAL on.
  mod.commands:register(QuickHeal.VERB, function(ctx)
    local vm = ctx and ctx.vm
    if vm then vm.scriptVar = on("quickHeal") and 1 or 0 end
    return nil
  end)

  local installed = false
  local function installQuickHeal(g)
    local data = g and g.data
    if installed or not data then return installed end
    local std = data.gen2StdScripts
    local entry = std and std.scripts and std.scripts[QuickHeal.STD]
    local order = data.gen2Constants and data.gen2Constants.specialOrder
      or (g.world and g.world.constants and g.world.constants.specialOrder)
    local function nameOf(id)
      return type(order) == "table" and order[(tonumber(id) or -1) + 1] or nil
    end
    installed = entry ~= nil and QuickHeal.install(data.gen2Scripts, entry.key, nameOf, data.gen2Text) or false
    return installed
  end
  mod.events:on("game.ready", function(payload) installQuickHeal(payload and payload.game) end)

  -- ------------------------------------------------------------- RIDE MUSIC

  -- The bike: .GetOnBike's song, and the bike row of a map's music on
  -- entering (World:setMapMusic falls back to the map's song on false).
  Patch.wrap(World, "playBikeMusic", "gleaming_comforts.music", function(original, self, ...)
    if not on("rideMusic") then return false end
    return original(self, ...)
  end)

  -- The water: every map song passes through Music.playMap, which plays the
  -- surf song over it while surfing.
  local Music = require("src.core.Music")
  Patch.wrap(Music, "playMap", "gleaming_comforts.music", function(original, data, mapId, onBike, surfing, ...)
    if surfing and not on("rideMusic") then surfing = false end
    return original(data, mapId, onBike, surfing, ...)
  end)

  -- --------------------------------------------------------------- AUTOSAVE

  local auto = Autosave.new({
    storage = mod.storage,
    enabled = function() return on("autosave") end,
    log = function(fmt, ...) print("[gleaming_comforts] " .. fmt:format(...)) end,
  })
  mod.events:on("map.entered", function() auto:arm("map") end)
  mod.events:on("battle.ended", function() auto:arm("battle") end)
  mod.events:on("save.loaded", function() auto:reset() end)
  mod.events:on("save.created", function() auto:reset() end)

  -- Once a frame, after the game's own update.
  mod.hooks:wrap("core.update", function(nextFn, g, dt)
    local result = nextFn(g, dt)
    local ok, err = pcall(auto.tick, auto, g)
    if not ok then auto.log("autosave: %s", tostring(err)) end
    return result
  end)

  -- The title: an AUTOSAVE row under CONTINUE when an autosave is newer
  -- than the save.  The entry found is kept for the row's choice.
  local offered
  mod.hooks:wrap("ui.title_menu.items", function(nextFn, g, items)
    items = nextFn(g, items)
    offered = nil
    if type(items) ~= "table" or not on("autosave") then return items end
    local hasContinue = false
    for _, item in ipairs(items) do
      if type(item) == "table" and item.value == "continue" then hasContinue = true end
    end
    if not hasContinue then return items end
    local Save = require("src.core.gen2.Save")
    local okL, save = pcall(Save.load, nil, g and g.data)
    local entry = okL and auto:newerFor(save) or nil
    if not entry then return items end
    offered = { entry = entry, data = g and g.data }
    return (Autosave.withRow(items))
  end)

  -- The row's choice: the save panel shows the autosave, and A continues
  -- from it (MainMenu:update hands self.save to CONTINUE).  Backing out
  -- puts the slot's save back.
  local MainMenu = require("src.ui.gen2.MainMenu")
  Patch.wrap(MainMenu, "choose", "gleaming_comforts.autosave", function(original, self, value, ...)
    if self.autosaveNormal then
      self.save, self.autosaveNormal = self.autosaveNormal, nil
    end
    if value == Autosave.ROW then
      if not offered then return end
      if not offered.ready then
        offered.ready = Autosave.prepare(offered.entry.save, offered.data)
      end
      self.autosaveNormal = self.save
      self.save = offered.ready
      return original(self, "continue", ...)
    end
    return original(self, value, ...)
  end)
  Patch.wrap(MainMenu, "update", "gleaming_comforts.autosave", function(original, self, ...)
    local result = original(self, ...)
    if self.phase == "menu" and self.autosaveNormal then
      self.save, self.autosaveNormal = self.autosaveNormal, nil
    end
    return result
  end)

  local exports = mod.exports or {}
  mod.exports = exports
  exports.RepelAgain = RepelAgain
  exports.QuickHeal = QuickHeal
  exports.Autosave = Autosave
  -- The autosave's state (writes, the last stamp) and "write one now" (the
  -- tests, the debug tab).
  exports.autosave = auto
  exports.autosaveNow = function(g)
    g = g or game
    return auto:allowed(g) and auto:write(g) or false
  end
  -- Whether the nurse's short list is in place (the tests, the debug tab).
  exports.quickHealReady = function() return installQuickHeal(game) end
end
