-- The naming screen and the mail's keyboard in Gleaming's look (docs/dev/
-- screens-rest-plan.md, PR 3): NAMING GLEAMING (the default) or CRYSTAL.
--
-- The engine's NamingScreen (the player, the rival, a nickname, a box) and
-- MailCompose (writing a letter) keep their input, cursor, boards and
-- callers.  This module notes what the caller said (the kind, its own
-- prompt, a box's name and colour) when one opens, and replaces the
-- drawing: drawPanel, and drawWidescreen with the paper colour around the
-- 160 px.  A screen that fails to draw goes back to Crystal's for the
-- session (`broken(why)`).
local MODULE = ...
local NamingView = require((MODULE:gsub("Naming$", "NamingView")))

local Naming = {}

-- How many naming and mail screens this mod has drawn (the driver's count:
-- a mod's love.graphics is its own copy).
Naming.drawn = 0

-- `engine`: NamingScreen, MailCompose, Mail (gen 2), Chrome, Strings.
function Naming.install(Patch, engine, kit, on, broken)
  NamingView.use(kit)
  local NamingScreen, MailCompose, Chrome = engine.NamingScreen, engine.MailCompose, engine.Chrome

  Patch.wrap(NamingScreen, "new", "gleaming_menus.naming", function(new, game, opts, ...)
    local screen = new(game, opts, ...)
    if type(screen) == "table" and type(opts) == "table" then
      screen.gleamingKind = type(opts.type) == "string" and opts.type or nil
      if type(opts.prompt) == "string" and engine.Strings then
        local ok, text = pcall(engine.Strings, opts.prompt)
        screen.gleamingLabel = ok and type(text) == "string" and NamingView.plain(text) or nil
      end
      screen.gleamingBoxName = type(opts.boxName) == "string" and opts.boxName or nil
      screen.gleamingColour = type(opts.boxColour) == "table" and opts.boxColour or nil
    end
    return screen
  end)

  local function paper()
    local c = kit.Palette.COL.panel
    return c[1] / 255, c[2] / 255, c[3] / 255
  end

  local function guarded(draw)
    return function(original, self, ...)
      if not on() then return original(self, ...) end
      local ok, err = pcall(draw, self)
      if not ok then
        broken(err)
        return original(self, ...)
      end
      Naming.drawn = Naming.drawn + 1
    end
  end

  local function drawName(self) NamingView.draw(self) end
  local function drawMail(self)
    NamingView.drawMail(self, engine.Mail.characters, engine.Mail.MAIL_MSG_LENGTH)
  end

  for _, pair in ipairs({ { NamingScreen, drawName }, { MailCompose, drawMail } }) do
    local Class, draw = pair[1], pair[2]
    Patch.wrap(Class, "drawPanel", "gleaming_menus.naming", guarded(draw))
    Patch.wrap(Class, "drawWidescreen", "gleaming_menus.naming", function(original, self, winW, winH, ...)
      if not on() then return original(self, winW, winH, ...) end
      local r, g, b = paper()
      Chrome.withPanel(winW, winH, r, g, b, function() self:drawPanel() end)
    end)
  end
end

return Naming
