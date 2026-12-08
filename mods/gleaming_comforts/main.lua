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
--   * RUN: movement.speed halves a step on foot while B is held, or always
--     with B held to walk (src/Run.lua);
--   * FREE HMS: fieldmove.eligibility lets the machine in the bag stand in
--     when nobody in the party knows the move, and ui.party.submenu offers
--     FLY and FLASH in every Pokemon's menu (src/FreeHms.lua);
--   * the locks: with another mod that runs (gen2run, Run Forrest, Running
--     Shoes) or that frees the field moves (Modern Field Moves) installed, our
--     row shows OFF, cannot be changed and does nothing, so two mods never
--     answer the same press.
--
-- Every engine function changed here goes through src/Patch.lua (permission
-- engine_internals): no public hook reaches them.  RUN and FREE HMS use
-- public hooks only.
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Patch = require(src .. "Patch")
  local RepelAgain = require(src .. "RepelAgain")
  local QuickHeal = require(src .. "QuickHeal")
  local Run = require(src .. "Run")
  local FreeHms = require(src .. "FreeHms")

  local schema = mod.options:define({
    { key = "repelAgain", type = "toggle", label = "REPEL AGAIN", default = true },
    { key = "quickHeal", type = "toggle", label = "QUICK HEAL", default = false },
    { key = "rideMusic", type = "toggle", label = "RIDE MUSIC", default = true },
    { key = "run", type = "choice", label = "RUN", default = Run.HOLD, choices = Run.CHOICES },
    { key = "freeHms", type = "toggle", label = "FREE HMS", default = false },
  })

  -- The rows another installed mod has taken over: key -> that mod's id.
  local locked = {}

  local function on(key) return not locked[key] and mod.options:get(key) == true end

  local game
  mod.events:on("game.ready", function(payload) game = payload and payload.game end)

  -- ------------------------------------------------------------------ LOCKS

  local function firstInstalled(ids)
    for _, id in ipairs(ids) do
      if mod.find and mod.find(id) then return id end
    end
    return nil
  end

  -- A locked row keeps the player's stored value (for the day the other mod
  -- goes) but shows "OFF: OTHER MOD", with one choice that writes that same
  -- value back.
  local function lockRow(key, by)
    locked[key] = by
    for _, row in ipairs(schema) do
      if row.key == key then
        local stored = mod.options:get(key)
        row.type, row.choices = "choice", { { "OFF: OTHER MOD", stored } }
        row.lockedBy = by
      end
    end
  end

  -- Every mod has run by the time the game is ready, so mod.find sees them.
  local function applyLocks()
    local runBy, hmsBy = firstInstalled(Run.OTHERS), firstInstalled(FreeHms.OTHERS)
    if runBy and not locked.run then lockRow("run", runBy) end
    if hmsBy and not locked.freeHms then lockRow("freeHms", hmsBy) end
  end
  mod.events:on("game.ready", applyLocks)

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

  -- -------------------------------------------------------------------- RUN

  mod.hooks:wrap("movement.speed", function(next, frames, ctx)
    frames = next(frames, ctx)
    if locked.run then return frames end
    return Run.frames(mod.options:get("run"), frames, ctx)
  end)

  -- --------------------------------------------------------------- FREE HMS

  local FieldMoves = require("src.world.gen2.FieldMoves")

  mod.hooks:wrap("fieldmove.eligibility", function(next, moveId, ctx)
    local known = next(moveId, ctx)
    if known ~= nil or not on("freeHms") then return known end
    local save = (ctx and ctx.save) or (game and game.save)
    return FreeHms.user(nil, moveId, save, (ctx and ctx.party) or (save and save.party))
  end)

  mod.hooks:wrap("ui.party.submenu", function(next, g, items, mon, ctx)
    items = next(g, items, mon, ctx)
    if not on("freeHms") or (ctx and ctx.battle) then return items end
    local owner = g or game
    local save = owner and owner.save
    local data = owner and owner.data
    local function hasBadge(id) return FieldMoves.hasBadge(save, FieldMoves.BADGE[id]) end
    return FreeHms.submenu(items, mon, save, hasBadge, data and data.moves)
  end)

  local exports = mod.exports or {}
  mod.exports = exports
  exports.RepelAgain = RepelAgain
  exports.QuickHeal = QuickHeal
  exports.Run = Run
  exports.FreeHms = FreeHms
  -- The rows another mod has taken over (key -> its id), after the game is
  -- ready; `applyLocks` again for the tests.
  exports.locked = function() return locked end
  exports.applyLocks = applyLocks
  -- Whether the nurse's short list is in place (the tests, the debug tab).
  exports.quickHealReady = function() return installQuickHeal(game) end
end
