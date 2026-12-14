-- The Hall of Fame's wraps over the engine's HallOfFame screen (src/Hall.lua
-- says what they draw).  Needs LOVE and the engine.
local Stage = require((...):gsub("HallScreen$", "Stage"))
local Hall = require((...):gsub("HallScreen$", "Hall"))

local HallScreen = {}

-- deps: Patch, HallOfFame (the engine's screen), Core (src.core.gen2
-- .HallOfFame), Save (src.core.gen2.Save), Palettes, Assets, GbcPalette, kit, paint,
-- on(), captions = { get(winCount), set(winCount, caption) }, now(), log.
function HallScreen.install(deps)
  local Patch, Screen, Core, kit, Paint = deps.Patch, deps.HallOfFame, deps.Core, deps.kit, deps.paint
  local broken = false
  local function on() return not broken and deps.on() end
  local function fail(what, err)
    broken = true
    if deps.log then
      deps.log("hall of fame: the %s failed, Crystal's screen for this session: %s", what, tostring(err))
    end
  end

  -- The caption, kept when the team is written into the roster (before
  -- the engine saves).
  Patch.wrap(Core, "buildParty", Hall.TAG, function(original, save, ...)
    local entry = original(save, ...)
    if type(entry) == "table" and deps.Save.summary then
      pcall(function() deps.captions.set(entry.winCount, Hall.caption(deps.Save.summary(save), deps.now())) end)
    end
    return entry
  end)

  -- The viewer: each team opens on its photo.
  Patch.wrap(Screen, "enterView", Hall.TAG, function(original, self, ...)
    if not on() or self.gleamingMonNext or (self.index or 1) ~= 1 then
      self.gleamingMonNext = nil
      return original(self, ...)
    end
    local entry = Core.team(self.save, self.team)
    if not (entry and entry.mons and entry.mons[1]) then return original(self, ...) end
    self.entry, self.phase, self.gleamingClosing, self.picAnim = entry, "gleamingPhoto", false, nil
    self.scx, self.scy = 0, 0
  end)

  Patch.wrap(Screen, "viewInput", Hall.TAG, function(original, self, input, ...)
    if not on() and self.phase ~= "gleamingPhoto" then return original(self, input, ...) end
    local step = Hall.viewStep(self.phase, self.gleamingClosing, self.index or 1, self.entry, input, self.team,
      Core.teamCount and Core.teamCount(self.save) or nil)
    if step == "out" then return self:finish() end
    if step == "prev" then
      self.team, self.index = math.max(1, (self.team or 1) - 1), 1
      return self:enterView()
    end
    if step == "team" then
      self.team, self.index = (self.team or 1) + 1, 1
      return self:enterView()
    end
    if step == "first" then
      self.gleamingMonNext, self.index = true, 1
      return self:enterView()
    end
    if step == "photo" then
      self.phase, self.gleamingClosing, self.picAnim = "gleamingPhoto", true, nil
      return
    end
    if step == "stay" then return end
    return original(self, input, ...)
  end)

  -- The induction's photo stays up until A or B.
  Patch.wrap(Screen, "step", Hall.TAG, function(original, self, ...)
    if on() and self.phase == "player" and not self.done and (self.timer or 0) <= 1 then
      self.timer = 0
      local input = self.game and self.game.input
      if input and (input:wasPressed("a") or input:wasPressed("b")) then self:finish() end
      return self.done
    end
    return original(self, ...)
  end)

  -- ---------------------------------------------------------- drawing

  local cutouts = {}
  local function cutout(path)
    if not path then return nil end
    local image = cutouts[path]
    if image == nil then
      local ok, made = pcall(function()
        return love.graphics.newImage(Hall.clearEdges(deps.Assets.imageData(path)))
      end)
      image = ok and made or false
      cutouts[path] = image
    end
    return image or nil
  end

  -- The player's colours (Crystal's player class), or nil.
  local function playerColours(self)
    local female = self.save and self.save.player and self.save.player.gender == "female"
    local ok, c = pcall(deps.Palettes.trainerColors, self.palettes, female and "CARRIE" or "CAL")
    return ok and c or nil
  end

  local function portraitSize(self)
    local wide = self.portraitWide or 5
    return wide, math.floor((self.portraitTiles or 35) / wide)
  end

  -- The trainer card's portrait (5x7 tiles) with its top left at (x, y),
  -- cut out like the pictures, in the player's colours.
  local function drawPortraitAt(self, x, y)
    local sheet = self.portrait
    if not (sheet and sheet:available()) then return end
    local image = cutout(sheet.path) or sheet:image()
    local wide, high = portraitSize(self)
    local G = love.graphics
    local function body()
      for row = 0, high - 1 do
        for col = 0, wide - 1 do
          local q = sheet:quad(row * wide + col)
          if q then G.draw(image, q, x + col * 8, y + row * 8) end
        end
      end
    end
    G.setColor(1, 1, 1, 1)
    local colours = playerColours(self)
    if colours and deps.GbcPalette.available() then deps.GbcPalette.with(colours, body) else body() end
  end

  -- The same through the engine's scroll, where its drawPortrait puts it
  -- (tile 12, 5, padded into the 7x7 box).
  local function drawPortraitScrolled(self)
    local wide, high = portraitSize(self)
    local bx, by = (12 + math.floor((7 - wide) / 2)) * 8, (5 + 7 - high) * 8
    local x = (bx - (self.scx or 0)) % 256
    local y = (by - (self.scy or 0)) % 256
    for _, px in ipairs({ x, x - 256 }) do
      for _, py in ipairs({ y, y - 256 }) do drawPortraitAt(self, px, py) end
    end
  end

  local function drawPlayer(self, x, y)
    local cut = cutout(self.trainerPicPath)
    if cut then return Paint.pic(cut, false, playerColours(self), x, y, true) end
    -- No front picture in the cache (Gold and Silver): the trainer card's
    -- portrait, standing on the box's floor.
    local wide, high = portraitSize(self)
    drawPortraitAt(self, x + math.floor((56 - wide * 8) / 2), y + 56 - high * 8)
  end

  local function drawPhoto(self)
    local mons = (self.entry or {}).mons or {}
    local I = Hall.INSIDE
    Stage.clipped(I[1], I[2], I[3], I[4], function()
      for _, place in ipairs(Hall.places(#mons)) do
        if place.player then
          drawPlayer(self, place.x, place.y)
        else
          local mon = mons[place.mon]
          local image, trueColor = self:monPic(mon, false)
          Paint.pic(image, trueColor, self:monColors(mon), place.x, place.y, true)
        end
      end
    end)
  end

  -- The engine's scrolled picture for this phase, moved onto the stage and
  -- cut to it.  The sideways slides stay; the vertical one (hSCY $d0, the
  -- picture coming in at the screen's foot) is left out.
  local function drawSlide(self, shift, body)
    local scy = self.scy
    self.scy = 0
    local S = Hall.STAGE
    local ok, err = pcall(Stage.clipped, S[1], S[2], S[3], S[4], function()
      love.graphics.translate(shift[1], shift[2])
      body()
    end)
    self.scy = scy
    if not ok then error(err, 0) end
  end

  local function drawMon(self, back)
    local mon = self:currentMon()
    if back then
      local image, trueColor = self:monPic(mon, true)
      return self:drawScrolled(image, 6, 6, self:monColors(mon), nil, nil, trueColor)
    end
    local sheet, quad, size = self:picAnimFrame()
    if sheet then
      return self:drawScrolled(sheet, 6, 5, self:monColors(mon), quad, size, self.picAnim.trueColor)
    end
    local image, trueColor = self:monPic(mon, false)
    self:drawScrolled(image, 6, 5, self:monColors(mon), nil, nil, trueColor)
  end

  local function caption(self)
    local entry = self.entry or {}
    local kept = deps.captions.get(entry.winCount)
    if kept then return kept end
    return { name = self.save and self.save.player and self.save.player.name }
  end

  local function draw(self)
    local phase = self.phase
    if phase == "player" or phase == "gleamingPhoto" then
      local entry = self.entry or {}
      local cap = caption(self)
      Hall.last.photo = cap
      Stage.draw(kit, Hall.photo(kit, entry.winCount, cap), { photo = function() drawPhoto(self) end,
        text = Paint.text })
      Hall.drawn.photo = Hall.drawn.photo + 1
      return
    end
    local note = nil
    if phase == "backpic" or phase == "frontpic" or phase == "display" then
      note = Hall.countNote(self.index, self.entry)
    end
    Stage.draw(kit, Hall.stage(kit, note))
    if phase == "backpic" then
      drawSlide(self, Hall.SHIFT.back, function() drawMon(self, true) end)
    elseif phase == "frontpic" or phase == "display" then
      drawSlide(self, Hall.SHIFT.front, function() drawMon(self, false) end)
    elseif phase == "playerBack" then
      drawSlide(self, Hall.SHIFT.back, function()
        self:drawScrolled(cutout(self.playerBackPath) or self:image(self.playerBackPath), 6, 6, nil)
      end)
    elseif phase == "playerFront" then
      drawSlide(self, Hall.SHIFT.player, function()
        local cut = cutout(self.trainerPicPath)
        if not cut then return drawPortraitScrolled(self) end
        self:drawScrolled(cut, 12, 5, playerColours(self))
      end)
    end
    Hall.drawn.stage = Hall.drawn.stage + 1
    if phase == "display" then
      local mon = self:currentMon()
      local view = Hall.view(mon, mon and self:speciesDef(mon.species))
      Hall.last.card = view
      Stage.draw(kit, Hall.card(kit, view), { text = Paint.text })
      Hall.drawn.card = Hall.drawn.card + 1
    end
  end

  Patch.wrap(Screen, "drawPanel", Hall.TAG, function(original, self, ...)
    if not on() then
      if self.phase == "gleamingPhoto" then self.phase = "display" end
      return original(self, ...)
    end
    local G = love.graphics
    G.push("all")
    G.setColor(1, 1, 1, 1)
    G.rectangle("fill", 0, 0, Stage.W, Stage.H)
    local ok, err = pcall(draw, self)
    G.pop()
    G.setColor(1, 1, 1, 1)
    if ok then return end
    fail("screen", err)
    if self.phase == "gleamingPhoto" then self.phase = "display" end
    return original(self, ...)
  end)
end

return HallScreen
