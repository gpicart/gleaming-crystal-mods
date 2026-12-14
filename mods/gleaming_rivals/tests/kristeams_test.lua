-- Gleaming Rivals PR 2 (docs/dev/rivals-plan.md): Kris as a trainer
-- (src/KrisTeams.lua, src/KrisTrainer.lua).  Pure Lua, no ROM; the real
-- battle, legality and portrait are the driver's (tests/drivers/trainer.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local KrisTeams = require("mods.gleaming_rivals.src.KrisTeams")
local KrisTrainer = require("mods.gleaming_rivals.src.KrisTrainer")

-- Kris takes the starter weak against the player's.
do
  T.eq(KrisTeams.krisStarter("CYNDAQUIL"), "CHIKORITA", "Cyndaquil: Kris takes Chikorita")
  T.eq(KrisTeams.krisStarter("TOTODILE"), "CYNDAQUIL", "Totodile: Cyndaquil")
  T.eq(KrisTeams.krisStarter("CHIKORITA"), "TOTODILE", "Chikorita: Totodile")
end

-- The starter evolves at Crystal's levels.
do
  T.eq(KrisTeams.stage("CHIKORITA", 15), "CHIKORITA", "Chikorita at 15")
  T.eq(KrisTeams.stage("CHIKORITA", 16), "BAYLEEF", "Bayleef at 16")
  T.eq(KrisTeams.stage("CHIKORITA", 32), "MEGANIUM", "Meganium at 32")
  T.eq(KrisTeams.stage("CYNDAQUIL", 14), "QUILAVA", "Quilava at 14")
  T.eq(KrisTeams.stage("CYNDAQUIL", 36), "TYPHLOSION", "Typhlosion at 36")
  T.eq(KrisTeams.stage("TOTODILE", 18), "CROCONAW", "Croconaw at 18")
  T.eq(KrisTeams.stage("TOTODILE", 30), "FERALIGATR", "Feraligatr at 30")
end

