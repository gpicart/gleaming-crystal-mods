-- The menus' wave-2 comforts, drawn in Crystal's font where its screens leave
-- room:
--
--   * CATCH RATE: in a wild battle's BALL pocket, each ball's chance on its
--     quantity row, left of the "×": "12%" (cols LIST_X+3 to +6).
--   * CAN EVOLVE: in the party list, ▲ on the row under the name (col 4),
--     the row that holds the level, for a Pokemon that can evolve now.
--
-- Drawn by wrapping the screens' own draw steps (PackMenu:drawList,
-- PartyMenu:drawPanel).  The pack does not know the battle under it, so
-- BattleState:openPack is wrapped too, to remember which battle opened it.
--
-- With Gleaming Party's party menu on (gleaming_party, PARTY MENU GLEAMING)
-- CAN EVOLVE is an orange arrow after the name on that screen's row, drawn
-- through the place it exports (MenuMarks.useParty, at game.ready), in
-- gleaming_ui's look; the tile mark is not drawn there.
local Chrome = require("src.ui.gen2.Chrome")
local here = (...):gsub("MenuMarks$", "")
local CatchRate = require(here .. "CatchRate")
local CanEvolve = require(here .. "CanEvolve")
local BattleMarks = require(here .. "BattleMarks")

local MenuMarks = {}

-- PackMenu's own layout (src/ui/gen2/PackMenu.lua, locals there): five
-- entries on screen, two rows apart (engine/items/pack.asm's menu header).
MenuMarks.VISIBLE_ROWS = 5
MenuMarks.LIST_SPACING = 2

-- The battle whose PACK is open, if it is a wild one a ball can be thrown in.
local opened = setmetatable({}, { __mode = "v" })

function MenuMarks.catchScreen(pack)
  if not (pack and pack.battle) or pack.tutorial then return nil end
  local screen = opened.screen
  local battle = screen and screen.battle
  if not (battle and battle.wild and battle.enemy) or screen.tutorial or screen.contest then return nil end
  if not screen.catchChance then return nil end
  return screen
end

local function timeOfDay()
  local ok, Palettes = pcall(require, "src.world.gen2.Palettes")
  if ok and Palettes and Palettes.clockDaytime then return Palettes.clockDaytime() end
  return nil
end

-- The "can evolve" arrow of Gleaming Party's rows, 5x3.
MenuMarks.EVOLVE = { "..#..", ".###.", "#####" }
MenuMarks.EVOLVE_W = 5
MenuMarks.EVOLVE_COLOUR = { 248, 128, 16 }

-- Gleaming Party's exports when it is installed (nil otherwise).
local party = nil

-- Whether Gleaming Party's screen is the one drawn now.
function MenuMarks.partyOn()
  return party ~= nil and type(party.on) == "function" and party.on() == true
end

-- The arrow on a Gleaming Party row's free place, or nil: only room for it
-- after the name, for a Pokemon that can evolve now.  `place` is the
-- row's { mon, menu, x, y, room }.
function MenuMarks.partyMark(place, inventory, time)
  if not (place and place.mon and place.room and place.room >= MenuMarks.EVOLVE_W + 1) then return nil end
  local menu = place.menu or {}
  local data = menu.game and menu.game.data
  if not CanEvolve.now(data, place.mon, inventory, time) then return nil end
  return { glyph = MenuMarks.EVOLVE, x = place.x, y = place.y + 2, colour = MenuMarks.EVOLVE_COLOUR }
end

-- At game.ready: `exports` is gleaming_party's, `draw(list)` gleaming_ui's
-- Draw.list.  `on()` says whether CAN EVOLVE is on.
function MenuMarks.useParty(exports, draw, on)
  if not (type(exports) == "table" and type(exports.addRowMark) == "function" and draw) then return false end
  party = exports
  exports.addRowMark(function(place)
    if not on("canEvolve") then return end
    local menu = place.menu or {}
    local mark = MenuMarks.partyMark(place, menu.save and menu.save.inventory, timeOfDay())
    if mark then draw({ mark }) end
  end)
  return true
end

-- A ball's CATCH RATE tag on Gleaming Menus' bag: "12%", or nil.
function MenuMarks.bagTag(id, pack)
  local pocket = pack and pack.pocket and pack:pocket()
  if not (pocket and pocket.id == "BALL") then return nil end
  local screen = MenuMarks.catchScreen(pack)
  if not screen then return nil end
  local text = CatchRate.text(screen:catchChance(id))
  return text and (text:gsub("^%s+", "") .. "%") or nil
end

-- At game.ready: `exports` is gleaming_menus'.  `on()` says whether CATCH
-- RATE is on.
function MenuMarks.useBag(exports, on)
  if not (type(exports) == "table" and type(exports.addTag) == "function") then return false end
  exports.addTag(function(id, pack)
    if not on("catchRate") then return nil end
    return MenuMarks.bagTag(id, pack)
  end)
  return true
end

function MenuMarks.install(Patch, on)
  local TAG = "gleaming_comforts.menus"
  local BattleState = require("src.ui.gen2.BattleState")
  local PackMenu = require("src.ui.gen2.PackMenu")
  local PartyMenu = require("src.ui.gen2.PartyMenu")

  Patch.wrap(BattleState, "openPack", TAG, function(original, self, ...)
    opened.screen = self
    return original(self, ...)
  end)

  Patch.wrap(PackMenu, "drawList", TAG, function(original, self, listX, listY, ...)
    local result = original(self, listX, listY, ...)
    if not on("catchRate") then return result end
    local pocket = self:pocket()
    if not (pocket and pocket.id == "BALL") then return result end
    local screen = MenuMarks.catchScreen(self)
    if not screen then return result end
    local palette = Chrome.DEFAULT_BOX_PALETTE
    local ink
    local okPal, GbcPalette = pcall(require, "src.render.GbcPalette")
    if okPal and GbcPalette.available() then ink = Chrome.throughPalette(palette)[4] end
    for row = 1, MenuMarks.VISIBLE_ROWS do
      local entry = self.rows[row + (self.scroll or 0)]
      if entry and entry.id and entry.showCount then
        local text = CatchRate.text(screen:catchChance(entry.id))
        if text then
          local ty = listY + (row - 1) * MenuMarks.LIST_SPACING + 1
          Chrome.printThrough(text, listX + 3, ty, palette)
          CatchRate.drawPercent(listX + 6, ty, ink)
        end
      end
    end
    return result
  end)

  Patch.wrap(PartyMenu, "drawPanel", TAG, function(original, self, ...)
    local result = original(self, ...)
    if not on("canEvolve") or MenuMarks.partyOn() then return result end
    local data = self.game and self.game.data
    local inventory = self.save and self.save.inventory
    local time = timeOfDay()
    for i, mon in ipairs(self.party or {}) do
      if CanEvolve.now(data, mon, inventory, time) then
        BattleMarks.drawMark("up", 4, 2 + (i - 1) * 2)
      end
    end
    return result
  end)
end

return MenuMarks
