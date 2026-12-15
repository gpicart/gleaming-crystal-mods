-- Boss teams, wave 1 (docs/dev/ai-scaling-difficulty-plan.md,
-- gleaming_difficulty PR 3): the eight Johto leaders and the rival.
-- Reviewed by gpicart (2026-12-08).  Keyed by Crystal's member id, rows in
-- slot order (src/Teams.lua); the level is the one the battle builds.
-- Rules: every move one Crystal gives the species at that level; the early
-- bosses' power cap (Teams.STAGES); each boss keeps its iconic Pokemon and
-- Crystal's team size (HARD's and ULTRA's extras: src/teams/ultra.lua); one sleeper a team,
-- no luck items, no Return/Frustration/Hidden Power, and no move SHARP
-- does not weigh (Protect, Mean Look, Mind Reader...: gleaming_ai's
-- docs/dev/ai-baseline.md).  The
-- only new species: Bugsy's cocoons evolved, Jasmine's Magnemite pair as
-- Magneton and Skarmory.  Moves follow Crystal's own categories (by type:
-- Ghost, Normal, Rock... physical; Fire, Water, Ice, Electric, Psychic,
-- Dark... special), so Gengar throws the elemental punches.  The spreads
-- are src/Difficulty.lua's rule (no `evs` here).
local function mon(species, item, moves) return { species = species, item = item, moves = moves } end

local T = {}

-- Falkner: Pidgey 7, Pidgeotto 9.  Power up to 60.
T.FALKNER1 = {
  mon("PIDGEY", "BERRY", { "TACKLE", "MUD_SLAP", "PURSUIT" }),
  mon("PIDGEOTTO", "SHARP_BEAK", { "GUST", "SWIFT", "MUD_SLAP", "FAINT_ATTACK" }),
}

-- Bugsy: 14, 14, 16.  Power up to 60.  The cocoons evolved.
T.BUGSY1 = {
  mon("BUTTERFREE", "BERRY", { "CONFUSION", "GIGA_DRAIN", "STUN_SPORE", "POISONPOWDER" }),
  mon("BEEDRILL", "POISON_BARB", { "FURY_CUTTER", "SWIFT", "POISON_STING", "FURY_ATTACK" }),
  mon("SCYTHER", "SILVERPOWDER", { "FURY_CUTTER", "QUICK_ATTACK", "SWIFT", "LEER" }),
}

-- Whitney: 18, 20.  Power up to 65.
T.WHITNEY1 = {
  mon("CLEFAIRY", "BERRY", { "DOUBLESLAP", "ICY_WIND", "ENCORE", "SING" }),
  mon("MILTANK", "MINT_BERRY", { "ROLLOUT", "STOMP", "MILK_DRINK", "ATTRACT" }),
}

-- Morty: 21, 21, 25, 23.  Power up to 80.  One sleeper (Gengar).
T.MORTY1 = {
  mon("GASTLY", "BERRY", { "NIGHT_SHADE", "LICK", "GIGA_DRAIN", "TOXIC" }),
  mon("HAUNTER", "BERRY", { "NIGHT_SHADE", "GIGA_DRAIN", "CURSE", "LICK" }),
  mon("GENGAR", "LEFTOVERS", { "HYPNOSIS", "FIRE_PUNCH", "ICE_PUNCH", "THUNDERPUNCH" }),
  mon("HAUNTER", "SPELL_TAG", { "SHADOW_BALL", "NIGHT_SHADE", "GIGA_DRAIN", "TOXIC" }),
}

-- Chuck: 27, 30.
T.CHUCK1 = {
  mon("PRIMEAPE", "BLACKBELT_I", { "KARATE_CHOP", "ROCK_SLIDE", "DIG", "LEER" }),
  mon("POLIWRATH", "LEFTOVERS", { "HYPNOSIS", "SUBMISSION", "SURF", "ICE_PUNCH" }),
}

-- Jasmine: 30, 30, 35.
T.JASMINE1 = {
  mon("MAGNETON", "MAGNET", { "THUNDERBOLT", "THUNDER_WAVE", "SWIFT", "SUPERSONIC" }),
  mon("SKARMORY", "SHARP_BEAK", { "DRILL_PECK", "STEEL_WING", "AGILITY", "MUD_SLAP" }),
  mon("STEELIX", "LEFTOVERS", { "EARTHQUAKE", "IRON_TAIL", "ROCK_SLIDE", "CURSE" }),
}

-- Pryce: 27, 29, 31.
T.PRYCE1 = {
  mon("SEEL", "BERRY", { "SURF", "ICY_WIND", "ENCORE", "HEADBUTT" }),
  mon("DEWGONG", "NEVERMELTICE", { "ICE_BEAM", "SURF", "ENCORE", "TOXIC" }),
  mon("PILOSWINE", "LEFTOVERS", { "EARTHQUAKE", "ICE_BEAM", "ROCK_SLIDE", "BODY_SLAM" }),
}

