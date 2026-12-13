-- MOVESETS GLEAMING's egg lists (docs/dev/moveset-plan.md, "The lists",
-- PR 11): Gleaming Crystal's own egg rows (its cart's teachables/Eggs.lua),
-- kept to Crystal's species and moves.  Gleaming wrote them as changes to a
-- line's list, and they are applied the same way to Crystal's: Crystal's
-- egg moves stay, a row's moves are added and its drops are taken out.
--
--   * `add`: the line's egg moves in the newer games, kept to the moves the
--     game has (Crystal's and this mod's);
--   * `ours`: moves Gleaming's level-up lists took out of the line that it
--     can learn no other way;
--   * `drop`: Crystal egg moves taken out of a line whose role is the other
--     side (a special attacker keeps its special and utility moves, and at
--     most one strong physical move).
--
-- Written for Crystal: Gleaming's merged moves are Crystal's own again
-- (Healing Light is Moonlight for the night lines, Nidoran, Vulpix and
-- Sneasel, and Synthesis for Paras; Feint Attack is Faint Attack, Fury
-- Strikes Fury Swipes, Bubble Beam BUBBLEBEAM); a stage Crystal lacks is left out of its
-- row; a move a row adds that Crystal's list already has, or drops that
-- Crystal's list never had, is not written.  The legendaries' rows are not
-- here: they cannot breed, and nothing in Crystal teaches an egg move any
-- other way.
--
-- Crystal reads a line's egg moves from its first stage (the species an egg
-- hatches as), so a row's list goes to the first stage of every species
-- named in it; the species are only there to say which line it is.
local EggLists = {}

EggLists.GLEAMING, EggLists.CRYSTAL = "GLEAMING", "CRYSTAL"

