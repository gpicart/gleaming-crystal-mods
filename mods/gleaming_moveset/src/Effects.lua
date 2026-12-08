-- Crystal's move effects that no Crystal move uses, so gen1recomp's port
-- never needed to run them.  The new moves need them; each is put in the
-- engine's own tables (permission engine_internals) the way the port runs
-- its siblings.
--
--   EFFECT_SP_ATK_DOWN_HIT  (Moonblast, Spirit Break): Crystal's script is
--   the one of EFFECT_SP_DEF_DOWN_HIT with special attack, so it joins the
--   port's table of stat changes rolled after a hit
--   (src/battle/gen2/Effects.lua STAT_CHANGES_ON_HIT).
local Effects = {}

Effects.ON_HIT = {
  EFFECT_SP_ATK_DOWN_HIT = { "specialAttack", -1, "foe" },
}

function Effects.install(EngineEffects)
  local onHit = EngineEffects.STAT_CHANGES_ON_HIT
  assert(type(onHit) == "table",
    "gleaming_moveset needs the engine's STAT_CHANGES_ON_HIT (written for gen1recomp v0.4.7)")
  for effect, change in pairs(Effects.ON_HIT) do
    if onHit[effect] == nil then onHit[effect] = { change[1], change[2], change[3] } end
  end
end

return Effects
