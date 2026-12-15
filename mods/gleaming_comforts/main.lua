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
--   * TRADE EVOS: the evolution.check hook evolves the trade rows without a
--     trade (level 37, or the item used from the bag like a stone), and
--     Evolution.apply keeps the held item of one evolved from the bag
--     (src/TradeEvos.lua);
--   * CRITICAL CATCH: the later games' critical capture before Crystal's
--     roll (Catching.vanillaAttempt), with its stars, its one shake and its
--     line on the battle screen (src/CriticalCatch.lua);
--   * the TREE MALLET: a key item the Ilex Forest Headbutt man gives, that
--     shakes a Headbutt tree with nobody in the party knowing the move
--     (World:tryHeadbuttOW, src/TreeMallet.lua); no OPTIONS row;
--   * RELEARN: ui.party.submenu adds RELEARN after MOVE in a Pokemon's
--     menu, which opens Crystal's move screen with the level-up moves it
--     can learn again (src/Relearn.lua, src/RelearnScreen.lua);
--   * RUN: movement.speed halves a step on foot while B is held, or always
--     with B held to walk (src/Run.lua);
--   * FREE HMS: fieldmove.eligibility lets the machine in the bag stand in
--     when nobody in the party knows the move, and ui.party.submenu offers
--     FLY and FLASH in every Pokemon's menu (src/FreeHms.lua);
--   * UNLIMITED TMS: Game2:consumeItem keeps a TM in the bag after it taught
--     its move (src/UnlimitedTms.lua);
--   * CASUAL: the Gen 2 Prize.award pays trainers' money from a doubled
--     base, and exports.price / exports.casual let the other mods halve
--     what they charge (src/Casual.lua);
--   * LOW HP BEEP: the low-HP alarm for three seconds, always or never,
--     through the public battle.low_health_alarm hook (src/LowHpBeep.lua);
--   * ASK NUMBER: the phone trainers ask for your number right after the
--     battle: the public script.command hook skips the endifjustbattled of
--     a script that asks for a number (src/AskNumber.lua);
--   * the locks: with another mod that runs (gen2run, Run Forrest, Running
--     Shoes), frees the field moves (Modern Field Moves) or keeps the TMs
--     (Infinite TMs) installed, our row shows OFF, cannot be changed and does
--     nothing, so two mods never answer the same press;
--   * the debug menu's Comforts tab, with gleaming_debug installed
--     (src/Debug.lua).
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
  local UnlimitedTms = require(src .. "UnlimitedTms")
  local Retry = require(src .. "Retry")
  local GiftsToPc = require(src .. "GiftsToPc")
  local Autosave = require(src .. "Autosave")
  local LastItem = require(src .. "LastItem")
  local PageJump = require(src .. "PageJump")
  local BattleMarks = require(src .. "BattleMarks")
  local MenuMarks = require(src .. "MenuMarks")
  local Relearn = require(src .. "Relearn")
  local RelearnScreen = require(src .. "RelearnScreen")
  local Casual = require(src .. "Casual")
  local CriticalCatch = require(src .. "CriticalCatch")
  local TreeMallet = require(src .. "TreeMallet")
  local LowHpBeep = require(src .. "LowHpBeep")
  local TradeEvos = require(src .. "TradeEvos")
  local AskNumber = require(src .. "AskNumber")

  local schema = mod.options:define({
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
    { key = "criticalCatch", type = "toggle", label = "CRITICAL CATCH", default = true },
    { key = "canEvolve", type = "toggle", label = "CAN EVOLVE", default = true },
    { key = "tradeEvos", type = "toggle", label = "TRADE EVOS", default = true },
    { key = "relearn", type = "toggle", label = "RELEARN", default = true },
    { key = "run", type = "choice", label = "RUN", default = Run.HOLD, choices = Run.CHOICES },
    { key = "freeHms", type = "toggle", label = "FREE HMS", default = false },
    { key = "unlimitedTms", type = "toggle", label = "UNLIMITED TMS", default = false },
    { key = "retryBosses", type = "toggle", label = "RETRY BOSSES", default = false },
    { key = "giftsToPc", type = "toggle", label = "GIFTS TO PC", default = true },
    { key = "askNumber", type = "toggle", label = "ASK NUMBER", default = true },
    { key = "lowHpBeep", type = "choice", label = "LOW HP BEEP", default = LowHpBeep.SHORT,
      choices = LowHpBeep.CHOICES },
    { key = "casual", type = "toggle", label = "CASUAL", default = false },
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
    local tmsBy = firstInstalled(UnlimitedTms.OTHERS)
    if tmsBy and not locked.unlimitedTms then lockRow("unlimitedTms", tmsBy) end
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

  -- ---------------------------------------------------------------- RELEARN

  -- Gleaming Party's look for the list, when it offers one and draws now.
  local partyUi
  mod.events:on("game.ready", function()
    local party = mod.find and mod.find("gleaming_party")
    partyUi = party and type(party.exports) == "table" and party.exports or nil
  end)
  local function relearnLook()
    local on_ = partyUi and partyUi.movesScreenOn
    if type(on_) ~= "function" or type(partyUi.drawMoveList) ~= "function" then return nil end
    local ok, yes = pcall(on_)
    if not (ok and yes == true) then return nil end
    local rows = partyUi.movesRows
    if type(rows) == "function" then rows = rows() end
    return { draw = partyUi.drawMoveList, rows = tonumber(rows) }
  end

  -- The list, then Crystal's LearnMove (the "forget a move?" questions
  -- included).  A move not learned after all brings the list back; one
  -- learned goes back to the party list.  Free, any number of times.
  local function openRelearn(g, mon)
    if not (g and g.stack and type(mon) == "table") then return end
    local moveset = mod.find and mod.find("gleaming_moveset")
    local lineMoves = moveset and moveset.exports and moveset.exports.lineMoves
    local moves = Relearn.movesFor(g.data, mon, lineMoves)
    if #moves == 0 then
      RelearnScreen.sfx(g.data, "Sfx_Wrong")
      local Mon = require("src.battle.gen2.Mon")
      if g.say then g:say(Relearn.noMovesText(Mon.displayName(mon))) end
      return
    end
    g.stack:push(RelearnScreen.new(g, {
      mon = mon, moves = moves, look = relearnLook(),
      onCancel = function() g.stack:pop() end,
      onChoose = function(moveId)
        g.stack:pop()
        if not g.learnMoveOn then return end
        g:learnMoveOn(mon, moveId, function(learned)
          if not learned then openRelearn(g, mon) end
        end)
      end,
    }))
  end

  -- Gleaming Unlocks' gates: no answer, or no mod, means open.
  local function unlocked(id)
    local u = mod.find and mod.find("gleaming_unlocks")
    local has = u and u.exports and u.exports.has
    return has == nil or has(id) == true
  end
  -- Hidden Power's mark waits for the TYPE PRISM.
  require(src .. "Effectiveness").hidden = function() return not unlocked("TYPE_PRISM") end

  -- RELEARN also waits for Gleaming Unlocks' MOVE JOURNAL.
  mod.hooks:wrap("ui.party.submenu", function(next, g, items, mon, ctx)
    items = next(g, items, mon, ctx)
    if not on("relearn") or (ctx and ctx.battle) or not unlocked("MOVE_JOURNAL") then return items end
    return Relearn.submenu(items, mon, function(m, owner) openRelearn(owner or g or game, m) end)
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

  -- ------------------------------------------------------------ STONE SHOP

  -- No row: Gleaming Crystal's stone clerk on Goldenrod 4F (src/StoneShop.lua),
  -- the engine's own STANDARD mart on his list, at his prices.
  local StoneShop = require(src .. "StoneShop")
  mod.events:on("game.ready", function(payload)
    local g = payload and payload.game
    if g and g.data then StoneShop.apply(g.data) end
  end)
  Patch.wrap(MartMenu, "new", "gleaming_comforts.stones", function(original, g, opts, ...)
    local self = original(g, opts, ...)
    if type(opts) == "table" and opts.gleamingStones and self then StoneShop.priced(self) end
    return self
  end)
  mod.commands:register(StoneShop.TALK, function(ctx)
    local vm = ctx and ctx.vm
    local g = game
    if not (vm and g and g.stack and g.data) then return nil end
    local S = require("src.script.gen2.Specials").shared
    S.block(vm, function(done)
      require("src.ui.Screens").push(g, "Gen2MartMenu", {
        save = g.save,
        items = g.data.items,
        marts = StoneShop.marts(g.data.items),
        martType = 0,
        martId = 0,
        text = g.world and g.world.text,
        gleamingStones = true,
        onClose = function()
          g.stack:pop()
          done()
        end,
      })
    end)
    return nil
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
  -- Gleaming Battle, when installed, draws the move box as a card with the
  -- EFFECTIVENESS marks on it (asking exports.effectivenessOn) and the HP
  -- boxes as cards with the STAT TAGS (exports.statTagsOn): the marks stay
  -- out of Crystal's boxes while it says it draws them.
  local battleUi
  mod.events:on("game.ready", function()
    local battle = mod.find and mod.find("gleaming_battle")
    battleUi = battle and type(battle.exports) == "table" and battle.exports or nil
  end)
  local function asks(name)
    return function(state)
      local f = battleUi and battleUi[name]
      if type(f) ~= "function" then return false end
      local ok, yes = pcall(f, state)
      return ok and yes == true
    end
  end
  -- Its HP cards show the STAT TAGS as pills: none of Crystal's then.
  BattleMarks.install(Patch, on, asks("drawsMoveBox"), asks("drawsHud"))

  -- ----------------------------------------------- CATCH RATE and CAN EVOLVE

  -- Drawn in the pack's and the party list's draw steps (src/MenuMarks.lua).
  MenuMarks.install(Patch, on)
  -- With Gleaming Party, CAN EVOLVE goes on its rows, in gleaming_ui's look.
  mod.events:on("game.ready", function()
    local party = mod.find and mod.find("gleaming_party")
    local ui = mod.find and mod.find("gleaming_ui")
    local kit = ui and ui.exports
    if party and kit and kit.Draw then MenuMarks.useParty(party.exports, kit.Draw.list, on) end
    -- With Gleaming Menus, CATCH RATE is a tag on the bag's cards and cells.
    local menus = mod.find and mod.find("gleaming_menus")
    if menus then MenuMarks.useBag(menus.exports, on) end
  end)

  -- --------------------------------------------------------- CRITICAL CATCH

  -- Catching.vanillaAttempt is Crystal's roll, with or without a catch.rate
  -- hook; Catching.chance is the preview CATCH RATE shows.
  CriticalCatch.install(Patch, function() return on("criticalCatch") end, function(opts)
    local battle = opts and opts.battle
    return (battle and battle.save) or opts.save or (game and game.save)
  end)

  -- ------------------------------------------------------------ LOW HP BEEP

  LowHpBeep.install(mod.hooks, function() return mod.options:get("lowHpBeep") end)

  -- ------------------------------------------------------------- ASK NUMBER

  AskNumber.install(mod.hooks, function() return on("askNumber") end)

  -- ------------------------------------------------------------ TREE MALLET

  mod.content.items:register(TreeMallet.ID, TreeMallet.item(mod.content.items:get(TreeMallet.TEMPLATE)))
  TreeMallet.install({
    Patch = Patch, World = World, game = function() return game end,
    log = function(text) if mod.log then mod.log:warn("%s", text) end end,
  })
  -- A save loaded in Ilex Forest: its map was set before the game was ready.
  mod.events:on("game.ready", function()
    if game and game.data then pcall(TreeMallet.apply, game.data) end
  end)

  -- ------------------------------------------------------------- TRADE EVOS

  -- Every evolution check (after a battle, a Rare Candy, a stone, a trade)
  -- goes through the public evolution.check hook; Evolution.apply, which
  -- drops a trade row's held item, has none.
  local Evolution = require("src.core.gen2.Evolution")
  local function tradeOn() return on("tradeEvos") end
  mod.hooks:wrap("evolution.check", TradeEvos.hook(tradeOn))
  Patch.wrap(Evolution, "apply", "gleaming_comforts.trade", function(original, data, mon, entry, ...)
    return TradeEvos.keepItem(mon, entry, original(data, mon, entry, ...))
  end)
  local ItemEffects = require("src.core.gen2.ItemEffects")
  local tradeRecord = TradeEvos.record({ Evolution = Evolution, ItemEffects = ItemEffects, on = tradeOn })
  TradeEvos.installRecords(ItemEffects, tradeRecord)
  local tradeMenus = {}
  local function applyTradeItems()
    local data = game and game.data
    if data then TradeEvos.applyItems(data.items, tradeOn(), tradeMenus) end
  end
  mod.events:on("game.ready", function()
    TradeEvos.installRecords(ItemEffects, tradeRecord, game and game.data)
    applyTradeItems()
  end)
  mod.events:on("mod.options_changed", function(payload)
    if payload and payload.mod == "gleaming_comforts" and payload.key == "tradeEvos" then applyTradeItems() end
  end)

  -- ---------------------------------------------------------- UNLIMITED TMS

  -- Game2:consumeItem is the one place a taught TM leaves the bag; no public
  -- hook reaches it.
  local Game2 = require("src.core.Game2")
  Patch.wrap(Game2, "consumeItem", "gleaming_comforts.tms", function(original, self, itemId, ...)
    if UnlimitedTms.isTm(itemId) and on("unlimitedTms") then return end
    return original(self, itemId, ...)
  end)

  -- ----------------------------------------------------------------- CASUAL

  -- Every Gen 2 trainer battle pays through Prize.award (Battle's
  -- awardPrizeMoney); no public hook reaches the prize.
  local Prize = require("src.battle.gen2.Prize")
  Patch.wrap(Prize, "award", "gleaming_comforts.casual", function(original, save, opts, ...)
    return original(save, Casual.awardOpts(opts, on("casual")), ...)
  end)

  local exports = mod.exports or {}
  mod.exports = exports
  exports.Casual = Casual
  -- Whether CASUAL is on (the other mods ask where they charge money).
  exports.casual = function() return on("casual") end
  -- A price in money as the player pays it now: half with CASUAL on (rounded
  -- down to 100, never below 100), else `n` itself.
  exports.price = function(n) return Casual.price(n, on("casual")) end
  exports.RepelAgain = RepelAgain
  exports.TradeEvos = TradeEvos
  -- Whether TRADE EVOS is on (the Pokedex and CAN EVOLVE ask).
  exports.tradeEvos = tradeOn
  exports.QuickHeal = QuickHeal
  exports.Run = Run
  exports.FreeHms = FreeHms
  exports.UnlimitedTms = UnlimitedTms
  -- The rows another mod has taken over (key -> its id), after the game is
  -- ready; `applyLocks` again for the tests.
  exports.locked = function() return locked end
  exports.applyLocks = applyLocks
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
  exports.Relearn = Relearn
  exports.openRelearn = openRelearn
  exports.LastItem = LastItem
  exports.PageJump = PageJump
  -- The item SELECT repeats in a battle, or nil.
  exports.lastBattleItem = function() return mod.save:get("lastBattleItem") end
  -- Whether LAST ITEM is on (Gleaming Battle's SELECT chip asks).
  exports.lastItemOn = function() return on("lastItem") end
  exports.Effectiveness = require(src .. "Effectiveness")
  -- Whether EFFECTIVENESS is on (Gleaming Battle's move box asks).
  exports.effectivenessOn = function() return on("effectiveness") end
  -- Whether STAT TAGS is on (Gleaming Battle's cards ask).
  exports.statTagsOn = function() return on("statTags") end
  exports.StatTags = require(src .. "StatTags")
  exports.BattleMarks = BattleMarks
  exports.CatchRate = require(src .. "CatchRate")
  exports.CanEvolve = require(src .. "CanEvolve")
  exports.CriticalCatch = CriticalCatch
  exports.TreeMallet = TreeMallet
  exports.LowHpBeep = LowHpBeep
  exports.AskNumber = AskNumber
  -- Whether ASK NUMBER is on.
  exports.askNumberOn = function() return on("askNumber") end
  -- LOW HP BEEP's value: "short", "always" or "off".
  exports.lowHpBeep = function() return mod.options:get("lowHpBeep") end
  -- Whether the bag holds the TREE MALLET (Gleaming DexNav's tree call asks).
  exports.treeMallet = function(save) return TreeMallet.held(save or (game and game.save)) end
  -- Whether CRITICAL CATCH is on.
  exports.criticalCatchOn = function() return on("criticalCatch") end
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
        CriticalCatch = CriticalCatch,
        TreeMallet = TreeMallet,
        TradeEvos = TradeEvos, tradeEvos = tradeOn,
      })
    end
  end)
end
