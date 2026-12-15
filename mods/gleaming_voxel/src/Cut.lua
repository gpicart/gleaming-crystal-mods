-- CUT's animation, in 2D and in 3D.
--
-- Crystal's CutDownTreeOrGrass swaps the block and then runs OWCutAnimation
-- (engine/events/field_moves.asm) for 32 frames, with SFX_PLACE_PUZZLE_PIECE_DOWN:
--
--   * a tree (animation 0): SPRITE_ANIM_OBJ_CUT_TREE over the tree's cell,
--     the whole tree for 2 frames, then its left and right halves sliding
--     apart (OAMData_CutTree2-4: 2 px each way for 16 frames, then 4 and 8);
--   * grass (animation 1): four SPRITE_ANIM_OBJ_LEAF a quarter turn apart,
--     each turning 3 steps of 64 a frame on a circle that grows half a pixel
--     a frame (SpriteAnimFunc_CutLeaves), from a corner of the cut block
--     (Cut_GetLeafSpawnCoords).
--
-- gen1recomp v0.4.7 swaps the block and plays the sound but has no
-- animation, so the tree or the grass just vanished, in 2D as in 3D.  Here:
--
--   * World.runCut, wrapped, notes the cut; World.replaceBlock, wrapped, copies
--     the tree's 16x16 cell from the map's own picture before the swap (the
--     same art CutTreeGFX draws) and starts the animation;
--   * World.stepBody ticks it, World.busy holds the world for its frames as
--     the ROM's loop does;
--   * World.drawFlyAnim, the overlay slot the 2D and TILT frames draw over
--     the people, also draws it;
--   * with Gmarc's Gen 2 Voxel Mod, its drawFx draws it in the 3D frame,
--     standing on the cut cell (Fly.addFx).
local Cut = {}

-- Cut_WaitAnimSFX's counter.
Cut.FRAMES = 32

-- How far each half of the tree stands from where it stood whole, in pixels.
function Cut.offset(frame)
  if frame < 2 then return 0 end
  if frame < 18 then return 2 end
  return frame % 2 == 0 and 4 or 8
end

-- Cut_GetLeafSpawnCoords' table (dbpixel x, y; OAM pixels), by facing and
-- by which corner of its block the player stands in.
local LEAF_SPAWN = {
  down = { { 11, 12 }, { 9, 12 }, { 11, 14 }, { 9, 14 } },
  up = { { 11, 8 }, { 9, 8 }, { 11, 10 }, { 9, 10 } },
  left = { { 7, 12 }, { 9, 12 }, { 7, 10 }, { 9, 10 } },
  right = { { 11, 12 }, { 13, 12 }, { 11, 10 }, { 13, 10 } },
}

-- Where the leaves turn around, in map pixels: the table's OAM point moved
-- from the player's place on the Game Boy screen (its cell at screen
-- (64, 64), OAM adds 8 and 16) to the player's cell on the map.
function Cut.leafOrigin(facing, cellX, cellY)
  local row = LEAF_SPAWN[facing] or LEAF_SPAWN.down
  local e = (cellX % 2 == 1 and 1 or 0) + (cellY % 2 == 1 and 2 or 0)
  local p = row[e + 1]
  return cellX * 16 + p[1] * 8 - 8 - 64, cellY * 16 + p[2] * 8 - 16 - 64
end

-- Sprites_Sine: d * sin(a * pi / 32), as a whole pixel.
local function wave(a, d)
  local v = d * math.sin((a % 64) * math.pi / 32)
  return v >= 0 and math.floor(v) or -math.floor(-v)
end

-- One leaf after `frame` frames: its offset from the origin.  VAR1 (the
-- angle) starts at 0, $10, $20 or $30 and steps by 3; VAR2 (16-bit) gains
-- $80 a frame, its high byte the radius.
function Cut.leaf(i, frame)
  local angle = (i - 1) * 16 + 3 * frame
  local radius = math.floor(((frame + 1) * 0x80) / 256)
  return wave(angle + 16, radius), wave(angle, radius)
end