EggLists.LINES = {
  { "BULBASAUR IVYSAUR VENUSAUR", add = "CURSE TOXIC", ours = "ANCIENTPOWER" },
  { "CHARMANDER CHARMELEON CHARIZARD", add = "COUNTER IRON_TAIL" },
  { "SQUIRTLE WARTORTLE BLASTOISE", ours = "CLOSE_COMBAT" },
  { "CATERPIE METAPOD BUTTERFREE", ours = "AGILITY HYPNOSIS" },
  { "SPEAROW FEAROW", add = "STEEL_WING" },
  { "EKANS ARBOK", add = "SUCKER_PUNCH", ours = "HAZE" },
  { "SANDSHREW SANDSLASH", add = "CURSE HONE_CLAWS ICE_SHARD MIRROR_COAT MUD_SLAP", ours = "MAGNITUDE SUPER_FANG" },
  { "NIDORAN_F NIDORINA NIDOQUEEN", ours = "MOONLIGHT OUTRAGE" },
  { "NIDORAN_M NIDORINO NIDOKING", add = "SUCKER_PUNCH THRASH", ours = "MOONLIGHT OUTRAGE" },
  { "VULPIX NINETALES", add = "MOONBLAST", ours = "MOONLIGHT NIGHT_SHADE" },
  { "ZUBAT GOLBAT CROBAT", add = "CURSE", ours = "AIR_SLASH HAZE" },
  { "ODDISH GLOOM VILEPLUME BELLOSSOM", add = "LEECH_SEED", ours = "HEAL_BELL PLAY_ROUGH" },
  { "PARAS PARASECT", add = "BUG_BITE ENDURE", ours = "SYNTHESIS" },
  { "VENONAT VENOMOTH", add = "BUG_BITE VENOSHOCK" },
  { "DIGLETT DUGTRIO", add = "HONE_CLAWS THRASH", ours = "MAGNITUDE" },
  { "MEOWTH PERSIAN", add = "CURSE DOUBLE_EDGE", ours = "BUBBLEBEAM COUNTER NASTY_PLOT POWER_GEM" },
  { "PSYDUCK GOLDUCK", ours = "NASTY_PLOT" },
  { "MANKEY PRIMEAPE", add = "CURSE" },
  { "GROWLITHE ARCANINE", add = "DOUBLE_EDGE", ours = "BATON_PASS DRAGON_DANCE OUTRAGE REVERSAL" },
  { "POLIWAG POLIWHIRL POLITOED POLIWRATH", ours = "GROWTH LOW_KICK" },
  { "ABRA KADABRA ALAKAZAM", ours = "BATON_PASS CONFUSE_RAY FUTURE_SIGHT" },
  { "MACHOP MACHOKE MACHAMP", add = "COUNTER", ours = "REVERSAL" },
  { "BELLSPROUT WEEPINBELL VICTREEBEL", add = "SUCKER_PUNCH" },
  { "TENTACOOL TENTACRUEL", ours = "BARRIER HYDRO_PUMP POWER_WHIP" },
  { "GEODUDE GRAVELER GOLEM", add = "COUNTER CURSE DYNAMICPUNCH ENDURE ZAP_CANNON", ours = "ANCIENTPOWER MAGNITUDE" },
  { "PONYTA RAPIDASH", add = "DOUBLE_EDGE", ours = "LOW_KICK" },
  { "MAGNEMITE MAGNETON", add = "EXPLOSION", ours = "BARRIER MIRROR_COAT QUICK_ATTACK" },
  { "FARFETCH_D", add = "COUNTER CURSE DOUBLE_EDGE", ours = "AIR_SLASH HI_JUMP_KICK MUD_SLAP" },
  { "DODUO DODRIO", ours = "HI_JUMP_KICK REVERSAL" },
  { "GRIMER MUK", add = "CURSE", ours = "TOXIC_SPIKES" },
  { "SHELLDER CLOYSTER", ours = "BITE PIN_MISSILE TOXIC_SPIKES" },
  { "GASTLY HAUNTER GENGAR", add = "TOXIC" },
  { "ONIX STEELIX", add = "ROLLOUT", ours = "ANCIENTPOWER" },
  { "DROWZEE HYPNO", add = "FIRE_PUNCH ICE_PUNCH PSYCHO_CUT THUNDERPUNCH",
    ours = "FUTURE_SIGHT LOW_KICK NASTY_PLOT" },
  { "KRABBY KINGLER", add = "ANCIENTPOWER NIGHT_SLASH SLASH" },
  { "VOLTORB ELECTRODE", add = "LEECH_SEED", ours = "BUG_BUZZ" },
  { "EXEGGCUTE EXEGGUTOR", add = "CURSE POISONPOWDER SLEEP_POWDER STUN_SPORE", ours = "LOW_KICK POWER_WHIP" },
  { "CUBONE MAROWAK", add = "CURSE", ours = "LOW_KICK MAGNITUDE OUTRAGE REVERSAL" },
  { "LICKITUNG", add = "CURSE" },
  { "KOFFING WEEZING", add = "CURSE" },
  { "RHYHORN RHYDON", add = "CURSE", ours = "ANCIENTPOWER CLOSE_COMBAT OUTRAGE" },
  { "TANGELA", ours = "BATON_PASS GROWTH PAIN_SPLIT" },
  { "KANGASKHAN", add = "COUNTER DOUBLE_EDGE", ours = "LOW_KICK MACH_PUNCH REVERSAL" },
  { "GOLDEEN SEAKING", add = "MUD_SLAP" },
  { "STARYU STARMIE", ours = "HYPNOSIS PAIN_SPLIT" },
  { "SCYTHER SCIZOR", ours = "AIR_SLASH CRUNCH GLARE" },
  { "PINSIR", add = "THRASH", ours = "OUTRAGE" },
  { "TAUROS", add = "CURSE", ours = "OUTRAGE QUICK_ATTACK" },
  { "MAGIKARP GYARADOS", ours = "HURRICANE HYDRO_PUMP OUTRAGE" },
  { "LAPRAS", add = "ANCIENTPOWER CURSE", ours = "HYDRO_PUMP OUTRAGE" },
  { "EEVEE JOLTEON VAPOREON FLAREON ESPEON UMBREON", add = "CURSE MUD_SLAP", ours = "PLAY_ROUGH REVERSAL" },
  { "PORYGON PORYGON2", ours = "BARRIER GROWTH MIRROR_COAT PAIN_SPLIT" },
  { "OMANYTE OMASTAR", add = "BITE", ours = "ICICLE_SPEAR" },
  { "KABUTO KABUTOPS", ours = "ANCIENTPOWER LOW_KICK NIGHT_SLASH SHELL_SMASH" },
  { "AERODACTYL", add = "CURSE DRAGONBREATH", ours = "ANCIENTPOWER" },
  { "DRATINI DRAGONAIR DRAGONITE", add = "DRAGONBREATH", ours = "BARRIER CLOSE_COMBAT HURRICANE" },
  { "CHIKORITA BAYLEEF MEGANIUM", ours = "OUTRAGE" },
  -- Gleaming's Typhlosion: Extrasensory, Flare Blitz and Calm Mind, nothing
  -- else (Crystal's Submission goes the way of the other weak physical moves).
  { "CYNDAQUIL QUILAVA TYPHLOSION", ours = "CALM_MIND EXTRASENSORY FLARE_BLITZ",
    drop = "FORESIGHT FURY_SWIPES QUICK_ATTACK REVERSAL SUBMISSION THRASH" },
  { "TOTODILE CROCONAW FERALIGATR", add = "COUNTER" },
  { "SENTRET FURRET", ours = "AMNESIA" },
  { "LEDYBA LEDIAN", add = "BUG_BITE BUG_BUZZ COUNTER ENDURE", ours = "AIR_SLASH BARRIER" },
  { "SPINARAK ARIADOS", ours = "GROWTH" },
  { "CHINCHOU LANTURN", add = "SUCKER_PUNCH", ours = "HYDRO_PUMP LIGHT_SCREEN REVERSAL" },
  { "PICHU PIKACHU RAICHU", ours = "EXTREMESPEED MUD_SLAP PETAL_DANCE SING" },
  { "CLEFFA CLEFAIRY CLEFABLE", ours = "PLAY_ROUGH" },
  { "IGGLYBUFF JIGGLYPUFF WIGGLYTUFF", add = "ROLLOUT", ours = "NASTY_PLOT PLAY_ROUGH" },
  { "TOGEPI TOGETIC", add = "AERIAL_ACE", ours = "EXTREMESPEED HEAL_BELL HURRICANE PLAY_ROUGH SING" },
  { "NATU XATU", ours = "FUTURE_SIGHT RECOVER", drop = "DRILL_PECK FAINT_ATTACK QUICK_ATTACK STEEL_WING" },
  { "MAREEP FLAAFFY AMPHAROS", ours = "OUTRAGE" },
  { "AIPOM", add = "IRON_TAIL", ours = "NASTY_PLOT" },
  { "SUNKERN SUNFLORA", add = "CURSE ENCORE LEECH_SEED", ours = "AGILITY" },
  { "YANMA", ours = "BATON_PASS", drop = "LEECH_LIFE REVERSAL" },
  { "WOOPER QUAGSIRE", add = "CURSE HAZE", ours = "BELLY_DRUM GUNK_SHOT" },
  { "MURKROW", ours = "BATON_PASS NASTY_PLOT" },
  { "MISDREAVUS", add = "CURSE SUCKER_PUNCH", ours = "PERISH_SONG" },
  { "GIRAFARIG", ours = "CRUNCH" },
  { "PINECO FORRETRESS", add = "COUNTER", ours = "AGILITY REVERSAL" },
  { "DUNSPARCE", add = "AQUA_TAIL CURSE HEADBUTT", ours = "HURRICANE OUTRAGE REVERSAL" },
  { "GLIGAR", add = "DOUBLE_EDGE" },
  { "SNUBBULL GRANBULL", add = "COUNTER" },
  { "QWILFISH", add = "AQUA_JET AQUA_TAIL", ours = "HYDRO_PUMP PAIN_SPLIT REVERSAL" },
  { "SHUCKLE", add = "TOXIC", ours = "REVERSAL" },
  { "HERACROSS", add = "DOUBLE_EDGE NIGHT_SLASH SEISMIC_TOSS", ours = "REVERSAL" },
  { "SNEASEL", add = "NIGHT_SLASH", ours = "LOW_KICK MOONLIGHT NASTY_PLOT" },
  { "TEDDIURSA URSARING", add = "DOUBLE_EDGE" },
  { "SLUGMA MAGCARGO", add = "ROLLOUT", ours = "PAIN_SPLIT" },
  { "SWINUB PILOSWINE", add = "CURSE DOUBLE_EDGE", ours = "AMNESIA MAGNITUDE REVERSAL" },
  { "CORSOLA", add = "CURSE DESTINY_BOND", ours = "HYDRO_PUMP NIGHT_SHADE PERISH_SONG REVERSAL" },
  { "REMORAID OCTILLERY", ours = "POWER_WHIP" },
  { "DELIBIRD", add = "COUNTER ICE_SHARD", ours = "BELLY_DRUM HURRICANE SING" },
  { "SKARMORY", add = "CURSE NIGHT_SLASH ROOST", ours = "AIR_SLASH" },
  { "HOUNDOUR HOUNDOOM", add = "SUCKER_PUNCH", drop = "COUNTER PURSUIT RAGE REVERSAL" },
  { "PHANPY DONPHAN", add = "COUNTER", ours = "MAGNITUDE" },
  { "STANTLER", add = "MEGAHORN THRASH", ours = "HI_JUMP_KICK MUD_SLAP" },
  { "TYROGUE HITMONCHAN HITMONLEE HITMONTOP", add = "COUNTER VACUUM_WAVE" },
  { "SMOOCHUM JYNX", ours = "PERISH_SONG PETAL_DANCE" },
  { "ELEKID ELECTABUZZ", add = "DYNAMICPUNCH", ours = "CLOSE_COMBAT" },
  -- Gleaming's Magmortar: Flare Blitz is its one physical move (Crystal's Mega
  -- Punch goes with Cross Chop and Karate Chop).
  { "MAGBY MAGMAR", ours = "FLARE_BLITZ HAZE", drop = "CROSS_CHOP KARATE_CHOP MEGA_PUNCH" },
  { "MILTANK", add = "CURSE DOUBLE_EDGE" },
  { "LARVITAR PUPITAR TYRANITAR", add = "CURSE", ours = "CLOSE_COMBAT LOW_KICK" },
  { "MARILL AZUMARILL", add = "AQUA_JET SING", ours = "CLOSE_COMBAT PLAY_ROUGH" },
  { "SUDOWOODO", add = "CURSE HEADBUTT ROLLOUT", ours = "ANCIENTPOWER CLOSE_COMBAT REVERSAL SPIKES" },
  { "MR__MIME", ours = "SUCKER_PUNCH" },
  { "CHANSEY BLISSEY", add = "SEISMIC_TOSS" },
  { "SNORLAX", ours = "CLOSE_COMBAT OUTRAGE" },
  { "MANTINE", add = "CONFUSE_RAY", ours = "AQUA_JET" },
}

