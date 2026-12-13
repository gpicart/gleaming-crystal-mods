-- The trainer card screen (docs/dev/card-plan.md, gleaming_card): the
-- screen START opens ("Gen2TrainerCard") while TRAINER CARD is GLEAMING.
--
-- It is the engine's TrainerCard (src/ui/gen2/TrainerCard.lua) with its own
-- input and drawing: the constructor (the save, the player's picture and
-- its palettes, closing) and the wide screen's letterbox are the engine's.
-- The model is src/Card.lua, the draw list src/CardView.lua.
--
--   left/right  the picked button (over the buttons shown)
--   A           opens the picked button's card
--   B, START    closes the card
--
-- Until the Badges card is drawn (the plan's PR 2), A on Badges shows
-- Crystal's own badge pages (left and right turn to Kanto's once there is
-- one, as in Crystal); B goes back to the licence.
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

-- A new screen.  `deps` = { TrainerCard, Chrome, GbcPalette, Sound, kit,
-- completion = function() or nil, onBroken(why) }; opts are the engine's
-- (onClose, save...).
function Screen.new(deps, game, opts)
  local self = deps.TrainerCard.new(game, opts)
  setmetatable(self, Screen.class(deps))
  self.screenId = Screen.ID
  self.pick = "badges"
  self.crystalPage = nil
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
    local view = Card.view(self.save, { name = self.defaultName, frames = self.frames,
      completion = deps.completion })
    view.pick = self.pick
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
      self.crystalPage = 2
      self:sfx("Sfx_ReadText2")
    end
  end

  function C:update(_dt)
    self.frames = self.frames + 1
    local input = self.game and self.game.input
    if not input then return end
    if self.crystalPage then
      if input:wasPressed("b") or input:wasPressed("a") then
        self.crystalPage = nil
      elseif input:wasPressed("start") then
        self:close()
      elseif input:wasPressed("right") or input:wasPressed("left") then
        if self:pages() == 3 then self.crystalPage = self.crystalPage == 2 and 3 or 2 end
      end
      return
    end
    if input:wasPressed("b") or input:wasPressed("start") then return self:close() end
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
      text = function(d) self:drawCardText(d) end,
    })
    if shader then G.setShader(shader) end
    G.setColor(1, 1, 1, 1)
    if not ok then error(why, 0) end
    Screen.drawn = Screen.drawn + 1
    Screen.last = { view = view, list = list }
  end

  function C:drawPanel()
    if self.crystalPage or Screen.broken then
      self.page = self.crystalPage or 1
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
    if self.crystalPage or Screen.broken then return TrainerCard.drawWidescreen(self, winW, winH) end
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
    if Screen.broken and not self.crystalPage then return TrainerCard.update(self, dt) end
    return update(self, dt)
  end

  return C
end

return Screen
