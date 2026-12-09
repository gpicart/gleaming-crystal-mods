-- Gleaming Abilities, when it is installed (an optional dependency): the
-- few of its abilities this mod's own moves must ask about, read through
-- its exports (`active`, `weather`, `indirectOk`), so every one of its rules
-- (Mold Breaker, Neutralizing Gas, Cloud Nine, ABILITIES OFF) still holds.
--
--   Sticky Hold          Knock Off does not knock its item off (the hit
--                        is still 1.5 times as hard), Trick fails, Bug
--                        Bite does not eat its Berry.
--   Magic Guard          hail does not hurt it.
--   Overcoat, Snow Cloak,
--   Ice Body             hail does not hurt it either, as in the later games.
--   Cloud Nine           while one stands, hail hurts nobody.
local Link = {}

Link.HAIL_SAFE = { OVERCOAT = true, SNOW_CLOAK = true, ICE_BODY = true, MAGIC_GUARD = true }

local exports
-- `find` is the mod's mod.find; asked late, the other mod may load after.
function Link.install(find)
  Link.find = find
end

local function ab()
  if exports then return exports end
  local found = Link.find and Link.find("gleaming_abilities")
  exports = found and found.exports or nil
  return exports
end

-- For the tests: forget what was found.
function Link.reset(e) exports = e end

function Link.active(battle, mon)
  local e = ab()
  if not (e and e.active) then return nil end
  local ok, id = pcall(e.active, battle, mon)
  return ok and id or nil
end

function Link.sticky(battle, mon) return Link.active(battle, mon) == "STICKY_HOLD" end

-- Whether hail hurts `mon` as far as abilities go (its types are the
-- caller's).
function Link.hailHurts(battle, mon)
  local e = ab()
  if not e then return true end
  if e.weather then
    local ok, w = pcall(e.weather, battle)
    if ok and w ~= battle.weather then return false end
  end
  if e.indirectOk then
    local ok, fine = pcall(e.indirectOk, battle, mon)
    if ok and fine == false then return false end
  end
  return not Link.HAIL_SAFE[Link.active(battle, mon) or ""]
end

return Link
