-- Gleaming Pokegear: Chill and Battle Channel (src/Stations.lua,
-- src/Playlists.lua): the lists, the shuffle, the music.select answer and
-- the patches on a stand-in Pokegear and Music.  The real game is the
-- driver's (tests/drivers/stations.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Stations = require("mods.gleaming_pokegear.src.Stations")
local Playlists = require("mods.gleaming_pokegear.src.Playlists")
local Patch = require("mods.gleaming_pokegear.src.Patch")

-- ------------------------------------------------------- the lists

for _, id in ipairs({ "chill", "battle" }) do
  local list, seen, good = Playlists.of(id), {}, true
  for _, row in ipairs(list) do
    good = good and row[1]:match("^Music_") ~= nil and #row[2] <= Playlists.TITLE_MAX and not seen[row[1]]
    seen[row[1]] = true
  end
  T.check(good and #list > 5, id .. ": labels, titles of 16 at most, no repeat")
end
T.eq(Playlists.of("news"), nil, "no other list")
do
  -- Gold and Silver's song table: every battle theme but Suicune's.
  local songs = {}
  for _, row in ipairs(Playlists.BATTLE) do songs[row[1]] = {} end
  songs.Music_SuicuneBattle = nil
  local gs = Playlists.of("battle", songs)
  local has = false
  for _, row in ipairs(gs) do has = has or row[1] == "Music_SuicuneBattle" end
  T.check(not has and #gs == #Playlists.BATTLE - 1, "a song the game lacks is left out of the list")
  T.eq(#Playlists.of("chill", songs), 0, "no song of the list in the game: an empty list")
end

-- ------------------------------------------------------- pure parts

do
  local seq = { 1, 1, 1, 1, 1 }
  local i = 0
  local function rand(m) i = i + 1 return math.min(seq[i] or 1, m) end
  local order = Stations.shuffle(5, rand)
  local seen = {}
  for _, v in ipairs(order) do seen[v] = true end
  T.eq(#order, 5, "a shuffle of five")
  T.check(seen[1] and seen[2] and seen[3] and seen[4] and seen[5], "every song once")
  i = 0
  local avoid = order[1]
  T.check(Stations.shuffle(5, rand, avoid)[1] ~= avoid, "a reshuffle never repeats the last song first")
  local s = { id = "chill", song = "Music_Route1" }
  T.eq(Stations.select(s, "Music_Route36", "map", "Music_Route1"), "Music_Route1", "a map cue: the station's song")
  T.eq(Stations.select(s, "Music_JohtoWildBattle", "battle", "Music_Route1"), "Music_JohtoWildBattle",
    "chill: a battle plays its theme")
  local b = { id = "battle", song = "Music_RivalBattle" }
  T.eq(Stations.select(b, "Music_JohtoWildBattle", "battle", "Music_RivalBattle"), "Music_RivalBattle",
    "battle: a battle's cue keeps the song")
  local answer, due = Stations.select(s, "Music_Route36", "map", "Music_JohtoWildBattle")
  T.check(answer == nil and due, "the song cut off: silence and play it again")
  T.eq(Stations.select(nil, "x", "map", "y"), "x", "off: untouched")
  local a, c = Stations.lines("Route 1")
  T.check(a == "Route 1" and c == "A: next song", "the box's lines")
end

-- ------------------------------------------------------- the patches

do
  local playing
  local Music = {
    play = function(_, song) playing = song end,
    setMapSong = function() end,
    current = function() return playing end,
    fadeLevel = function() return nil end,
    update = function() end,
    duckForFanfare = function() end,
  }
  local Pokegear = {}
  Pokegear.__index = Pokegear
  local engineTuned = 0
  function Pokegear.stations()
    return { { knob = 16, frequency = "04.5", station = "OAKS_POKEMON_TALK" }, { knob = 52, frequency = "13.5" } }
  end
  function Pokegear:currentStation()
    for _, row in ipairs(self:stations()) do
      if row.knob == self.tuningKnob then return row end
    end
    return nil
  end
  function Pokegear.tuneRadio() engineTuned = engineTuned + 1 end
  local hooks = {}
  local mod = { hooks = { wrap = function(_, name, fn) hooks[name] = fn end },
    events = { on = function() end }, game = { data = {} } }
  local on = true
  Stations.install(Patch, { Pokegear = Pokegear, Music = Music }, mod, function() return on end)
  local g = setmetatable({ tuningKnob = 16, game = { data = {} }, save = {} }, Pokegear)
  local rows = g:stations()
  T.eq(#rows, 4, "two more rows on the dial")
  T.check(rows[2].knob == 44 and rows[4].knob == 56, "at 11.5 and 14.5, in knob order")
  g.tuningKnob = 44
  g:tuneRadio()
  T.eq(engineTuned, 0, "our station: not the engine's")
  T.check(Stations.state.on and Stations.state.id == "chill" and playing == Stations.state.song,
    "Chill plays a song of its list")
  T.eq(g.radioMusicPlaying, playing, "the song stays as the map's music when the gear closes")
  T.eq(Stations.cardLines(g)[1], Stations.state.title, "the card's line is the title")
  local first = playing
  Stations.skip(g)
  T.check(playing ~= first, "A: the next song")
  T.eq(hooks["music.select"](function(s) return s end, "Music_Route36", { reason = "map" }), playing,
    "a map cue keeps the station's song")
  g.tuningKnob = 16
  g:tuneRadio()
  T.check(engineTuned == 1 and not Stations.state.on, "another station: the engine's, ours off")
  on = false
  T.eq(#g:stations(), 2, "EXTRA STATIONS OFF: Crystal's rows only")
end

T.finish("gleaming_pokegear stations")
