-- Kris as a trainer (docs/dev/rivals-plan.md, pull request 2).
--
-- Two trainer classes of the engine's trainers registry, KRIS and CHRIS:
-- the class is the protagonist Kris IS (a boy player meets KRIS, a girl
-- CHRIS), so the battle's portrait is Crystal's own picture of them
-- (menu_gfx's battleHud.trainerPics, keyed by the class id: nothing of the
-- ROM is in this mod).  The class shows as RIVAL, the trainer by name.
-- Each class holds every meeting's team (src/KrisTeams.lua) as numbered
-- members.
--
--   KrisTrainer.register(registry)   the two classes (at load)
--   KrisTrainer.ready(data, find)    at game.ready: Silver's AI bytes,
--                                    the walk-up song and their own battle
--                                    theme (src/KrisSongs.lua; the rival's
--                                    when the game lacks it), meeting 1 kept out
--                                    of Gleaming Scaling and Difficulty
--   KrisTrainer.battleMusic(classId, n)  meeting n's battle song
--   KrisTrainer.member(n, gender, got, difficulty)
--                                    { class, member, id, classId } of
--                                    meeting n (got(name) answers whether
--                                    the player got that starter from Elm)
--   KrisTrainer.dress(party, abilities, memberId, setNature)
--                                    nicknames, abilities with Gleaming
--                                    Abilities' exports, and the meeting's
--                                    natures with Gleaming Natures' `set`
local KrisTeams = require((...):gsub("KrisTrainer$", "KrisTeams"))
local KrisSongs = require((...):gsub("KrisTrainer$", "KrisSongs"))

local KrisTrainer = {}

-- Class indices well past Crystal's 67, so another mod's new class is
-- unlikely to take them.
KrisTrainer.CLASSES = {
  KRIS = { index = 240, name = "KRIS" },
  CHRIS = { index = 241, name = "CHRIS" },
}
KrisTrainer.CLASS_NAME = "RIVAL"
KrisTrainer.BASE_MONEY = 20
-- The member numbers, by class: { [memberId] = number }.
KrisTrainer.numbers = {}

-- A boy player meets Kris (KRIS), a girl Chris (CHRIS).
function KrisTrainer.classFor(gender)
  return gender == "female" and "CHRIS" or "KRIS"
end

function KrisTrainer.record(classId)
  local c = KrisTrainer.CLASSES[classId]
  local rows, numbers = KrisTeams.rows(classId, c.name)
  KrisTrainer.numbers[classId] = numbers
  return {
    id = classId, name = KrisTrainer.CLASS_NAME, index = c.index,
    baseMoney = KrisTrainer.BASE_MONEY, trainers = rows,
  }
end

function KrisTrainer.register(registry)
  for classId in pairs(KrisTrainer.CLASSES) do
    registry:register(classId, KrisTrainer.record(classId))
  end
end

-- Meeting 1's members: never scaled, never toughened.
KrisTrainer.UNTOUCHED = { "KRIS1_", "CHRIS1_" }

