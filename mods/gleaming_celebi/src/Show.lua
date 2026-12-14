-- Celebi's descent on the screen: Crystal's `special CelebiShrineEvent`
-- played in full (src/Descent.lua is the movement) before the battle.
--
--   Show.new(deps) -> show
--     deps.art()        the 4 drawings, { [0..3] = 256 colour indices 0..3,
--                       row by row, 0 clear }, or nil (no descent, Crystal's
--                       straight cut to the battle as gen1recomp has it)
--     deps.enabled()    CELEBI EVENT on
--     deps.colors(w)    the 4 colours for world w (PAL_OW_GREEN at its hour)
--   show:special(original) -> the wrapped special
--   show:tick()            one frame of the clock (60 a second)
--   show:draw(G, vp)       Celebi over the finished frame, in render.hud's
--                          viewport (the 160x144 game rect inside the window)
--
-- The special runs the engine's own first (the battle type), then parks the
-- script until the 320 frames are over: the shrine's script goes on to
-- `loadwildmon CELEBI, 30` and the battle only then.
local Descent = require((...):gsub("Show$", "Descent"))

local Show = {}
Show.__index = Show

function Show.new(deps)
  return setmetatable({
    deps = deps or {}, playing = nil, images = {},
    stats = { started = 0, finished = 0, drawn = 0 },
  }, Show)
end

function Show:active() return self.playing ~= nil end

function Show:special(original)
  local show = self
  return function(vm, ...)
    local r = original(vm, ...)
    local deps = show.deps
    if deps.enabled and not deps.enabled() then return r end
    local art = deps.art and deps.art()
    if not art then return r end
    local okS, Specials = pcall(require, "src.script.gen2.Specials")
    if not (okS and Specials.block) then return r end
    Specials.block(vm, function(done)
      show.playing = { t = 0, done = done, art = art }
      show.stats.started = show.stats.started + 1
    end)
    show.playing = nil
    show.stats.finished = show.stats.finished + 1
    return r
  end
end

function Show:tick()
  local p = self.playing
  if not p or p.t >= Descent.FRAMES then return end
  p.t = p.t + 1
  if p.t >= Descent.FRAMES and p.done then
    local done = p.done
    p.done = nil
    done()
  end
end

-- The drawing as a LOVE image in these colours, made once per colour set.
local function key(colors)
  local parts = {}
  for i = 1, 4 do
    local c = colors[i] or { 0, 0, 0 }
    parts[#parts + 1] = ("%d,%d,%d"):format(c[1] or 0, c[2] or 0, c[3] or 0)
  end
  return table.concat(parts, ";")
end

function Show:image(art, frame, colors)
  local k = key(colors) .. "#" .. frame
  local img = self.images[k]
  if img then return img end
  local L = rawget(_G, "love")
  if not (L and L.image and L.graphics) then return nil end
  local data = L.image.newImageData(Descent.SIZE, Descent.SIZE)
  local px = art[frame]
  for y = 0, Descent.SIZE - 1 do
    for x = 0, Descent.SIZE - 1 do
      local i = px[y * Descent.SIZE + x + 1] or 0
      if i > 0 then
        local c = colors[i + 1] or { 0, 0, 0 }
        data:setPixel(x, y, (c[1] or 0) / 255, (c[2] or 0) / 255, (c[3] or 0) / 255, 1)
      end
    end
  end
  img = L.graphics.newImage(data)
  img:setFilter("nearest", "nearest")
  self.images[k] = img
  return img
end

function Show:draw(G, vp, world)
  local p = self.playing
  if not (p and G and vp) then return false end
  local at = Descent.at(p.t)
  local colors = self.deps.colors and self.deps.colors(world) or {
    { 255, 255, 255 }, { 160, 224, 112 }, { 48, 136, 48 }, { 0, 0, 0 },
  }
  local img = self:image(p.art, at.frame, colors)
  if not img then return false end
  local s = vp.scale or 1
  local x0, y0 = vp.gameX or 0, vp.gameY or 0
  G.setScissor(0, 0, vp.width or (x0 * 2 + 160 * s), vp.height or (y0 * 2 + 144 * s))
  G.setColor(1, 1, 1, 1)
  local flip = at.face == "right"
  G.draw(img, x0 + (at.x + (flip and Descent.SIZE or 0)) * s, y0 + at.y * s, 0, flip and -s or s, s)
  G.setScissor()
  self.stats.drawn = self.stats.drawn + 1
  return true
end

return Show
