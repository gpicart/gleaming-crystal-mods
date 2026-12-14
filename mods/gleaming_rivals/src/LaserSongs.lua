-- Laser's own songs (Gleaming Rivals): written for the mod, in Crystal's
-- music format (src/CrystalSong.lua).  Serious eurotrance in A minor, three
-- channels (lead, harmony, bass) like Crystal's battle songs: no drums.
--   LaserSongs.BATTLE     his battle theme until his full team
--   LaserSongs.CHAMPION   his battle theme with the full team
--   LaserSongs.ENCOUNTER  his song as he walks up
--   LaserSongs.defs(CrystalSong)   { [id] = registry def } for content.music
local LaserSongs = {}

LaserSongs.BATTLE = "Music_GleamingLaserBattle"
LaserSongs.CHAMPION = "Music_GleamingLaserChampion"
LaserSongs.ENCOUNTER = "Music_GleamingLaserEncounter"

local function rep(s, n) return (s .. " "):rep(n) end

-- every pitch in a text moved n semitones
local function tr(up, text, n)
  return (text:gsub("([A-G][#b]?%d):", function(p) return up(p, n) .. ":" end))
end

local P = { "Am", "F", "C", "G", "Am", "F", "C", "G" }
local P2 = { "Am", "F", "Dm", "E", "Am", "F", "Dm", "E" }

