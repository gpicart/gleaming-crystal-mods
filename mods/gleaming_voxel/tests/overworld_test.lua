-- Gleaming Voxel's overworld fixes (src/Overworld.lua and the four it
-- installs) on stand-in tables shaped like Gmarc's Gen 2 Voxel Mod's
-- (version 1.0.19).  The real game with the mod is the driver's
-- (tests/drivers/world3d.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Patch = require("mods.gleaming_voxel.src.Patch")
local Fly = require("mods.gleaming_voxel.src.Fly")
local Hidden = require("mods.gleaming_voxel.src.Hidden")
local Seats = require("mods.gleaming_voxel.src.Seats")
local Doors = require("mods.gleaming_voxel.src.Doors")
local Overworld = require("mods.gleaming_voxel.src.Overworld")
local Cut = require("mods.gleaming_voxel.src.Cut")

-- ---------------------------------------------------------------- Fly
local fx, fz, fh = Fly.foot({ px = 32, py = 48 }, function(_, cx, cy) return cx * 10 + cy end, {})
T.eq(fx, 40, "the foot's x is the cell's middle")
T.eq(fz, 56, "the foot's z too")
T.eq(fh, 23, "and the ground there (cell 2,3)")
local _, _, flat = Fly.foot({ px = 0, py = 0 }, function() error("no ground") end, {})
T.eq(flat, 0, "a ground that fails is the floor")
local tx, ty, s = Fly.transform(500, 300, 2, 0, 0)
T.eq(tx, 500 - 72 * 2, "the bird's start lands on the projected foot (x)")
T.eq(ty, 300 - 76 * 2, "and (y)")
T.eq(s, 2, "at the size asked")
tx = Fly.transform(500, 300, 1, 10, 4)
T.eq(tx, 500 - 82, "the Game Boy screen's origin in a wider view is counted")
T.eq(Fly.size(3, 10), 12, "perspective is held at 4 at most")
T.check(math.abs(Fly.size(3, 0) - 0.3) < 1e-9, "and 0.1 at least")
T.eq(Fly.draw({ player = {} }, function() end, 1), false, "no flight, nothing drawn")

-- addFx: drawFx keeps the voxel mod's own effects and adds ours.
local calls = {}
local Gen2 = {
  worldCtx = function()
    return { drawFx = function() calls[#calls + 1] = "emote" end }
  end,
}
T.eq(Fly.addFx(Gen2, Patch, "test.fx", function(world) calls[#calls + 1] = "ours:" .. world.id end),
  true, "drawFx wrapped")
Fly.addFx(Gen2, Patch, "test.fx", function() calls[#calls + 1] = "twice" end)
local ctx = Gen2.worldCtx({ id = "w" })
ctx.drawFx(function() end, 1)
T.eq(table.concat(calls, ","), "emote,ours:w", "the mod's emote first, then ours, once")
calls = {}
Fly.addFx(Gen2, Patch, "test.fail", function() error("boom") end)
Gen2.worldCtx({ id = "w" }).drawFx(function() end, 1)
T.eq(table.concat(calls, ","), "emote,ours:w", "an effect that fails never stops the frame")
T.eq(Fly.addFx({}, Patch, "x", function() end), false, "no worldCtx, no wrap")

-- -------------------------------------------------------------- Hidden
local player, a, b = {}, {}, { hiddenByMovement = true }
local world = { player = player, entities = { player, a, b } }
local v = Hidden.visible(world)
T.eq(#v, 2, "a person hidden by its movement is left out")
T.check(v[1] == player and v[2] == a, "the others stay, in order")
world.playerHidden = true
v = Hidden.visible(world)
T.eq(#v, 1, "the player hidden by hide_object too")
world.playerHidden, world.playerMasked = nil, true
T.eq(#Hidden.visible(world), 1, "and masked (disappear PLAYER)")
T.eq(Hidden.visible({ player = player, entities = { player, a } }), nil, "nobody hidden: the list as is")

local seen
local Scene = { render = function(state) seen = #state.entities return "canvas" end }
local V = { require = function(name)
  if name == "VoxelScene" then return Scene end
  error("no " .. name)
end }
T.eq(Hidden.install(V, Patch), true, "VoxelScene.render wrapped")
world = { player = player, entities = { player, a }, playerHidden = true }
local list = world.entities
T.eq(Scene.render(world), "canvas", "the render's answer passes through")
T.eq(seen, 1, "the render saw the player left out")
T.check(world.entities == list and #list == 2, "world.entities is put back untouched")
local Broken = { render = function() error("render failed") end }
Hidden.install({ require = function() return Broken end }, Patch)
local okRender, err = pcall(Broken.render, world)
T.check(not okRender and tostring(err):find("render failed"), "a render that fails still fails")
T.check(world.entities == list, "and world.entities is put back")

-- --------------------------------------------------------------- Seats
-- A stool model: a flat top 6 voxels up over 4..12 x 4..12 of its cell.
local function quad(y, x0, z0, x1, z1)
  return { { x0, y, z0 }, { x1, y, z0 }, { x1, y, z1 }, { x0, y, z1 } }
end
local stamps = {
  { mx = 80, my = 0, mz = 64,
    quads = { quad(6, 4, 4, 12, 12), { { 4, 0, 4 }, { 4, 6, 4 }, { 12, 6, 4 }, { 12, 0, 4 } } } },
  { mx = 16, my = 0, mz = 16, quads = { quad(20, 0, 0, 16, 16) } },
}
T.eq(Seats.topAt(stamps, 88, 72), 6, "the stool's top over its middle")
T.eq(Seats.topAt(stamps, 70, 72), nil, "nothing beside it")
T.eq(Seats.topAt(stamps, 24, 24), 20, "the table's top")
local key = Seats.keyOf
local S = {
  skip = { [key(10, 8)] = true, [key(2, 2)] = true, [key(6, 6)] = true },
  shapeAt = {
    [key(10, 8)] = { class = "building", h = 0 },
    [key(2, 2)] = { class = "building", h = 0 },
    [key(6, 6)] = { class = "building", h = 8 },
  },
  assetStamps = stamps,
}
local def = { objects = { { x = 5, y = 4 }, { x = 1, y = 1 }, { x = 3, y = 3 }, { x = 7, y = 7 } } }
local cells = Seats.measure(def, S)
T.eq(cells[4 * 4096 + 5], 6, "a person starting on the stool sits at its top")
T.eq(cells[1 * 4096 + 1], nil, "a table is too high for a seat")
T.eq(cells[3 * 4096 + 3], nil, "a model with its own support keeps it")
T.eq(cells[7 * 4096 + 7], nil, "a person on the floor is not touched")
T.eq(Seats.measure(def, {}), nil, "structures without the cells: nothing")

local forMapCalls = 0
local Structures = { forMap = function() forMapCalls = forMapCalls + 1 return S end }
local Gen2s = { groundHeightAt = function() return 0 end }
local Vs = { require = function(name)
  if name == "Structures" then return Structures end
  if name == "Gen2" then return Gen2s end
end }
T.eq(Seats.install(Vs, Patch), true, "Structures.forMap and Gen2.groundHeightAt wrapped")
local map = { id = "HOUSE", def = def }
Structures.forMap(map)
T.eq(Gen2s.groundHeightAt(map, {}, 5, 4), 6, "the seat's cell answers the seat")
T.eq(Gen2s.groundHeightAt(map, {}, 7, 7), 0, "the floor answers the voxel mod's height")
T.eq(Gen2s.groundHeightAt({ id = "HOUSE", def = {} }, {}, 5, 4), 0, "a reloaded map with another def is measured again")
local entry = Seats.byMap.HOUSE
Structures.forMap(map)
T.check(Seats.byMap.HOUSE == entry, "the same structures are measured once")

-- --------------------------------------------------------------- Doors
-- A gate: floor 0, the back wall's row y=0 drawn 16 high, doors at (4,0)
-- and (5,0); a ladder up a ledge at (2,5) with its floor 16 high beside it.
local gate = {
  warps = { ["4,0"] = true, ["5,0"] = true, ["2,5"] = true },
  warpAt = function(self, x, y) return self.warps[x .. "," .. y] end,
  inBounds = function(_, x, y) return x >= 0 and y >= 0 and x < 10 and y < 8 end,
  isWalkable = function(_, _, y) return y > 0 end,
}
local function ground(x, y)
  if y == 0 then return 16 end
  if x == 3 and y == 5 then return 16 end
  return 0
end
T.eq(Doors.height(gate, 4, 0, 16, ground), 0, "a door in the wall stands at the floor in front of it")
T.eq(Doors.height(gate, 2, 5, 16, ground), 16, "a warp with a raised floor beside it keeps its height")
T.eq(Doors.height(gate, 7, 0, 16, ground), 16, "the wall that is not a door stays a wall")
T.eq(Doors.height(gate, 4, 0, 0, ground), 0, "a door already at the floor is not touched")
local Gen2d = { groundHeightAt = function(_, _, x, y) return ground(x, y) end }
T.eq(Doors.install({ require = function() return Gen2d end }, Patch), true, "Gen2.groundHeightAt wrapped")
T.eq(Gen2d.groundHeightAt(gate, {}, 5, 0), 0, "through the wrap: the door at the floor")
T.eq(Gen2d.groundHeightAt(gate, {}, 6, 0), 16, "and the wall still up")
T.eq(Gen2d.groundHeightAt({}, {}, 5, 0), 16, "a map without warps answers as before")

-- ----------------------------------------------------------- Overworld
local none = Overworld.install({ require = function(name) error("no " .. name) end }, Patch)
T.eq(#none, #Overworld.FIXES + 1, "every fix answers, and CUT in 3D")
local allOff = true
for _, r in ipairs(none) do allOff = allOff and r.ok == false and r.why ~= nil end
T.check(allOff, "with the voxel mod's tables missing, every fix is left out with its reason")

-- ----------------------------------------------------------------- Cut
T.eq(Cut.offset(0), 0, "the tree whole for 2 frames")
T.eq(Cut.offset(1), 0, "(the second)")
T.eq(Cut.offset(2), 2, "then 2 px apart")
T.eq(Cut.offset(17), 2, "for 16 frames")
T.eq(Cut.offset(18), 4, "then 4")
T.eq(Cut.offset(19), 8, "and 8, in turn")
-- Facing down from (10, 6) (an even column, an even row): the table's
-- top-left corner, dbpixel (11, 12) = OAM (88, 96), the player's cell at
-- screen (64, 64) = OAM (72, 80): 16 px right and 16 down of the cell's
-- top-left, the corner between the two cells below.
local lx, ly = Cut.leafOrigin("down", 10, 6)
T.eq(lx, 160 + 16, "facing down, even cell: the leaves' x")
T.eq(ly, 96 + 16, "and y: the corner below")
lx, ly = Cut.leafOrigin("left", 11, 7)
T.eq(lx, 176, "facing left, odd cell: dbpixel 9, the cell's own left edge")
T.eq(ly, 112 + 0, "and the row's own top (dbpixel 10)")
local x0, y0 = Cut.leaf(1, 0)
T.eq(x0 .. "," .. y0, "0,0", "a leaf starts on its point (radius 0)")
local x1, y1 = Cut.leaf(1, 31)
T.eq(math.floor(((31 + 1) * 0x80) / 256), 16, "after 32 frames the circle is 16 px")
local r2 = x1 * x1 + y1 * y1
T.check(r2 <= 16 * 16 + 1 and r2 >= 14 * 14, "the leaf is on it (" .. x1 .. "," .. y1 .. ")")
local ax, ay = Cut.leaf(1, 10)
local bx, by = Cut.leaf(3, 10)
T.check(ax == -bx and ay == -by, "two leaves half a turn apart are opposite")

local tree = Cut.start({ animation = 0, facingX = 4, facingY = 5 }, { facing = "down", cellX = 4, cellY = 4 })
T.eq(tree.kind, "tree", "animation 0 splits a tree")
T.eq(tree.x .. "," .. tree.y, "64,80", "on the cut cell")
local p = Cut.pieces(tree, 5)
T.eq(#p, 2, "two halves")
T.eq(p[1].x .. "," .. p[2].x, "62,74", "2 px apart each way")
T.eq(#Cut.pieces(tree, 32), 0, "gone after 32 frames")
local grass = Cut.start({ animation = 1 }, { facing = "up", cellX = 2, cellY = 2 })
T.eq(grass.kind, "grass", "animation 1 blows the grass away")
T.eq(#Cut.pieces(grass, 0), 4, "four leaves")
T.eq(Cut.start({ animation = 2 }, {}), nil, "anything else: nothing")
local steps = 0
while Cut.step(grass) do steps = steps + 1 end
T.eq(steps + 1, 32, "Cut_WaitAnimSFX's 32 frames")

-- The install, on a stand-in World.
local log = {}
local W = {}
W.__index = W
function W:runCut(result) self:replaceBlock(result.blockIndex, 7) end
function W.replaceBlock(_, index, block) log[#log + 1] = "block " .. index .. "=" .. block return true end
function W.stepBody() log[#log + 1] = "step" end
function W.busy() return false end
function W.drawFlyAnim() end
T.eq(Cut.install(W, Patch), true, "World wrapped")
T.eq(Cut.install({}, Patch), false, "a world without runCut is left alone")
local w = setmetatable({ player = { facing = "down", cellX = 3, cellY = 3 } }, W)
w:replaceBlock(9, 1)
T.eq(w.gleamingCut, nil, "a script's changeblock plays nothing")
w:runCut({ animation = 1, blockIndex = 12 })
T.eq(log[#log], "block 12=7", "the cut still swaps the block")
T.check(w.gleamingCut and w.gleamingCut.kind == "grass", "and the leaves start")
T.eq(w:busy(), true, "the world is held while they turn")
for _ = 1, 31 do w:stepBody() end
T.check(w.gleamingCut ~= nil, "still turning after 31 frames")
w:stepBody()
T.eq(w.gleamingCut, nil, "over after 32")
T.eq(w:busy(), false, "and the world goes on")

T.finish("gleaming_voxel overworld")