-- Team sizes follow the plan (never more than Silver at the same point).
do
  local sizes = { 1, 3, 4, 5, 5, 6, 6, 6 }
  for n, size in ipairs(sizes) do
    local party = KrisTeams.party(n, "CHIKORITA", false)
    T.eq(#party, size, ("meeting %d: %d Pokemon"):format(n, size))
    T.check(party[#party].species:find("^[A-Z]") ~= nil, ("meeting %d: starter last"):format(n))
  end
  local first = KrisTeams.party(1, "TOTODILE", false)[1]
  T.eq(first.species, "TOTODILE", "meeting 1: the starter alone")
  T.eq(first.level, 5, "at 5")
  T.eq(first.moves, nil, "Crystal's level-up moves")
  T.eq(KrisTeams.HARD[1], nil, "meeting 1 has no HARD team")
  T.eq(KrisTeams.party(9, "CHIKORITA", false), nil, "no meeting 9")
end

-- HARD sets: written moves and an item for every member.
do
  for n = 2, KrisTeams.MEETINGS do
    for _, starter in ipairs(KrisTeams.STARTERS) do
      for _, mon in ipairs(KrisTeams.party(n, starter, true)) do
        T.check(type(mon.moves) == "table" and #mon.moves >= 1 and mon.item ~= nil,
          ("meeting %d %s: %s has moves and an item"):format(n, starter, mon.species))
      end
    end
  end
end

-- The class's list: 8 meetings x 3 starters + 7 HARD x 3 = 45, numbered.
do
  local list, numbers = KrisTeams.rows("KRIS", "KRIS")
  T.eq(#list, 45, "45 rows")
  T.eq(KrisTeams.memberId("KRIS", 3, "CHIKORITA", true), "KRIS3_CHIKORITA_HARD", "member id")
  T.eq(list[numbers.KRIS1_CHIKORITA].id, "KRIS1_CHIKORITA", "numbers point at their rows")
  T.eq(list[numbers.KRIS8_TOTODILE_HARD].trainerType, "TRAINERTYPE_ITEM_MOVES", "HARD rows carry moves")
  for i, row in ipairs(list) do
    if row.index ~= i then T.check(false, "row index = place") break end
  end
end

-- member(): class by gender, starter by the player's, HARD by difficulty.
do
  local function got(s) return s == "CYNDAQUIL" end
  local m = KrisTrainer.member(1, "male", got, "ultra")
  T.eq(m.id, "KRIS1_CHIKORITA", "a boy with Cyndaquil, ULTRA: meeting 1 stays NORMAL")
  T.eq(m.class, 240, "Kris's class index")
  local h = KrisTrainer.member(4, "female", got, "hard")
  T.eq(h.id, "CHRIS4_CHIKORITA_HARD", "a girl on HARD: Chris's HARD team")
  T.eq(h.class, 241, "Chris's class index")
  T.eq(KrisTrainer.member(4, "female", got, "normal").id, "CHRIS4_CHIKORITA", "NORMAL")
  T.eq(KrisTrainer.member(2, "male", function() return false end, nil).id, "KRIS2_CHIKORITA",
    "no starter recorded: as if Cyndaquil")
  T.check(type(h.member) == "number", "a member number")
end

-- dress(): nicknames and ability slots.
do
  local party = { { species = "AZUMARILL" }, { species = "BAYLEEF" }, { species = "RATTATA", nickname = "X" } }
  local set = {}
  local abilities = {
    list = function(s) if s == "AZUMARILL" then return { "THICK_FAT", "HUGE_POWER", "SAP_SIPPER" } end end,
    setSlot = function(mon, slot) set[mon.species] = slot end,
  }
  KrisTrainer.dress(party, abilities)
  T.eq(party[1].nickname, "BUBBLES", "Azumarill is BUBBLES")
  T.eq(set.AZUMARILL, 2, "with HUGE POWER (slot 2)")
  T.eq(party[2].nickname, "SPROUT", "the Chikorita line is SPROUT")
  T.eq(party[3].nickname, "X", "others untouched")
  T.eq(KrisTrainer.dress(nil), nil, "no party: nothing")
end

-- dress(): the last two meetings' natures, with Gleaming Natures.
do
  local named = {}
  local function setNature(mon, name) named[#named + 1] = mon.species .. "=" .. name end
  local function names(n, starter)
    named = {}
    local party = {}
    for i, row in ipairs(KrisTeams.party(n, starter, false)) do party[i] = { species = row.species } end
    KrisTrainer.dress(party, nil, KrisTeams.memberId("KRIS", n, starter, false), setNature)
    return table.concat(named, ",")
  end
  T.eq(names(6, "TOTODILE"), "", "meeting 6: none")
  T.eq(names(7, "CYNDAQUIL"), "JOLTEON=TIMID,AZUMARILL=ADAMANT,TYPHLOSION=TIMID", "meeting 7: three")
  T.eq(names(8, "CHIKORITA"),
    "TOGETIC=IMPISH,JOLTEON=TIMID,HERACROSS=ADAMANT,AZUMARILL=ADAMANT,DRAGONITE=ADAMANT,MEGANIUM=BOLD",
    "meeting 8: all six")
  T.eq(KrisTeams.meetingOf("CHRIS8_TOTODILE_HARD"), 8, "Chris's hard member id: meeting 8")
  T.eq(KrisTeams.meetingOf(nil), nil, "no id: nil")
  local party = { { species = "JOLTEON" } }
  KrisTrainer.dress(party, nil, "KRIS8_TOTODILE")
  T.eq(party[1].nickname, "SPARK", "no Gleaming Natures: nicknames only")
end

-- ready(): Silver's attributes and music, palette rows, exemptions.
do
  local data = {
    trainers = { classes = { RIVAL1 = { attributes = { 1 }, encounterMusic = "M" }, KRIS = {}, CHRIS = {} } },
    gen2Palettes = { trainers = { PLAYER = { 1, 2 }, FALKNER = { 3, 4 } } },
  }
  local S = { BOSS_CLASSES = {}, NO_RAISE_PREFIXES = { "RIVAL1_1_" } }
  local D = { BOSS_CLASSES = {}, UNTOUCHED_PREFIXES = {} }
  local mods = { gleaming_scaling = { exports = { Scaling = S } },
    gleaming_difficulty = { exports = { Difficulty = D } } }
  local find = function(id) return mods[id] end
  KrisTrainer.ready(data, find)
  KrisTrainer.ready(data, find)
  T.eq(data.trainers.classes.KRIS.encounterMusic, "Music_ShowMeAround", "Kris's own walk-up song")
  T.eq(data.trainers.classes.CHRIS.battleTheme, "Music_RivalBattle", "no own songs: the rival's battle theme")
  T.eq(data.gen2Palettes.trainers.KRIS, data.gen2Palettes.trainers.FALKNER, "Kris painted like a girl player")
  T.eq(data.gen2Palettes.trainers.CHRIS, data.gen2Palettes.trainers.PLAYER, "Chris like a boy player")
  T.check(S.BOSS_CLASSES.KRIS and D.BOSS_CLASSES.CHRIS, "bosses for Scaling and Difficulty")
  T.eq(#S.NO_RAISE_PREFIXES, 3, "meeting 1 never scaled (added once)")
  T.eq(#D.UNTOUCHED_PREFIXES, 2, "never toughened (added once)")
  KrisTrainer.ready(data, function() return nil end)
  T.check(true, "alone: no error")
  local withSongs = {
    trainers = { classes = { RIVAL1 = { attributes = { 1 } }, KRIS = {}, CHRIS = {} } },
    audio = { songs = {
      Music_GleamingKrisBattle = {}, Music_GleamingChrisBattle = {},
      Music_GleamingKrisChampion = {}, Music_GleamingChrisChampion = {},
      Music_GleamingKrisEncounter = {}, Music_GleamingChrisEncounter = {},
    }, musicOrder = { "Music_Nothing" } },
  }
  KrisTrainer.ready(withSongs, find)
  KrisTrainer.ready(withSongs, find)
  T.eq(#withSongs.audio.musicOrder, 3, "both walk-up songs added once")
  T.eq(withSongs.trainers.classes.KRIS.encounterMusic, "Music_GleamingKrisEncounter", "Kris walks up to her own")
  T.eq(withSongs.trainers.classes.CHRIS.encounterMusic, "Music_GleamingChrisEncounter", "Chris to his")
  T.eq(KrisTrainer.battleMusic("KRIS", 5), "Music_GleamingKrisBattle", "meeting 5: the battle theme")
  T.eq(KrisTrainer.battleMusic("CHRIS", 6), "Music_GleamingChrisChampion", "meeting 6, full team: the bigger one")
  T.eq(withSongs.trainers.classes.KRIS.battleTheme, "Music_GleamingKrisBattle", "Kris battles to her own arrangement")
  T.eq(withSongs.trainers.classes.CHRIS.battleTheme, "Music_GleamingChrisBattle", "Chris to his")
end

T.finish("gleaming_rivals kristeams")