local function addOnce(list, value)
  if type(list) ~= "table" then return end
  for _, v in ipairs(list) do if v == value then return end end
  list[#list + 1] = value
end

KrisTrainer.ENCOUNTER_MUSIC = "Music_ShowMeAround"
KrisTrainer.BATTLE_MUSIC = "Music_RivalBattle"
-- Each class's own arrangement of the mod's songs (src/KrisSongs.lua): the
-- walk-up song, the battle theme and, from meeting CHAMPION_FROM on (a full
-- team), its bigger version.  Crystal's when the game does not have them.
KrisTrainer.OWN = {
  KRIS = { encounter = KrisSongs.KRIS_ENCOUNTER, battle = KrisSongs.KRIS, champion = KrisSongs.KRIS_CHAMPION },
  CHRIS = { encounter = KrisSongs.CHRIS_ENCOUNTER, battle = KrisSongs.CHRIS, champion = KrisSongs.CHRIS_CHAMPION },
}
KrisTrainer.CHAMPION_FROM = 6
KrisTrainer.songs = {}

local function has(name) return name and KrisTrainer.songs[name] ~= nil end

-- The song of meeting n's battle for class `classId`.
function KrisTrainer.battleMusic(classId, n)
  local own = KrisTrainer.OWN[classId] or {}
  if (n or 0) >= KrisTrainer.CHAMPION_FROM and has(own.champion) then return own.champion end
  return has(own.battle) and own.battle or KrisTrainer.BATTLE_MUSIC
end
KrisTrainer.PALETTE_ROWS = { KRIS = "FALKNER", CHRIS = "PLAYER" }

-- The pic's colours: the rows Crystal paints its own player with (Kris
-- shares FALKNER's, Chris is PLAYER), not whatever a missing row falls to.
local function paint(data)
  local pal = data and data.gen2Palettes and data.gen2Palettes.trainers
  if not pal then return end
  for classId, row in pairs(KrisTrainer.PALETTE_ROWS) do
    pal[classId] = pal[classId] or pal[row]
  end
end

-- Their own walk-up song (Crystal's Cherrygrove guide without it), added
-- past Crystal's songs in musicOrder since `playmusic` takes a number.
local function walkUpSong(classId, order)
  local walkUp = KrisTrainer.OWN[classId].encounter
  if has(walkUp) and type(order) == "table" then
    addOnce(order, walkUp)
    return walkUp
  end
  return KrisTrainer.ENCOUNTER_MUSIC
end

function KrisTrainer.ready(data, find)
  local classes = data and data.trainers and data.trainers.classes
  local audio = data and data.audio
  KrisTrainer.songs = audio and audio.songs or {}
  local order = audio and audio.musicOrder
  local silver = classes and classes.RIVAL1
  for classId in pairs(KrisTrainer.CLASSES) do
    local c = classes and classes[classId]
    if c and silver then
      c.attributes = c.attributes or silver.attributes
      c.items = c.items or {}
      c.encounterMusic = walkUpSong(classId, order)
      c.battleTheme = KrisTrainer.battleMusic(classId, 1)
    end
  end
  paint(data)
  local function exportsOf(id)
    local m = find and find(id)
    return m and m.exports
  end
  local scaling = exportsOf("gleaming_scaling")
  local S = scaling and scaling.Scaling
  local difficulty = exportsOf("gleaming_difficulty")
  local D = difficulty and difficulty.Difficulty
  for classId in pairs(KrisTrainer.CLASSES) do
    if S and S.BOSS_CLASSES then S.BOSS_CLASSES[classId] = true end
    if D and D.BOSS_CLASSES then D.BOSS_CLASSES[classId] = true end
  end
  for _, prefix in ipairs(KrisTrainer.UNTOUCHED) do
    if S then addOnce(S.NO_RAISE_PREFIXES, prefix) end
    if D then addOnce(D.UNTOUCHED_PREFIXES, prefix) end
  end
end

-- The starter the player got from Elm, from Crystal's events.
function KrisTrainer.playerStarter(got)
  for _, starter in ipairs(KrisTeams.STARTERS) do
    if got and got(starter) then return starter end
  end
  return nil
end

function KrisTrainer.member(n, gender, got, difficulty)
  local classId = KrisTrainer.classFor(gender)
  local starter = KrisTeams.krisStarter(KrisTrainer.playerStarter(got) or "CYNDAQUIL")
  local hard = (difficulty == "hard" or difficulty == "ultra") and KrisTeams.HARD[n] ~= nil
  local id = KrisTeams.memberId(classId, n, starter, hard)
  local numbers = KrisTrainer.numbers[classId]
  if not (numbers and numbers[id]) then
    KrisTrainer.record(classId)
    numbers = KrisTrainer.numbers[classId]
  end
  return { class = KrisTrainer.CLASSES[classId].index, member = numbers[id], id = id, classId = classId }
end

function KrisTrainer.dress(party, abilities, memberId, setNature)
  if type(party) ~= "table" then return party end
  local n = KrisTeams.meetingOf(memberId)
  for _, mon in ipairs(party) do
    if type(mon) == "table" then
      mon.nickname = KrisTeams.NICKNAMES[mon.species] or mon.nickname
      local nature = setNature and KrisTeams.nature(n, mon.species)
      if nature then pcall(setNature, mon, nature) end
      local want = KrisTeams.ABILITIES[mon.species]
      local list = want and abilities and abilities.list and abilities.list(mon.species)
      for slot = 1, 3 do
        if list and list[slot] == want then
          pcall(abilities.setSlot, mon, slot)
          break
        end
      end
    end
  end
  return party
end

return KrisTrainer
