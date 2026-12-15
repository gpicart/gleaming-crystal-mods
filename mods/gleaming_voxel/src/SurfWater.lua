-- Surf's water body in 3D battles.
--
-- Crystal's Surf draws only the crest of the wave: one row of sprites
-- (BATTLEANIMOAMSET_22) that rises over the screen and falls again, over a
-- background that wobbles.  On the Game Boy's white battle background that
-- line reads as a wave.  In a battle the voxel mod stages in 3D, the same
-- line floats over the grass like a blue thread, with no water under it.
-- Here a body of water is drawn under the crest, in 3D only: the 2D battle
-- keeps the game's picture.
--
-- How: the voxel mod draws the move's objects into its effects texture
-- (the Game Boy screen, 160 by 144) through BattleAnimView.drawObjects,
-- inside its GoldBattle.render.  While that render runs and a Surf object
-- (BATTLE_ANIM_FUNC_SURF) is alive, every pixel column under the crest is
-- filled from the crest's first drawn pixel down to the bottom of the
-- screen, in the crest's own light colour, BEFORE the sprites: the crest
-- is drawn over its water, and the water follows the crest up and down.
--
-- The mod draws that texture as a cut-out (its shader discards a texel
-- under half alpha and draws the rest opaque), so a translucent fill would
-- not show at all.  The water is a checkerboard of whole Game Boy pixels
-- instead, the Game Boy's own way of "half seen through": every other
-- pixel is water, the field and the Pokemon show between them.
-- From Gleaming Crystal's compat/VoxelSurfWater.lua.  Anything unexpected
-- leaves the picture as it was (one log line).
local bit = require("bit")
local SurfWater = {}

SurfWater.FUNC = "BATTLE_ANIM_FUNC_SURF"
-- The palette entry the water takes: the crest's light blue (colour 1 of
-- PAL_BTLCUSTOM_WATER, the second of its four).
SurfWater.COLOR = 2
SurfWater.SCREEN_W, SurfWater.SCREEN_H = 160, 144
local OAM_X_BIAS, OAM_Y_BIAS = 8, 16
local OAM_YFLIP, OAM_XFLIP = 0x40, 0x20

SurfWater.state = { inRender = false, frames = 0 }

-- Whether `runner` has a Surf object alive.
function SurfWater.active(runner)
  local objects = type(runner) == "table" and runner.objects
  local structs = type(objects) == "table" and objects.structs
  if type(structs) ~= "table" then return false end
  for _, st in ipairs(structs) do
    if st.index ~= 0 and st.func == SurfWater.FUNC then return true end
  end
  return false
end

-- Where the water starts in each screen column: [x] = first row, for x in
-- 0..159, from the sprites in `oam` (the runner's OAM, entries with x, y,
-- attr).  `profileOf(obj)` answers the sprite's tile as [0..7] = the first
-- and last drawn row of each tile column ({ first, last }, nil when the
-- column is empty), or nil to skip the sprite.  Love-free.
function SurfWater.columns(oam, profileOf)
  local tops = {}
  for _, obj in ipairs(oam or {}) do
    local profile = profileOf(obj)
    if profile then
      local attr = obj.attr or 0
      local xflip = bit.band(attr, OAM_XFLIP) ~= 0
      local yflip = bit.band(attr, OAM_YFLIP) ~= 0
      local left, top = obj.x - OAM_X_BIAS, obj.y - OAM_Y_BIAS
      for col = 0, 7 do
        local rows = profile[xflip and 7 - col or col]
        local x = left + col
        if rows and x >= 0 and x < SurfWater.SCREEN_W then
          local first = yflip and 7 - rows[2] or rows[1]
          local y = math.max(0, top + first)
          if y < SurfWater.SCREEN_H and (tops[x] == nil or y < tops[x]) then tops[x] = y end
        end
      end
    end
  end
  return tops
end

