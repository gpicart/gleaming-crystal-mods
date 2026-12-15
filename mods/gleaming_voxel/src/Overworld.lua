-- The overworld fixes, and CUT's animation in the 3D frame, installed together over the voxel mod's tables
-- (V: its exported lib).  Each one wraps what it needs and stands alone:
-- one that finds its table missing or different is left out, with the
-- reason, and the others still go on.
local here = (...):gsub("Overworld$", "")

local Overworld = {}

Overworld.FIXES = {
  { name = "Fly's bird and leaves", module = "Fly" },
  { name = "hidden people", module = "Hidden" },
  { name = "people on seats", module = "Seats" },
  { name = "the gates' doors", module = "Doors" },
}

-- -> { { name, ok, why }... } in FIXES order, then CUT's animation in 3D.
function Overworld.install(V, Patch)
  local out = {}
  local okFly, Fly = pcall(require, here .. "Fly")
  local okCut, Cut = pcall(require, here .. "Cut")
  for _, fix in ipairs(Overworld.FIXES) do
    local okReq, M = pcall(require, here .. fix.module)
    local ok, result = false, M
    if okReq then ok, result = pcall(M.install, V, Patch) end
    out[#out + 1] = {
      name = fix.name,
      ok = ok and result == true,
      why = not ok and tostring(result) or (result ~= true and "its table is not there" or nil),
    }
  end
  local ok, result = false, "its module did not load"
  if okFly and okCut then ok, result = pcall(Cut.install3d, V, Patch, Fly) end
  out[#out + 1] = {
    name = "CUT in 3D",
    ok = ok and result == true,
    why = not ok and tostring(result) or (result ~= true and "its table is not there" or nil),
  }
  return out
end

return Overworld
