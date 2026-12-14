-- The PC and the screens beside it (docs/dev/screens-rest-plan.md, PR 5).
--
-- With PC GLEAMING (the default) the engine's screens keep their model,
-- keys, sounds and lines, and draw in the bag's look:
--
--   ItemPcMenu.drawList      Withdraw and Toss as the bag's cards
--                            (src/PcItemsView.lua)
--   BankOfMom.drawPanel      the Bank of Mom as a keypad panel
--                            (src/BankView.lua)
--   ElevatorMenu.drawPanel   every floor on one screen, what is on each
--                            (src/ElevatorView.lua)
--   DecorationMenu.drawPanel DECORATION's kinds and lists as rows; the side
--                            question and Mom's lines stay the engine's
--                            boxes over them (src/DecorView.lua)
--   DayCareMenu.drawPanel    the engine's lines, then a card of the two
--                            Pokemon in the Day-Care (src/DayCareCard.lua)
--
-- The PC's own menus, the yes/no and the boxes of lines are gleaming_ui's
-- MENUS.  A draw error is logged once and the PC's screens are Crystal's for
-- the session.
local MODULE = ...
local function sibling(name) return require((MODULE:gsub("Pc$", name))) end
local PcItemsView = sibling("PcItemsView")
local BankView = sibling("BankView")
local ElevatorView = sibling("ElevatorView")
local DecorView = sibling("DecorView")
local DayCareCard = sibling("DayCareCard")

local Pc = {}

-- How many times each screen was drawn Gleaming's way (the driver's count:
-- a mod's love.graphics is its own copy).
Pc.drawn = { items = 0, bank = 0, elevator = 0, decoration = 0, dayCare = 0 }

local TAG = "gleaming_menus.pc"

-- `eng` = { ItemPcMenu, BankOfMom, ElevatorMenu, DecorationMenu, DayCareMenu,
-- Decorations, Breeding, RomText, PartyMenu }; a screen the engine lacks is
-- skipped.  on(): PC GLEAMING and not broken.  broken(why) turns it off.
function Pc.install(Patch, eng, on, broken, log)
  local function try(fn, ...)
    local ok, why = pcall(fn, ...)
    if ok then return true end
    love.graphics.setColor(1, 1, 1, 1)
    broken(why)
    return false
  end
  -- A screen drawn full-screen with PC GLEAMING (the map not around it),
  -- as the engine's own (the PC's lists) are.
  local function opaque(self, full)
    if full then
      if not self.isOpaque then self.gleamingOpaque = true end
      self.isOpaque = true
    elseif self.gleamingOpaque then
      self.isOpaque, self.gleamingOpaque = nil, nil
    end
  end

  if eng.ItemPcMenu then
    local ctx = { log = log, tags = {} }
    Patch.wrap(eng.ItemPcMenu, "drawList", TAG, function(original, self, ...)
      if not on() then return original(self, ...) end
      self.capacity = eng.ItemPcMenu.PC_ITEM_CAPACITY
      if try(PcItemsView.draw, self, ctx) then
        Pc.drawn.items = Pc.drawn.items + 1
        return
      end
      return original(self, ...)
    end)
  end

  if eng.BankOfMom then
    Patch.wrap(eng.BankOfMom, "drawPanel", TAG, function(original, self, ...)
      if on() and try(BankView.draw, self) then
        Pc.drawn.bank = Pc.drawn.bank + 1
        return
      end
      return original(self, ...)
    end)
  end

  if eng.ElevatorMenu then
    Patch.wrap(eng.ElevatorMenu, "drawPanel", TAG, function(original, self, ...)
      opaque(self, on())
      if on() and try(ElevatorView.draw, self) then
        Pc.drawn.elevator = Pc.drawn.elevator + 1
        return
      end
      opaque(self, false)
      return original(self, ...)
    end)
  end

  if eng.DecorationMenu and eng.Decorations then
    local Menu = eng.DecorationMenu
    local function K(menu)
      local data = menu.game and menu.game.data
      return { Decorations = eng.Decorations, label = function(category)
        local key = category and Menu.CATEGORY_LABELS and Menu.CATEGORY_LABELS[category.id]
        return key and eng.RomText(data, key) or "?"
      end }
    end
    Patch.wrap(Menu, "drawPanel", TAG, function(original, self, ...)
      opaque(self, on())
      if not (on() and try(DecorView.draw, self, K(self))) then
        opaque(self, false)
        return original(self, ...)
      end
      Pc.drawn.decoration = Pc.drawn.decoration + 1
      -- The engine's boxes over the list: the side question, Mom's lines.
      -- Told its mode is none of its lists, it draws only those.
      if self.mode == "side" or self.pages then
        local mode = self.mode
        if mode ~= "side" then self.mode = "gleaming" end
        local ok, why = pcall(original, self, ...)
        self.mode = mode
        if not ok then error(why, 0) end
      end
    end)
  end

  if eng.DayCareMenu and eng.Breeding then
    local Breeding = eng.Breeding
    local host
    local ctx = {}
    -- The engine's party list draws Crystal's icons; an empty one lends them.
    ctx.icon = function(mon, x, y)
      if not eng.PartyMenu then return end
      host = host or eng.PartyMenu.new(ctx.game, { party = {} })
      host.clock = 0
      host:drawIcon(mon, x, y)
    end
    Patch.wrap(eng.DayCareMenu, "drawPanel", TAG, function(original, self, ...)
      local a, b = original(self, ...)
      if on() and DayCareCard.shown(self) then
        local data = self.data or (self.game and self.game.data)
        ctx.game = self.game
        local m
        local okModel, why = pcall(function()
          m = DayCareCard.model(self.save, data, {
            Breeding = Breeding,
            name = function(mon) return DayCareCard.name(data, mon) end,
            gender = function(mon)
              local okG, g = pcall(Breeding.genderOf, data, mon)
              return okG and g or nil
            end,
            bond = function(x, y)
              local okB, v = pcall(Breeding.compatibility, data, x, y, { dayCare = true })
              return okB and Breeding.compatibilityText(v) or nil
            end,
          })
        end)
        if not okModel then
          broken(why)
        elseif m and try(DayCareCard.draw, m, ctx) then
          Pc.drawn.dayCare = Pc.drawn.dayCare + 1
        end
      end
      return a, b
    end)
  end
end

return Pc
