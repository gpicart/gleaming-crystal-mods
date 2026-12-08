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
--     specials give to the box (src/GiftsToPc.lua);
--   * AUTOSAVE: two autosaves in the mod's storage after a map change or a
--     battle (src/Autosave.lua, written from the `core.update` hook), and
--     the title's AUTOSAVE row (`ui.title_menu.items`) when one is newer
--     than the save; the row's choice is a wrap of MainMenu:choose.
--   * LAST ITEM: SELECT on the battle menu uses again the last item chosen
--     from the battle's PACK (src/LastItem.lua);
--   * PAGE JUMP: left and right move a page in the marts' BUY list and the
--     item PC (src/PageJump.lua);
--   * INSTANT TEXT: every page of text is printed whole at once, in the
--     map's boxes and in the menus' and the battle's (gen2 Typer);
--   * EFFECTIVENESS and STAT TAGS: marks and tags drawn on the battle
--     screen where Crystal leaves it empty (src/BattleMarks.lua);
--   * CATCH RATE and CAN EVOLVE: a ball's chance in the battle pack, a mark
--     in the party list (src/MenuMarks.lua);
--   * the debug menu's Comforts tab, with gleaming_debug installed
--     (src/Debug.lua).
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
  local Autosave = require(src .. "Autosave")
  local LastItem = require(src .. "LastItem")
  local PageJump = require(src .. "PageJump")
  local BattleMarks = require(src .. "BattleMarks")
  local MenuMarks = require(src .. "MenuMarks")

  mod.options:define({
    { key = "repelAgain", type = "toggle", label = "REPEL AGAIN", default = true },
    { key = "quickHeal", type = "toggle", label = "QUICK HEAL", default = false },
    { key = "rideMusic", type = "toggle", label = "RIDE MUSIC", default = true },
    { key = "autosave", type = "toggle", label = "AUTOSAVE", default = true },
    { key = "lastItem", type = "toggle", label = "LAST ITEM", default = true },
    { key = "pageJump", type = "toggle", label = "PAGE JUMP", default = true },
    { key = "instantText", type = "toggle", label = "INSTANT TEXT", default = false },
    { key = "effectiveness", type = "toggle", label = "EFFECTIVENESS", default = false },
    { key = "statTags", type = "toggle", label = "STAT TAGS", default = true },
    { key = "catchRate", type = "toggle", label = "CATCH RATE", default = false },
    { key = "canEvolve", type = "toggle", label = "CAN EVOLVE", default = true },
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

  -- -------------------------------------------------------------- LAST ITEM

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

  -- -------------------------------------------------------------- LAST ITEM

  -- Every item the battle's PACK hands to BattleState:useItem (and SELECT
  -- below) is the one SELECT repeats next, kept in the save.  The catch
  -- tutorial's and the Bug-Catching Contest's balls are not the player's.
  Patch.wrap(BattleState, "useItem", "gleaming_comforts.lastitem", function(original, self, itemId, ...)
    if not (self.tutorial or self.contest or self.link)
        and LastItem.remembers(self.game and self.game.data, itemId) then
      mod.save:set("lastBattleItem", itemId)
    end
    return original(self, itemId, ...)
  end)

  -- SELECT on the four-option menu, at the same safe moments the engine
  -- lets START (battle.menu_auxiliary) in: the item, as if picked from the
  -- PACK; none used yet or none left, the PACK itself, as ITEM opens it.
  -- No public hook reads SELECT there, hence the wrap.
  Patch.wrap(BattleState, "update", "gleaming_comforts.lastitem", function(original, self, dt, ...)
    local input = self.phase == "menu" and on("lastItem") and self.game and self.game.input
    if input and input:wasPressed("select") and self:menuAuxiliarySafe() then
      local id = mod.save:get("lastBattleItem")
      self:playSfx("Sfx_ReadText2")
      if LastItem.action(self.save, id) == "use" then
        self:useItem(id)
      else
        self:chooseMenu("item")
      end
      return
    end
    return original(self, dt, ...)
  end)

  -- -------------------------------------------------------------- PAGE JUMP

  -- The marts' BUY list (every kind of mart, the rooftop and the bargain
  -- shop included).  The SELL side is the PACK, where left and right change
  -- the pocket, and stays so.
  local MartMenu = require("src.ui.gen2.MartMenu")
  Patch.wrap(MartMenu, "updateBuy", "gleaming_comforts.pages", function(original, self, input, ...)
    local dir = on("pageJump") and PageJump.direction(input)
    if dir then
      self.index, self.scroll = PageJump.step(self.index, self.scroll, self:total(), dir)
      return
    end
    return original(self, input, ...)
  end)

  -- The item PC's WITHDRAW and TOSS lists, while moving an item too.  Not
  -- over a line, the quantity box, a YES/NO or the PC's double sound.
  local ItemPcMenu = require("src.ui.gen2.ItemPcMenu")
  Patch.wrap(ItemPcMenu, "update", "gleaming_comforts.pages", function(original, self, dt, ...)
    if on("pageJump") and (self.phase == "withdraw" or self.phase == "toss")
        and not (self.message or self.qtyState or self.confirm or self.repeatSfx) then
      local dir = PageJump.direction(self.game and self.game.input)
      if dir then
        self.listIndex, self.scroll = PageJump.step(self.listIndex, self.scroll, self:listTotal(), dir)
        return
      end
    end
    return original(self, dt, ...)
  end)

  -- ----------------------------------------------------------- INSTANT TEXT

  -- The map's text boxes: the engine's own no-delay switch (the Hall of
  -- Fame's), only for the frame, so the row counts at once both ways.
  local function letterDelayBack(self, ...)
    self.noLetterDelay = nil
    return ...
  end
  Patch.wrap(TextBox, "update", "gleaming_comforts.text", function(original, self, ...)
    if self.noLetterDelay or not on("instantText") then return original(self, ...) end
    self.noLetterDelay = true
    return letterDelayBack(self, original(self, ...))
  end)

  -- The menus' and the battle's text (src/ui/gen2/Typer.lua): a delay of 0
  -- prints the page whole.  A speed a screen pins (the save's "SAVING...
  -- DON'T TURN OFF THE POWER." is always MID) is left alone.
  local Typer = require("src.ui.gen2.Typer")
  Patch.wrap(Typer, "delay", "gleaming_comforts.text", function(original, self, ...)
    if self.speed == nil and not self.instant and on("instantText") then return 0 end
    return original(self, ...)
  end)
  -- ------------------------------------------ EFFECTIVENESS and STAT TAGS

  -- Drawn in the battle screen's own draw steps (src/BattleMarks.lua).
  BattleMarks.install(Patch, on)

  -- ----------------------------------------------- CATCH RATE and CAN EVOLVE

  -- Drawn in the pack's and the party list's draw steps (src/MenuMarks.lua).
  MenuMarks.install(Patch, on)

  local exports = mod.exports or {}
  mod.exports = exports
  exports.RepelAgain = RepelAgain
  exports.QuickHeal = QuickHeal
  exports.Retry = Retry
  exports.GiftsToPc = GiftsToPc
  exports.Autosave = Autosave
  -- The autosave's state (writes, the last stamp) and "write one now" (the
  -- tests, the debug tab).
  exports.autosave = auto
  exports.autosaveNow = function(g)
    g = g or game
    return auto:allowed(g) and auto:write(g) or false
  end
  exports.LastItem = LastItem
  exports.PageJump = PageJump
  -- The item SELECT repeats in a battle, or nil.
  exports.lastBattleItem = function() return mod.save:get("lastBattleItem") end
  exports.Effectiveness = require(src .. "Effectiveness")
  exports.StatTags = require(src .. "StatTags")
  exports.BattleMarks = BattleMarks
  exports.CatchRate = require(src .. "CatchRate")
  exports.CanEvolve = require(src .. "CanEvolve")
  -- Whether the nurse's short list is in place (the tests, the debug tab).
  exports.quickHealReady = function() return installQuickHeal(game) end

  -- ------------------------------------------------------------- DEBUG TAB

  -- The debug menu's rows (src/Debug.lua), only when gleaming_debug, a
  -- development tool, is installed.  Asked when the game is ready, when
  -- every mod has run.
  mod.events:on("game.ready", function()
    local debug = mod.find and mod.find("gleaming_debug")
    if debug and debug.exports and debug.exports.addPage then
      require(src .. "Debug").register(debug.exports, {
        Mon = require("src.battle.gen2.Mon"),
        Bag = require("src.inventory.Bag"),
        auto = auto,
        autosaveNow = exports.autosaveNow,
        lastBattleItem = exports.lastBattleItem,
        quickHealReady = exports.quickHealReady,
        giftsToPc = function() return exports.GiftsToPc ~= nil and on("giftsToPc") end,
        Retry = exports.Retry,
        FreeHms = exports.FreeHms,
      })
    end
  end)
end
