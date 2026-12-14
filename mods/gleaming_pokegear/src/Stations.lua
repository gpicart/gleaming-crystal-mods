-- The two extra stations on the Pokegear's radio (EXTRA STATIONS).
--
-- Gleaming Crystal's (gpicart/gleaming-crystal, cart/runtime/radio/
-- Stations.lua) with Crystal's songs.  Two knob positions that are dead air
-- in Crystal, heard in every region, carry a playlist each instead of a
-- show:
--
--   knob 44 = 11.5  Chill Channel   calm themes of towns and routes
--   knob 56 = 14.5  Battle Channel  battle themes
--
-- A station plays its list (src/Playlists.lua) in a random order with no
-- repeat until the list is used up, then shuffles again.  Each song is
-- played once (Music.play with no loop: it stops at its end) and the next
-- one starts when it ends; A on the radio card skips to the next one.
--
-- The station outlives the Pokegear (Crystal leaves a station's song on as
-- the map's music) and the map: while it is on, the `music.select` hook
-- answers the station's song for every map cue (a map entered, the bike),
-- so the song goes on.  On the battle station the battle cues (the battle
-- theme, the trainer's) are answered the same way, so battles sound with
-- the station; the victory and capture jingles still play.  A cue that
-- finds the station's song no longer playing (after a jingle, a script's
-- music, a battle on the chill station) is silenced and the song starts
-- again.
--
-- Off: the knob on dead air or another station, EXTRA STATIONS OFF, the
-- title screen, the Hall of Fame and the credits, a save loaded.  The
-- station is not stored: after a load the knob is where it was and the
-- station starts again when the radio card opens on it.
--
-- Mechanisms: wraps on Pokegear.stations and Pokegear.tuneRadio (the
-- engine's RADIO_CHANNELS is a local table), Music.update (the per-frame
-- tick) and Music.duckForFanfare (a fanfare holds the song, which must not
-- read as ended); the `music.select` hook; the `save.loaded` event.
local base = tostring(...):gsub("Stations$", "")
local Playlists = require(base .. "Playlists")

local Stations = {}

Stations.TAG = "gleaming_pokegear.stations"
Stations.ROWS = {
  { knob = 44, frequency = "11.5", station = "GLEAMING_CHILL", id = "chill", name = "Chill Channel" },
  { knob = 56, frequency = "14.5", station = "GLEAMING_BATTLE", id = "battle", name = "Battle Channel" },
}
Stations.BY_STATION = {}
for _, row in ipairs(Stations.ROWS) do Stations.BY_STATION[row.station] = row end

-- A song whose source has stopped for this many frames is over.
Stations.QUIET_FRAMES = 20
-- The cues the station answers: the map's (and the bike's), and on the
-- battle station the battle's.
Stations.MAP_REASONS = { map = true, bike = true }
Stations.BATTLE_REASONS = { battle = true, trainer_encounter = true }
-- The cues that end it.
Stations.OFF_REASONS = { title = true, halloffame = true, credits = true, oak_speech = true }

Stations.LINE_NEXT = "A: next song"

local S = { on = false }
Stations.state = S

-- ------------------------------------------------------------ pure parts

-- A shuffled copy of 1..n (Fisher-Yates), `rand(m)` answering 1..m.  With
-- `avoidFirst` and n > 1 the first entry is not it, so a reshuffle never
-- repeats the song that just ended.
function Stations.shuffle(n, rand, avoidFirst)
  local order = {}
  for i = 1, n do order[i] = i end
  for i = n, 2, -1 do
    local j = rand(i)
    order[i], order[j] = order[j], order[i]
  end
  if avoidFirst and n > 1 and order[1] == avoidFirst then
    local j = 1 + rand(n - 1)
    order[1], order[j] = order[j], order[1]
  end
  return order
end

