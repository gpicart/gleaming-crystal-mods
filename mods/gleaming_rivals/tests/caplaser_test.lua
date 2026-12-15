-- Cap and Laser as trainers (docs/dev/cap-laser-plan.md, pull request 1):
-- src/CapLaserTeams.lua and src/CapLaserTrainer.lua.  Pure Lua, no ROM.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Teams = require("mods.gleaming_rivals.src.CapLaserTeams")
local Trainer = require("mods.gleaming_rivals.src.CapLaserTrainer")

-- Crystal's own moves and items these sets may use, typed from
-- pokecrystal's constants (no ROM data).
local CRYSTAL_MOVES = {}
for id in ([[TACKLE GROWL THUNDER_WAVE LEER WATER_GUN CONFUSION DISABLE REFLECT SPARK HEAL_BELL BITE
  RAPID_SPIN AURORA_BEAM ROAR RECOVER SLASH WING_ATTACK AGILITY DRAGON_RAGE PSYBEAM NIGHT_SHADE
  THUNDERPUNCH CONFUSE_RAY WATERFALL PROTECT ICE_BEAM HAZE SWORDS_DANCE PSYCHIC_M SHADOW_BALL THUNDER
  EARTHQUAKE OUTRAGE EXTREMESPEED FIRE_PUNCH HYDRO_PUMP SURF SCRATCH EMBER SMOKESCREEN LICK HYPNOSIS
  MEAN_LOOK QUICK_ATTACK TOXIC HEADBUTT ROCK_SLIDE SCARY_FACE METAL_CLAW THRASH DRAGONBREATH CRUNCH
  ICE_PUNCH FLAMETHROWER SLUDGE_BOMB THUNDERBOLT FAINT_ATTACK MOONLIGHT WING_ATTACK MAGNITUDE BARRIER
  SWIFT IRON_TAIL FLAME_WHEEL DYNAMICPUNCH ANCIENTPOWER DREAM_EATER FURY_CUTTER BUBBLEBEAM STEEL_WING
  SCREECH]]):gmatch("%S+") do CRYSTAL_MOVES[id] = true end
local CRYSTAL_ITEMS = {}
for id in ([[BERRY GOLD_BERRY MIRACLEBERRY FOCUS_BAND MYSTIC_WATER LEFTOVERS DRAGON_FANG METAL_COAT
  TWISTEDSPOON MAGNET HARD_STONE CHARCOAL SPELL_TAG]]):gmatch("%S+") do CRYSTAL_ITEMS[id] = true end

