-- The trainer card screen (docs/dev/card-plan.md, gleaming_card): the
-- screen START opens ("Gen2TrainerCard") while TRAINER CARD is GLEAMING.
--
-- It is the engine's TrainerCard (src/ui/gen2/TrainerCard.lua) with its own
-- input and drawing: the constructor (the save, the player's picture and
-- its palettes, closing) and the wide screen's letterbox are the engine's.
-- The model is src/Card.lua, the draw list src/CardView.lua.
--
--   the licence  left/right pick a button (over the buttons shown), A opens
--                its card, B or START closes the card
--   Badges       the arrows move the cursor over the badges, B goes back
--                to the licence, START closes the card
--   Records,     up and down page or scroll when there is more, B goes back,
--   Stats        START closes the card
--
-- Johto's badges are Crystal's own drawings (the engine's badge sheet) in
-- each badge's own colours, Kanto's are drawn rows (src/Badges.lua).  The
-- footer's face is Crystal's small face for Johto and the head cut out of
-- the leader's battle picture for Kanto, in the class's colours.
--
-- A drawing that fails gives Crystal's card for the rest of the session
-- (deps.onBroken), as the START phone does.
local base = (...):gsub("Screen$", "")
local Card = require(base .. "Card")
local CardView = require(base .. "CardView")

local Screen = {}
Screen.ID = "GleamingCard"

-- How many times the card was drawn, and the last view and list (the
-- driver's: a mod's love.graphics is its own copy).
Screen.drawn = 0
Screen.last = nil

-- A new screen.  `deps` = { TrainerCard, Chrome, GbcPalette, Sound, Assets,
-- BattleState, Badges, kit, records = function() -> Gleaming Records'
-- exports or nil, debug = src/Debug.lua or nil, onBroken(why) }; opts are the engine's
-- (onClose, save...).
function Screen.new(deps, game, opts)
  local self = deps.TrainerCard.new(game, opts)
  setmetatable(self, Screen.class(deps))
  self.screenId = Screen.ID
  self.pick = "badges"
  self.screen = "hub"
  self.cursor = { row = 1, col = 1 }
  return self
end

local classes = setmetatable({}, { __mode = "k" })

function Screen.class(deps)
  if classes[deps] then return classes[deps] end
  local TrainerCard = deps.TrainerCard
  local C = setmetatable({}, { __index = TrainerCard })
  C.__index = C
  classes[deps] = C

  function C:view()
    local debug = deps.debug
    local records = deps.records and deps.records()
    if debug and debug.state.sample then records = debug.records() end
    local view = Card.view(self.save, { name = self.defaultName, frames = self.frames, records = records,
      bp = deps.bp and deps.bp() or nil, seed = deps.seed and deps.seed() or nil })
    if debug then debug.apply(view) end
    view.pick = self.pick
    view.screen = self.screen
    view.cursor = self.cursor
    view.scroll = self.scroll
    return view
  end

  -- A sound by its ROM name ("Sfx_ReadText2"), as the engine's menus play
  -- them; none when the ROM's sounds are not there.
  function C:sfx(name)
    local data = self.game and self.game.data
    local sfx = data and data.audio and data.audio.sfx
    local Sound = deps.Sound
    if not (Sound and sfx) then return end
    pcall(function()
      if sfx[Sound.resolve(data, name)] then Sound.play(data, name) end
    end)
  end

  function C:close()
    if self.onClose then self.onClose() end
  end

  function C:open(key)
    if key == "badges" then
      self.screen = "badges"
      self.cursor = { row = 1, col = 1 }
      self:sfx("Sfx_ReadText2")
    elseif key == "records" or key == "stats" then
      self.screen = key
      self.scroll = 0
      self:sfx("Sfx_ReadText2")
    end
  end

  local DIRS = { "left", "right", "up", "down" }

  -- Records and Stats: up and down page or scroll.
  function C:updateList(input)
    local step = input:wasPressed("down") and 1 or (input:wasPressed("up") and -1 or 0)
    if step == 0 then return end
    local max = CardView.maxScroll(self:view(), self.screen)
    local to = math.max(0, math.min(max, (self.scroll or 0) + step))
    if to ~= self.scroll then
      self.scroll = to
      self:sfx("Sfx_ReadText2")
    end
  end

  -- Badges: the arrows move the cursor.
  function C:updateBadges(input)
    for _, dir in ipairs(DIRS) do
      if input:wasPressed(dir) then
        local moved = CardView.move(self.cursor, CardView.counts(self:view()), dir)
        if moved.row ~= self.cursor.row or moved.col ~= self.cursor.col then
          self.cursor = moved
          self:sfx("Sfx_ReadText2")
        end
        return
      end
    end
  end

  -- The licence: left and right pick a button, A opens it.
  function C:updateHub(input)
    if input:wasPressed("right") or input:wasPressed("left") then
      local key = CardView.step(self:view(), self.pick, input:wasPressed("right") and 1 or -1)
      if key and key ~= self.pick then
        self.pick = key
        self:sfx("Sfx_ReadText2")
      end
    elseif input:wasPressed("a") then
      self:open(self.pick)
    end
  end

  function C:update(_dt)
    self.frames = self.frames + 1
    local input = self.game and self.game.input
    if not input then return end
    if input:wasPressed("start") then return self:close() end
    if input:wasPressed("b") then
      if self.screen == "hub" then return self:close() end
      self.screen = "hub"
      return self:sfx("Sfx_ReadText2")
    end
    if self.screen == "badges" then return self:updateBadges(input) end
    if self.screen == "records" or self.screen == "stats" then return self:updateList(input) end
    return self:updateHub(input)
  end

  -- The player's picture: the engine's sheet in the player's palette, on
  -- the card's paper.
  function C:drawPicture(x, y)
    local G = love.graphics
    local sheet = self.card
    if not (sheet and sheet.available and sheet:available()) then return end
    local pal = self:colorsAt(14, 1)
    local wide = self.gfx.portraitWide
    local high = math.floor(self.gfx.portraitTiles / wide)
    local function body()
      for row = 0, high - 1 do
        for col = 0, wide - 1 do
          local q = sheet:quad(row * wide + col)
          if q then G.draw(sheet:image(), q, x + col * 8, y + row * 8) end
        end
      end
    end
    G.setColor(1, 1, 1, 1)
    if pal and deps.GbcPalette.available() then
      deps.GbcPalette.with({ CardView.COL.paper, pal[2], pal[3], pal[4] }, body)
    else
      body()
    end
  end

  -- Draws `body` in `pal` (four colours) when the palette shader is there.
  local function through(pal, body)
    love.graphics.setColor(1, 1, 1, 1)
    if pal and deps.GbcPalette.available() then deps.GbcPalette.with(pal, body) else body() end
  end

  -- A Johto badge: the first frame of its OAM entry, 2x2 tiles of the
  -- engine's badge sheet, in the badge's own colours.
  function C:drawJohtoBadge(slot, x, y)
    local G = love.graphics
    local obj = self.gfx.badgeOam and self.gfx.badgeOam[slot.oam]
    if not (obj and self.badges and self.badges:available()) then return end
    local first = (obj.frames[1] or 0) % 0x80
    local c = slot.colours or {}
    through({ CardView.COL.paper, c[1], c[2], deps.Badges.OUTLINE }, function()
      for i, cell in ipairs({ { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } }) do
        local q = self.badges:quad(first + i - 1)
        if q then G.draw(self.badges:image(), q, x + cell[1] * 8, y + cell[2] * 8) end
      end
    end)
  end

  -- The trainer class's two colours between the panel and black.
  function C:classPalette(class, paper)
    local pals = self.palettes
    local colours = pals and pals.trainers and pals.trainers[class]
    if not (colours and colours[1] and colours[2]) then return nil end
    return { paper, colours[1], colours[2], { 0, 0, 0 } }
  end

  -- The leader's face, 24x24: Crystal's small face (Johto: the 3x3 head of
  -- the ten tiles a face on the leaders' sheet), or the head cut out of the
  -- battle picture (Kanto).
  function C:drawFace(slot, x, y)
    local G = love.graphics
    local pal = self:classPalette(slot.class, CardView.COL.panel)
    if slot.face then
      if not (self.leaders and self.leaders:available()) then return end
      local first = (slot.face - 1) * 10
      through(pal, function()
        for t = 1, 9 do
          local q = self.leaders:quad(first + t)
          if q then
            G.draw(self.leaders:image(), q, x + ((t - 1) % 3) * 8, y + math.floor((t - 1) / 3) * 8)
          end
        end
      end)
      return
    end
    self.faces = self.faces or {}
    local face = self.faces[slot.class]
    if face == nil then
      face = false
      local data = self.game and self.game.data
      local ok, path = pcall(deps.BattleState.trainerArt, data, slot.class)
      if ok and path then
        local okImage, image = pcall(deps.Assets.image, path)
        if okImage and image then
          local head = slot.head or { 16, 2 }
          face = { image = image, quad = G.newQuad(head[1], head[2], 24, 24, image:getDimensions()) }
        end
      end
      self.faces[slot.class] = face
    end
    if face then through(pal, function() G.draw(face.image, face.quad, x, y) end) end
  end

  -- Text in the game's 8x8 font at a pixel place, `ink` on `paper`.
  function C.drawCardText(_, d)
    local G = love.graphics
    G.setColor(1, 1, 1, 1)
    G.push()
    G.translate(d.x, d.y)
    deps.Chrome.printThrough(d.text, 0, 0, { d.paper, d.paper, d.paper, d.ink }, false, true)
    G.pop()
  end

  function C:drawGleaming()
    local G = love.graphics
    local view = self:view()
    local list = CardView.layout(deps.kit, view)
    -- The kit's colours are plain RGB: no palette shader over them.
    local shader = G.getShader and G.getShader() or nil
    if shader then G.setShader() end
    local ok, why = pcall(deps.kit.Draw.list, list, {
      portrait = function(d) self:drawPicture(d.x, d.y) end,
      badge = function(d) self:drawJohtoBadge(d.slot, d.x, d.y) end,
      face = function(d) self:drawFace(d.slot, d.x, d.y) end,
      text = function(d) self:drawCardText(d) end,
    })
    if shader then G.setShader(shader) end
    G.setColor(1, 1, 1, 1)
    if not ok then error(why, 0) end
    Screen.drawn = Screen.drawn + 1
    Screen.last = { view = view, list = list }
  end

  function C:drawPanel()
    if Screen.broken then
      self.page = 1
      return TrainerCard.drawPanel(self)
    end
    local ok, why = pcall(self.drawGleaming, self)
    if not ok then
      Screen.broken = true
      if deps.onBroken then deps.onBroken(why) end
      self.page = 1
      return TrainerCard.drawPanel(self)
    end
  end

  -- The wide screen: the engine's, with the card's dark ground around it
  -- (on the player's UI LETTERBOX AUTO; the other settings are theirs).
  function C:drawWidescreen(winW, winH)
    if Screen.broken then return TrainerCard.drawWidescreen(self, winW, winH) end
    local G = love.graphics
    local Chrome = deps.Chrome
    local night = CardView.COL.night
    Chrome.letterbox(winW, winH, night[1] / 255, night[2] / 255, night[3] / 255)
    local scale = Chrome.fitScale(winW, winH)
    G.push()
    G.translate(Chrome.fitOrigin(winW, winH, scale))
    G.scale(scale, scale)
    self:drawPanel()
    G.pop()
  end

  -- Crystal's card after a failed drawing: the engine's input too.
  local update = C.update
  function C:update(dt)
    if Screen.broken then return TrainerCard.update(self, dt) end
    return update(self, dt)
  end

  return C
end

return Screen