local function words(s)
  local out = {}
  for w in (s or ""):gmatch("%S+") do out[#out + 1] = w end
  return out
end
EggLists.words = words

-- The species each one evolves from, read from the game's own data.
local function parents(pokemon)
  local from = {}
  for id, def in pairs(pokemon) do
    if type(def) == "table" then
      for _, evo in ipairs(def.evolutions or {}) do
        if evo.into and from[evo.into] == nil then from[evo.into] = id end
      end
    end
  end
  return from
end

local function firstStage(from, species)
  local seen = {}
  while from[species] and not seen[species] do
    seen[species] = true
    species = from[species]
  end
  return species
end

-- The first stage of `species`' line in `pokemon` (the species whose
-- `eggMoves` the line's eggs read): Pichu for Raichu, Cyndaquil for
-- Typhlosion, the species itself for a first stage.
function EggLists.firstStage(pokemon, species)
  if type(pokemon) ~= "table" then return species end
  return firstStage(parents(pokemon), species)
end

-- The rows by first stage: { [species] = { add = { move... }, drop = { [move] = true } } }.
-- A species the game does not have is skipped.
function EggLists.byFirstStage(pokemon)
  local from = parents(pokemon)
  local out = {}
  for _, row in ipairs(EggLists.LINES) do
    local firsts = {}
    for _, species in ipairs(words(row[1])) do
      if type(pokemon[species]) == "table" then firsts[firstStage(from, species)] = true end
    end
    for species in pairs(firsts) do
      local entry = out[species] or { add = {}, drop = {} }
      out[species] = entry
      for _, field in ipairs({ "add", "ours" }) do
        for _, move in ipairs(words(row[field])) do entry.add[#entry.add + 1] = move end
      end
      for _, move in ipairs(words(row.drop)) do entry.drop[move] = true end
    end
  end
  return out
end

-- Crystal's list with a row's changes: Crystal's order, its drops gone, the
-- new moves after it, each move once.
local function withRow(crystal, entry)
  local out, have = {}, {}
  for _, move in ipairs(crystal) do
    if not entry.drop[move] and not have[move] then out[#out + 1] = move; have[move] = true end
  end
  for _, move in ipairs(entry.add) do
    if not have[move] then out[#out + 1] = move; have[move] = true end
  end
  return out
end

local function copy(list)
  local out = {}
  for i, v in ipairs(list or {}) do out[i] = v end
  return out
end

-- A switcher over `data` (the merged game data), like Movesets': Crystal's
-- list of every species touched is kept the first time, so CRYSTAL puts it
-- back and switching never loses a move.
function EggLists.new(data)
  local self = { crystal = {}, mode = nil }

  function self.apply(mode)
    local pokemon = data and data.pokemon
    if type(pokemon) ~= "table" then return false end
    self.rows = self.rows or EggLists.byFirstStage(pokemon)
    for species, entry in pairs(self.rows) do
      local def = pokemon[species]
      if self.crystal[species] == nil then self.crystal[species] = copy(def.eggMoves) end
      if mode == EggLists.CRYSTAL then
        def.eggMoves = copy(self.crystal[species])
      else
        def.eggMoves = withRow(self.crystal[species], entry)
      end
    end
    self.mode = mode
    return true
  end

  return self
end

return EggLists
