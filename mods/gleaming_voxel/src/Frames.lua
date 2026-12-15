-- Black/White battle sprites in 3D: sharp, and at their true size.
--
-- With the voxel mod's BTL SPRITES at BLACK/WHITE, it draws each side on a
-- 160x144 canvas, the Game Boy's screen, and fits the frame in the
-- 56-pixel box of a Game Boy picture (BattleSprites.withFrame: scale
-- min(1, 56 / w, 56 / h)), nearest filtered.  Two things come of that:
--
--   * Sharp.  A frame bigger than the box loses pixels before the card is
--     stood up and enlarged: Pokemon come out blocky, with broken lines.
--     For such a frame the side is drawn on a canvas as many times bigger
--     as the frame is bigger than the box, with the Game Boy coordinates
--     scaled to it: every pixel of the frame is one pixel of the canvas.
--     The card's size comes from the Game Boy frame (BattleScene's
--     monMatrix), not from the canvas, so the Pokemon stands where it did.
--   * True size.  A Black/White frame is as wide as its whole animation
--     sweeps: Lugia's is 153x92 (the wings), so the fit by the longer side
--     kept 37 % of it and it stood tiny beside a Vaporeon (50x58, 97 %).
--     The battle camera is solved for pictures 56 pixels tall, so a frame
--     is fitted by its height alone, TRUE_HEIGHT, and is as wide as it is.
--     A frame that wide does not fit around the foe's anchor (36 pixels
--     from the right edge of the screen), so the side is drawn moved on its
--     canvas until its feet are at TRUE_ANCHOR, and the card is told the
--     new anchor: it stands on the same cell.
--
-- From Gleaming Crystal's compat/VoxelBattle.lua (installSharpFrames,
-- installTrueSize).  Native pictures (the Game Boy's own) are not touched.
local Frames = {}

Frames.PIC_BOX = 56
Frames.GB_W, Frames.GB_H = 160, 144
-- Off only for the driver's "before" shots.
Frames.SHARP = true
Frames.TRUE_SIZE = true
-- The tallest a Black/White frame stands, in Game Boy pixels; nil draws
-- every frame at its own size (Lugia 92 tall: its wings leave the screen).
Frames.TRUE_HEIGHT = 56
-- Where a frame's feet go on the side's 160x144 canvas: 80 to either side
-- and 112 above, room for the widest (Lugia, 153) and the tallest
-- (Moltres, 104) frames at their own size.
Frames.TRUE_ANCHOR = { 80, 112 }
-- The mod's anchors (GoldBattle.sideTexture): the column the picture is
-- centred on and the row its feet are on.
Frames.ANCHORS = { enemy = { 124, 56 }, player = { 40, 96 } }
-- side -> { ax, ay } for the side drawn last this frame, or nil.
Frames.trueAnchor = {}
-- side -> "WxH" of the canvas it was last drawn on, nil on the mod's own.
Frames.sharpLast = {}

-- The scale a `fw` x `fh` frame is drawn at.
function Frames.frameScale(fw, fh)
  if Frames.TRUE_SIZE then
    if Frames.TRUE_HEIGHT then return math.min(1, Frames.TRUE_HEIGHT / fh) end
    return 1
  end
  return math.min(1, Frames.PIC_BOX / fw, Frames.PIC_BOX / fh)
end

-- The canvas for a `fw` x `fh` frame and the scale from Game Boy pixels to
-- it, or nil when the frame is drawn at its size or smaller (the mod's own
-- canvas is right).
function Frames.sharpSize(fw, fh)
  if type(fw) ~= "number" or type(fh) ~= "number" or fw < 1 or fh < 1 then return nil end
  local k = Frames.frameScale(fw, fh)
  if k >= 1 then return nil end
  local cw = math.ceil(Frames.GB_W / k - 1e-6)
  local ch = math.ceil(Frames.GB_H / k - 1e-6)
  return cw, ch, cw / Frames.GB_W, ch / Frames.GB_H
end

-- How far `side` is moved on its canvas, in Game Boy pixels: its anchor
-- onto TRUE_ANCHOR.
function Frames.trueShift(side)
  local from = Frames.ANCHORS[side]
  if not from then return 0, 0 end
  return Frames.TRUE_ANCHOR[1] - from[1], Frames.TRUE_ANCHOR[2] - from[2]
end

-- Runs `draw` (the mod's capture of one side) on `canvas` instead of the
-- mod's 160x144 one: the first such canvas it binds is swapped for
-- `canvas` (kept when `canvas` is nil), and the origin it then resets to is
-- scaled by sx, sy and moved by dx, dy Game Boy pixels.  Gives back
-- `canvas` when the swap happened, the mod's own result otherwise.
function Frames.drawOn(G, canvas, sx, sy, draw, dx, dy)
  local setCanvas, origin = G.setCanvas, G.origin
  local bound = false
  local function restore() G.setCanvas, G.origin = setCanvas, origin end
  G.setCanvas = function(c, ...)
    if not bound and (type(c) == "userdata" or type(c) == "table") and c.getWidth
        and c:getWidth() == Frames.GB_W and c:getHeight() == Frames.GB_H then
      bound = true
      if canvas then return setCanvas(canvas) end
    end
    return setCanvas(c, ...)
  end
  G.origin = function(...)
    origin(...)
    if bound then
      restore()
      if sx ~= 1 or sy ~= 1 then G.scale(sx, sy) end
      if (dx or 0) ~= 0 or (dy or 0) ~= 0 then G.translate(dx or 0, dy or 0) end
    end
  end
  local ok, result = pcall(draw)
  restore()
  if not ok then error(result, 0) end
  if bound and canvas then return canvas end
  return result
end

-- The sharp canvas of `side`, cw x ch, kept per battle state in `canvases`
-- and made again when the size changes; nil when LOVE cannot make it.
function Frames.canvasFor(G, canvases, state, side, cw, ch)
  local own = canvases[state] or {}
  canvases[state] = own
  local canvas = own[side]
  if canvas and canvas:getWidth() == cw and canvas:getHeight() == ch then return canvas end
  if canvas then canvas:release() end
  local made, c = pcall(G.newCanvas, cw, ch, { dpiscale = 1 })
  if made and c then
    c:setFilter("nearest", "nearest")
    own[side] = c
    return c
  end
  own[side] = nil
  return nil
end

-- `V` is the voxel mod's library.  Wraps BattleSprites.frame (to see the
-- frame the mod picked) and BattleSprites.withFrame.  Returns true when
-- installed.
function Frames.installSprites(V, Patch)
  local ok, Sprites = pcall(V.require, "BattleSprites")
  if not (ok and type(Sprites) == "table" and type(Sprites.frame) == "function"
      and type(Sprites.withFrame) == "function") then return false end
  local last
  if not Patch.wrap(Sprites, "frame", "gleaming_voxel.frames", function(frame, ...)
    local f = frame(...)
    last = f
    return f
  end) then return false end
  local canvases = setmetatable({}, { __mode = "k" })
  return Patch.wrap(Sprites, "withFrame", "gleaming_voxel.frames", function(withFrame, state, side, draw)
    last = nil
    Frames.trueAnchor[side] = nil
    return withFrame(state, side, function()
      local f = last
      last = nil
      Frames.sharpLast[side] = nil
      local G = love and love.graphics
      if type(f) ~= "table" or not G then return draw() end
      -- The mod has just put its own fit-the-box scale on the frame's mon.
      local k = Frames.frameScale(f.width, f.height)
      local modScale = state.picScale
      local mon = state.activeMon and state:activeMon(side)
      if Frames.TRUE_SIZE and type(modScale) == "function" and mon then
        state.picScale = function(self, path, m, back)
          if m == mon then return k end
          return modScale(self, path, m, back)
        end
      end
      local dx, dy = 0, 0
      if Frames.TRUE_SIZE then dx, dy = Frames.trueShift(side) end
      local cw, ch, sx, sy
      if Frames.SHARP and G.newCanvas then cw, ch, sx, sy = Frames.sharpSize(f.width, f.height) end
      local canvas = cw and Frames.canvasFor(G, canvases, state, side, cw, ch)
      if not canvas then sx, sy = 1, 1 end
      local okDraw, out
      if canvas or dx ~= 0 or dy ~= 0 then
        okDraw, out = pcall(Frames.drawOn, G, canvas, sx, sy, draw, dx, dy)
      else
        okDraw, out = pcall(draw)
      end
      state.picScale = modScale
      if not okDraw then error(out, 0) end
      if canvas and out == canvas then Frames.sharpLast[side] = cw .. "x" .. ch end
      if dx ~= 0 or dy ~= 0 then
        local a = Frames.ANCHORS[side]
        Frames.trueAnchor[side] = { a[1] + dx, a[2] + dy }
      end
      return out
    end)
  end)
end

-- The card a side stands on follows the anchor its texture reports
-- (BattleScene's monMatrix): a side drawn moved reports where its feet went.
function Frames.installCards(V, Patch)
  local ok, Scene = pcall(V.require, "BattleScene")
  if not (ok and type(Scene) == "table" and type(Scene.render) == "function") then return false end
  return Patch.wrap(Scene, "render", "gleaming_voxel.frames", function(render, state, arena, textures, ...)
    if type(textures) == "table" then
      for side, at in pairs(Frames.trueAnchor) do
        local tex = textures[side]
        if type(tex) == "table" and tex.canvas and not tex.trainer then
          tex.ax, tex.ay = at[1], at[2]
        end
      end
    end
    return render(state, arena, textures, ...)
  end)
end

function Frames.install(V, Patch)
  if not Frames.installSprites(V, Patch) then return false end
  -- Without the cards following, a side moved on its canvas would stand
  -- off its cell: the frames stay sharp at the mod's size.
  if not Frames.installCards(V, Patch) then Frames.TRUE_SIZE = false end
  return true
end

return Frames