-- The music.select answer for a station that is on: the song to play
-- instead of `song`, and whether the station's song is due again.
--   station  { id, song }, current = the song playing now
function Stations.select(station, song, reason, current)
  if not station then return song, false end
  local claims = Stations.MAP_REASONS[reason]
    or (station.id == "battle" and Stations.BATTLE_REASONS[reason])
  if not claims then return song, false end
  if current == station.song then return station.song, false end
  return nil, true
end

-- The card's two box lines: the song's title (Crystal's font has no note)
-- and the hint.
function Stations.lines(title)
  return title or "", Stations.LINE_NEXT
end

-- ------------------------------------------------------------ the player

local function rand(m)
  if love and love.math and love.math.random then return love.math.random(m) end
  return math.random(m)
end

-- The engine's Music module (set by install).
local Music

function Stations.current()
  if not S.on then return nil end
  return { id = S.id, song = S.song, title = S.title }
end

local function play(data)
  S.quiet, S.pending, S.heard = 0, false, false
  pcall(Music.play, data, S.song, false, { reason = "gleaming_station", selected = true })
  pcall(Music.setMapSong, S.song)
end

-- The next song of the list (reshuffling when it is used up).
function Stations.next(data)
  if not S.on then return end
  data = data or (S.game and S.game.data)
  local list = data and Playlists.of(S.id, data.audio and data.audio.songs)
  if not (list and #list > 0) then return end
  S.pos = (S.pos or 0) + 1
  if not S.order or S.pos > #S.order then
    local last = S.order and S.order[#S.order]
    S.order = Stations.shuffle(#list, rand, last)
    S.pos = 1
  end
  local row = list[S.order[S.pos]]
  S.song, S.title = row[1], row[2]
  play(data)
  S.played = (S.played or 0) + 1
end

-- The station's song again, from its start.
function Stations.replay(data)
  if not (S.on and S.song) then return end
  data = data or (S.game and S.game.data)
  if data then play(data) end
end

-- Tunes a station: starts it, or keeps it going when it is already on.
function Stations.tune(id, data)
  if S.on and S.id == id then return false end
  S.on, S.id = true, id
  S.order, S.pos, S.song, S.title = nil, 0, nil, nil
  Stations.next(data)
  return true
end

-- Turns it off.  With `restore`, the map's own music comes back if the
-- station's song is what plays.
function Stations.stop(restore)
  if not S.on then return end
  local song = S.song
  S.on, S.id, S.song, S.title, S.order, S.pos, S.pending = false, nil, nil, nil, nil, 0, false
  if not restore then return end
  local world = S.game and S.game.world
  if not (world and world.map and Music) then return end
  if Music.current() ~= song and Music.current() ~= nil then return end
  if world.playMapMusic then pcall(world.playMapMusic, world) end
end

-- Is the station's song over?  nil while its source plays, true once it
-- has stopped, false when it cannot tell.
local function sourceQuiet()
  local ChipAudio = package.loaded["src.core.ChipAudio"]
  if not ChipAudio then return false end
  if ChipAudio.isSuspended and ChipAudio.isSuspended() then return false end
  if ChipAudio.awaitingFirstBuffer and ChipAudio.awaitingFirstBuffer() then return false end
  local src = ChipAudio.currentSource and ChipAudio.currentSource()
  if not src then return false end
  local ok, playing = pcall(src.isPlaying, src)
  if not ok then return false end
  if playing then return nil end
  return true
end

local function fanfarePlaying()
  local src = S.fanfare
  if not src then return false end
  local ok, playing = pcall(src.isPlaying, src)
  if ok and playing then return true end
  S.fanfare = nil
  return false
end

-- Once per frame (Music.update's step).
function Stations.tick(data)
  if not S.on then return end
  if S.pending then
    -- The song a battle or a jingle cut off starts again; A or its end
    -- moves on.
    if S.song then Stations.replay(data) else Stations.next(data) end
    return
  end
  if Music.current() ~= S.song then S.quiet = 0 return end
  if Music.fadeLevel() ~= nil or fanfarePlaying() then S.quiet = 0 return end
  if Stations.ended then
    -- drivers: an injected "the song is over" read
    if Stations.ended(S.song) then Stations.next(data) end
    return
  end
  -- A song counts as over only once it was heard playing: a device that
  -- never starts a source never skips one.
  local quiet = sourceQuiet()
  if quiet == nil then S.heard = true end
  if quiet and S.heard then S.quiet = (S.quiet or 0) + 1 else S.quiet = 0 end
  if S.quiet >= Stations.QUIET_FRAMES then Stations.next(data) end
end

-- ------------------------------------------------------------ install

-- The row of `gear`'s knob when it is one of ours (and EXTRA STATIONS is
-- on), else nil.
function Stations.rowOf(gear)
  local row = gear:currentStation()
  return row and Stations.BY_STATION[row.station] or nil
end

-- The card's lines and A, for src/Radio.lua: nil when the knob is not on
-- one of ours.
function Stations.cardLines(gear)
  local mine = Stations.rowOf(gear)
  if not (mine and S.on and S.id == mine.id) then return nil end
  return { Stations.lines(S.title) }
end

function Stations.skip(gear)
  local mine = Stations.rowOf(gear)
  if not (mine and S.on and S.id == mine.id) then return false end
  Stations.next(gear.game and gear.game.data)
  gear.radioSong = S.song
  gear.radioMusicPlaying = S.song
  return true
end

function Stations.install(Patch, engine, mod, enabled, log)
  local Pokegear = engine.Pokegear
  Music = engine.Music
  S.game = mod.game

  Patch.wrap(Pokegear, "stations", Stations.TAG, function(stations, self, ...)
    local out = stations(self, ...)
    if not enabled() then return out end
    for _, row in ipairs(Stations.ROWS) do
      out[#out + 1] = { knob = row.knob, frequency = row.frequency, station = row.station, name = row.name,
        gleaming = row.id }
    end
    table.sort(out, function(a, b) return a.knob < b.knob end)
    return out
  end)

  Patch.wrap(Pokegear, "tuneRadio", Stations.TAG, function(tuneRadio, self, ...)
    local mine = Stations.rowOf(self)
    if not mine then
      -- Another station or dead air: the engine's own path plays (or
      -- silences) the music.
      Stations.stop(false)
      return tuneRadio(self, ...)
    end
    if self.game then
      self.game.radioTuningKnob = self.tuningKnob
      self.game.radioTuningSave = self.save
    end
    if type(self.save) == "table" then self.save.radioTuningKnob = self.tuningKnob end
    S.game = self.game or S.game
    self.radioTuned = true
    self.radioShow = mine.station
    self.radio = nil
    self.radioOn = true
    Stations.tune(mine.id, self.game and self.game.data)
    -- ExitPokegearRadio_HandleMusic's song arm: closing the gear leaves the
    -- station's song as the map's music.
    self.radioSong = S.song
    self.radioMusicPlaying = S.song
  end)

  mod.hooks:wrap("music.select", function(nextFn, song, ctx)
    local reason = ctx and ctx.reason
    if S.on and (Stations.OFF_REASONS[reason] or not enabled()) then Stations.stop(false) end
    if S.on then
      local answer, due = Stations.select({ id = S.id, song = S.song }, song, reason, Music.current())
      if due then S.pending = true end
      if answer ~= song then return answer end
    end
    return nextFn(song, ctx)
  end, 100)

  Patch.wrap(Music, "update", Stations.TAG, function(update, data, ...)
    local r = update(data, ...)
    if S.on then
      if not enabled() then
        Stations.stop(true)
        return r
      end
      local ok, err = pcall(Stations.tick, data)
      if not ok and log and not S.tickError then
        S.tickError = true
        log("radio stations: %s", tostring(err))
      end
    end
    return r
  end)

  Patch.wrap(Music, "duckForFanfare", Stations.TAG, function(duck, src, ...)
    if src then S.fanfare = src end
    return duck(src, ...)
  end)

  mod.events:on("save.loaded", function()
    S.game = mod.game
    Stations.stop(true)
  end)
  return true
end

return Stations