-- Clair: 37, 37, 37, 40.
T.CLAIR1 = {
  mon("DRAGONAIR", "MAGNET", { "DRAGONBREATH", "THUNDERBOLT", "THUNDER_WAVE", "SLAM" }),
  mon("DRAGONAIR", "NEVERMELTICE", { "DRAGONBREATH", "ICE_BEAM", "FLAMETHROWER", "SLAM" }),
  mon("DRAGONAIR", "MIRACLEBERRY", { "DRAGONBREATH", "SURF", "FIRE_BLAST", "THUNDER_WAVE" }),
  mon("KINGDRA", "LEFTOVERS", { "SURF", "ICE_BEAM", "DRAGONBREATH", "HYPER_BEAM" }),
}

-- The rival.  His first battle (RIVAL1_1_*) stays Crystal's.  The same
-- Pokemon in each of his three teams; only the starter's line changes.
local STARTERS = { "CHIKORITA", "CYNDAQUIL", "TOTODILE" }
local function rival(prefix, common, starter)
  for _, s in ipairs(STARTERS) do
    local rows = {}
    for i, row in ipairs(common) do rows[i] = row end
    rows[#rows + 1] = starter[s]
    T[prefix .. s] = rows
  end
end

-- Azalea (before Bugsy): 12, 14, 16.  Power up to 60.
rival("RIVAL1_2_", {
  mon("GASTLY", "BERRY", { "LICK", "HYPNOSIS", "GIGA_DRAIN", "CURSE" }),
  mon("ZUBAT", "BERRY", { "LEECH_LIFE", "BITE", "QUICK_ATTACK", "SUPERSONIC" }),
}, {
  CHIKORITA = mon("BAYLEEF", "MIRACLE_SEED", { "RAZOR_LEAF", "ANCIENTPOWER", "POISONPOWDER", "REFLECT" }),
  CYNDAQUIL = mon("QUILAVA", "CHARCOAL", { "EMBER", "QUICK_ATTACK", "SWIFT", "LEER" }),
  TOTODILE = mon("CROCONAW", "MYSTIC_WATER", { "WATER_GUN", "ANCIENTPOWER", "SCRATCH", "LEER" }),
})

-- Burned Tower (before Morty): 20, 18, 20, 22.  Power up to 80.
rival("RIVAL1_3_", {
  mon("HAUNTER", "BERRY", { "HYPNOSIS", "GIGA_DRAIN", "SHADOW_BALL", "CURSE" }),
  mon("MAGNEMITE", "MAGNET", { "THUNDERSHOCK", "SONICBOOM", "SUPERSONIC" }),
  mon("ZUBAT", "BERRY", { "BITE", "STEEL_WING", "CONFUSE_RAY", "LEECH_LIFE" }),
}, {
  CHIKORITA = mon("BAYLEEF", "MIRACLE_SEED", { "RAZOR_LEAF", "HEADBUTT", "POISONPOWDER", "SYNTHESIS" }),
  CYNDAQUIL = mon("QUILAVA", "CHARCOAL", { "EMBER", "HEADBUTT", "DIG", "QUICK_ATTACK" }),
  TOTODILE = mon("CROCONAW", "MYSTIC_WATER", { "WATER_GUN", "BITE", "HEADBUTT", "ICE_PUNCH" }),
})

-- Goldenrod Underground: 30, 28, 30, 32, 32.
rival("RIVAL1_4_", {
  mon("GOLBAT", "SHARP_BEAK", { "WING_ATTACK", "STEEL_WING", "CONFUSE_RAY", "BITE" }),
  mon("MAGNEMITE", "MAGNET", { "THUNDERBOLT", "THUNDER_WAVE", "SWIFT", "SUPERSONIC" }),
  mon("HAUNTER", "TWISTEDSPOON", { "HYPNOSIS", "PSYCHIC_M", "THUNDERBOLT", "NIGHT_SHADE" }),
  mon("SNEASEL", "BERRY", { "STRENGTH", "DIG", "QUICK_ATTACK", "SCREECH" }),
}, {
  CHIKORITA = mon("MEGANIUM", "MIRACLE_SEED", { "RAZOR_LEAF", "BODY_SLAM", "EARTHQUAKE", "SYNTHESIS" }),
  CYNDAQUIL = mon("TYPHLOSION", "CHARCOAL", { "FLAMETHROWER", "THUNDERPUNCH", "EARTHQUAKE", "QUICK_ATTACK" }),
  TOTODILE = mon("FERALIGATR", "MYSTIC_WATER", { "SURF", "EARTHQUAKE", "ICE_PUNCH", "ROCK_SLIDE" }),
})

-- Victory Road: 34, 36, 34-35, 35, 35, 38.
local function vr(magneton)
  return {
    mon("SNEASEL", "BERRY", { "STRENGTH", "DIG", "QUICK_ATTACK", "SCREECH" }),
    mon("GOLBAT", "SHARP_BEAK", { "WING_ATTACK", "STEEL_WING", "CONFUSE_RAY", "GIGA_DRAIN" }),
    mon("MAGNETON", "MAGNET", magneton),
    mon("HAUNTER", "TWISTEDSPOON", { "HYPNOSIS", "PSYCHIC_M", "THUNDERBOLT", "NIGHT_SHADE" }),
    mon("KADABRA", "TWISTEDSPOON", { "PSYCHIC_M", "RECOVER", "FIRE_PUNCH", "THUNDERPUNCH" }),
  }
end
local VR_STARTERS = {
  CHIKORITA = mon("MEGANIUM", "MIRACLE_SEED", { "RAZOR_LEAF", "BODY_SLAM", "EARTHQUAKE", "SYNTHESIS" }),
  CYNDAQUIL = mon("TYPHLOSION", "CHARCOAL", { "FLAMETHROWER", "THUNDERPUNCH", "EARTHQUAKE", "QUICK_ATTACK" }),
  TOTODILE = mon("FERALIGATR", "MYSTIC_WATER", { "SURF", "EARTHQUAKE", "ICE_PUNCH", "ROCK_SLIDE" }),
}
rival("RIVAL1_5_", vr({ "THUNDERBOLT", "THUNDER_WAVE", "TRI_ATTACK", "SUPERSONIC" }), VR_STARTERS)
-- His Totodile team's Magneton is 34, a level before Tri Attack.
T.RIVAL1_5_TOTODILE[3] = mon("MAGNETON", "MAGNET", { "THUNDERBOLT", "THUNDER_WAVE", "SWIFT", "SUPERSONIC" })

-- Mt. Moon: 41, 42, 41, 43, 43, 45.
local LATE_STARTERS = {
  CHIKORITA = mon("MEGANIUM", "MIRACLE_SEED", { "RAZOR_LEAF", "BODY_SLAM", "EARTHQUAKE", "SYNTHESIS" }),
  CYNDAQUIL = mon("TYPHLOSION", "CHARCOAL", { "FIRE_BLAST", "THUNDERPUNCH", "EARTHQUAKE", "QUICK_ATTACK" }),
  TOTODILE = mon("FERALIGATR", "MYSTIC_WATER", { "SURF", "EARTHQUAKE", "ICE_PUNCH", "ROCK_SLIDE" }),
}
rival("RIVAL2_1_", {
  mon("SNEASEL", "BERRY", { "STRENGTH", "DIG", "QUICK_ATTACK", "ICE_PUNCH" }),
  mon("GOLBAT", "SHARP_BEAK", { "WING_ATTACK", "STEEL_WING", "CONFUSE_RAY", "GIGA_DRAIN" }),
  mon("MAGNETON", "MAGNET", { "THUNDERBOLT", "TRI_ATTACK", "THUNDER_WAVE", "SUPERSONIC" }),
  mon("GENGAR", "LEFTOVERS", { "HYPNOSIS", "THUNDERBOLT", "ICE_PUNCH", "FIRE_PUNCH" }),
  mon("ALAKAZAM", "TWISTEDSPOON", { "PSYCHIC_M", "RECOVER", "FIRE_PUNCH", "THUNDERPUNCH" }),
}, LATE_STARTERS)

-- Indigo Plateau, after the League: 45, 48, 45, 46, 46, 50.
rival("RIVAL2_2_", {
  mon("SNEASEL", "BERRY", { "STRENGTH", "DIG", "QUICK_ATTACK", "ICE_PUNCH" }),
  mon("CROBAT", "SHARP_BEAK", { "WING_ATTACK", "STEEL_WING", "CONFUSE_RAY", "TOXIC" }),
  mon("MAGNETON", "MAGNET", { "THUNDERBOLT", "TRI_ATTACK", "THUNDER_WAVE", "SUPERSONIC" }),
  mon("GENGAR", "LEFTOVERS", { "HYPNOSIS", "THUNDERBOLT", "ICE_PUNCH", "FIRE_PUNCH" }),
  mon("ALAKAZAM", "TWISTEDSPOON", { "PSYCHIC_M", "RECOVER", "FIRE_PUNCH", "THUNDERPUNCH" }),
}, LATE_STARTERS)

return T