-- The crest spans the whole width (x -88 to +95 around the screen's middle),
-- so a column with no crest over it is one whose sprites rose above the
-- top of the screen: the wave has passed over it, it is water from row 0.
-- With no crest pixel on screen at all, the whole screen is water only
-- while the crest rests at the top (`atTop`: the Surf object's third
-- state, between rising and falling); otherwise nothing is drawn.
function SurfWater.complete(tops, atTop)
  if next(tops) == nil and not atTop then return tops end
  for x = 0, SurfWater.SCREEN_W - 1 do
    if tops[x] == nil then tops[x] = 0 end
  end
  return tops
end

-- Whether the Surf object rests at the top of the screen (its jumptable's
-- third state, DoNothing, until anim_incobj sends it down).
function SurfWater.atTop(runner)
  for _, st in ipairs(runner.objects.structs) do
    if st.index ~= 0 and st.func == SurfWater.FUNC then return st.jt == 2 end
  end
  return false
end

-- The runs of columns that share a first row, left to right:
-- { x, width, y } each, so the fill is a few rectangles and not 160.
function SurfWater.runs(tops)
  local runs, current = {}, nil
  for x = 0, SurfWater.SCREEN_W - 1 do
    local y = tops[x]
    if y and current and current[3] == y and current[1] + current[2] == x then
      current[2] = current[2] + 1
    elseif y then
      current = { x, 1, y }
      runs[#runs + 1] = current
    else
      current = nil
    end
  end
  return runs
end

-- Which loaded sheet a tile id falls in (the engine view's sheetForTile).
local function sheetForTile(runner, tile)
  local loaded = runner.loaded or {}
  for i = #loaded, 1, -1 do
    local entry = loaded[i]
    if tile >= entry.tile and tile < entry.tile + math.max(entry.tiles, 1) then
      return entry, tile - entry.tile
    end
  end
  return nil
end

-- A tile's drawn rows per column, read once from its sheet's pixels: a
-- pixel is drawn when it is not colour 0 (white in the cache's grey sheets).
local profiles = {}
local function profileFor(view, runner, obj, Assets)
  local entry, index = sheetForTile(runner, obj.tile or 0)
  if not entry or entry.battler then return nil end
  local sheet = (view.data and view.data.gfx or {})[entry.gfx]
  if not sheet or not sheet.image then return nil end
  local key = sheet.image .. "#" .. index
  local cached = profiles[key]
  if cached ~= nil then return cached or nil end
  local ok, data = pcall(Assets.imageData, sheet.image)
  if not ok or not data then
    profiles[key] = false
    return nil
  end
  local wide = sheet.wide or 8
  local tx, ty = (index % wide) * 8, math.floor(index / wide) * 8
  local w, h = data:getDimensions()
  local profile = {}
  if tx + 8 <= w and ty + 8 <= h then
    for col = 0, 7 do
      for row = 0, 7 do
        local r, g, b, a = data:getPixel(tx + col, ty + row)
        if a > 0 and (r < 1 or g < 1 or b < 1) then
          local rows = profile[col]
          if rows then rows[2] = row else profile[col] = { row, row } end
        end
      end
    end
  end
  profiles[key] = profile
  return profile
end

-- The 2 by 2 checkerboard, white where the water is drawn, repeating.
local checkerImage
local function checker()
  if checkerImage then return checkerImage end
  local data = love.image.newImageData(2, 2, "rgba8")
  data:setPixel(0, 0, 1, 1, 1, 1)
  data:setPixel(1, 1, 1, 1, 1, 1)
  checkerImage = love.graphics.newImage(data)
  checkerImage:setFilter("nearest", "nearest")
  checkerImage:setWrap("repeat", "repeat")
  return checkerImage
end

-- The water under the crest, in the effects texture's GB coordinates.
function SurfWater.draw(view, runner, battle, Assets)
  local oam = runner:oam() or {}
  local tops = SurfWater.columns(oam, function(obj)
    return profileFor(view, runner, obj, Assets)
  end)
  SurfWater.complete(tops, SurfWater.atTop(runner))
  local first = oam[1]
  local colors = first and view.objPalette and view:objPalette(first.palette, battle)
  -- With no crest sprite on screen, the colour the crest last had.
  local c = colors and colors[SurfWater.COLOR] or SurfWater.state.color
  if not c then return false end
  SurfWater.state.color = c
  local G = love.graphics
  local image = checker()
  local shader = G.getShader()
  local r, g, b, a = G.getColor()
  G.setShader()
  G.setColor((c[1] or 0) / 255, (c[2] or 0) / 255, (c[3] or 0) / 255, 1)
  -- The quad's viewport is in screen pixels over the repeating 2 by 2
  -- pattern, so every run lines up with the same checkerboard.
  local quad = SurfWater.quad
  for _, run in ipairs(SurfWater.runs(tops)) do
    local h = SurfWater.SCREEN_H - run[3]
    if quad then quad:setViewport(run[1], run[3], run[2], h, 2, 2)
    else
      quad = G.newQuad(run[1], run[3], run[2], h, 2, 2)
      SurfWater.quad = quad
    end
    G.draw(image, quad, run[1], run[3])
  end
  G.setColor(r, g, b, a)
  G.setShader(shader)
  return true
end

-- `V` is the voxel mod's library; `say(fmt, ...)` logs a line.  Returns
-- true when installed.
function SurfWater.install(V, Patch, say, BattleAnimView, Assets)
  local okB, GoldBattle = pcall(V.require, "GoldBattle")
  if not (okB and type(GoldBattle) == "table" and type(GoldBattle.render) == "function") then
    return false
  end
  BattleAnimView = BattleAnimView or require("src.ui.gen2.BattleAnimView")
  Assets = Assets or require("src.render.Assets")
  local state = SurfWater.state

  if not Patch.wrap(GoldBattle, "render", "gleaming_voxel.surf", function(render, ...)
    local before = state.inRender
    state.inRender = true
    local ok, a, b = pcall(render, ...)
    state.inRender = before
    if not ok then error(a, 0) end
    return a, b
  end) then return false end

  local said = false
  local function withWater(drawObjects, self, runner, battle, ...)
    if state.inRender and runner and SurfWater.active(runner) then
      local ok, drawn = pcall(SurfWater.draw, self, runner, battle, Assets)
      if ok and drawn then state.frames = state.frames + 1
      elseif not ok and not said and say then
        said = true
        say("Surf's water not drawn (%s)", tostring(drawn))
      end
    end
    return drawObjects(self, runner, battle, ...)
  end
  return Patch.wrap(BattleAnimView, "drawObjects", "gleaming_voxel.surf", withWater)
end

return SurfWater