-- the 3-3-2 hit, one per chord
local MOTIF = { Am = "E5", F = "F5", C = "G5", G = "D5" }
local function motif(chords)
  local t = {}
  for _, c in ipairs(chords) do
    local n = MOTIF[c]
    t[#t + 1] = ("%s:3 %s:3 %s:2 R:8 |"):format(n, n, n)
  end
  return table.concat(t, "\n") .. "\n"
end

local MELODY = [[
E5:3 A5:3 C6:2 B5:4 A5:4 |
A5:3 F5:3 A5:2 C6:4 A5:4 |
D6:3 C6:3 A5:2 F5:4 A5:4 |
G#5:3 B5:3 E6:2 D6:4 B5:4 |
E5:3 A5:3 C6:2 E6:4 D6:4 |
C6:3 A5:3 F5:2 A5:4 C6:4 |
D6:3 F5:3 A5:2 D6:4 C6:4 |
B5:6 G#5:2 E5:8 |
]]
local BREAK = [[
E5:8 A5:8 |
C6:8 A5:8 |
G5:8 E5:8 |
D5:8 G5:8 |
A5:16 |
A5:8 C6:8 |
E6:8 D6:4 C6:4 |
B5:8 D6:4 G5:2 B5:2 |
]]

local ARP = {
  Am = { "A4", "E5", "A5", "C6" }, F = { "F4", "C5", "F5", "A5" }, C = { "G4", "C5", "E5", "G5" },
  G = { "G4", "D5", "G5", "B5" }, Dm = { "A4", "D5", "F5", "A5" }, E = { "G#4", "B4", "E5", "G#5" },
}
local ORDER = { 1, 2, 3, 2, 4, 2, 3, 2 }
-- a bar of arpeggio per chord, `len` sixteenths a note
local function arps(chords, len)
  len = len or 1
  local t = {}
  for _, c in ipairs(chords) do
    local bar = {}
    for i = 1, 16 / len do bar[#bar + 1] = ARP[c][ORDER[(i - 1) % 8 + 1]] .. ":" .. len end
    t[#t + 1] = table.concat(bar, " ") .. " |"
  end
  return table.concat(t, "\n") .. "\n"
end
-- each chord's middle note held a bar; the last bar arpeggiates up
local function pads(chords)
  local t = {}
  for i, c in ipairs(chords) do
    t[#t + 1] = i == #chords and arps({ c }) or (ARP[c][2] .. ":16 |\n")
  end
  return table.concat(t)
end

local ROOT = { Am = "A2", F = "F2", C = "C3", G = "G2", Dm = "D3", E = "E2" }
-- the offbeat bass
local function off(chords)
  local t = {}
  for _, c in ipairs(chords) do t[#t + 1] = rep("R:2 " .. ROOT[c] .. ":2", 4) .. "|" end
  return table.concat(t, "\n") .. "\n"
end
local function held(chords)
  local t = {}
  for _, c in ipairs(chords) do t[#t + 1] = ROOT[c] .. ":16 |" end
  return table.concat(t, "\n") .. "\n"
end
-- the offbeat bass jumping an octave
local function gallop(up, chords)
  local t = {}
  for _, c in ipairs(chords) do
    local r = ROOT[c]
    t[#t + 1] = rep("R:2 " .. r .. ":1 " .. up(r, 12) .. ":1", 4) .. "|"
  end
  return table.concat(t, "\n") .. "\n"
end

-- Until the full team: the 3-3-2 hit, then the melody over 16th arps.
local function battle(CrystalSong)
  local line = CrystalSong.line
  local lead = line("tempo:138 vol:77 duty:2 vib:24:22 nt:12:B4\nR:16 | R:16 | R:16 | R:16 |\nL env:B1\n"
    .. motif(P) .. "env:B4\n" .. MELODY .. "env:B7\n" .. BREAK .. "env:B4\n" .. MELODY .. "J")
  local harmony = line("duty:2 pof:1 nt:12:81\n" .. arps({ "Am", "Am", "Am", "Am" }) .. "L env:81\n"
    .. arps(P) .. arps(P2) .. arps(P) .. "env:91\n" .. arps(P2) .. "J")
  local bass = line("nt:12:19\nR:16 | R:16 |\n" .. off({ "Am", "Am" }) .. "L\n"
    .. off(P) .. off(P2) .. held(P) .. off(P2) .. "J", true)
  return (CrystalSong.build({ lead, harmony, bass }))
end

-- With the full team: faster and bigger (pads in the breakdown, the last
-- chorus a tone up with the melody doubled, the bass galloping).
local function champion(CrystalSong)
  local line, up = CrystalSong.line, CrystalSong.up
  local lead = line("tempo:118 vol:77 duty:2 vib:20:33 nt:12:C4\n" .. motif({ "Am", "F", "C", "G" })
    .. "L env:C1\n" .. motif(P) .. "env:C4\n" .. MELODY .. "duty:1 env:C7\n" .. BREAK
    .. "duty:2 env:D4\n" .. tr(up, MELODY, 2) .. "J")
  local harmony = line("duty:2 pof:1 nt:12:81\n" .. arps({ "Am", "F", "C", "G" }) .. "L env:91\n"
    .. arps(P) .. arps(P2) .. "duty:3 env:A0\n" .. pads(P) .. "duty:1 env:B4\n" .. tr(up, MELODY, -10)
    .. "duty:2 env:91 J")
  local bass = line("nt:12:19\n" .. off({ "Am", "F", "C", "G" }) .. "L\n"
    .. off(P) .. off(P2) .. held(P) .. tr(up, gallop(up, P2), 2) .. "J", true)
  return (CrystalSong.build({ lead, harmony, bass }))
end

-- As he walks up: the 3-3-2 hit and a long note, then a sparse phrase over
-- 8th arps and the offbeat bass.
local function encounter(CrystalSong)
  local line = CrystalSong.line
  local lead = line([[
  tempo:138 vol:77 duty:2 vib:24:22 nt:12:B2
  E5:3 E5:3 E5:2 env:B6 A5:8 |
  R:16 |
  L env:B3
  R:4 E5:2 A5:2 R:2 C6:2 B5:2 A5:2 |
  C6:4 R:4 A5:2 R:2 F5:4 |
  R:4 E5:2 A5:2 R:2 E6:2 D6:2 C6:2 |
  B5:6 G5:2 D5:4 R:4 |
  R:4 E5:2 A5:2 R:2 C6:2 B5:2 A5:2 |
  C6:4 R:4 F5:2 A5:2 C6:4 |
  D6:4 R:2 C6:2 A5:4 F5:4 |
  G#5:4 B5:4 E5:4 R:4 |
  J
  ]])
  local chords = { "Am", "F", "Am", "G", "Am", "F", "Dm", "E" }
  local harmony = line("duty:2 pof:1 nt:12:71\n" .. arps({ "Am" }) .. arps({ "E" })
    .. "L env:82\n" .. arps(chords, 2) .. "J")
  local bass = line("nt:12:19\nA2:8 R:8 |\n" .. off({ "E" }) .. "L\n" .. off(chords) .. "J", true)
  return (CrystalSong.build({ lead, harmony, bass }))
end

function LaserSongs.defs(CrystalSong)
  return {
    [LaserSongs.BATTLE] = battle(CrystalSong),
    [LaserSongs.CHAMPION] = champion(CrystalSong),
    [LaserSongs.ENCOUNTER] = encounter(CrystalSong),
  }
end

return LaserSongs
