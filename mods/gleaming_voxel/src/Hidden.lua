-- People the flat game does not draw, left out of the 3D frame too.
--
-- World:drawPeople skips the player while `playerHidden` (a hide_object in
-- the player's own movement) or `playerMasked` (disappear PLAYER, the
-- skyfall's first beat) is set, and every person whose own movement hid it
-- (`hiddenByMovement`).  The voxel mod's VoxelScene poses every entry of
-- world.entities and checks neither, so a hidden player stayed on screen:
-- DIG and the ESCAPE ROPE end in step_dig and hide_object, and in 3D the
-- player was still standing there while the screen faded out.
--
-- The wrap of VoxelScene.render hands it a copy of the list without them
-- for that one frame; world.entities itself is put back untouched.  From
-- the Gleaming cartridge's compat/VoxelHidden.lua.
local Hidden = {}

-- Whether the flat game leaves `e` out (World:drawPeople's own tests).
function Hidden.isHidden(world, e)
  if e == world.player then
    return (world.playerHidden or world.playerMasked) and true or false
  end
  return e.hiddenByMovement and true or false
end

-- The entities to draw, or nil when nothing is hidden (the list is used as is).
function Hidden.visible(world)
  local list = type(world) == "table" and world.entities
  if type(list) ~= "table" then return nil end
  local out, dropped = {}, false
  for _, e in ipairs(list) do
    if Hidden.isHidden(world, e) then dropped = true else out[#out + 1] = e end
  end
  return dropped and out or nil
end

-- V: the voxel mod's exported lib.
function Hidden.install(V, Patch)
  local ok, Scene = pcall(V.require, "VoxelScene")
  if not (ok and type(Scene) == "table" and type(Scene.render) == "function") then return false end
  Patch.wrap(Scene, "render", "gleaming_voxel.hidden", function(render, state, ...)
    local visible = Hidden.visible(state)
    if not visible then return render(state, ...) end
    local all = state.entities
    state.entities = visible
    local results = { pcall(render, state, ...) }
    state.entities = all
    if not results[1] then error(results[2], 0) end
    return unpack(results, 2, table.maxn(results))
  end)
  return true
end

return Hidden
