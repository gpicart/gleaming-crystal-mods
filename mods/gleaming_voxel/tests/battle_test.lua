-- Gleaming Voxel's 3D battle fixes on stand-in tables shaped like Gmarc's
-- Gen 2 Voxel Mod's (version 1.0.19): the arena on level ground, the
-- Black/White frames sharp and at their true size, Surf's water.  The real
-- game with the mod is the driver's (tests/drivers/battle3d.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Patch = require("mods.gleaming_voxel.src.Patch")
local check, eq = T.check, T.eq
local function fresh(name)
  package.loaded["mods.gleaming_voxel.src." .. name] = nil
  return require("mods.gleaming_voxel.src." .. name)
end

-- An arena on another level of the ground moves to the player's level.
do
  local VBA = fresh("Arena")
  -- a 3x18 map: rows 0-5 a terrace (16), the left column of rows 6-11 a
  -- step (16), rows 12-17 the player's ground (0); row 9 col 2 a mixed cell
  local map = { widthCells = 3, heightCells = 18, def = { environment = "CAVE" } }
  local mixed = { [9 * 3 + 2] = true }
  local heightAt = function(_, cx, cy)
    if mixed[cy * 3 + cx] then return nil end
    if cy < 6 or (cx == 0 and cy < 12) then return 16 end
    return 0
  end
  local BA = {
    SHAPES = { { id = "wide", w = 3, h = 6, enemy = { 1, 1 }, player = { 1, 4 } } },
    openCell = function() return true end,
    clearance = function() return true end,
  }
  BA.at = function(x, y, id)
    return { shape = id, x = x, y = y, w = 3, h = 6, playerCell = { x + 1, y + 4 }, enemyCell = { x + 1, y + 1 } }
  end
  local pick = { x = 0, y = 0 }
  BA.search = function() return BA.at(pick.x, pick.y, "wide") end
  local Vs = { require = function() return BA end }
  eq(VBA.level(map, BA.at(0, 0), heightAt), 16, "the terrace is level, at 16")
  eq(VBA.level(map, BA.at(0, 6), heightAt), nil, "a patch over the step is not level")
  eq(VBA.level(map, BA.at(0, 12), heightAt), 0, "the player's ground is level, at 0")
  check(VBA.install(Vs, Patch, heightAt), "the arena wrap installs")
  local a = BA.search(map, 1, 14, false)
  eq(a and a.y, 12, "a terrace pick moves to the player's ground")
  eq(a and a.cam, "wide", "with the mod's camera for a cave")
  pick.y = 12
  eq(BA.search(map, 1, 14, false).y, 12, "a pick on the player's ground is kept")
  pick.y = 0
  eq(BA.search(map, 1, 2, false).y, 0, "a pick on the player's own terrace is kept")
  pick.y = 6
  eq(BA.search(map, 1, 9, false).y, 12, "from a mixed cell, the nearest level patch")
  check(not VBA.install(Vs, Patch, heightAt), "once")
end

