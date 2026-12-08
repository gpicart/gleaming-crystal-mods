-- Held items for an ordinary trainer's Pokemon on HARD and ULTRA
-- (docs/dev/ai-scaling-difficulty-plan.md, gleaming_difficulty PR 2).
--
-- Crystal gives almost none (the Pokefans' Berries, two Cooltrainers'):
-- a row with an item keeps it.  Every other Pokemon gets one, chosen on the
-- Pokemon as it will fight (its final species, level and moves), from
-- Crystal's own held items, by the player's badges:
--
--   1+  a Berry, or the booster of its best attack's type (Charcoal,
--       Mystic Water, Pink Bow...);
--   4+  a Gold Berry in place of the Berry; Leftovers for a wall, once a
--       team; the species items (Light Ball on Pikachu, Thick Club on Cubone
--       and Marowak, Metal Powder on Ditto, Stick on Farfetch'd);
--   6+  a MiracleBerry in place of some Gold Berries.
--
-- A Pokemon that knows Rest holds a Mint Berry.  Between a Berry and its
-- type's booster a hash of the class, the trainer and the slot picks, so
-- the same trainer always holds the same items (a third Berries, two
-- thirds boosters).  The luck items are never handed out (the plan's rule
-- for every team): Quick Claw, King's Rock, BrightPowder, Focus Band, and
-- Scope Lens and Lucky Punch (critical hits) with them.
local Items = {}

-- The booster of each type (Crystal's ids; HELD_<TYPE>_BOOST).  Dragon's is
-- the Dragon Scale: in Crystal the Dragon Fang does nothing.
Items.TYPE_ITEM = {
  NORMAL = "PINK_BOW", FIGHTING = "BLACKBELT_I", FLYING = "SHARP_BEAK", POISON = "POISON_BARB",
  GROUND = "SOFT_SAND", ROCK = "HARD_STONE", BUG = "SILVERPOWDER", GHOST = "SPELL_TAG",
  STEEL = "METAL_COAT", FIRE = "CHARCOAL", WATER = "MYSTIC_WATER", GRASS = "MIRACLE_SEED",
  ELECTRIC = "MAGNET", PSYCHIC_TYPE = "TWISTEDSPOON", PSYCHIC = "TWISTEDSPOON", ICE = "NEVERMELTICE",
  DRAGON = "DRAGON_SCALE", DARK = "BLACKGLASSES",
}

Items.SPECIES_ITEM = {
  PIKACHU = "LIGHT_BALL", CUBONE = "THICK_CLUB", MAROWAK = "THICK_CLUB", DITTO = "METAL_POWDER",
  FARFETCH_D = "STICK",
}

-- Never handed out.
Items.LUCK = {
  QUICK_CLAW = true, KINGS_ROCK = true, BRIGHTPOWDER = true, FOCUS_BAND = true,
  SCOPE_LENS = true, LUCKY_PUNCH = true,
}

Items.STRONG_BADGES = 4      -- Gold Berry, Leftovers, the species items
Items.MIRACLE_BADGES = 6     -- MiracleBerry

local function moveId(m) return type(m) == "table" and m.id or m end

-- The item for one Pokemon, or nil.
--   ctx.badges, ctx.hash (a number for this slot), ctx.best (its best
--   attack's type, or nil), ctx.wall (true for a wall), ctx.leftoversTaken,
--   ctx.exists(id)
function Items.pick(mon, ctx)
  local badges = tonumber(ctx.badges) or 0
  if badges < 1 then return nil end
  local exists = ctx.exists or function() return true end
  local function ok(id) return id and not Items.LUCK[id] and exists(id) and id or nil end
  for _, m in ipairs(mon.moves or {}) do
    if moveId(m) == "REST" then return ok("MINT_BERRY") end
  end
  local strong = badges >= Items.STRONG_BADGES
  if strong then
    local own = ok(Items.SPECIES_ITEM[mon.species])
    if own then return own end
    if ctx.wall and not ctx.leftoversTaken and ok("LEFTOVERS") then return "LEFTOVERS" end
  end
  local h = math.abs(math.floor(tonumber(ctx.hash) or 0))
  local berry = "BERRY"
  if strong then berry = "GOLD_BERRY" end
  if badges >= Items.MIRACLE_BADGES and h % 2 == 1 then berry = "MIRACLEBERRY" end
  local booster = ctx.best and ok(Items.TYPE_ITEM[ctx.best])
  if booster and h % 3 ~= 0 then return booster end
  return ok(berry) or booster
end

return Items
