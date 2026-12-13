-- The RECORD PLAYER's songs (docs/dev/house-plan.md, decision 3; pull
-- request 8).
--
-- Pure: Crystal's songs by name, in the ROM's order, and which song each
-- house map plays.  Tested without LOVE (tests/basement_test.lua).
--
--   * the list: HOUSE (the house's own song, Cherrygrove's houses') then
--     every song of the game's audio (musicOrder), each named from its
--     label ("Music_CherrygroveCity" is CHERRYGROVE CITY), a few names
--     cut to fit the menu (16 letters at most, Songs.SHORT);
--   * the save key "song": the label chosen, nil for HOUSE;
--   * the house's maps play it: Songs.apply writes the game's
--     audio.mapSongs, which the engine reads on every load and warp.  A
--     map of a mod has no song there of its own, so HOUSE writes the song
--     of Cherrygrove's houses.
local Songs = {}

Songs.KEY = "song"
Songs.HOUSE = "HOUSE"
Songs.WIDTH = 16

-- Names that would not fit, or read badly cut by their capitals.
Songs.SHORT = {
  Music_KantoTrainerBattle = "KANTO TRAINER",
  Music_KantoWildBattle = "KANTO WILD",
  Music_WildPokemonVictory = "WILD VICTORY",
  Music_GymLeaderVictory = "LEADER VICTORY",
  Music_ProfOaksPokemonTalk = "OAK'S TALK",
  Music_AfterTheRivalFight = "AFTER RIVAL",
  Music_JohtoWildBattle = "JOHTO WILD",
  Music_JohtoTrainerBattle = "JOHTO TRAINER",
  Music_PokeFluteChannel = "POKé FLUTE",
  Music_JohtoWildBattleNight = "JOHTO WILD NIGHT",
  Music_RuinsOfAlphRadio = "ALPH RADIO",
  Music_SuccessfulCapture = "CAPTURE",
  Music_GoldSilverOpening = "GS OPENING",
  Music_GoldSilverOpening2 = "GS OPENING 2",
  Music_RuinsOfAlphInterior = "ALPH INTERIOR",
  Music_BugCatchingContest = "BUG CONTEST",
  Music_LakeOfRageRocketRadio = "ROCKET RADIO",
  Music_MobileAdapterMenu = "MOBILE MENU",
  Music_LookMysticalMan = "MYSTICAL MAN",
  Music_BattleTowerTheme = "TOWER THEME",
  Music_BattleTowerLobby = "TOWER LOBBY",
  Music_SSAqua = "S.S.AQUA",
  Music_MtMoon = "MT.MOON",
  Music_MtMoonSquare = "MT.MOON SQUARE",
}

-- A label's name: SHORT's, else its words in capitals, POKéMON spelled
-- as the game does.
function Songs.name(label)
  if Songs.SHORT[label] then return Songs.SHORT[label] end
  local n = tostring(label):gsub("^Music_", "")
  n = n:gsub("(%l)(%u)", "%1 %2"):gsub("(%l)(%d)", "%1 %2"):gsub("(%u)(%u%l)", "%1 %2")
  n = n:upper():gsub("POKEMON", "POKéMON")
  return n
end

-- The list: { { label = nil, name = HOUSE }, { label, name }, ... }.
-- `order`: the game's musicOrder; `songs`, when given, the songs the game
-- has (a label not there is left out).  Music_Nothing never is.
function Songs.list(order, songs)
  local out = { { label = nil, name = Songs.HOUSE } }
  for _, label in ipairs(order or {}) do
    if label ~= "Music_Nothing" and (not songs or songs[label]) then
      out[#out + 1] = { label = label, name = Songs.name(label) }
    end
  end
  return out
end

-- The row of `label` in `list` (1, HOUSE, when it is not there).
function Songs.index(list, label)
  for i, row in ipairs(list) do
    if row.label == label then return i end
  end
  return 1
end

-- The house's maps play `label`, or with nil the house's own song
-- (`own`, Cherrygrove's houses' label).  `audio`: the game's audio data;
-- `maps`: the house's map ids.
function Songs.apply(audio, maps, label, own)
  if type(audio) ~= "table" then return false end
  audio.mapSongs = audio.mapSongs or {}
  for _, id in ipairs(maps) do audio.mapSongs[id] = label or own end
  return true
end

return Songs
