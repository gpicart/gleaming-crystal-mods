-- Gleaming Box: Gleaming Crystal's PC boxes for Pokemon Crystal
-- (docs/dev/dex-dexnav-box-plan.md, gleaming_box).
--
-- PR 1: the screen (src/Screen.lua): the box as a grid of twenty, the party
-- as a strip of six under it, the picked Pokemon's card, and moving a
-- Pokemon with A.  It opens in place of Crystal's WITHDRAW, DEPOSIT and
-- MOVE lists while PC BOXES is GLEAMING (the default; CRYSTAL gives
-- Crystal's lists back), on the mod's own page under START > MODS.
--
-- PR 2: SELECT's modes (Menu, Swap, Item) and a Pokemon's menu (Withdraw or
-- Deposit, Summary, Switch, Item, Release).
--
-- PR 3: the box's menu (A on its name): Change, Rename, Colour.  The colour
-- of each box is this mod's save data; the names are Crystal's own.
--
-- PR 4: the debug menu's Boxes tab (with gleaming_debug installed).
--
-- FULL BOX (src/Full.lua): with NEXT, the default, a catch goes to the
-- next box with room when the current one is full.
--
-- START BOX (src/Start.lua): a BOX row in START, under POKeGEAR, that
-- opens the boxes anywhere, as Gleaming Crystal does.  ON by default.
--
-- The boxes are the engine's (Crystal's fourteen of twenty, the save's
-- own) and so are the rules (src/core/gen2/Boxes.lua): removing the mod
-- leaves every Pokemon where it is.
return function(mod)
  -- The choice that keeps the game's own screen reads CRYSTAL on Crystal
  -- and ORIGINAL on Gold and Silver (its value stays "crystal").
  local okVersion, GameVersion = pcall(require, "src.core.GameVersion")
  local version = okVersion and GameVersion.get and GameVersion.get() or "crystal"
  local ORIGINAL = (version == "gold" or version == "silver") and "ORIGINAL" or "CRYSTAL"
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Screen = require(src .. "Screen")
  local Patch = require(src .. "Patch")
  local Start = require(src .. "Start")
  local Full = require(src .. "Full")
  local Box = require(src .. "Box")

  mod.options:define({
    { key = "boxes", type = "choice", label = "PC BOXES", default = "gleaming",
      choices = { { "GLEAMING", "gleaming" }, { ORIGINAL, "crystal" } } },
    { key = "start", type = "choice", label = "START BOX", default = "on",
      choices = { { "ON", "on" }, { "OFF", "off" } } },
    { key = "full", type = "choice", label = "FULL BOX", default = "next",
      choices = { { "NEXT", "next" }, { ORIGINAL, "crystal" } } },
  })
  local installed = false
  local function on() return installed and mod.options:get("boxes") ~= "crystal" end
  local function log(fmt, ...) mod.log:info(fmt, ...) end

  local exports = mod.exports or {}
  mod.exports = exports
  exports.on = on
  exports.installed = function() return installed end
  -- How many times the screen was drawn, and the last view (the driver's).
  exports.drawn = function() return Screen.drawn end
  exports.last = function() return Screen.last end

  -- The PC's rows that open the grid, and where its cursor starts.
  local OPENS = { withdraw = { party = false }, deposit = { party = true }, move = { party = false } }

  -- FULL BOX NEXT: the readers of Crystal's current box (src/Full.lua).
  local fullInstalled = false
  local function installFull()
    if fullInstalled then return end
    fullInstalled = true
    local Boxes = require("src.core.gen2.Boxes")
    local function fullOn() return mod.options:get("full") ~= "crystal" end
    local function nameOf(save, i, data) return Box.mixedCase(Boxes.name(save, i, data)) end
    local BattleState = require("src.ui.gen2.BattleState")
    Patch.wrap(BattleState, "currentBox", "gleaming_box.full", function(original, self)
      if fullOn() and self.save then
        local from, to = Full.advance(Boxes, self.save)
        if from then
          -- The catch already in the box it filled: "now"; else it is on
          -- its way to the next one: "was".
          local enemy, inFrom = self.battle and self.battle.enemy, false
          for _, mon in ipairs(Boxes.box(self.save, from)) do if mon == enemy then inFrom = true end end
          self.gleamingBoxFull = { kind = inFrom and "now" or "was", from = from, to = to }
          log("FULL BOX: box %d full, now box %d", from, to)
        end
      end
      return original(self)
    end)
    Patch.wrap(BattleState, "sentToPcText", "gleaming_box.full", function(original, self, ...)
      local text = original(self, ...)
      local note = self.gleamingBoxFull
      if not (note and type(text) == "string") then return text end
      -- Kept: the nickname screen asks for the same text first.
      local data = self.romData and self:romData()
      local line = Full.line(note.kind, nameOf(self.save, note.from, data), nameOf(self.save, note.to, data))
      exports.lastFullLine = line
      return text .. "\f" .. line
    end)
    -- BOXSPACE (0x10): the room scripts ask about, in the box things go to.
    -- With Gleaming Comforts' GIFTS TO PC, a gift script's party question
    -- (VAR_PARTYCOUNT) with a full party is when it looks at the current
    -- box: a full one moves on first, so the gift goes to the next box with
    -- room.  Comforts is only asked through its exports.
    local comforts = mod.find and mod.find("gleaming_comforts")
    local gifts = comforts and comforts.exports and comforts.exports.GiftsToPc
    local partyCount = gifts and gifts.VAR_PARTYCOUNT
    Patch.wrap(require("src.world.gen2.World"), "readVar", "gleaming_box.full", function(original, self, varId, ...)
      local save = self.game and self.game.save
      if fullOn() and save and (varId == 0x10
          or (partyCount and varId == partyCount and #(save.party or {}) >= (gifts.PARTY_LENGTH or 6))) then
        Full.advance(Boxes, save)
      end
      return original(self, varId, ...)
    end)
    -- The Bug-Catching Contest's catch with a full party.
    Patch.wrap(require("src.core.gen2.BugContest"), "collectCaughtMon", "gleaming_box.full",
      function(original, save, partySize, ...)
        if fullOn() and save and #(save.party or {}) >= (partySize or 6) then Full.advance(Boxes, save) end
        return original(save, partySize, ...)
      end)
    exports.Full = Full
  end

  mod.events:on("game.ready", function()
    installFull()
    if installed then return end
    local ui = mod.find and mod.find("gleaming_ui")
    local kit = ui and ui.exports
    if not (kit and kit.Draw and kit.Palette and kit.SmallFont) then
      log("gleaming_ui's kit is missing: the PC keeps Crystal's lists")
      return
    end
    local deps = {
      BoxMenu = require("src.ui.gen2.BoxMenu"), Boxes = require("src.core.gen2.Boxes"),
      Mail = require("src.core.gen2.Mail"), PartyMenu = require("src.ui.gen2.PartyMenu"),
      SummaryMenu = require("src.ui.gen2.SummaryMenu"), CommonText = require("src.core.gen2.CommonText"),
      Bag = require("src.inventory.Bag"),
      kit = kit, log = log,
      -- Each box's colour, the mod's own save data ({ ["3"] = 7 }).
      colours = {
        get = function() return mod.save:get("colours") end,
        set = function(t) mod.save:set("colours", t) end,
      },
    }
    -- Opens the screen over `game` (the PC's rows, the debug menu, the
    -- driver).  opts = { party = true to start on the party }.
    exports.open = function(game, opts)
      opts = opts or {}
      if not (game and game.stack) then return nil end
      local screen
      screen = Screen.new(deps, game, { save = game.save, party = opts.party,
        onClose = opts.onClose or function() if game.stack:top() == screen then game.stack:pop() end end })
      game.stack:push(screen)
      return screen
    end
    Patch.wrap(require("src.ui.gen2.PcMenu"), "choose", "gleaming_box.pc", function(original, self, ...)
      local entry = self.entries and self.entries[self.index]
      local opens = on() and entry and not entry.onSelect and OPENS[entry.id]
      if not (opens and self.game and self.game.stack) then return original(self, ...) end
      exports.open(self.game, { party = opens.party })
    end)
    -- START's BOX row: this mod's screen, or with CRYSTAL Crystal's own
    -- Bill's PC menu.
    local function openAnywhere(game)
      if on() then return exports.open(game, {}) end
      require("src.ui.Screens").push(game, "Gen2PcMenu",
        { save = game.save, bills = true, onClose = function() game.stack:pop() end })
    end
    exports.openAnywhere = openAnywhere
    installed = true
    log("PC boxes: Gleaming's (the grid, the party strip and the card)")
    -- The debug menu's Boxes tab, only when gleaming_debug, a development
    -- tool, is installed.  Asked here, when every mod has run: no manifest
    -- entry names it, so a player's launcher never lists it.
    local debug = mod.find and mod.find("gleaming_debug")
    if debug and debug.exports and debug.exports.addPage then
      require(src .. "Debug").register(debug.exports, exports.open, function() mod.save:set("colours", nil) end)
    end
  end)

  -- START's BOX row (asked when the game is ready; hooks are taken at load).
  mod.hooks:wrap("ui.start_menu.items", function(nextFn, g, items)
    local out = nextFn(g, items)
    if type(out) ~= "table" or not exports.openAnywhere or mod.options:get("start") == "off" then return out end
    return Start.add(out, exports.openAnywhere)
  end)
end
