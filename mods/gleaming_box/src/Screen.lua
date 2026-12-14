-- The box screen (docs/dev/dex-dexnav-box-plan.md, gleaming_box PR 1): a
-- stack state of its own over the engine's boxes, opened in place of
-- Crystal's WITHDRAW, DEPOSIT and MOVE lists while PC BOXES is GLEAMING.
--
-- It is the engine's BoxMenu (src/ui/gen2/BoxMenu.lua) with its own input
-- and drawing: the sounds, the ROM's lines, the messages' boxes and the
-- wide screen's letterbox are the engine's.  The model is src/Grid.lua,
-- the view src/Box.lua, the draw list src/BoxView.lua.
--
--   arrows   move the cursor: the grid, the party strip under it, the box's
--            name over it; left and right on the name show another box
--   SELECT   the mode: MENU, SWAP, ITEM (not while something is in hand)
--   A        MENU: a Pokemon's menu (Withdraw or Deposit, Summary, Switch,
--            Item, Release); SWAP: picks a Pokemon up, and puts it down (on
--            another Pokemon the two swap, on an empty place it goes
--            there); ITEM: the same with its held item
--   A        on the box's name: the box's menu (Change, Rename, Colour)
--   B        puts the Pokemon or item back; with none held, leaves
--
-- The icons are Crystal's own (the engine's PartyMenu:drawIcon, its frames
-- and held-item mark); the card's picture is the summary's front picture.
local base = (...):gsub("Screen$", "")
local Grid = require(base .. "Grid")
local Box = require(base .. "Box")
local BoxView = require(base .. "BoxView")

local Screen = {}
Screen.ID = "GleamingBox"

-- How many times the screen was drawn, and the last view (the driver's: a
-- mod's love.graphics is its own copy).
Screen.drawn = 0
Screen.last = nil

-- The egg's hatch line (EggStatsScreen's ladder).
Screen.EGG_FLAVOR = {
  { below = 0x6, label = "EggSoonString" },
  { below = 0xb, label = "EggCloseString" },
  { below = 0x29, label = "EggMoreTimeString" },
  { label = "EggALotMoreTimeString" },
}
function Screen.eggLabel(cycles)
  cycles = tonumber(cycles) or 0
  for _, entry in ipairs(Screen.EGG_FLAVOR) do
    if not entry.below or cycles < entry.below then return entry.label end
  end
end