-- The pieces to draw on `frame`: { kind, x, y } in map pixels, the
-- top-left of each 8x16 tree half or 8x8 leaf, plus the anchor (the
-- point on the ground the animation stands on) as ax, ay.
function Cut.pieces(anim, frame)
  local out = {}
  if anim.kind == "tree" then
    if frame >= Cut.FRAMES then return out end
    local off = Cut.offset(frame)
    out[1] = { kind = "left", x = anim.x - off, y = anim.y }
    out[2] = { kind = "right", x = anim.x + 8 + off, y = anim.y }
  else
    for i = 1, 4 do
      local dx, dy = Cut.leaf(i, frame)
      -- OAMData_Leaf: one tile at (-1, -1) + (4, 4): centred on its point.
      out[i] = { kind = "leaf", x = anim.x + dx - 4, y = anim.y + dy - 4 }
    end
  end
  return out
end

-- The animation for a cut result (FieldMoves' { animation, facingX,
-- facingY }) with the player at (cellX, cellY) facing `facing`.
function Cut.start(result, player)
  if type(result) ~= "table" or type(player) ~= "table" then return nil end
  if result.animation == 0 and result.facingX and result.facingY then
    return { kind = "tree", x = result.facingX * 16, y = result.facingY * 16,
      ax = result.facingX * 16 + 8, ay = result.facingY * 16 + 16, frame = 0 }
  end
  if result.animation == 1 then
    local x, y = Cut.leafOrigin(player.facing, player.cellX or 0, player.cellY or 0)
    -- the leaves turn 8 px over the ground they were cut from
    return { kind = "grass", x = x, y = y, ax = x, ay = y + 8, frame = 0 }
  end
  return nil
end

-- One frame; false when it is over.
function Cut.step(anim)
  anim.frame = anim.frame + 1
  return anim.frame < Cut.FRAMES
end

-- ---------------------------------------------------------------- drawing

local quads = {}
local function quad(kind, w, h)
  local q = quads[kind]
  if not q then
    local G = love.graphics
    if kind == "left" then q = G.newQuad(0, 0, 8, 16, 16, 16)
    elseif kind == "right" then q = G.newQuad(8, 0, 8, 16, 16, 16)
    else q = G.newQuad(0, 0, 8, 8, w, h) end
    quads[kind] = q
  end
  return q
end

-- The image and quad of a piece.
local function art(world, anim, piece)
  if piece.kind == "leaf" then
    local sheet, q = world.cutGrassImage, world.cutGrassQuad
    if not sheet then return nil end
    return sheet, q or quad("leaf", sheet:getDimensions())
  end
  if not anim.art then return nil end
  return anim.art, quad(piece.kind)
end

-- The leaves wear the tree's OBJ palette, as Fly's leaves do
-- (World:drawFlyLeaves): `body` runs under it when the game has one.
local function leafColours(world, body)
  local okP, Palettes = pcall(require, "src.world.gen2.Palettes")
  local okG, GbcPalette = pcall(require, "src.render.GbcPalette")
  local colors
  if okP and world.palettes then
    local daytime = world.daytime
    if not daytime and Palettes.daytimeFor and world.hour then
      daytime = Palettes.daytimeFor(world.map and world.map.def, world:hour(), world.flashUsed)
    end
    local ok, c = pcall(Palettes.spritePalette, world.palettes, daytime, { paletteId = 6 })
    colors = ok and c or nil
  end
  if colors and okG and GbcPalette.available and GbcPalette.available() then
    GbcPalette.with(colors, body)
  else
    body()
  end
end
Cut.leafColours = leafColours

-- The tree's cell, copied out of the map's picture before the block swap.
function Cut.capture(world, cx, cy)
  local G = love and love.graphics
  local image = world and world.mapImage
  if not (G and G.newCanvas and image) then return nil end
  local ok, canvas = pcall(function()
    local w, h = image:getDimensions()
    local c = G.newCanvas(16, 16)
    c:setFilter("nearest", "nearest")
    G.push("all")
    G.setCanvas(c)
    G.clear(0, 0, 0, 0)
    G.origin()
    G.setColor(1, 1, 1, 1)
    G.draw(image, G.newQuad(cx * 16, cy * 16, 16, 16, w, h), 0, 0)
    G.pop()
    return c
  end)
  return ok and canvas or nil
end

