-- The mail (docs/dev/screens-rest-plan.md, PR 4).
--
-- The engine's screens keep their logic; with MAIL GLEAMING:
--
--   MailRead.new        remembers the holder when the letter is read from
--                       the party (the MailMenu under it)
--   MailRead.drawPanel  the letter as src/MailView.lua's sheet
--   MailRead.drawWidescreen
--                       the sides of a wide window in the stationery's colour
--   MailboxMenu.clampIndex
--                       five cards in view, the engine's four rows otherwise
--   MailboxMenu.drawList
--                       the cards over the whole screen; the engine's
--                       submenu, lines and yes / no stay drawn over them
--
-- MAIL CRYSTAL gives Crystal's screens back at once.  A draw error is logged
-- once and the mail is Crystal's for the session.
local MODULE = ...
local MailView = require((MODULE:gsub("Mail$", "MailView")))

local Mail = {}

-- How many letters and mailboxes have been drawn (the driver's count).
Mail.drawn = { letters = 0, boxes = 0 }

-- engine: { MailRead, MailboxMenu, MailMenu, Mail (src.core.gen2.Mail),
-- Chrome }.  ctx: { mini(mon, x, y, game), monName(mon, game) }.  on():
-- MAIL GLEAMING and not broken.  kit: gleaming_ui's exports (Menus.label
-- for the names).
function Mail.install(Patch, engine, on, broken, ctx, kit)
  MailView.use(kit)
  local TAG = "gleaming_menus.mail"
  local MailRead, MailboxMenu, MailMenu = engine.MailRead, engine.MailboxMenu, engine.MailMenu
  local MailData, Chrome = engine.Mail, engine.Chrome
  ctx = ctx or {}

  local function drawCtx(game)
    return {
      items = game and game.data and game.data.items,
      mini = ctx.mini and function(mon, x, y) ctx.mini(mon, x, y, game) end,
      monName = ctx.monName and function(mon) return ctx.monName(mon, game) end,
    }
  end

  -- The letter.  Read from the party (MailMenu's READ), the holder is the
  -- Pokemon in the menu's slot.
  Patch.wrap(MailRead, "new", TAG, function(original, game, opts, ...)
    local self = original(game, opts, ...)
    local below = game and game.stack and game.stack.top and game.stack:top()
    if MailMenu and below and getmetatable(below) == MailMenu and below.mon then
      local ok, mon = pcall(below.mon, below)
      if ok then self.gleamingHolder = mon end
    end
    return self
  end)
  Patch.wrap(MailRead, "drawPanel", TAG, function(original, self, ...)
    if not on() then return original(self, ...) end
    local ok, why = pcall(function()
      local sheet = MailView.sheet(self.entry, { lines = MailData.lines,
        items = self.game and self.game.data and self.game.data.items, holder = self.gleamingHolder })
      MailView.drawSheet(sheet, drawCtx(self.game))
    end)
    if ok then
      Mail.drawn.letters = Mail.drawn.letters + 1
      return
    end
    love.graphics.setColor(1, 1, 1, 1)
    broken(why)
    return original(self, ...)
  end)
  Patch.wrap(MailRead, "drawWidescreen", TAG, function(original, self, winW, winH, ...)
    if not on() then return original(self, winW, winH, ...) end
    local c = MailView.paper(self.entry and self.entry.type)
    Chrome.withPanel(winW, winH, c[1] / 255, c[2] / 255, c[3] / 255, function() self:drawPanel() end)
  end)

  -- The mailbox: five cards over the whole screen.
  Patch.wrap(MailboxMenu, "clampIndex", TAG, function(original, self, ...)
    if not on() then return original(self, ...) end
    return MailView.clampIndex(self, self:count())
  end)
  local function drawCards(self)
    local box = self:box()
    if #box == 0 then return false end
    local ok, why = pcall(MailView.drawBox, self, box, drawCtx(self.game))
    if ok then
      Mail.drawn.boxes = Mail.drawn.boxes + 1
      return true
    end
    love.graphics.setColor(1, 1, 1, 1)
    broken(why)
    return false
  end
  Patch.wrap(MailboxMenu, "drawList", TAG, function(original, self, ...)
    if on() and drawCards(self) then return end
    return original(self, ...)
  end)
  -- The engine draws only its text box while a line or a question is up:
  -- the cards stay under it.
  Patch.wrap(MailboxMenu, "drawTextBox", TAG, function(original, self, ...)
    if on() then drawCards(self) end
    return original(self, ...)
  end)
end

return Mail