-- Black/White frames bigger than the 56-pixel box
-- are drawn one to one on a canvas scaled to them, not squeezed onto the
-- mod's 160x144 one.
do
  local VBS = fresh("Frames")
  -- The mod's fit-the-box scale (TRUE SIZE off, the driver's "before").
  VBS.TRUE_SIZE = false
  check(VBS.sharpSize(56, 56) == nil, "a frame that fits the box: the mod's canvas")
  check(VBS.sharpSize(40, 48) == nil, "a smaller one too")
  local cw, ch, sx, sy = VBS.sharpSize(96, 96)
  eq(cw, 275, "a 96-pixel frame: 160 * 96 / 56 rounded up")
  eq(ch, 247, "and 144 * 96 / 56")
  check(math.abs(sx * 56 / 96 - 1) < 0.003 and math.abs(sy * 56 / 96 - 1) < 0.003,
    "one frame pixel to one canvas pixel: " .. sx .. ", " .. sy)
  cw, ch = VBS.sharpSize(112, 80)
  eq(cw, 320, "the longer side decides: 112 is twice the box")
  eq(ch, 288, "both ways")

  -- A stand-in for LOVE's graphics and for the mod's capture and BattleSprites.
  local calls2 = {}
  local function canvasOf(w, h)
    return { w = w, h = h, getWidth = function(c) return c.w end, getHeight = function(c) return c.h end,
      setFilter = function(c, a, b2) c.filter = a .. "/" .. b2 end, release = function(c) c.released = true end }
  end
  local G = { bound = nil }
  G.newCanvas = function(w, h) calls2[#calls2 + 1] = "new " .. w .. "x" .. h; return canvasOf(w, h) end
  G.setCanvas = function(c) G.bound = c end
  G.getCanvas = function() return G.bound end
  G.origin = function() calls2[#calls2 + 1] = "origin" end
  G.scale = function(x, y) calls2[#calls2 + 1] = ("scale %.4f %.4f"):format(x, y) end
  G.push = function() end
  G.pop = function() end
  G.clear = function() calls2[#calls2 + 1] = "clear" end
  local modCanvas = canvasOf(160, 144)
  local drewOn
  local function capture()
    local previous = G.getCanvas()
    G.push("all"); G.setCanvas(modCanvas); G.origin(); G.clear()
    drewOn = G.bound
    G.pop(); G.setCanvas(previous)
    return modCanvas
  end
  local size = { width = 96, height = 96 }
  local Sprites = {}
  Sprites.frame = function() return size and { image = "img", width = size.width, height = size.height } end
  Sprites.withFrame = function(state, side, draw)
    Sprites.frame(state, side)
    return draw()
  end
  _G.love = { graphics = G }
  check(VBS.installSprites({ require = function() return Sprites end }, Patch),
    "the sharp frames install")
  check(not VBS.installSprites({ require = function() return Sprites end }, Patch), "once")
  local state = {}
  local out = Sprites.withFrame(state, "enemy", capture)
  check(out ~= modCanvas and out.w == 275 and out.h == 247, "a 96-pixel frame: the cart's bigger canvas")
  check(drewOn == out, "the side was drawn on it")
  eq(out.filter, "nearest/nearest", "nearest filtered, like the mod's")
  eq(table.concat(calls2, ","), "new 275x247,origin,scale 1.7188 1.7153,clear", "GB coordinates scaled once")
  check(G.bound == nil, "the previous canvas is bound again")
  check(G.setCanvas ~= nil and G.origin ~= nil, "LOVE's own functions are back")
  calls2 = {}
  G.origin()
  eq(table.concat(calls2, ","), "origin", "no scale outside the capture")
  calls2 = {}
  check(Sprites.withFrame(state, "enemy", capture) == out and #calls2 == 3, "the canvas is kept from frame to frame")
  size = { width = 48, height = 50 }
  check(Sprites.withFrame(state, "enemy", capture) == modCanvas and drewOn == modCanvas,
    "a frame that fits: the mod's canvas")
  size = nil
  check(Sprites.withFrame(state, "player", capture) == modCanvas, "no frame (Polished's picture): the mod's canvas")
  size = { width = 96, height = 96 }
  check(Sprites.withFrame(state, "enemy", capture) ~= modCanvas, "a big frame again: sharp")
  local failing = function() G.setCanvas(modCanvas); G.origin(); error("boom") end
  local okErr, err2 = pcall(Sprites.withFrame, state, "enemy", failing)
  check(not okErr and tostring(err2):find("boom"), "an error in the capture is passed on")
  calls2 = {}
  G.origin()
  eq(table.concat(calls2, ","), "origin", "and LOVE's functions are put back")
  _G.love = nil
end

-- Lugia tiny next to Vaporeon with BLACK/WHITE
-- sprites.  A Black/White frame is fitted by its height alone, its side
-- moved on the canvas so its width fits, and the card told the new anchor.
do
  local VBT = fresh("Frames")
  check(math.abs(VBT.frameScale(153, 92) - 56 / 92) < 1e-9,
    "Lugia's 153x92 frame fitted by its 92 rows, not its 153 columns")
  eq(VBT.frameScale(50, 56), 1, "a frame 56 tall at its own size")
  eq(VBT.frameScale(103, 50), 1, "a wide flat one too: the width never shrinks it")
  local cw, ch = VBT.sharpSize(153, 92)
  eq(cw, 263, "Lugia drawn one to one on a bigger canvas") eq(ch, 237, "both ways")
  local dx, dy = VBT.trueShift("enemy")
  eq(dx, -44, "the foe moves 44 left") eq(dy, 56, "and 56 down")
  dx, dy = VBT.trueShift("player")
  eq(dx, 40, "the player's side 40 right") eq(dy, 16, "and 16 down")
  -- Room on the 160x144 canvas for every frame of the pack's extremes.
  local ax, ay = VBT.TRUE_ANCHOR[1], VBT.TRUE_ANCHOR[2]
  check(ax - 77 >= 0 and ax + 77 <= VBT.GB_W, "Lugia's 153 fit across")
  check(ay - 104 >= 0 and ay <= VBT.GB_H, "Moltres' 104 fit above the feet")
  VBT.TRUE_HEIGHT = nil
  eq(VBT.frameScale(153, 92), 1, "no height: every frame at its own size")
  VBT.TRUE_SIZE = false
  eq(VBT.frameScale(153, 92), 56 / 153, "off: the mod's fit-the-box scale")
  VBT.TRUE_SIZE, VBT.TRUE_HEIGHT = true, 56

  local calls3 = {}
  local function canvasOf(w, h)
    return { w = w, h = h, getWidth = function(c) return c.w end, getHeight = function(c) return c.h end,
      setFilter = function() end, release = function() end }
  end
  local G = { bound = nil }
  G.newCanvas = function(w, h) calls3[#calls3 + 1] = "new " .. w .. "x" .. h; return canvasOf(w, h) end
  G.setCanvas = function(c) G.bound = c end
  G.getCanvas = function() return G.bound end
  G.origin = function() calls3[#calls3 + 1] = "origin" end
  G.scale = function(x, y) calls3[#calls3 + 1] = ("scale %.4f %.4f"):format(x, y) end
  G.translate = function(x, y) calls3[#calls3 + 1] = ("translate %d %d"):format(x, y) end
  G.push = function() end
  G.pop = function() end
  G.clear = function() end
  local modCanvas = canvasOf(160, 144)
  local lugia, vaporeon = { species = "LUGIA" }, { species = "VAPOREON" }
  local scaleSeen
  local state = { activeMon = function(_, side) return side == "enemy" and lugia or vaporeon end }
  local function capture()
    local previous = G.getCanvas()
    G.push("all"); G.setCanvas(modCanvas); G.origin(); G.clear()
    scaleSeen = state.picScale and state:picScale("p", lugia, false)
    G.pop(); G.setCanvas(previous)
    return modCanvas
  end
  local size = { width = 100, height = 56 }
  local Sprites = {}
  Sprites.frame = function() return size and { image = "img", width = size.width, height = size.height } end
  Sprites.withFrame = function(st, side, draw)
    local f2 = Sprites.frame(st, side)
    if not f2 then return draw() end
    local own = st.picScale
    st.picScale = function(self, path, m5, back)
      if m5 == st:activeMon(side) then return math.min(1, 56 / f2.width, 56 / f2.height) end
      return own and own(self, path, m5, back) or 1
    end
    local ok3, r = pcall(draw)
    st.picScale = own
    if not ok3 then error(r, 0) end
    return r
  end
  _G.love = { graphics = G }
  check(VBT.installSprites({ require = function() return Sprites end }, Patch),
    "the frames install")
  local out = Sprites.withFrame(state, "enemy", capture)
  check(out == modCanvas, "drawn on the mod's own canvas")
  eq(scaleSeen, 1, "a 100x56 frame at its own size, not the mod's 0.56")
  eq(table.concat(calls3, ","), "origin,translate -44 56", "moved once, no new canvas")
  size = { width = 153, height = 92 }
  calls3 = {}
  out = Sprites.withFrame(state, "enemy", capture)
  check(out ~= modCanvas and out.w == 263, "Lugia: the bigger canvas")
  check(math.abs(scaleSeen - 56 / 92) < 1e-9, "fitted by its height")
  eq(table.concat(calls3, ","), "new 263x237,origin,scale 1.6438 1.6458,translate -44 56",
    "scaled, then moved in GB pixels")
  eq(VBT.trueAnchor.enemy[1], 80, "the foe's anchor column") eq(VBT.trueAnchor.enemy[2], 112, "and row")
  check(state.picScale == nil, "the mod's scale is put back")
  size = nil
  Sprites.withFrame(state, "enemy", capture)
  check(VBT.trueAnchor.enemy == nil, "no Black/White frame (a trainer, Polished's picture): not moved")

  local Scene = { render = function(_, _, textures) return textures end }
  check(VBT.installCards({ require = function() return Scene end }, Patch), "the card anchors install")
  check(not VBT.installCards({ require = function() return Scene end }, Patch), "once")
  size = { width = 153, height = 92 }
  Sprites.withFrame(state, "enemy", capture)
  local textures = {
    enemy = { canvas = modCanvas, ax = 124, ay = 56 },
    player = { canvas = modCanvas, ax = 40, ay = 96 },
  }
  Scene.render(nil, nil, textures)
  eq(textures.enemy.ax, 80, "the card stands on the moved feet") eq(textures.enemy.ay, 112, "row too")
  eq(textures.player.ax, 40, "a side not moved keeps the mod's anchor")
  _G.love = nil
end

do
local W = fresh("SurfWater")
-- Surf's water: when it is on, where each column's water starts, the runs
-- it is drawn in, and the wraps with their fall back.
local function runner(funcs)
  local structs = {}
  for i, f in ipairs(funcs) do structs[i] = { index = f and i or 0, func = f or 0 } end
  return { objects = { structs = structs } }
end
eq(W.active(runner({ "BATTLE_ANIM_FUNC_SURF" })), true, "a live Surf object turns the water on")
eq(W.active(runner({ "BATTLE_ANIM_FUNC_BUBBLE" })), false, "another object does not")
eq(W.active(runner({ false })), false, "a free struct does not")
eq(W.active({}), false, "a runner with no objects does not")
eq(W.active(nil), false, "no runner does not")

-- columns: tile 9 of Polished's bubble sheet (the crest's left end):
-- first drawn rows per column 2,1,1,0,0,0,0,1, last 4,4,3,3,2,2,2,3.
local crest = { { 2, 4 }, { 1, 4 }, { 1, 3 }, { 0, 3 }, { 0, 2 }, { 0, 2 }, { 0, 2 }, { 1, 3 } }
local profile = {}
for col = 0, 7 do profile[col] = crest[col + 1] end
local function profileOf(obj)
  if obj.skip then return nil end
  return profile
end

local tops = W.columns({ { x = 8 + 20, y = 16 + 50, attr = 0 } }, profileOf)
eq(tops[20], 52, "the water starts at the column's first drawn row")
eq(tops[23], 50, "every column its own")
eq(tops[19], nil, "nothing left of the sprite")
eq(tops[28], nil, "nothing right of it")

tops = W.columns({ { x = 8 + 20, y = 16 + 50, attr = 0x20 } }, profileOf)
eq(tops[27], 52, "an x-flipped sprite mirrors its columns")
tops = W.columns({ { x = 8 + 20, y = 16 + 50, attr = 0x40 } }, profileOf)
eq(tops[20], 53, "a y-flipped sprite starts at 7 minus the last row")

tops = W.columns({ { x = 8 + 20, y = 16 + 50, attr = 0 }, { x = 8 + 20, y = 16 + 40, attr = 0 } }, profileOf)
eq(tops[20], 42, "two sprites over a column: the higher one")
tops = W.columns({ { x = 8 + 20, y = 16 + 50, attr = 0, skip = true } }, profileOf)
eq(next(tops), nil, "a sprite with no profile adds nothing")
tops = W.columns({ { x = 4, y = 16 - 3, attr = 0 } }, profileOf)
eq(tops[0], 0, "off the top: from row 0")
eq(tops[-4], nil, "off the left edge: dropped")
tops = W.columns({ { x = 8 + 156, y = 16 + 10, attr = 0 } }, profileOf)
eq(tops[159], 10, "the last column is kept")
eq(tops[160], nil, "past the right edge: dropped")

-- runs
local runs = W.runs({ [0] = 5, [1] = 5, [2] = 6, [4] = 6 })
eq(#runs, 3, "runs split on a new row and on a gap")
eq(runs[1][1] .. "," .. runs[1][2] .. "," .. runs[1][3], "0,2,5", "first run")
eq(runs[2][1] .. "," .. runs[2][2] .. "," .. runs[2][3], "2,1,6", "second run")
eq(runs[3][1] .. "," .. runs[3][2] .. "," .. runs[3][3], "4,1,6", "third run, after the gap")

-- complete
local done = W.complete({ [3] = 40 }, false)
eq(done[3], 40, "a crest column keeps its row")
eq(done[0], 0, "a column the crest rose past is water from the top")
eq(next(W.complete({}, false)), nil, "no crest on screen and not at the top: nothing")
eq(W.complete({}, true)[159], 0, "no crest on screen while it rests at the top: all water")

-- atTop
local r2 = runner({ "BATTLE_ANIM_FUNC_SURF" })
r2.objects.structs[1].jt = 2
eq(W.atTop(r2), true, "the Surf object's third state rests at the top")
r2.objects.structs[1].jt = 1
eq(W.atTop(r2), false, "rising is not")

-- install: the mod's render is wrapped; drawObjects draws the water only
-- inside it and only with a Surf object alive; a broken draw still draws
-- the objects.
local calls = {}
local View = { drawObjects = function() calls[#calls + 1] = "objects" end }
local GoldBattle = {}
GoldBattle.render = function(s) View.drawObjects(View, s.anim, nil) return true end
local V = { require = function(name)
  if name == "GoldBattle" then return GoldBattle end
  error("no " .. name)
end }
local logged = {}
local say = function(fmt, ...) logged[#logged + 1] = fmt:format(...) end
eq(W.install(V, Patch, say, View, {}), true, "installs on the mod's GoldBattle")
eq(W.install(V, Patch, say, View, {}), false, "not twice")
local draws = 0
local realDraw = W.draw
W.draw = function() draws = draws + 1 calls[#calls + 1] = "water" return true end
local surf = runner({ "BATTLE_ANIM_FUNC_SURF" })
GoldBattle.render({ anim = surf })
eq(table.concat(calls, " "), "water objects", "in 3D: the water, then the objects")
calls = {}
View.drawObjects(View, surf, nil)
eq(table.concat(calls, " "), "objects", "outside the mod's render (2D): no water")
calls = {}
GoldBattle.render({ anim = runner({ "BATTLE_ANIM_FUNC_BUBBLE" }) })
eq(table.concat(calls, " "), "objects", "another move: no water")
W.draw = function() error("boom") end
calls = {}
GoldBattle.render({ anim = surf })
eq(table.concat(calls, " "), "objects", "a failing water draw still draws the objects")
eq(#logged, 1, "and says so once")
GoldBattle.render({ anim = surf })
eq(#logged, 1, "only once")
eq(W.state.inRender, false, "the flag is down after the render")
W.draw = realDraw
eq(draws, 1, "one water draw")
eq(W.install({ require = function() error("gone") end }, Patch, say, View, {}), false, "no GoldBattle: not installed")

end

-- Without BattleScene the frames stay sharp at the mod's size: a side moved
-- on its canvas would stand off its cell.
do
  local F = fresh("Frames")
  local Sprites = { frame = function() end, withFrame = function(_, _, draw) return draw() end }
  local V = { require = function(name)
    if name == "BattleSprites" then return Sprites end
    error("no " .. name)
  end }
  check(F.install(V, Patch), "installs without BattleScene")
  eq(F.TRUE_SIZE, false, "but not at the true size")
  eq(F.install({ require = function() error("gone") end }, Patch), false, "no BattleSprites: not installed")
end

T.finish("gleaming_voxel battle")
