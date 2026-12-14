-- The world's screen overlays over the 3D frame of Gmarc's Gen 2 Voxel Mod.
--
-- On Crystal (and Gold and Silver) that mod wraps World:draw: in 3D it
-- draws its voxel frame and returns before the engine's own body, and the
-- tail of that body is where the engine draws what sits over the world on
-- the screen: the map's name sign, the `pokepic` window (the starters on
-- Elm's table, a Pokemon's picture in a script), the poison step's flash
-- and a script's flat fade sheet.  So in 3D none of those showed: picking a
-- starter in Elm's lab had the cry and the question but no picture.
-- Gleaming Crystal fixed the same thing in its cartridge
-- (compat/Voxel.lua drawScreenOverlays); this is that idea as a mod.
--
-- World:draw is wrapped once more, outside the voxel mod's wrap (installed
-- at game.ready, when every mod has run): the engine's tail calls
-- MapNameSign.draw on every frame it runs, so a frame that went by without
-- that call was the voxel mod's, and the same draws as the engine's tail
-- are made over it.  In 2D, or with no voxel mod, nothing is drawn twice.
local Voxel3d = {}

-- engine/events/pokepic.asm PokepicMenuHeader `menu_coords 6, 4, 14, 13`,
-- and PadFrontpic fitting a 5x5 or 6x6 pic into the 7x7 (the engine's
-- World.lua POKEPIC, a local there).
Voxel3d.POKEPIC = { left = 6, top = 4, w = 9, h = 10, pad = { [7] = { 0, 0 }, [6] = { 1, 1 }, [5] = { 1, 2 } } }

-- Counters, for the driver and the debug log.
Voxel3d.state = { frames = 0, pokepicFrames = 0, error = nil }

-- The engine's tail, over a finished 3D frame of size w x h.  `ui` holds
-- Font, GbcPalette, Playfield and MapNameSign.
function Voxel3d.drawTail(world, w, h, ui)
  local G = love.graphics
  local Font, GbcPalette, Playfield = ui.Font, ui.GbcPalette, ui.Playfield
  if ui.MapNameSign then ui.MapNameSign.draw(world, w, h, 0) end
  if world.pokePic and Font and Playfield then
    local P = Voxel3d.POKEPIC
    local d = Playfield.ratio and Playfield.ratio() or 1
    local sPic = world:fitScale()
    local picW = world.pokePic:getDimensions()
    local pad = P.pad[math.floor(picW / 8)] or P.pad[7]
    G.push()
    G.translate(Playfield.snap((w - 160 * sPic) / 2, d), Playfield.snap((h - 144 * sPic) / 2, d))
    G.scale(sPic, sPic)
    G.setColor(1, 1, 1, 1)
    local raw = world.pokePicTrueColor and GbcPalette and GbcPalette.mode == "gbc"
    local function pic()
      G.draw(world.pokePic, (P.left + 1 + pad[1]) * 8, (P.top + 1 + pad[2]) * 8)
    end
    local function body()
      Font.drawBox(P.left, P.top, P.w, P.h)
      if not raw then pic() end
    end
    if world.pokePicColors and GbcPalette and GbcPalette.with then
      GbcPalette.with(world.pokePicColors, body)
    else
      body()
    end
    if raw then pic() end
    G.pop()
    G.setColor(1, 1, 1, 1)
    Voxel3d.state.pokepicFrames = Voxel3d.state.pokepicFrames + 1
  end
  if world.poisonFlash and world.poisonFlash > 0 then
    if GbcPalette and GbcPalette.mode == "gbc" then
      G.setColor(28 / 31, 21 / 31, 1, 0.55)
    else
      G.setColor(0, 0, 0, 0.45)
    end
    G.rectangle("fill", 0, 0, w, h)
    G.setColor(1, 1, 1, 1)
  end
  if world.fade then
    local a = world.fadeLevel or 1
    if world.fade == "white" then G.setColor(1, 1, 1, a) else G.setColor(0, 0, 0, a) end
    G.rectangle("fill", 0, 0, w, h)
    G.setColor(1, 1, 1, 1)
  end
end

-- `ui` as for drawTail plus World.  Only where the voxel mod wrapped
-- World:draw (World.gen2VoxelWorldDraw); returns whether it was put in.
function Voxel3d.install(Patch, ui, log)
  local World, MapNameSign = ui.World, ui.MapNameSign
  if not (type(World) == "table" and World.gen2VoxelWorldDraw) then return false end
  if type(MapNameSign) ~= "table" or type(MapNameSign.draw) ~= "function" then return false end
  local signed = false
  Patch.wrap(MapNameSign, "draw", "gleaming_ui.voxel3d", function(original, ...)
    signed = true
    return original(...)
  end)
  return Patch.wrap(World, "draw", "gleaming_ui.voxel3d", function(original, self, ...)
    signed = false
    local results = { original(self, ...) }
    if not signed and self.mapImage and self.player then
      Voxel3d.state.frames = Voxel3d.state.frames + 1
      local w, h = ui.Playfield.dimensions()
      local ok, err = pcall(Voxel3d.drawTail, self, w, h, ui)
      if not ok and not Voxel3d.state.error then
        Voxel3d.state.error = tostring(err)
        if log then log("3D overlays: %s", Voxel3d.state.error) end
      end
    end
    return unpack(results)
  end)
end

return Voxel3d
