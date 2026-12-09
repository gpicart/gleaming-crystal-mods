-- The two extra stations' playlists (src/Stations.lua).
--
-- Gleaming Crystal's Chill and Battle channels (gpicart/gleaming-crystal,
-- cart/runtime/radio/Playlists.lua), with Crystal's own songs.  Every label
-- is a song of the Crystal ROM the engine plays through Music.play; the
-- titles are ours, at most 16 characters, so they fit the radio's box.
--
-- Left out on purpose: the jingles and fanfares (no loop point, they end at
-- once), the radio shows' own themes, the encounter themes, and the very
-- short loops.
local Playlists = {}

Playlists.TITLE_MAX = 16

Playlists.CHILL = {
  { "Music_NewBarkTown", "New Bark Town" },
  { "Music_CherrygroveCity", "Cherrygrove City" },
  { "Music_Route29", "Route 29" },
  { "Music_Route30", "Route 30" },
  { "Music_VioletCity", "Violet City" },
  { "Music_AzaleaTown", "Azalea Town" },
  { "Music_GoldenrodCity", "Goldenrod City" },
  { "Music_Route36", "Route 36" },
  { "Music_Route37", "Route 37" },
  { "Music_NationalPark", "National Park" },
  { "Music_EcruteakCity", "Ecruteak City" },
  { "Music_LakeOfRage", "Lake of Rage" },
  { "Music_TinTower", "Tin Tower" },
  { "Music_SSAqua", "S.S. Aqua" },
  { "Music_Surf", "Surf" },
  { "Music_Bicycle", "Bicycle" },
  { "Music_PokemonLullaby", "Pokémon Lullaby" },
  { "Music_Route26", "Route 26" },
  { "Music_PalletTown", "Pallet Town" },
  { "Music_Route1", "Route 1" },
  { "Music_ViridianCity", "Viridian City" },
  { "Music_Route2", "Route 2" },
  { "Music_Route3", "Route 3" },
  { "Music_VermilionCity", "Vermilion City" },
  { "Music_LavenderTown", "Lavender Town" },
  { "Music_CeladonCity", "Celadon City" },
  { "Music_Route12", "Route 12" },
}

Playlists.BATTLE = {
  { "Music_JohtoWildBattle", "Johto Wild" },
  { "Music_JohtoWildBattleNight", "Johto Wild Night" },
  { "Music_JohtoTrainerBattle", "Johto Trainer" },
  { "Music_JohtoGymBattle", "Johto Gym" },
  { "Music_KantoWildBattle", "Kanto Wild" },
  { "Music_KantoTrainerBattle", "Kanto Trainer" },
  { "Music_KantoGymBattle", "Kanto Gym" },
  { "Music_RivalBattle", "Rival Battle" },
  { "Music_RocketBattle", "Team Rocket" },
  { "Music_SuicuneBattle", "Suicune Battle" },
  { "Music_ChampionBattle", "Champion Battle" },
}

-- The list of a station id ("chill" / "battle").
function Playlists.of(id)
  if id == "chill" then return Playlists.CHILL end
  if id == "battle" then return Playlists.BATTLE end
  return nil
end

return Playlists