-- Gleaming's sizes: two, then six from Ecruteak on (Cap's Route 36: three).
do
  local sizes = { cap = { 2, 3, 6, 6, 6, 6 }, laser = { 2, 6, 6, 6, 6 } }
  for key, list in pairs(sizes) do
    T.eq(#Teams.battles(key), #list, key .. ": number of battles")
    for n, size in ipairs(list) do
      T.eq(#Teams.party(key, n), size, ("%s %d: %d Pokemon"):format(key, n, size))
    end
  end
  T.eq(Teams.party("cap", 7), nil, "no Cap 7")
  T.eq(Teams.party("kris", 1), nil, "only Cap and Laser")
end

-- The Crystal version: Crystal's moves only, no repeats, one to four;
-- Crystal's items; the Gleaming version keeps every written move.
do
  for _, key in ipairs(Teams.KEYS) do
    for n in ipairs(Teams.battles(key)) do
      for _, mon in ipairs(Teams.party(key, n)) do
        local label = ("%s %d %s"):format(key, n, mon.species)
        T.check(#mon.moves >= 1 and #mon.moves <= 4, label .. ": 1-4 moves")
        local seen = {}
        for _, id in ipairs(mon.moves) do
          T.check(CRYSTAL_MOVES[id] == true, label .. ": Crystal move " .. id)
          T.check(not seen[id], label .. ": no repeat " .. id)
          seen[id] = true
        end
        T.check(#mon.gleamingMoves >= #mon.moves, label .. ": Gleaming set kept")
        for _, id in ipairs(mon.gleamingMoves) do
          T.check(CRYSTAL_MOVES[id] or Teams.MODERN[id], label .. ": known move " .. id)
        end
        if mon.item then T.check(CRYSTAL_ITEMS[mon.item] == true, label .. ": Crystal item " .. mon.item) end
      end
    end
  end
end

-- Stand-ins: the species' own first, then the move's; never one the set has.
do
  T.eq(table.concat(Teams.crystalMoves({ "SCALD", "ICE_BEAM", "HAZE", "RECOVER" }, "VAPOREON"), " "),
    "SURF ICE_BEAM HAZE RECOVER", "Scald is Surf")
  T.eq(table.concat(Teams.crystalMoves({ "BULLET_PUNCH", "X_SCISSOR", "SWORDS_DANCE", "ROOST" }, "SCIZOR"), " "),
    "QUICK_ATTACK STEEL_WING SWORDS_DANCE AGILITY", "Scizor's own stand-ins")
  T.eq(table.concat(Teams.crystalMoves({ "THUNDER", "DRAGON_PULSE", "POWER_GEM", "THUNDER_WAVE" }, "AMPHAROS"), " "),
    "THUNDER IRON_TAIL FIRE_PUNCH THUNDER_WAVE", "Ampharos")
  T.eq(table.concat(Teams.crystalMoves({ "DARK_PULSE", "TOXIC", "HEALINGLIGHT", "PROTECT" }, "UMBREON"), " "),
    "FAINT_ATTACK TOXIC MOONLIGHT PROTECT", "Polished's names are Crystal's")
  T.eq(table.concat(Teams.crystalMoves({ "THUNDERPUNCH", "POWER_GEM", "CONFUSE_RAY", "THUNDER_WAVE" }, "AMPHAROS"),
    " "), "THUNDERPUNCH FIRE_PUNCH CONFUSE_RAY THUNDER_WAVE", "a stand-in the set has is skipped")
  T.eq(Teams.crystalItem("LIFE_ORB", "GENGAR"), "SPELL_TAG", "Life Orb: the type's booster")
  T.eq(Teams.crystalItem("FOCUS_SASH", "ALAKAZAM"), "FOCUS_BAND", "Focus Sash: Focus Band")
  T.eq(Teams.crystalItem("LEFTOVERS", "UMBREON"), "LEFTOVERS", "Crystal's own kept")
end

-- EVs: legal spreads; the first battles 40 in all, evenly.
do
  for _, key in ipairs(Teams.KEYS) do
    for n in ipairs(Teams.battles(key)) do
      for _, mon in ipairs(Teams.party(key, n)) do
        if mon.evs then
          local total = 0
          for _, v in pairs(mon.evs) do
            T.check(v <= 252, ("%s %d %s: 252 a stat"):format(key, n, mon.species))
            total = total + v
          end
          T.check(total <= 510, ("%s %d %s: 510 in all"):format(key, n, mon.species))
        end
      end
    end
  end
  local first = Teams.party("cap", 1)[1].evs
  T.eq(first.hp + first.attack + first.defense + first.speed + first.specialAttack + first.specialDefense, 36,
    "40 spread evenly (6 each)")
  T.eq(Teams.party("cap", 2)[1].evs, nil, "Route 36: Crystal's own")
  T.eq(Teams.party("laser", 5)[1].evs.specialDefense, 252, "Lavender's Umbreon as written")
end

-- The classes: one member per battle, in order.
do
  local list, numbers = Teams.rows("cap", "CAP")
  T.eq(#list, 6, "Cap: six members")
  T.eq(numbers.CAP3, 3, "CAP3 is member 3")
  T.eq(list[1].trainerType, "TRAINERTYPE_ITEM_MOVES", "written moves and items")
  T.eq(list[1].party[2].item, "BERRY", "Oran Berry is Berry")
  local registered = {}
  Trainer.register({ register = function(_, id, rec) registered[id] = rec end })
  T.eq(registered.CAP.index, 242, "CAP class 242")
  T.eq(registered.LASER.index, 243, "LASER class 243")
  T.eq(registered.LASER.name, "RIVAL", "shown as RIVAL")
  T.eq(#registered.LASER.trainers, 5, "Laser: five members")
  local m = Trainer.member("laser", 4)
  T.eq(m.class, 243, "member's class")
  T.eq(m.member, 4, "member 4")
  T.eq(m.id, "LASER4", "its id")
  T.eq(Trainer.member("laser", 6), nil, "no Laser 6")
  T.eq(Trainer.battleMusic("cap", 4), "Music_GleamingCapBattle", "Cap's own battle theme")
  T.eq(Trainer.battleMusic("cap", 5), "Music_GleamingCapChampion", "his bigger one from Route 26")
  T.eq(Trainer.encounterSong("cap"), "Music_GleamingCapEncounter", "Cap's own walk-up song")
  T.eq(Trainer.encounterSong("laser"), "Music_GleamingLaserEncounter", "Laser's own walk-up song")
  T.eq(Trainer.battleMusic("laser", 4), "Music_GleamingLaserChampion", "Laser's bigger one from Blackthorn")
  T.eq(Trainer.battleMusic("laser", 3), "Music_GleamingLaserBattle", "Laser's own before")
end

-- Dressing: Gleaming's moves when the game has them all, nicknames, EVs.
do
  local function party(key, n)
    local out = {}
    for i, row in ipairs(Teams.party(key, n)) do
      local moves = {}
      for s, id in ipairs(row.moves) do moves[s] = { id = id, pp = 1, maxPp = 1 } end
      out[i] = { species = row.species, level = row.level, moves = moves }
    end
    return out
  end
  local all = {}
  for id in pairs(CRYSTAL_MOVES) do all[id] = { pp = 10 } end
  local crystal = Trainer.dress("CAP", "CAP4", party("cap", 4), { moves = all })
  T.eq(crystal[1].moves[1].id, "SURF", "no Gleaming Moveset: Crystal's set stays")
  T.eq(crystal[1].nickname, "MONSOON", "Vaporeon is MONSOON")
  for id in pairs(Teams.MODERN) do all[id] = { pp = 15 } end
  local evsSet = {}
  local modern = Trainer.dress("CAP", "CAP6", party("cap", 6), {
    moves = all, setEvs = function(_, evs) evsSet[#evsSet + 1] = evs end,
  })
  T.eq(modern[1].moves[1].id, "SCALD", "with Gleaming Moveset: Scald")
  T.eq(modern[1].moves[1].maxPp, 15, "its PP")
  T.eq(#evsSet, 6, "EVs for all six")
  T.eq(modern[3].gleamingTeamRow.evs.attack, 252, "Difficulty's own spread")
  local laser = Trainer.dress("LASER", 2, party("laser", 2), { moves = all })
  T.eq(laser[3].nickname, "HURRICANE", "Larvitar is HURRICANE")
  T.eq(laser[3].moves[4].id, "BULLDOZE", "by member number too")
  T.eq(Trainer.dress("KRIS", "KRIS1_CYNDAQUIL", { 1 }, {})[1], 1, "not theirs: untouched")
  -- Gleaming's natures, with Gleaming Natures.
  local named = {}
  local function setNature(mon, name) named[#named + 1] = mon.species .. "=" .. name end
  Trainer.dress("CAP", "CAP3", party("cap", 3), { moves = all, setNature = setNature })
  T.eq(#named, 0, "Cap's third battle: none written")
  Trainer.dress("CAP", "CAP5", party("cap", 5), { moves = all, setNature = setNature })
  T.eq(table.concat(named, ","), "VAPOREON=BOLD,ALAKAZAM=TIMID,AMPHAROS=MODEST,BLASTOISE=MODEST",
    "Cap's fifth: Gleaming's four")
  named = {}
  Trainer.dress("LASER", "LASER5", party("laser", 5), { moves = all, setNature = setNature })
  T.eq(table.concat(named, ","),
    "UMBREON=CALM,FERALIGATR=ADAMANT,TYRANITAR=ADAMANT,DRAGONITE=ADAMANT,CHARIZARD=TIMID,GENGAR=TIMID",
    "Laser's last: all six")
  named = {}
  Trainer.dress("CAP", "CAP6", party("cap", 6), { moves = all })
  T.eq(#named, 0, "no Gleaming Natures: nothing written")
  for _, key in ipairs(Teams.KEYS) do
    for n in ipairs(Teams.battles(key)) do
      for _, row in ipairs(Teams.party(key, n)) do
        if row.nature then
          T.check(row.nature:match("^%u+$") ~= nil, key .. n .. ": a nature name " .. row.nature)
        end
      end
    end
  end
  for _, key in ipairs(Teams.KEYS) do
    for _, name in pairs(Teams.NICKNAMES[key]) do
      T.check(#name <= 10, key .. ": nickname fits " .. name)
    end
  end
end

-- At game.ready: Silver's AI, the songs, the portrait and colours, bosses.
do
  local data = {
    trainers = { classes = { RIVAL1 = { attributes = { 1 } }, CAP = {}, LASER = {} } },
    gen2MenuGfx = { battleHud = { trainerPics = { COOLTRAINERM = "ct.png", BOARDER = "boarder.png" } } },
    gen2Palettes = { trainers = {} },
  }
  local S = { BOSS_CLASSES = {}, NO_RAISE_PREFIXES = {} }
  local D = { BOSS_CLASSES = {}, UNTOUCHED_PREFIXES = {}, OWN_BAG_CLASSES = {} }
  local mods = {
    gleaming_scaling = { exports = { Scaling = S } },
    gleaming_difficulty = { exports = { Difficulty = D } },
  }
  local find = function(id) return mods[id] end
  Trainer.ready(data, find)
  Trainer.ready(data, find)
  local c = data.trainers.classes
  T.eq(c.CAP.pic, "ct.png", "Cap wears Cooltrainer's picture")
  T.eq(c.LASER.pic, "boarder.png", "Laser the Boarder's")
  T.eq(c.CAP.attributes[1], 1, "Silver's AI")
  T.eq(c.LASER.encounterMusic, "Music_LookMysticalMan", "no Laser songs in the game: Crystal's walk-up song")
  T.eq(c.LASER.battleTheme, "Music_KantoGymBattle", "and Kanto's gym leader theme")
  T.eq(Trainer.battleMusic("laser", 4), "Music_ChampionBattle", "and the champion's for Laser")
  T.eq(c.CAP.encounterMusic, "Music_LookMysticalMan", "no Cap songs in the game: Crystal's walk-up song")
  T.eq(c.CAP.battleTheme, "Music_JohtoGymBattle", "and Crystal's battle theme")
  T.eq(Trainer.battleMusic("cap", 5), "Music_ChampionBattle", "and the champion's")
  T.eq(data.gen2Palettes.trainers.LASER[2][3], 181, "Laser's jacket purple")
  T.check(S.BOSS_CLASSES.CAP and D.BOSS_CLASSES.LASER, "bosses")
  T.check(D.OWN_BAG_CLASSES.CAP and D.OWN_BAG_CLASSES.LASER, "their own bag per battle")
  T.eq(#D.UNTOUCHED_PREFIXES, 2, "first battles never toughened (added once)")
  T.eq(#S.NO_RAISE_PREFIXES, 0, "but scaled, as in Gleaming")
  Trainer.ready(data, function() return nil end)
  T.check(true, "alone: no error")

  -- With their songs registered: their own, the walk-up songs in musicOrder once.
  local songs = {
    Music_GleamingCapBattle = {}, Music_GleamingCapChampion = {}, Music_GleamingCapEncounter = {},
    Music_GleamingLaserBattle = {}, Music_GleamingLaserChampion = {}, Music_GleamingLaserEncounter = {},
  }
  local withSongs = {
    trainers = { classes = { RIVAL1 = { attributes = { 1 } }, CAP = {}, LASER = {} } },
    audio = { songs = songs, musicOrder = { "Music_Nothing", "Music_LookMysticalMan" } },
  }
  Trainer.ready(withSongs, find)
  Trainer.ready(withSongs, find)
  local order = withSongs.audio.musicOrder
  T.eq(#order, 4, "the walk-up songs added once")
  T.eq(order[3], "Music_GleamingCapEncounter", "past Crystal's songs")
  T.eq(order[4], "Music_GleamingLaserEncounter", "Laser's after Cap's")
  T.eq(withSongs.trainers.classes.LASER.encounterMusic, "Music_GleamingLaserEncounter", "Laser walks up to his song")
  T.eq(withSongs.trainers.classes.LASER.battleTheme, "Music_GleamingLaserBattle", "and battles to his own")
  T.eq(withSongs.trainers.classes.CAP.encounterMusic, "Music_GleamingCapEncounter", "Cap walks up to his song")
  T.eq(withSongs.trainers.classes.CAP.battleTheme, "Music_GleamingCapBattle", "and battles to his own")
  T.eq(Trainer.battleMusic("cap", 6), "Music_GleamingCapChampion", "the bigger one for Vermilion")
end

-- Laser's purple: the middle colour of his objects.
do
  local red = { { 255, 255, 255 }, { 248, 184, 136 }, { 232, 80, 48 }, { 0, 0, 0 } }
  local purple = Trainer.objectColors("laser", red)
  T.eq(purple[3][1] * 1000000 + purple[3][2] * 1000 + purple[3][3], 144064200, "Laser's jacket purple")
  T.eq(red[3][1], 232, "the palette itself untouched")
  T.eq(purple[2], red[2], "his skin kept")
  T.eq(Trainer.objectColors("cap", red), red, "Cap keeps the blue palette")
end

T.finish("gleaming_rivals caplaser")