-- 2D (and TILT): World:drawFlyAnim's slot, `s` screen pixels a map pixel,
-- `billboard(footX, footY, body)` with TILT on.
function Cut.draw2d(world, anim, s, billboard)
  local G = love.graphics
  local cam = world.camera or { x = 0, y = 0 }
  G.setColor(1, 1, 1, 1)
  local function all()
  for _, piece in ipairs(Cut.pieces(anim, anim.frame)) do
    local image, q = art(world, anim, piece)
    if image then
      local x, y = (piece.x - cam.x) * s, (piece.y - cam.y) * s
      local function body() G.draw(image, q, math.floor(x), math.floor(y), 0, s, s) end
      if billboard then
        local _, _, w, h = q:getViewport()
        billboard((piece.x + w / 2 - cam.x) * s, (piece.y + h - cam.y) * s, body)
      else
        body()
      end
    end
  end
  end
  if anim.kind == "grass" then leafColours(world, all) else all() end
end

-- 3D: through drawFx's `project(wx, wz, height)`, standing on the anchor
-- like the emote bubble, scaled by the perspective there.
function Cut.draw3d(world, anim, project, scale, groundAt)
  local height = 0
  if groundAt and world.map then
    local ok, h = pcall(groundAt, world.map, math.floor(anim.ax / 16), math.floor((anim.ay - 1) / 16))
    if ok and type(h) == "number" then height = h end
  end
  local sx, sy, perspective = project(anim.ax, anim.ay - 8, height)
  if not sx then return false end
  local size = (scale or 1) * math.max(0.1, math.min(4, perspective or 1))
  -- The anchor is the cell's middle on the ground; the flat picture's
  -- anchor is the cell's foot, 8 px lower.
  local G = love.graphics
  G.setColor(1, 1, 1, 1)
  local function all()
    for _, piece in ipairs(Cut.pieces(anim, anim.frame)) do
      local image, q = art(world, anim, piece)
      if image then
        G.draw(image, q, sx + (piece.x - anim.ax) * size, sy + (piece.y - anim.ay) * size, 0, size, size)
      end
    end
  end
  if anim.kind == "grass" then leafColours(world, all) else all() end
  return true
end

-- ------------------------------------------------------------ the install

-- World: the engine's src/world/gen2/World.lua.  Returns true when wrapped.
function Cut.install(World, Patch)
  if type(World) ~= "table" then return false end
  for _, name in ipairs({ "runCut", "replaceBlock", "stepBody", "busy", "drawFlyAnim" }) do
    if type(World[name]) ~= "function" then return false end
  end
  Patch.wrap(World, "runCut", "gleaming_voxel.cut", function(runCut, self, result, ...)
    self.gleamingCutNext = result
    return runCut(self, result, ...)
  end)
  Patch.wrap(World, "replaceBlock", "gleaming_voxel.cut", function(replaceBlock, self, index, blockId, ...)
    local result = self.gleamingCutNext
    if not (result and index ~= nil and index == result.blockIndex) then
      return replaceBlock(self, index, blockId, ...)
    end
    self.gleamingCutNext = nil
    local anim = Cut.start(result, self.player)
    if anim and anim.kind == "tree" then anim.art = Cut.capture(self, result.facingX, result.facingY) end
    local done = replaceBlock(self, index, blockId, ...)
    if anim then
      self.gleamingCut = anim
      Cut.played = (Cut.played or 0) + 1
    end
    return done
  end)
  Patch.wrap(World, "stepBody", "gleaming_voxel.cut", function(stepBody, self, ...)
    local anim = self.gleamingCut
    if anim and not Cut.step(anim) then self.gleamingCut = nil end
    return stepBody(self, ...)
  end)
  Patch.wrap(World, "busy", "gleaming_voxel.cut", function(busy, self, ...)
    if self.gleamingCut then return true end
    return busy(self, ...)
  end)
  Patch.wrap(World, "drawFlyAnim", "gleaming_voxel.cut", function(drawFlyAnim, self, s, billboard, ...)
    local anim = self.gleamingCut
    if anim then pcall(Cut.draw2d, self, anim, s or 1, billboard) end
    return drawFlyAnim(self, s, billboard, ...)
  end)
  return true
end

-- With Gmarc's mod (V: its exported lib): drawn in the 3D frame too.
function Cut.install3d(V, Patch, Fly)
  local ok, Gen2 = pcall(V.require, "Gen2")
  if not ok then return false end
  local okScene, Scene = pcall(V.require, "VoxelScene")
  local groundAt = okScene and type(Scene) == "table" and Scene.groundAt or nil
  return Fly.addFx(Gen2, Patch, "gleaming_voxel.cut3d", function(world, project, scale)
    local anim = world and world.gleamingCut
    if anim then Cut.draw3d(world, anim, project, scale, groundAt) end
  end)
end

return Cut
