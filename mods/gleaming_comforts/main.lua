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
--   * RETRY BOSSES: the point before a scene is kept on every logic step
--     (World:tickFrameClocks), and BattleState:completeBattle asks
--     "Try again?" after a lost boss battle (src/Retry.lua);
--   * GIFTS TO PC: World:readVar answers a gift script's party question,
--     and World:givePoke, World:giveEgg and the GiveShuckle / GiveOddEgg
--     specials give to the box (src/GiftsToPc.lua).
--
-- Every engine function changed here goes through src/Patch.lua (permission
-- engine_internals): no public hook reaches them.
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Patch = require(src .. "Patch")
  local RepelAgain = require(src .. "RepelAgain")
  local QuickHeal = require(src .. "QuickHeal")
  local Retry = require(src .. "Retry")
  local GiftsToPc = require(src .. "GiftsToPc")

  mod.options:define({
    { key = "repelAgain", type = "toggle", label = "REPEL AGAIN", default = true },
    { key = "quickHeal", type = "toggle", label = "QUICK HEAL", default = false },
    { key = "rideMusic", type = "toggle", label = "RIDE MUSIC", default = true },
    { key = "retryBosses", type = "toggle", label = "RETRY BOSSES", default = false },
    { key = "giftsToPc", type = "toggle", label = "GIFTS TO PC", default = true },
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

  -- ----------------------------------------------------------- RETRY BOSSES

  -- Points are per game: a new save or a CONTINUE starts without one.
  mod.events:on("save.loaded", function() Retry.state.point, Retry.state.wasIdle = nil, false end)
  mod.events:on("map.entered", function() Retry.state.wasIdle = false end)

  -- The step listener, and the GIFTS TO PC line once the world is idle.
  local pendingLines = {}
  Patch.wrap(World, "tickFrameClocks", "gleaming_comforts.step", function(original, self, ...)
    local r = original(self, ...)
    local g = self.game
    if g and g.world == self then
      Retry.step(g, on("retryBosses"))
      if #pendingLines > 0 and not Retry.busy(g) and not (self.player and self.player.moving) then
        local line = table.remove(pendingLines, 1)
        self:showText(line())
      end
    end
    return r
  end)

  local BattleState = require("src.ui.gen2.BattleState")
  local TextBox = require("src.render.TextBox")
  Patch.wrap(BattleState, "completeBattle", "gleaming_comforts.retry", function(original, self, ...)
    local g = self.game
    local world = g and g.world
    local mapId = world and world.map and world.map.id
    local point = on("retryBosses") and Retry.pointFor(mapId)
    if not (point and Retry.eligible(self, g and g.save)) then return original(self, ...) end
    -- The question over the faded screen: the battle stays in its fade-out
    -- (no update runs under the box), and NO finishes it as Crystal does.
    local args = { n = select("#", ...), ... }
    g.stack:push(TextBox.new(g, Retry.QUESTION, nil, { choice = function(yes)
      if yes then
        local loaded, save = Retry.load(g, point)
        if loaded then
          local at = save.position
          Retry.state.recheck = type(at) == "table" and at.map and { map = at.map, x = at.x, y = at.y } or nil
          return
        end
      end
      original(self, unpack(args, 1, args.n))
    end }))
  end)

  -- ------------------------------------------------------------ GIFTS TO PC

  local function nameOf(world)
    local order = world and world.constants and world.constants.specialOrder
    return function(id)
      return type(order) == "table" and order[(tonumber(id) or -1) + 1] or nil
    end
  end

  -- The gift script's party question: a full party reads as five.
  Patch.wrap(World, "readVar", "gleaming_comforts.gifts", function(original, self, varId, ...)
    local value = original(self, varId, ...)
    if varId ~= GiftsToPc.VAR_PARTYCOUNT or not on("giftsToPc") then return value end
    local g = self.game
    local vm = self.vm
    if value >= GiftsToPc.PARTY_LENGTH and GiftsToPc.applies(g and g.save)
        and vm and GiftsToPc.isGate(vm.cmdList, vm.cmdIndex, nameOf(self)) then
      return GiftsToPc.PARTY_LENGTH - 1
    end
    return value
  end)

  local function lineFor(data, world, mon)
    local ok, text = pcall(world.romLine, world, GiftsToPc.LINE, GiftsToPc.name(data, mon))
    return ok and text or (GiftsToPc.name(data, mon) .. " was\nsent to BILL's PC.")
  end

  -- `world` the World, `fn` the engine's giver: the gift goes to the box when
  -- the party is full, and its line waits for the script to end.
  local function give(world, fn, ...)
    local g = world and world.game
    if not (on("giftsToPc") and g and g.save) then return fn(...) end
    local results, sent = GiftsToPc.withRoom(g.save, g.data, fn, ...)
    for _, mon in ipairs(sent or {}) do
      pendingLines[#pendingLines + 1] = function() return lineFor(g.data, world, mon) end
    end
    return unpack(results, 1, table.maxn(results))
  end

  Patch.wrap(World, "givePoke", "gleaming_comforts.gifts", function(original, self, ...)
    return give(self, function(...) return original(self, ...) end, ...)
  end)
  Patch.wrap(World, "giveEgg", "gleaming_comforts.gifts", function(original, self, ...)
    return give(self, function(...) return original(self, ...) end, ...)
  end)
  -- Kirk's Shuckie and the Odd Egg: the specials' dispatch table is rebuilt
  -- when a specials module merges in, so the wraps are put back on
  -- game.ready (Patch.wrap does nothing on a table already wrapped).
  local Vm = require("src.script.gen2.Vm")
  local function wrapSpecials()
    for _, special in ipairs({ "GiveShuckle", "GiveOddEgg" }) do
      if type(Vm.SPECIALS[special]) == "function" then
        Patch.wrap(Vm.SPECIALS, special, "gleaming_comforts.gifts", function(original, vm, ...)
          local world = game and game.world
          if not world then return original(vm, ...) end
          return give(world, function(...) return original(vm, ...) end, ...)
        end)
      end
    end
  end
  wrapSpecials()
  mod.events:on("game.ready", wrapSpecials)

  local exports = mod.exports or {}
  mod.exports = exports
  exports.RepelAgain = RepelAgain
  exports.QuickHeal = QuickHeal
  exports.Retry = Retry
  exports.GiftsToPc = GiftsToPc
  -- Whether the nurse's short list is in place (the tests, the debug tab).
  exports.quickHealReady = function() return installQuickHeal(game) end
end
