-- The engine's phone card (src/ui/gen2/Pokegear.lua) with Gleaming's look
-- (docs/dev/ui-plan.md, gleaming_pokegear PR 2).
--
-- The engine keeps the model: wPhoneList, the calls and their scripts, the
-- Call / Delete menu, the signal.  This patches:
--
--   phoneSelection  the numbers held, holes taken out (PhoneBook.compact):
--                   the list shows no empty slots
--   updatePhone     up and down walk the held numbers (PhoneBook.step);
--                   SELECT opens the number's card (up and down: the next
--                   number, B or SELECT back); A on the menu's DELETE takes
--                   out the number picked (the engine counts slots)
--   drawPhone       the list, Crystal's box and the menu as cards
--                   (src/PhoneView.lua), and the card of a number
--
-- Everything hands over to the engine with POKEGEAR CRYSTAL or after a
-- drawing error (src/Gear.lua's `active`).
local base = tostring(...):gsub("Phone$", "")
local PhoneBook = require(base .. "PhoneBook")
local PhoneView = require(base .. "PhoneView")
local Apps = require(base .. "Apps")

local Phone = {}

-- The overworld sprites of the numbers that are not trainers, by Crystal's
-- non-trainer number (data/phone/non_trainer_names.asm).
Phone.NON_TRAINER_SPRITES = {
  [1] = "SPRITE_MOM", [2] = "SPRITE_CLERK", [3] = "SPRITE_BILL", [4] = "SPRITE_ELM", [5] = "SPRITE_BUENA",
}
-- What calling them does.
Phone.ABOUT = {
  [1] = "Saves your money for you",
  [2] = "The Goldenrod Bike Shop",
  [3] = "Says how much box room is free",
  [4] = "News on eggs and Pokemon",
  [5] = "Blue Card points on the radio",
}
Phone.MARK_TEXTS = { rematch = "Wants a rematch!", item = "Has a gift for you", news = "Has news" }

-- "JOEY" -> "Joey", "BUG CATCHER" -> "Bug Catcher", "PROF.ELM" ->
-- "Prof.Elm", "ROUTE\n30" -> "Route 30", "LAKE OF RAGE" -> "Lake of Rage".
function Phone.title(text)
  text = tostring(text or ""):gsub("\n", " "):lower()
  text = text:gsub("()(%a)", function(at, c)
    local before = at > 1 and text:sub(at - 1, at - 1) or " "
    if before == " " or before == "." or before == "-" then return c:upper() end
    return c
  end)
  return (text:gsub(" Of ", " of "))
end

-- The cursor's number in the compacted list.
function Phone.selected(list, cursor, scroll)
  return list[(scroll or 0) + (cursor or 0) + 1] or 0
end

function Phone.install(Patch, engine, kit, active, fail)
  local Pokegear, Chrome, EnginePhone = engine.Pokegear, engine.Chrome, engine.Phone
  local SpriteRenderer, Palettes, EngineFlags = engine.SpriteRenderer, engine.Palettes, engine.EngineFlags
  local function width(text) return kit.SmallFont.width(text) end

  local function data(gear) return gear.game and gear.game.data or {} end
  local function compact(gear) return PhoneBook.compact(gear:phoneList()) end

  -- The flags by trainer, once.
  local flagIndex
  local function index(gear)
    if flagIndex then return flagIndex end
    local c = data(gear).gen2Constants
    flagIndex = PhoneBook.index(c and c.engineFlagOrder or {})
    return flagIndex
  end
  local function flagOn(gear, name)
    local ok, id = pcall(EngineFlags.id, name)
    local flags = gear.save and gear.save.engineFlags
    return ok and id and type(flags) == "table" and flags[id] == true
  end

  -- The place of a map: its landmark's name.
  local function place(gear, mapId)
    local d = data(gear)
    local map = mapId and d.gen2Maps and d.gen2Maps[mapId]
    local idx = map and map.landmark
    local marks = d.gen2Landmarks and d.gen2Landmarks.landmarks
    if not (idx and marks) then return nil end
    for _, l in pairs(marks) do
      if l.index == idx then return Phone.title(l.name) end
    end
    return nil
  end

  -- The contact's overworld sprite: the one a mod's contact names
  -- (`sprite`, read each time: it can follow the save), else the trainer's
  -- object on its map.
  local spriteOf = {}
  local function spriteName(gear, id)
    local own = EnginePhone.CONTACTS[id]
    if own and type(own.sprite) == "string" then return own.sprite end
    if spriteOf[id] ~= nil then return spriteOf[id] or nil end
    local contact = EnginePhone.CONTACTS[id]
    local name = false
    if contact and not contact.class then
      name = Phone.NON_TRAINER_SPRITES[contact.number or 0] or false
    elseif contact then
      local d = data(gear)
      local c = d.gen2Constants or {}
      local order, members = c.trainerClassOrder or {}, c.trainerClassMembers or {}
      local map = d.gen2Maps and d.gen2Maps[contact.map]
      for _, obj in ipairs(map and map.objects or {}) do
        local t = obj.trainer
        if t and order[(t.class or -1) + 1] == contact.class
            and (members[contact.class] or {})[t.member] == contact.member then
          name = obj.sprite
          break
        end
      end
    end
    spriteOf[id] = name
    return name or nil
  end
  -- A mod's contact can also name the object palette row (`spritePalette`,
  -- as an object_event's) and retouch the colours (`spriteColors(colors)`
  -- answers the four to use, `spriteTag` names that look for the cache).
  -- { row, tint, tag } of a contact that names its own sprite.
  local function ownLook(id)
    local contact = EnginePhone.CONTACTS[id] or {}
    if type(contact.sprite) ~= "string" then return {} end
    local tint = type(contact.spriteColors) == "function" and contact.spriteColors or nil
    return { row = tonumber(contact.spritePalette), tint = tint, tag = tint and tostring(contact.spriteTag or id) }
  end
  local function paint(icon, d, def, look)
    local objDef = look.row and { palette = look.row } or nil
    local colors = d.gen2Palettes and Palettes.spritePalette(d.gen2Palettes, "DAY", def, objDef)
    if not colors then return end
    local group = ("gen2:DAY:%d"):format(look.row and look.row % 8 or def.paletteId or 0)
    if look.tint then
      local okTint, tinted = pcall(look.tint, colors)
      if okTint and type(tinted) == "table" then colors = tinted end
      group = group .. ":" .. look.tag
    end
    icon:setObjPalette(colors, group)
  end
  local renderers = {}
  local function renderer(gear, id)
    local name = spriteName(gear, id)
    if not name then return nil end
    local look = ownLook(id)
    local key = name .. ":" .. tostring(look.row or "") .. ":" .. tostring(look.tag or "")
    if renderers[key] ~= nil then return renderers[key] or nil end
    renderers[key] = false
    local d = data(gear)
    local def = d.gen2Sprites and d.gen2Sprites[name]
    if not (def and def.image) then return nil end
    local ok, icon = pcall(SpriteRenderer.new, def, "phone:" .. name)
    if not (ok and icon) then return nil end
    paint(icon, d, def, look)
    renderers[key] = icon
    return icon
  end

  -- The battle pic of a number's trainer class: Crystal's trainers by their
  -- class, a mod's number by `trainerClass` (its own class's pic and
  -- colours, a registry `pic` and `trueColor` included).  { image, colors,
  -- trueColor } or nil.
  local pics = {}
  local function trainerPic(gear, id)
    local contact = EnginePhone.CONTACTS[id] or {}
    local classId = contact.trainerClass or contact.class
    if not (classId and engine.BattleState and engine.Assets) then return nil end
    local d = data(gear)
    local okArt, path, trueColor = pcall(engine.BattleState.trainerArt, d, classId)
    if not (okArt and path) then return nil end
    local key = tostring(classId) .. ":" .. tostring(path)
    if pics[key] ~= nil then return pics[key] or nil end
    pics[key] = false
    local okImage, image = pcall(engine.Assets.image, path)
    if not (okImage and image) then return nil end
    local colors = Palettes.trainerColors(d.gen2Palettes, classId)
    if colors then colors[1] = PhoneView.COLOURS.panel end
    pics[key] = { image = image, colors = colors, trueColor = trueColor }
    return pics[key]
  end
  Phone.trainerPic = trainerPic

  -- What the list and the card know about a number.
  local function about(gear, id)
    local contact = EnginePhone.CONTACTS[id] or {}
    local name, className = EnginePhone.contactName(id, gear.trainers)
    local trainer = contact.class ~= nil
    local info = { id = id, name = Phone.title(name), className = trainer and Phone.title(className) or nil,
      place = place(gear, contact.map), trainer = trainer }
    local marks = PhoneBook.marks(contact, index(gear), function(flag) return flagOn(gear, flag) end)
    -- Gold and Silver keep a rematch in an event flag (EVENT_<WHO>_READY_
    -- FOR_REMATCH), not an engine flag: the engine's contact names it.
    local world = gear.game and gear.game.world
    local events = world and world.events
    if contact.rematchEvent and events and (marks[1] == nil or marks[1].kind ~= "rematch") then
      local okEvent, set = pcall(events.get, events, contact.rematchEvent)
      if okEvent and set then table.insert(marks, 1, { kind = "rematch" }) end
    end
    for _, m in ipairs(marks) do
      if m.kind == "item" then
        m.text = m.item and ("Has a gift: " .. m.item) or Phone.MARK_TEXTS.item
      else
        m.text = m.text or Phone.MARK_TEXTS[m.kind]
      end
    end
    info.marks = marks
    local who = PhoneBook.key(contact)
    local row = who and index(gear)[who]
    info.day = row and row.day
    if not trainer then info.about = Phone.ABOUT[contact.number or 0] end
    return info
  end
  Phone.about = about

  local ctx = {
    text = function(d)
      local G = love.graphics
      G.push()
      G.translate(d.x, d.y)
      if d.scale and d.scale ~= 1 then G.scale(d.scale, d.scale) end
      Chrome.printThrough(d.text, 0, 0, { d.paper, d.paper, d.paper, d.ink }, false, true)
      G.pop()
    end,
    pic = function(d, gear, sprite)
      local pic = trainerPic(gear, d.id)
      if not pic then
        if d.sprite then sprite(d.sprite, gear) end
        return
      end
      local G = love.graphics
      G.setColor(1, 1, 1, 1)
      local function body() G.draw(pic.image, d.x, d.y) end
      local GbcPalette = engine.GbcPalette
      if pic.colors and not (pic.trueColor and GbcPalette.mode == "gbc") and GbcPalette.available() then
        GbcPalette.with(pic.colors, body)
      else
        body()
      end
    end,
    sprite = function(d, gear)
      local icon = renderer(gear, d.id)
      if not icon then return end
      local G = love.graphics
      G.push()
      G.translate(d.x, d.y)
      if d.scale and d.scale ~= 1 then G.scale(d.scale, d.scale) end
      G.setColor(1, 1, 1, 1)
      icon:draw(0, 0, 0, -4, "down", 0, false)
      G.pop()
    end,
  }

  Patch.wrap(Pokegear, "phoneSelection", "gleaming_pokegear", function(phoneSelection, self, ...)
    if not active(self) then return phoneSelection(self, ...) end
    return Phone.selected(compact(self), self.phoneCursor, self.phoneScroll)
  end)

  Patch.wrap(Pokegear, "updatePhoneSubmenu", "gleaming_pokegear", function(updatePhoneSubmenu, self, input, ...)
    if not active(self) then return updatePhoneSubmenu(self, input, ...) end
    local menu = Pokegear.PHONE_SUBMENUS[self.phoneSubmenu or ""]
    if menu and input:wasPressed("a") then
      local choice = menu.entries[(self.phoneSubmenuCursor or 0) + 1]
      local id = self:phoneSelection()
      self.phoneSubmenu = nil
      if choice == "CALL" then
        self:callContact(id)
      elseif choice == "DELETE" and id ~= 0 then
        EnginePhone.removeContact(self.save, id)
        self.phoneCursor, self.phoneScroll = PhoneBook.clamp(self.phoneCursor, self.phoneScroll,
          #compact(self), PhoneBook.ROWS)
      end
      return
    end
    return updatePhoneSubmenu(self, input, ...)
  end)

  Patch.wrap(Pokegear, "updatePhone", "gleaming_pokegear", function(updatePhone, self, input, ...)
    if not active(self) or self.call or self.phoneSubmenu then return updatePhone(self, input, ...) end
    local list = compact(self)
    if self.gleamingInfo then
      if input:wasPressed("b") or input:wasPressed("select") then
        self.gleamingInfo = nil
        return
      end
      local delta = (input:wasPressed("up") and -1) or (input:wasPressed("down") and 1) or 0
      if delta ~= 0 then
        self.phoneCursor, self.phoneScroll = PhoneBook.step(self.phoneCursor, self.phoneScroll, delta, #list,
          PhoneBook.ROWS)
      end
      return
    end
    if input:wasPressed("select") then
      if self:phoneSelection() ~= 0 then self.gleamingInfo = true end
      return
    end
    local delta = (input:wasPressed("up") and -1) or (input:wasPressed("down") and 1) or 0
    if delta ~= 0 then
      self.phoneCursor, self.phoneScroll = PhoneBook.step(self.phoneCursor, self.phoneScroll, delta, #list,
        PhoneBook.ROWS)
      return
    end
    return updatePhone(self, input, ...)
  end)

  -- The view of the list screen.
  local function listView(gear)
    local list = compact(gear)
    gear.phoneCursor, gear.phoneScroll = PhoneBook.clamp(gear.phoneCursor, gear.phoneScroll, #list,
      PhoneBook.ROWS)
    local rows = {}
    for i = 1, PhoneBook.ROWS do
      local id = list[gear.phoneScroll + i]
      if not id then break end
      local c = about(gear, id)
      local max = 146 - PhoneView.TEXT_X - (#c.marks > 0 and 14 * #c.marks or 0)
      c.second = kit.Draw.fit(PhoneBook.second(c.className, c.place, max, width), max)
      rows[i] = c
    end
    local text = gear.call and (gear.call.text or gear:phoneText("GearEllipse")) or gear:phoneText("AskWhoCall")
    local v = {
      rows = rows, cursor = (gear.call or #rows == 0) and -1 or gear.phoneCursor,
      above = gear.phoneScroll > 0, below = gear.phoneScroll + PhoneBook.ROWS < #list,
      hint = (#list > 0 and not gear.call and not gear.phoneSubmenu) and PhoneView.TEXTS.hint or nil,
      service = EnginePhone.mapHasService(gear:phoneContext()),
      lines = Chrome.wrap(text or "", 17), count = #list,
    }
    if #rows == 0 then v.cursor = -1 end
    local menu = Pokegear.PHONE_SUBMENUS[gear.phoneSubmenu or ""]
    if menu then
      local entries = {}
      for line in (gear:romLine(menu.label) .. "\n"):gmatch("(.-)\n") do
        if line ~= "" then entries[#entries + 1] = Phone.title(line) end
      end
      local rowY = PhoneView.ROW_Y + gear.phoneCursor * PhoneView.ROW_H
      local h = 8 + #entries * PhoneView.MENU.rowH
      v.menu = { entries = entries, cursor = gear.phoneSubmenuCursor or 0,
        y = math.max(PhoneView.LIST.y, math.min(rowY, PhoneView.BOX.y + PhoneView.BOX.h - h)) }
    end
    return v
  end
  Phone.listView = listView

  Patch.wrap(Pokegear, "drawPhone", "gleaming_pokegear", function(drawPhone, self, ...)
    if not active(self) then return drawPhone(self, ...) end
    local ok, err = pcall(function()
      local list
      if self.gleamingInfo and self:phoneSelection() ~= 0 and not self.call and not self.phoneSubmenu then
        local c = about(self, self:phoneSelection())
        c.service = EnginePhone.mapHasService(self:phoneContext())
        list = PhoneView.info(c, kit)
        self.gleamingPhoneView = { info = c }
      else
        self.gleamingInfo = nil
        local v = listView(self)
        list = PhoneView.screen(v, kit)
        self.gleamingPhoneView = v
      end
      Apps.bar(list, "phone", nil, width)
      kit.Draw.list(list, {
        text = ctx.text,
        sprite = function(d) ctx.sprite(d, self) end,
        pic = function(d) ctx.pic(d, self, ctx.sprite) end,
      })
      Phone.drawn = (Phone.drawn or 0) + 1
    end)
    if not ok then
      fail(err)
      return drawPhone(self, ...)
    end
  end)
  return true
end

return Phone
