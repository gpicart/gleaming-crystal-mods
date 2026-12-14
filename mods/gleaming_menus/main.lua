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
-- PR 3: the bag's grid (START in the bag switches cards and grid; the view
-- is kept in this mod's save as "bagView") and the other mods' tags on an
-- item (exports.addTag(fn(id, menu) -> text or nil): gleaming_comforts'
-- CATCH RATE).
--
-- PR 4: the marts (src/Mart.lua, src/MartView.lua): the buy list as the
-- bag's cards with the money on the bar, the "how many" panel for buying
-- and selling, the sell price as a tag on the bag's cards.  MART GLEAMING
-- (the default) or CRYSTAL.
--
-- PR 5: OPTIONS (src/Options.lua, src/OptionsView.lua, src/ModOptions.lua):
-- every mod's rows on pages (Rules, Exp., Comfort, Look for the Gleaming
-- mods, one page for each other mod), and with OPTIONS GLEAMING (the
-- default) every OPTIONS screen drawn as Gleaming's list.
--
-- PR 6: saving and the title menu (src/Saving.lua, src/FileCard.lua): the
-- file card (the player, the place, badges, Pokedex, time, the party) on
-- the save screen and as the title menu's CONTINUE row, the other rows as
-- buttons.  FILE CARD GLEAMING (the default) or CRYSTAL.
--
-- PR 7: the debug menu's Menus tab (src/Debug.lua), with gleaming_debug.
--
-- The screens-rest plan (docs/dev/screens-rest-plan.md), PR 3: the naming
-- screen and the mail's keyboard (src/Naming.lua, src/NamingView.lua): a
-- dark bar, who is named, the entry, the keys as white cards and the three
-- buttons with their shortcuts.  NAMING GLEAMING (the default) or CRYSTAL.
--
-- The screens-rest plan (docs/dev/screens-rest-plan.md), PR 4: the mail
-- (src/Mail.lua, src/MailView.lua): a letter as a sheet on its stationery's
-- colour, MAILBOX as the bag's cards.  MAIL GLEAMING (the default) or
-- CRYSTAL, read on every frame.
--
-- The screens-rest plan, PR 5: the PC and the screens beside it in the
-- bag's look (src/Pc.lua): the item PC's Withdraw and Toss as cards, the
-- Bank of Mom as a keypad panel, the elevator as a list of floors,
-- DECORATION as rows, a card of the two Pokemon in the Day-Care while its
-- people talk.  PC GLEAMING (the default) or CRYSTAL.
--
-- The helpers plan (docs/dev/helpers-plan.md), PR 1: no pocket of the bag is
-- ever full and a Held items pocket, with either BAG (src/Pockets.lua).
-- PR 2: START in the bag opens a sort menu (NAME, QTY, TYPE, VIEW, QUIT;
-- src/Sort.lua), with either BAG.
--
-- The screens-rest plan (docs/dev/screens-rest-plan.md), PR 6: the new
-- game's clock, Mom's weekday and the boy-or-girl question as cards
-- (src/NewGame.lua).  NEW GAME GLEAMING (the default) or CRYSTAL.
--
-- Needs gleaming_ui (the base every Gleaming UI mod stands on: its cards
-- frame the phone's yes/no and messages).  With `pokegear_menu` (another
-- author's START grid) installed this mod's phone stands down and its row
-- shows LIST.
return function(mod)
  -- The choice that keeps the game's own screen reads CRYSTAL on Crystal
  -- and ORIGINAL on Gold and Silver (its value stays "crystal").
  local okVersion, GameVersion = pcall(require, "src.core.GameVersion")
  local version = okVersion and GameVersion.get and GameVersion.get() or "crystal"
  local ORIGINAL = (version == "gold" or version == "silver") and "ORIGINAL" or "CRYSTAL"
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
      choices = { { "GLEAMING", "gleaming" }, { ORIGINAL, "crystal" } } },
    { key = "mart", type = "choice", label = "MART", default = "gleaming",
      choices = { { "GLEAMING", "gleaming" }, { ORIGINAL, "crystal" } } },
    { key = "options", type = "choice", label = "OPTIONS", default = "gleaming",
      choices = { { "GLEAMING", "gleaming" }, { ORIGINAL, "crystal" } } },
    { key = "fileCard", type = "choice", label = "FILE CARD", default = "gleaming",
      choices = { { "GLEAMING", "gleaming" }, { ORIGINAL, "crystal" } } },
    { key = "mail", type = "choice", label = "MAIL", default = "gleaming",
      choices = { { "GLEAMING", "gleaming" }, { ORIGINAL, "crystal" } } },
    { key = "naming", type = "choice", label = "NAMING", default = "gleaming",
      choices = { { "GLEAMING", "gleaming" }, { ORIGINAL, "crystal" } } },
    { key = "pc", type = "choice", label = "PC", default = "gleaming",
      choices = { { "GLEAMING", "gleaming" }, { ORIGINAL, "crystal" } } },
    { key = "newGame", type = "choice", label = "NEW GAME", default = "gleaming",
      choices = { { "GLEAMING", "gleaming" }, { ORIGINAL, "crystal" } } },
  }
  mod.options:define(schema)
  local function log(fmt, ...) mod.log:info(fmt, ...) end

  local broken = false
  local BagView = require(src .. "BagView")
  BagView.viewOf = function() return mod.save:get("bagView") end
  local function toggleView()
    mod.save:set("bagView", BagView.view() == "grid" and "cards" or "grid")
  end
  local tags = {}
  local bagBroken, bagInstalled = false, false
  local martBroken = false
  local optionsBroken, optionsInstalled = false, false
  local function optionsOn()
    return optionsInstalled and not optionsBroken and mod.options:get("options") ~= "crystal"
  end
  local Options = require(src .. "Options")
  local optionsEngine = {
    OptionsMenu = require("src.ui.gen2.OptionsMenu"),
    ManagerState = require("src.mods.ManagerState"),
    Strings = require("src.core.Strings"),
    log = function(fmt, ...) mod.log:info(fmt, ...) end,
  }
  mod.hooks:wrap("ui.options.rows", Options.hook(optionsEngine))

  -- Saving and the title menu: patched now, the title menu comes before
  -- game.ready.
  local Saving = require(src .. "Saving")
  local savingBroken, savingInstalled = false, false
  local function savingOn()
    return savingInstalled and not savingBroken and mod.options:get("fileCard") ~= "crystal"
  end
  local function installSaving()
    if savingInstalled then return end
    local ui = mod.find and mod.find("gleaming_ui")
    local kit = ui and ui.exports
    if not (kit and kit.Draw and kit.Palette) then return end
    Saving.install(Patch, {
      SaveMenu = require("src.ui.gen2.SaveMenu"), MainMenu = require("src.ui.gen2.MainMenu"),
      Save = require("src.core.gen2.Save"), Chrome = require("src.ui.gen2.Chrome"),
      Typer = require("src.ui.gen2.Typer"), Strings = require("src.core.Strings"),
    }, kit, savingOn, function(why)
      savingBroken = true
      mod.log:error("the file card failed to draw, saving and the title are Crystal's for this session: %s",
        tostring(why))
    end)
    savingInstalled = true
  end
  pcall(installSaving)
  local mailBroken, mailInstalled = false, false
  local function mailOn() return mailInstalled and not mailBroken and mod.options:get("mail") ~= "crystal" end

  -- The naming screen and the mail's keyboard: patched now too (the player
  -- is named before the game is ready on a new game's first boot).
  local Naming = require(src .. "Naming")
  local namingBroken, namingInstalled = false, false
  local function namingOn()
    return namingInstalled and not namingBroken and mod.options:get("naming") ~= "crystal"
  end
  local function installNaming()
    if namingInstalled then return end
    local ui = mod.find and mod.find("gleaming_ui")
    local kit = ui and ui.exports
    if not (kit and kit.Draw and kit.Palette and kit.SmallFont) then return end
    Naming.install(Patch, {
      NamingScreen = require("src.ui.gen2.NamingScreen"), MailCompose = require("src.ui.gen2.MailCompose"),
      Mail = require("src.core.gen2.Mail"), Chrome = require("src.ui.gen2.Chrome"),
      Strings = require("src.core.Strings"),
    }, kit, namingOn, function(why)
      namingBroken = true
      mod.log:error("the naming screen failed to draw, it is Crystal's for this session: %s", tostring(why))
    end)
    namingInstalled = true
  end
  pcall(installNaming)
  local pcBroken, pcInstalled = false, false
  local function pcOn() return pcInstalled and not pcBroken and mod.options:get("pc") ~= "crystal" end
  -- The new game's clock, Mom's weekday and the boy-or-girl question:
  -- patched now too, they come before game.ready.
  local NewGame = require(src .. "NewGame")
  local newGameBroken, newGameInstalled = false, false
  local function newGameOn()
    return newGameInstalled and not newGameBroken and mod.options:get("newGame") ~= "crystal"
  end
  local function installNewGame()
    if newGameInstalled then return end
    local ui = mod.find and mod.find("gleaming_ui")
    local kit = ui and ui.exports
    if not (kit and kit.Draw and kit.Palette) then return end
    NewGame.install(Patch, {
      InitClock = require("src.ui.gen2.InitClock"), GenderSelect = require("src.ui.gen2.GenderSelect"),
      Chrome = require("src.ui.gen2.Chrome"), Typer = require("src.ui.gen2.Typer"),
      Clock = require("src.core.gen2.Clock"), Palettes = require("src.world.gen2.Palettes"),
    }, kit, newGameOn, function(why)
      newGameBroken = true
      mod.log:error("the new game's clock failed to draw, it is Crystal's for this session: %s", tostring(why))
    end)
    newGameInstalled = true
  end
  local okNewGame, whyNewGame = pcall(installNewGame)
  if not okNewGame then log("the new game's screens stay Crystal's: %s", tostring(whyNewGame)) end
  local function martOn() return bagInstalled and not martBroken and mod.options:get("mart") ~= "crystal" end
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
  exports.martOn = martOn
  exports.martsDrawn = function() return require(src .. "Mart").drawn end
  exports.optionsOn = optionsOn
  exports.mailOn = mailOn
  -- How many letters and mailboxes have been drawn (drivers).
  exports.mailsDrawn = function()
    local d = require(src .. "Mail").drawn
    return { letters = d.letters, boxes = d.boxes }
  end
  exports.fileCardOn = savingOn
  exports.namingOn = namingOn
  exports.namingsDrawn = function() return Naming.drawn end
  exports.NamingView = require(src .. "NamingView")
  exports.fileCardsDrawn = function() return Saving.drawn end
  -- The title menu's bar and the player's picture last drawn (drivers).
  exports.fileCardFacts = function()
    return { title = Saving.lastTitle, picture = require(src .. "FileCard").lastPicture }
  end
  exports.optionsDrawn = function() return Options.drawn end
  -- PC GLEAMING, and how many times each of its screens was drawn
  -- ({ items, bank, elevator, decoration, dayCare }).
  exports.pcOn = pcOn
  exports.pcDrawn = function()
    local out = {}
    for k, v in pairs(require(src .. "Pc").drawn) do out[k] = v end
    return out
  end
  exports.newGameOn = newGameOn
  -- How many clocks, weekday wheels and boy-or-girl questions were drawn.
  exports.newGameDrawn = function() return NewGame.drawn end
  -- The view (for drivers: what a row shows, whether a footer fits).
  exports.OptionsView = require(src .. "OptionsView")
  -- The bag's view now ("cards" or "grid"), and START's switch.
  exports.bagView = function() return BagView.view() end
  exports.toggleBagView = toggleView
  -- Another mod's word on an item's card and cell: fn(id, menu) returns a
  -- short text (a few small-font characters) or nil.
  exports.addTag = function(fn)
    if type(fn) == "function" then tags[#tags + 1] = fn end
  end
  -- Another mod's row in the bag's START menu: spec = { pocket ("TM_HM"...),
  -- label (four letters, the box's width), show(menu) -> bool,
  -- choose(menu) }.  The row goes after the sorts, before VIEW.
  exports.addStartRow = function(spec)
    if type(spec) == "table" and spec.pocket and spec.label and type(spec.choose) == "function" then
      local Sort = require(src .. "Sort")
      for _, row in ipairs(Sort.extra) do if row.label == spec.label and row.pocket == spec.pocket then return end end
      Sort.extra[#Sort.extra + 1] = { pocket = spec.pocket, label = spec.label,
        show = spec.show or function() return true end, choose = spec.choose }
    end
  end
  -- The tag the bag shows on item `id` in `menu` now (for drivers and tests).
  exports.tagFor = function(id, menu) return BagView.tagFor(tags, id, menu) end

  local pocketsInstalled = false
  mod.events:on("game.ready", function()
    -- No pocket limit and the Held items pocket, with either BAG.
    if not pocketsInstalled then
      require(src .. "Pockets").install(Patch, {
        PackMenu = require("src.ui.gen2.PackMenu"), PackGfx = require("src.ui.gen2.PackGfx"),
        Bag = require("src.inventory.Bag"), Chrome = require("src.ui.gen2.Chrome"),
      })
      pocketsInstalled = true
      log("the bag: no pocket is full, and a Held items pocket")
    end
    -- The bag: drawn with gleaming_ui's small font.
    local ui = mod.find and mod.find("gleaming_ui")
    local kit = ui and ui.exports
    -- (Loaded twice, the patches are already on.)
    if not bagInstalled and kit and kit.SmallFont then
      Pack.install(Patch, require("src.ui.gen2.PackMenu"), require("src.ui.gen2.Chrome"), kit,
        bagOn, log, function(why)
          bagBroken = true
          mod.log:error("the bag failed to draw, it is Crystal's for this session: %s", tostring(why))
        end, { toggle = toggleView, tags = tags })
      require(src .. "Mart").install(Patch, require("src.ui.gen2.MartMenu"), require("src.ui.gen2.Chrome"),
        martOn, log, function(why)
          martBroken = true
          mod.log:error("the mart failed to draw, it is Crystal's for this session: %s", tostring(why))
        end, tags)
      bagInstalled = true
      -- The mail: the letter and MAILBOX (screens-rest plan, PR 4).
      local FileCard = require(src .. "FileCard")
      require(src .. "Mail").install(Patch, {
        MailRead = require("src.ui.gen2.MailRead"), MailboxMenu = require("src.ui.gen2.MailboxMenu"),
        MailMenu = require("src.ui.gen2.MailMenu"), Mail = require("src.core.gen2.Mail"),
        Chrome = require("src.ui.gen2.Chrome"),
      }, mailOn, function(why)
        mailBroken = true
        mod.log:error("the mail failed to draw, it is Crystal's for this session: %s", tostring(why))
      end, {
        mini = function(mon, x, y, game) FileCard.iconHost(game):drawIcon(mon, x, y - 2) end,
        monName = function(mon, game)
          local species = game and game.data and game.data.pokemon and game.data.pokemon[mon.species]
          return mon.nickname or (species and species.name) or tostring(mon.species or "")
        end,
      }, kit)
      mailInstalled = true
      -- The PC and the screens beside it, in the bag's look.
      local function engine(name)
        local okReq, m = pcall(require, name)
        return okReq and type(m) == "table" and m or nil
      end
      require(src .. "Pc").install(Patch, {
        ItemPcMenu = engine("src.ui.gen2.ItemPcMenu"), BankOfMom = engine("src.ui.gen2.BankOfMom"),
        ElevatorMenu = engine("src.ui.gen2.ElevatorMenu"), DecorationMenu = engine("src.ui.gen2.DecorationMenu"),
        DayCareMenu = engine("src.ui.gen2.DayCareMenu"), Decorations = engine("src.core.gen2.Decorations"),
        Breeding = engine("src.core.gen2.Breeding"), PartyMenu = engine("src.ui.gen2.PartyMenu"),
        RomText = require("src.core.RomText"),
      }, pcOn, function(why)
        pcBroken = true
        mod.log:error("the PC failed to draw, its screens are Crystal's for this session: %s", tostring(why))
      end, log)
      pcInstalled = true
      -- START in the bag: the sort menu (its VIEW row with BAG GLEAMING).
      require(src .. "Sort").install(Patch, require("src.ui.gen2.PackMenu"), {
        gleaming = bagOn, toggle = toggleView, Bag = require("src.inventory.Bag"),
      })
      Options.install(Patch, optionsEngine, kit, optionsOn, function(why)
        optionsBroken = true
        mod.log:error("OPTIONS failed to draw, it is Crystal's for this session: %s", tostring(why))
      end)
      optionsInstalled = true
      installSaving()
      local okNaming, whyNaming = pcall(installNaming)
      if not okNaming then mod.log:error("the naming screen stays Crystal's: %s", tostring(whyNaming)) end
      if not newGameInstalled then pcall(installNewGame) end
      -- The debug menu's Menus tab, only when gleaming_debug, a development
      -- tool, is installed.  No manifest entry names it, so a player's
      -- launcher never lists it.
      local debug = mod.find and mod.find("gleaming_debug")
      if debug and debug.exports and debug.exports.addPage then
        require(src .. "Debug").register(debug.exports, exports)
      end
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
