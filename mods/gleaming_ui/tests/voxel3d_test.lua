-- Gleaming UI: the engine's screen overlays over the 3D frame of Gmarc's
-- Gen 2 Voxel Mod (src/Voxel3d.lua).  World and MapNameSign are stood in
-- for: a World:draw that runs the engine's tail calls MapNameSign.draw, the
-- voxel mod's 3D frame does not.  The real game is the driver's
-- (tests/drivers/pokepic3d.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local G = { rects = 0, draws = 0 }
function G.setColor() end
function G.push() end
function G.pop() end
function G.translate() end
function G.scale() end
function G.rectangle() G.rects = G.rects + 1 end
function G.draw() G.draws = G.draws + 1 end
_G.love = rawget(_G, "love") or {}
love.graphics = G

local T = require("tests.modkit")
local Patch = require("mods.gleaming_ui.src.Patch")
local Voxel3d = require("mods.gleaming_ui.src.Voxel3d")

local signs, boxes = 0, 0
local MapNameSign = { draw = function() signs = signs + 1 end }
local voxelFrame = false
local World = {
  draw = function()
    if voxelFrame then return end
    MapNameSign.draw()
  end,
}
local ui = {
  World = World, MapNameSign = MapNameSign,
  Font = { drawBox = function() boxes = boxes + 1 end },
  GbcPalette = { mode = "gbc", with = function(_, fn) fn() end },
  Playfield = { dimensions = function() return 160, 144 end, ratio = function() return 1 end,
    snap = function(v) return v end },
}

T.eq(Voxel3d.install(Patch, ui), false, "no voxel mod: nothing is wrapped")
World.gen2VoxelWorldDraw = true
T.eq(Voxel3d.install(Patch, ui), true, "with the voxel mod's wrap: World:draw is wrapped")
T.eq(Voxel3d.install(Patch, ui), false, "once only")

local pic = { getDimensions = function() return 56, 56 end }
local world = { mapImage = true, player = {}, pokePic = pic, fitScale = function() return 1 end }

-- 2D: the engine's tail ran, nothing more is drawn.
World.draw(world)
T.eq(signs, 1, "2D: the engine's own sign pass")
T.eq(boxes .. "," .. G.draws, "0,0", "2D: the window is not drawn twice")

-- 3D: the voxel mod returned early; the tail is drawn over its frame.
voxelFrame = true
World.draw(world)
T.eq(signs, 2, "3D: the sign drawn over the frame")
T.eq(boxes .. "," .. G.draws, "1,1", "3D: the pokepic window and its pic")
T.eq(Voxel3d.state.pokepicFrames, 1, "counted")

world.pokePic = nil
world.fade = "black"
world.poisonFlash = 2
G.rects = 0
World.draw(world)
T.eq(boxes, 1, "no pic, no window")
T.eq(G.rects, 2, "the poison flash and the fade sheet")

world.mapImage = nil
local before = signs
World.draw(world)
T.eq(signs, before, "no map up (the title): nothing")
T.eq(Voxel3d.state.error, nil, "no error")

T.finish("gleaming_ui voxel3d")