-- Wraps `text` to lines of `max` pixels of the small font.
function Screen.wrap(kit, text, max)
  local lines, line = {}, ""
  for word in tostring(text or ""):gmatch("%S+") do
    local try = line == "" and word or (line .. " " .. word)
    if line ~= "" and kit.SmallFont.width(try) > max then
      lines[#lines + 1] = line
      line = word
    else
      line = try
    end
  end
  if line ~= "" then lines[#lines + 1] = line end
  return lines
end

-- A ROM text's pages (lists of lines) as one string: lines by "\n", pages
-- by "\f" (what CommonText.pages splits again).  A string is kept.
function Screen.joinPages(text)
  if type(text) ~= "table" then return text end
  local pages = {}
  for i, page in ipairs(text) do
    pages[i] = type(page) == "table" and table.concat(page, "\n") or tostring(page)
  end
  return table.concat(pages, "\f")
end

-- Refusals with a sound and no line.
Screen.SILENT = { nowhere = true, none = true }
-- The PC's own lines (engine/pokemon/bills_pc.asm).
Screen.RELEASE_PROMPT, Screen.RELEASED, Screen.BYE = "PCString_ReleasePKMN", "PCString_ReleasedPKMN", "PCString_Bye"
-- Crystal's party GIVE / TAKE lines (GiveTakePartyMonItem), and what they
-- are filled with.
Screen.ITEM_LINES = {
  hold = "_PokemonHoldItemText", tookItem = "_PokemonTookItemText", cantHold = "_ItemCantHeldText",
  storageFull = "_ItemStorageFullText", removeMail = "_PokemonRemoveMailText",
}
Screen.ITEM_FILL = {
  hold = function(mon, item) return { mon, item } end,
  tookItem = function(item, mon) return { item, mon } end,
}
-- This screen's own refusals that are not one of the engine's Boxes
-- reasons: an Egg and an item.
Screen.LINES = {
  eggItem = "An EGG can't hold an item.",
}
-- The lists' prompts: Crystal's "Choose a BOX.", and the colour's own.
Screen.CHOOSE_A_BOX = "BillsPC_PlaceChooseABoxString.ChooseABox"
Screen.PICK_BOX, Screen.PICK_COLOUR = "Choose a box.", "Choose a colour."

-- The mode SELECT last left, for the next time the screen opens.
Screen.mode = nil

-- The sounds: a pick and a put-down (Crystal's party SWITCH), a refusal.
Screen.SFX = { pick = "Sfx_ReadText2", place = "Sfx_SwitchPokemon", wrong = "Sfx_Wrong", box = "Sfx_ReadText2" }

-- A new screen.  `deps` = { BoxMenu, Boxes, Mail, Bag, PartyMenu,
-- SummaryMenu, CommonText, kit, log, colours = { get(), set(t) } };
-- opts = { save, party (open on the party), onClose }.
function Screen.new(deps, game, opts)
  opts = opts or {}
  local BoxMenu = deps.BoxMenu
  local self = BoxMenu.new(game, { save = opts.save, mode = "withdraw", onClose = opts.onClose })
  setmetatable(self, Screen.class(deps))
  self.screenId = Screen.ID
  self.state = Grid.new(self.save, { party = opts.party, mode = Screen.mode })
  self.clock = 0
  -- The engine's party list draws Crystal's icons; an empty one lends them.
  self.iconHost = deps.PartyMenu.new(game, { party = {} })
  self.picHost = { game = game, pokemon = self.pokemon, picCache = {} }
  return self
end

local classes = setmetatable({}, { __mode = "k" })

-- The class: BoxMenu's methods, these over them.
function Screen.class(deps)
  if classes[deps] then return classes[deps] end
  local C = setmetatable({}, { __index = deps.BoxMenu })
  C.__index = C
  classes[deps] = C

  -- A refusal's line: the engine's Boxes reason, a ROM item line, or one
  -- of this screen's.
  function C:reason(reason)
    if reason == "storageFull" then return self:itemText().storageFull end
    if reason == "mail" then return self:itemText().removeMail end
    if reason == "PCString_NoReleasingEGGS" then return self:rom(reason) end
    if Screen.LINES[reason] then return require("src.core.Strings")(Screen.LINES[reason]) end
    return deps.BoxMenu.reason(self, reason)
  end

  function C:env()
    local data = self.game and self.game.data or {}
    return {
      Boxes = deps.Boxes, data = data, pokemon = self.pokemon, moves = data.moves, items = data.items,
      boxName = function(i) return deps.Boxes.name(self.save, i, data) end,
      colourOf = function(i)
        if self.boxList and self.boxList.preview and i == self.boxList.box then return self.boxList.preview end
        return self:colourOf(i)
      end,
      eggText = function(mon)
        local ok, text = pcall(self.rom, self, Screen.eggLabel(mon.eggSteps))
        text = ok and tostring(text or ""):gsub("[\n\v\f]", " ") or ""
        return Screen.wrap(deps.kit, text, BoxView.CARD_RIGHT - BoxView.CARD_X - 7)
      end,
    }
  end

  function C:sfx(name)
    local ok = pcall(self.playSfx, self, Screen.SFX[name] or name)
    if not ok and name ~= "pick" then pcall(self.playSfx, self, "Sfx_ReadText2") end
  end

  -- A line in the engine's box, paged by A or B; `onDone` after its last
  -- page.
  function C:say(text, onDone)
    self.message, self.messagePage, self.messageDone = Screen.joinPages(text), 1, onDone
  end

  -- A refusal: the sound, and the engine's line in its box.
  function C:refuse(reason)
    self:sfx("wrong")
    if reason and Screen.SILENT[reason] then return end
    if reason then self:say(self:reason(reason)) end
  end

  -- A yes/no over the line (the engine's ChoiceBox); NO first when `noFirst`.
  function C:ask(text, onYes, noFirst)
    local game = self.game
    if not (game and game.stack) then return end
    self:say(text)
    local ChoiceBox = require("src.ui.ChoiceBox")
    self.covered = true
    game.stack:push(ChoiceBox.new(game, function(yes)
      self.message, self.messageDone = nil, nil
      if yes and onYes then onYes() end
    end, { defaultNo = noFirst }))
  end

  function C:close()
    if self.onClose then self.onClose() end
  end

  function C:here() return Grid.at(self.state) end
  function C:monHere() return Grid.monAt(self.save, deps.Boxes, self:here()) end
  -- Names in the lines in mixed case, as on the card ("Took Berry from
  -- Spinarak.").
  function C.monName(_, mon)
    return Box.mixedCase(mon and (mon.nickname or mon.name or mon.species) or "?")
  end
  function C:itemName(id)
    local items = self.game and self.game.data and self.game.data.items
    local def = id and items and items[id]
    return Box.mixedCase((def and def.name) or tostring(id))
  end
  -- The ROM's item lines (Crystal's party GIVE / TAKE).
  function C:itemText()
    if not self.itemTexts then
      local textData = self.game and self.game.world and self.game.world.text
      self.itemTexts = deps.CommonText.texts(textData, Screen.ITEM_LINES, Screen.ITEM_FILL)
    end
    return self.itemTexts
  end

  -- ---------------------------------------------------------- the menu

  function C:openMenu(kind)
    self.menu = { kind = kind, rows = Box.menuRows(kind), index = 1 }
  end

  -- A moving the Pokemon at `from` to `to` (the menu's WITHDRAW, DEPOSIT).
  function C:moveTo(to)
    local ok, why = Grid.move(self.save, deps.Boxes, deps.Mail, self:here(), to, self.game and self.game.data)
    if not ok then return self:refuse(why) end
    self:sfx("place")
    -- The cursor stays on its place: the next Pokemon moved up into it.
  end

  function C:choose(id)
    local here = self:here()
    if id == "WITHDRAW" then return self:moveTo(Grid.withdrawTo(self.save)) end
    if id == "DEPOSIT" then return self:moveTo(Grid.depositTo(self.state, deps.Boxes, self.save)) end
    if id == "SWITCH" then
      self.state.held = here
      return self:sfx("pick")
    end
    if id == "SUMMARY" then return self:summary() end
    if id == "RELEASE" then return self:release() end
    if id == "ITEM" then return self:item() end
    if id == "MOVE" then
      self.state.heldItem = here
      return self:sfx("pick")
    end
    if id == "BAG" then return self:bagItem() end
    if id == "GIVE" then return self:giveItem() end
    if id == "CHANGE" then return self:openList("change") end
    if id == "COLOUR" then return self:openList("colour") end
    if id == "RENAME" then return self:rename() end
  end

  -- ---------------------------------------------------------- the box

  -- The colours' save table ({ ["3"] = 7 }), the mod's own save data.
  function C.colours() return (deps.colours and deps.colours.get()) or {} end
  function C:colourOf(box) return Box.COLOURS[Box.colourIndex(self:colours(), box)].rgb end

  -- CHANGE and COLOUR: a list over the card's side; moving on it shows the
  -- box (or the colour) at once, B goes back to what was there.
  function C:openList(kind)
    local rows, index = {}
    if kind == "change" then
      for i = 1, deps.Boxes.NUM_BOXES do
        rows[i] = { label = Box.mixedCase(deps.Boxes.name(self.save, i, self.game and self.game.data)), box = i }
      end
      index = self.state.box
    else
      for i, c in ipairs(Box.COLOURS) do rows[i] = { label = c.name, colour = c.rgb, index = i } end
      index = Box.colourIndex(self:colours(), self.state.box)
    end
    self.boxList = { kind = kind, rows = rows, index = index, offset = Box.listOffset(index, 0, #rows),
      box = self.state.box, preview = nil }
    self:listMoved()
  end

  function C:listMoved()
    local list = self.boxList
    list.offset = Box.listOffset(list.index, list.offset, #list.rows)
    if list.kind == "change" then self.state.box = list.rows[list.index].box
    else list.preview = list.rows[list.index].colour end
  end

  function C:updateList(input)
    local list = self.boxList
    local n = #list.rows
    if input:wasPressed("up") then
      list.index = (list.index - 2) % n + 1
      self:listMoved()
    elseif input:wasPressed("down") then
      list.index = list.index % n + 1
      self:listMoved()
    elseif input:wasPressed("b") then
      self:sfx("pick")
      self.state.box = list.box
      self.boxList = nil
    elseif input:wasPressed("a") then
      self:sfx("pick")
      if list.kind == "colour" and deps.colours then
        local t = {}
        for k, v in pairs(self:colours()) do t[k] = v end
        t[tostring(list.box)] = list.index ~= 1 and list.index or nil
        deps.colours.set(t)
      end
      self.boxList = nil
    end
  end

  -- RENAME: Crystal's own naming screen for a box (eight letters); B or an
  -- empty name keeps the old one.
  function C:rename()
    local game = self.game
    if not (game and game.stack) then return end
    local Screens = require("src.ui.Screens")
    local box = self.state.box
    local function back() game.stack:pop() end
    self.covered = true
    -- boxName and boxColour: what Gleaming Menus' naming screen shows (the
    -- engine's own screen does not read them).
    Screens.push(game, "Gen2NamingScreen", {
      type = "box", menuGfx = game.data and game.data.gen2MenuGfx,
      boxName = deps.Boxes.name(self.save, box, game.data), boxColour = self:colourOf(box),
      onDone = function(name)
        back()
        if type(name) == "string" and name ~= "" then deps.Boxes.rename(self.save, box, name) end
      end,
      onCancel = back,
    })
  end

  function C:updateMenu(input)
    local menu = self.menu
    local n = #menu.rows
    if input:wasPressed("up") then menu.index = (menu.index - 2) % n + 1
    elseif input:wasPressed("down") then menu.index = menu.index % n + 1
    elseif input:wasPressed("b") then
      self:sfx("pick")
      self.menu = nil
    elseif input:wasPressed("a") then
      self:sfx("pick")
      local id = menu.rows[menu.index].id
      self.menu = nil
      if id ~= "CANCEL" then self:choose(id) end
    end
  end

  -- ---------------------------------------------------------- the rows

  -- SUMMARY: the engine's summary over the list the Pokemon is in (left and
  -- right walk it); the cursor comes back on the one it ended on.
  function C:summary()
    local game = self.game
    if not (game and game.stack) then return end
    local here = self:here()
    local list = Grid.listOf(self.save, deps.Boxes, here)
    local Screens = require("src.ui.Screens")
    local screen
    self.covered = true
    screen = Screens.push(game, "Gen2SummaryMenu", {
      party = list, index = here.slot, save = self.save,
      onClose = function()
        local landed = screen and screen.index
        game.stack:pop()
        if landed and list[landed] then self.state.cursor = { area = here.area, slot = landed } end
      end,
    })
  end

  -- RELEASE: never an Egg, never the last Pokemon that can fight, never one
  -- holding MAIL from the party; NO first; then the Pokemon's cry and the
  -- PC's goodbye.
  function C:release()
    local here = self:here()
    local mon = self:monHere()
    if not mon then return end
    if mon.isEgg then return self:refuse("PCString_NoReleasingEGGS") end
    if here.area == "party" then
      if deps.Mail.monHoldsMail(mon) then return self:refuse("PCString_RemoveMail") end
      if not Grid.partyStillFights(self.save.party, here.slot) then
        return self:refuse("PCString_NoMoreUsablePKMN")
      end
    end
    local name = self:monName(mon)
    self:ask(self:rom(Screen.RELEASE_PROMPT), function()
      local list = Grid.listOf(self.save, deps.Boxes, here)
      if list[here.slot] ~= mon then return end
      table.remove(list, here.slot)
      if here.area == "party" then deps.Mail.removeSlot(self.save, here.slot) end
      pcall(self.playMonCry, self, mon)
      self:say(self:rom(Screen.RELEASED) .. "\f" .. self:rom(Screen.BYE) .. "\n" .. name .. "!")
    end, true)
  end

  -- ITEM: a party Pokemon gets Crystal's own GIVE / TAKE (or its MAIL);
  -- a boxed one this screen's Move / Bag or Give.
  function C:item()
    local here = self:here()
    local mon = self:monHere()
    if not mon then return end
    if mon.isEgg then return self:refuse("eggItem") end
    local game = self.game
    if here.area == "party" and game and game.stack then
      local Screens = require("src.ui.Screens")
      local screen = deps.Mail.monHoldsMail(mon) and "Gen2MailMenu" or "Gen2HeldItemMenu"
      self.covered = true
      Screens.push(game, screen, { save = self.save, slot = here.slot, onClose = function() game.stack:pop() end })
      return
    end
    self:openMenu(Grid.holds(mon) and "item" or "noItem")
  end

  -- BAG: the boxed Pokemon's item into the bag (TAKE's lines).
  function C:bagItem()
    local mon = self:monHere()
    if not (mon and Grid.holds(mon)) then return end
    local T = self:itemText()
    local held = mon.item
    if not deps.Bag.add(self.save, held, 1, self.game and self.game.data) then
      return self:refuse(T.storageFull and "storageFull" or nil)
    end
    mon.item = nil
    self:say(T.tookItem(self:itemName(held), self:monName(mon)))
  end

  -- GIVE: the bag as a chooser (Crystal's DepositSellPack): a key item or
  -- MAIL cannot be held in a box (the bag comes back); then Crystal's line.
  function C:giveItem()
    local game = self.game
    local mon = self:monHere()
    if not (mon and game and game.stack) then return end
    local Screens = require("src.ui.Screens")
    local T = self:itemText()
    self.covered = true
    Screens.push(game, "Gen2PackMenu", {
      save = self.save, give = true,
      onChoose = function(id)
        game.stack:pop()
        local items = game.data and game.data.items
        local def = id and items and items[id]
        if (def and (def.pocket == "KEY_ITEM" or def.canToss == false)) or deps.Mail.isMail(id) then
          self:sfx("wrong")
          return self:say(T.cantHold, function() self:giveItem() end)
        end
        if ((self.save.inventory or {})[id] or 0) <= 0 then return end
        deps.Bag.remove(self.save, id, 1)
        mon.item = id
        self:say(T.hold(self:monName(mon), self:itemName(id)))
      end,
      onClose = function() game.stack:pop() end,
    })
  end

  -- ---------------------------------------------------------- input

  function C:pressA()
    local state = self.state
    if state.cursor.area == "name" and not (state.held or state.heldItem) then
      self:sfx("pick")
      return self:openMenu("name")
    end
    if state.heldItem or (state.mode == Grid.ITEM and not state.held) then
      local result, why = Grid.actItem(state, self.save, deps.Boxes, deps.Mail)
      if result == "picked" then self:sfx("pick")
      elseif result == "placed" or result == "back" then self:sfx("place")
      elseif result == "refused" then self:refuse(why == "egg" and "eggItem" or why) end
      return
    end
    if state.held or state.mode == Grid.SWAP then
      local result, reason = Grid.act(state, self.save, deps.Boxes, deps.Mail, self.game and self.game.data)
      if result == "picked" then self:sfx("pick")
      elseif result == "placed" or result == "back" then self:sfx("place")
      elseif result == "refused" then self:refuse(reason) end
      return
    end
    -- MENU: a Pokemon's menu.
    local here = self:here()
    if here.area == "name" or not self:monHere() then return end
    self:sfx("pick")
    self:openMenu(here.area == "party" and "party" or "box")
  end

  function C:update(_dt)
    self.clock = self.clock + 1
    local input = self.game and self.game.input
    if not input then return end
    -- Back from a screen over this one (a yes/no, the summary, the bag):
    -- the button that closed it is not this screen's.
    local top = self.game.stack and self.game.stack.top and self.game.stack:top()
    if self.covered then
      self.covered = top ~= self
      return
    end
    if self.message then
      if input:wasPressed("a") or input:wasPressed("b") then
        local pages = deps.CommonText.pages(self.message) or {}
        local page = (self.messagePage or 1) + 1
        if page <= #pages then
          self.messagePage = page
        else
          local done = self.messageDone
          self.message, self.messagePage, self.messageDone = nil, nil, nil
          if done then done() end
        end
      end
      return
    end
    if self.menu then return self:updateMenu(input) end
    if self.boxList then return self:updateList(input) end
    local state = self.state
    if input:wasPressed("select") then
      if Grid.nextMode(state) then
        Screen.mode = state.mode
        self:sfx("pick")
      end
      return
    end
    for _, key in ipairs({ "up", "down", "left", "right" }) do
      if input:wasPressed(key) then
        local what = Grid.press(state, key, deps.Boxes.NUM_BOXES)
        if what == "box" then self:sfx("box") end
        return
      end
    end
    if input:wasPressed("a") then
      self:pressA()
    elseif input:wasPressed("b") then
      if Grid.cancel(state) then self:sfx("place") else self:close() end
    end
  end

  -- A Pokemon's icon at (x, y); the one under the cursor (or held) moves.
  function C:drawMonIcon(mon, x, y, moving)
    local host = self.iconHost
    host.clock = moving and self.clock or 0
    host:drawIcon(mon, x, y)
  end

  -- The card's picture (gleaming_party's: the summary's front picture).
  function C:drawCardPic(mon, x, y)
    if not mon then return end
    local G = love.graphics
    local GbcPalette = require("src.render.GbcPalette")
    local Palettes = require("src.world.gen2.Palettes")
    local Assets = require("src.render.Assets")
    local data = self.game and self.game.data or {}
    local paper = { 255, 255, 255 }
    G.push()
    G.translate(x, y)
    if Box.isEgg(mon) then
      local gfx = data.gen2MenuGfx and data.gen2MenuGfx.eggHatch
      local ok, image = pcall(Assets.image, gfx and gfx.egg)
      if ok and image then
        local c = Palettes.monColors(self.palettes, "EGG", mon.shiny) or {}
        local colours = { paper, c[2] or paper, c[3] or { 0, 0, 0 }, c[4] or { 0, 0, 0 } }
        local iw, ih = image:getDimensions()
        local function body() G.draw(image, math.floor((56 - iw) / 2), math.floor((56 - ih) / 2) + 4) end
        G.setColor(1, 1, 1, 1)
        if GbcPalette.available() then GbcPalette.with(colours, body) else body() end
      end
    else
      local SummaryMenu = deps.SummaryMenu
      local host = self.picHost
      local ok, path, trueColor = pcall(SummaryMenu.picPath, host, mon)
      local image = ok and SummaryMenu.picImage(host, path) or nil
      if image then
        local c = Palettes.monColors(self.palettes, mon.species, mon.shiny)
        if c then c = { paper, c[2], c[3], c[4] } end
        SummaryMenu.drawPicBlock(host, image, c, nil, nil, trueColor)
      end
    end
    G.pop()
    G.setColor(1, 1, 1, 1)
  end

  -- The list's box over the card's side, the prompt's box under it.
  function C:drawList(Chrome)
    local list, L = self.boxList, Box.LIST
    Chrome.box(L.left, L.top, L.w, L.h)
    for r = 1, L.rows do
      local i = list.offset + r
      local row = list.rows[i]
      if not row then break end
      local ty = L.top + r * 2
      if i == list.index then Chrome.cursor(L.left + 1, ty) end
      local x = L.left + 2
      if row.colour then
        local c = row.colour
        love.graphics.setColor(c[1] / 255, c[2] / 255, c[3] / 255, 1)
        love.graphics.rectangle("fill", x * 8, ty * 8, 7, 7, 2, 2)
        love.graphics.setColor(1, 1, 1, 1)
        x = x + 1
      end
      Chrome.print(row.label, x, ty)
    end
    local prompt = list.kind == "change" and Screen.PICK_BOX or Screen.PICK_COLOUR
    if list.kind == "change" then
      local ok, text = pcall(self.rom, self, Screen.CHOOSE_A_BOX)
      if ok and text then prompt = text end
    end
    Chrome.box(0, 12, 20, 6)
    Chrome.print(prompt, 1, 14)
  end

  function C:view()
    return Box.view(self.state, self.save, self:env())
  end

  function C:drawPanel()
    local kit = deps.kit
    local view = self:view()
    local list = BoxView.layout(kit, view)
    local Boxes = deps.Boxes
    kit.Draw.list(list, {
      icon = function(d)
        local mon
        if d.held then mon = view.heldMon
        elseif d.area == "party" then mon = self.save.party and self.save.party[d.slot]
        else mon = Boxes.box(self.save, self.state.box)[d.slot] end
        if mon then self:drawMonIcon(mon, d.x, d.y, d.picked) end
        if mon and d.dim then
          love.graphics.setColor(1, 1, 1, 0.65)
          love.graphics.rectangle("fill", d.x - 1, d.y - 1, 18, 18)
          love.graphics.setColor(1, 1, 1, 1)
        end
      end,
      pic = function(d)
        local mon = view.heldMon or Grid.monAt(self.save, Boxes, Grid.at(self.state))
        self:drawCardPic(mon, d.x, d.y)
      end,
    })
    local Chrome = require("src.ui.gen2.Chrome")
    if self.menu then
      local rows = self.menu.rows
      local b = Box.menuBox(rows)
      Chrome.box(b.left, b.top, b.w, b.h)
      for r, row in ipairs(rows) do
        local ty = b.firstY + (r - 1) * 2
        if r == self.menu.index then Chrome.cursor(b.labelX - 1, ty) end
        Chrome.print(row.label, b.labelX, ty)
      end
    end
    if self.boxList then self:drawList(Chrome) end
    if self.message then
      local Font = require("src.render.Font")
      local wasBattle = Font.useBattleExtra(true)
      local pages = deps.CommonText.pages(self.message) or {}
      local page = pages[self.messagePage or 1] or {}
      local box = self:messageBox(page)
      Chrome.box(box[1], box[2], box[3], box[4])
      for i, part in ipairs(page) do Chrome.print(part, 1, box[2] + 1 + (i - 1) * 2) end
      Font.useBattleExtra(wasBattle)
    end
    love.graphics.setColor(1, 1, 1, 1)
    Screen.drawn = Screen.drawn + 1
    Screen.last = { view = view, list = list }
  end

  return C
end

return Screen
