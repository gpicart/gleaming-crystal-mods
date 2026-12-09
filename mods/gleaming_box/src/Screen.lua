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
--   A        picks a Pokemon up, and puts it down: on another Pokemon the
--            two swap, on an empty place it goes there
--   B        puts the Pokemon back; with none held, leaves the screen
--
-- The icons are Crystal's own (the engine's PartyMenu:drawIcon, its frames
-- and held-item mark); the card's picture is the summary's front picture.
local here = (...):gsub("Screen$", "")
local Grid = require(here .. "Grid")
local Box = require(here .. "Box")
local BoxView = require(here .. "BoxView")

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

-- The sounds: a pick and a put-down (Crystal's party SWITCH), a refusal.
Screen.SFX = { pick = "Sfx_ReadText2", place = "Sfx_SwitchPokemon", wrong = "Sfx_Wrong", box = "Sfx_ReadText2" }

-- A new screen.  `deps` = { BoxMenu, Boxes, Mail, PartyMenu, SummaryMenu,
-- kit, log }; opts = { save, party (open on the party), onClose }.
function Screen.new(deps, game, opts)
  opts = opts or {}
  local BoxMenu = deps.BoxMenu
  local self = BoxMenu.new(game, { save = opts.save, mode = "withdraw", onClose = opts.onClose })
  setmetatable(self, Screen.class(deps))
  self.screenId = Screen.ID
  self.state = Grid.new(self.save, { party = opts.party })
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

  function C:env()
    local data = self.game and self.game.data or {}
    return {
      Boxes = deps.Boxes, data = data, pokemon = self.pokemon, moves = data.moves, items = data.items,
      boxName = function(i) return deps.Boxes.name(self.save, i, data) end,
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

  -- A refusal: the sound, and the engine's line in its box.
  function C:refuse(reason)
    self:sfx("wrong")
    if reason and reason ~= "nowhere" then self.message = self:reason(reason) end
  end

  function C:close()
    if self.onClose then self.onClose() end
  end

  function C:update(_dt)
    self.clock = self.clock + 1
    local input = self.game and self.game.input
    if not input then return end
    if self.message then
      if input:wasPressed("a") or input:wasPressed("b") then
        local pages = deps.CommonText.pages(self.message) or {}
        local page = (self.messagePage or 1) + 1
        if page <= #pages then self.messagePage = page else self.message, self.messagePage = nil, nil end
      end
      return
    end
    local state = self.state
    for _, key in ipairs({ "up", "down", "left", "right" }) do
      if input:wasPressed(key) then
        local what = Grid.press(state, key, deps.Boxes.NUM_BOXES)
        if what == "box" then self:sfx("box") end
        return
      end
    end
    if input:wasPressed("a") then
      local result, reason = Grid.act(state, self.save, deps.Boxes, deps.Mail, self.game and self.game.data)
      if result == "picked" then self:sfx("pick")
      elseif result == "placed" or result == "back" then self:sfx("place")
      elseif result == "refused" then self:refuse(reason) end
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
      end,
      pic = function(d)
        local mon = view.heldMon or Grid.monAt(self.save, Boxes, Grid.at(self.state))
        self:drawCardPic(mon, d.x, d.y)
      end,
    })
    if self.message then
      local Chrome = require("src.ui.gen2.Chrome")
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
