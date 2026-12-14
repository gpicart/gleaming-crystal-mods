-- Kris's own songs (Gleaming Rivals): written for the mod, in Crystal's
-- music format (src/CrystalSong.lua).  An original trainer-battle drive in
-- D minor (F major in its second part), each song in two arrangements, one
-- per class: KRIS (a boy player's rival: high lead with vibrato, a lighter
-- bass, Cap's soft beat) and CHRIS (a girl player's rival: the lead an
-- octave down, the bass in octave 8ths, an accented beat).
--   KrisSongs.KRIS / CHRIS                     the battle theme
--   KrisSongs.KRIS_CHAMPION / CHRIS_CHAMPION   with the full team
--   KrisSongs.KRIS_ENCOUNTER / CHRIS_ENCOUNTER the walk-up song
--   KrisSongs.defs(CrystalSong)   { [id] = registry def } for content.music
local KrisSongs = {}

KrisSongs.KRIS = "Music_GleamingKrisBattle"
KrisSongs.CHRIS = "Music_GleamingChrisBattle"
KrisSongs.KRIS_CHAMPION = "Music_GleamingKrisChampion"
KrisSongs.CHRIS_CHAMPION = "Music_GleamingChrisChampion"
KrisSongs.KRIS_ENCOUNTER = "Music_GleamingKrisEncounter"
KrisSongs.CHRIS_ENCOUNTER = "Music_GleamingChrisEncounter"

local function rep(s, n) return (s .. " "):rep(n) end

-- every pitch in a text moved n semitones
local function tr(up, text, n)
  return (text:gsub("([A-G][#b]?%d):", function(p) return up(p, n) .. ":" end))
end

local INTRO = [[
D5:1 R:1 D5:1 R:1 D5:1 R:1 C5:1 D5:1 R:2 F5:2 E5:2 C5:2 |
D5:1 R:1 D5:1 R:1 D5:1 R:1 C5:1 D5:1 A4:2 C#5:2 E5:2 G5:2 |
]]
local A = [[
D5:4 A4:2 D5:2 F5:4 E5:2 D5:2 |
E5:4 C5:2 E5:2 G5:4 F5:2 E5:2 |
F5:3 E5:1 D5:2 F5:2 A#5:4 A5:2 G5:2 |
A5:6 G5:2 E5:4 C5:4 |
D5:4 A4:2 D5:2 F5:4 A5:2 D6:2 |
C6:4 G5:2 C6:2 E6:4 D6:2 C6:2 |
D6:3 C6:1 A#5:2 A5:2 G5:2 F5:2 E5:2 D5:2 |
C#5:4 E5:4 A5:4 G5:2 E5:2 |
]]
local B = [[
A5:2 R:2 A5:2 C6:2 F6:4 E6:2 C6:2 |
G5:2 R:2 G5:2 C6:2 E6:4 D6:2 C6:2 |
A#5:2 R:2 A#5:2 D6:2 G6:4 F6:2 D6:2 |
C#6:6 A5:2 E5:8 |
D6:3 C6:1 A#5:4 F5:4 A#5:4 |
E6:3 D6:1 C6:4 G5:4 C6:4 |
C#6:2 A5:2 E5:2 A5:2 C#6:2 E6:2 A6:4 |
G6:2 F6:2 E6:2 D6:2 C#6:2 A#5:2 A5:2 G5:2 |
]]
local CA = { "Dm", "C", "Bb", "C", "Dm", "C", "Bb", "A" }
local CB = { "F", "C", "Gm", "A", "Bb", "C", "A", "A" }
local PAIRS = {
  Dm = { "F4", "A4" }, C = { "E4", "G4" }, Bb = { "D4", "F4" }, A = { "C#4", "E4" },
  F = { "F4", "A4" }, Gm = { "D4", "G4" },
}
local ROOT = { Dm = "D2", C = "C2", Bb = "A#1", A = "A1", F = "F2", Gm = "G1" }

-- 8th-note chugs on the chord's third and fifth
local function chugs(chords)
  local t = {}
  for _, c in ipairs(chords) do
    local p = PAIRS[c]
    t[#t + 1] = rep(("%s:1 R:1 %s:1 R:1"):format(p[1], p[2]), 4) .. "|"
  end
  return table.concat(t, "\n") .. "\n"
end
-- the root in 8ths, jumping an octave on the offbeats
local function drive(up, chords)
  local t = {}
  for _, c in ipairs(chords) do
    local r = ROOT[c]
    t[#t + 1] = rep(r .. ":1 R:1 " .. up(r, 12) .. ":1 R:1", 4) .. "|"
  end
  return table.concat(t, "\n") .. "\n"
end
-- the root held a beat, then two 8ths: lighter
local function pulse(up, chords)
  local t = {}
  for _, c in ipairs(chords) do
    local r = ROOT[c]
    t[#t + 1] = rep(r .. ":3 R:1 " .. up(r, 12) .. ":2 " .. r .. ":2", 2) .. "|"
  end
  return table.concat(t, "\n") .. "\n"
end
local BASS_INTRO = [[
nt:12:19
D2:1 R:1 D2:1 R:1 D2:1 R:1 C2:1 D2:1 R:8 |
D2:1 R:1 D2:1 R:1 D2:1 R:1 C2:1 D2:1 A1:2 C#2:2 E2:2 G2:2 |
L
]]
local INTRO_DRUMS = [[
noise:3 ds:12
x4:1 r1 x4:1 r1 x4:1 r1 x4:1 x4:1 r8 |
x4:1 r1 x4:1 r1 x4:1 r1 x4:1 x4:1 x4:1 x4:1 x4:1 x4:1 x4:2 x4:2 |
L
]]

local BEAT = "x2:2 x2:2 x4:2 x2:2 x2:2 x2:2 x4:2 x2:2 |"
local FILL = "x2:2 x2:2 x4:2 x2:2 x4:1 x4:1 x4:1 x4:1 x4:2 x4:2 |"
local DRIVE = "x11:2 x2:1 x2:1 x4:2 x2:1 x2:1 x2:2 x2:1 x2:1 x4:2 x2:1 x2:1 |"
local DFILL = "x11:2 x2:1 x2:1 x4:2 x2:1 x2:1 x4:1 x4:1 x4:1 x4:1 x11:2 x11:2 |"

local function battle(CrystalSong, who)
  local line, up = CrystalSong.line, CrystalSong.up
  local lead, harmony, bass, drums
  if who == "chris" then
    lead = line("tempo:96 vol:77 duty:3 vib:8:12 nt:12:C2\n" .. tr(up, INTRO, -12)
      .. "L env:D3\n" .. tr(up, A .. B, -12) .. "J")
    harmony = line("duty:2 pof:1 nt:12:81\nR:16 |\nR:16 |\nL env:92\n" .. chugs(CA) .. chugs(CB) .. "J")
    bass = line(BASS_INTRO .. drive(up, CA) .. drive(up, CB) .. "J", true)
    drums = INTRO_DRUMS .. rep(DRIVE, 7) .. " " .. DFILL .. " " .. rep(DRIVE, 7) .. " " .. DFILL .. " J"
  else
    lead = line("tempo:92 vol:77 duty:2 vib:12:24 nt:12:A3\n" .. INTRO .. "L env:A3\n" .. A .. B .. "J")
    harmony = line("duty:1 pof:1 nt:12:81\nR:16 |\nR:16 |\nL env:82\n" .. tr(up, chugs(CA) .. chugs(CB), 12) .. "J")
    bass = line(BASS_INTRO .. pulse(up, CA) .. pulse(up, CB) .. "J", true)
    drums = INTRO_DRUMS .. rep(BEAT, 7) .. " " .. FILL .. " " .. rep(BEAT, 7) .. " " .. FILL .. " J"
  end
  return (CrystalSong.build({ lead, harmony, bass, drums }))
end

-- With the full team (meeting 6 on): faster, a crash into each part, and
-- the A part's return doubled an octave apart.
local function champion(CrystalSong, who)
  local line, up = CrystalSong.line, CrystalSong.up
  local CRASH = "x12:2 x2:2 x4:2 x2:2 x2:2 x2:2 x4:2 x2:2 |"
  local lead, harmony, bass, drums
  if who == "chris" then
    lead = line("tempo:88 vol:77 duty:3 vib:8:12 nt:12:D2\n" .. tr(up, INTRO, -12)
      .. "L env:D3\n" .. tr(up, A .. B, -12) .. "env:D4\n" .. tr(up, A, -12) .. "J")
    harmony = line("duty:2 pof:1 nt:12:81\nR:16 |\nR:16 |\nL env:92\n" .. chugs(CA) .. chugs(CB)
      .. "duty:1 env:A3\n" .. A .. "duty:2 J")
    bass = line(BASS_INTRO .. drive(up, CA) .. drive(up, CB) .. drive(up, CA) .. "J", true)
    drums = INTRO_DRUMS .. CRASH .. " " .. rep(DRIVE, 6) .. " " .. DFILL .. " " .. CRASH .. " " .. rep(DRIVE, 6)
      .. " " .. DFILL .. " " .. CRASH .. " " .. rep(DRIVE, 6) .. " " .. DFILL .. " J"
  else
    lead = line("tempo:84 vol:77 duty:2 vib:12:24 nt:12:B3\n" .. INTRO .. "L env:B3\n" .. A .. B
      .. "env:B4\n" .. A .. "J")
    harmony = line("duty:1 pof:1 nt:12:81\nR:16 |\nR:16 |\nL env:82\n" .. tr(up, chugs(CA) .. chugs(CB), 12)
      .. "duty:2 env:93\n" .. tr(up, A, -12) .. "duty:1 J")
    bass = line(BASS_INTRO .. pulse(up, CA) .. pulse(up, CB) .. drive(up, CA) .. "J", true)
    drums = INTRO_DRUMS .. CRASH .. " " .. rep(BEAT, 6) .. " " .. FILL .. " " .. CRASH .. " " .. rep(BEAT, 6)
      .. " " .. FILL .. " " .. CRASH .. " " .. rep(BEAT, 6) .. " " .. FILL .. " J"
  end
  return (CrystalSong.build({ lead, harmony, bass, drums }))
end

-- As they walk up: the battle's opening stabs, then a laid-back strut on
-- the hook's first notes over offbeat stabs.
local WALK = [[
R:4 D5:2 A4:1 R:1 D5:2 R:2 F5:2 E5:2 |
D5:2 R:2 C5:2 R:2 E5:4 R:4 |
R:4 F5:2 D5:1 R:1 F5:2 R:2 A#5:2 A5:2 |
G5:2 R:2 E5:2 R:2 C#5:4 R:4 |
R:4 D5:2 A4:1 R:1 D5:2 R:2 F5:2 A5:2 |
G5:2 R:2 E5:2 C5:2 E5:2 R:2 G5:4 |
F5:2 R:2 D5:2 F5:2 A#5:4 A5:2 G5:2 |
A5:4 E5:2 C#5:2 A4:2 R:6 |
]]
local WALK_STING = "D5:1 R:1 D5:1 R:1 D5:1 R:1 C5:1 D5:1 env:B6 A5:8 |\nR:16 |\n"
local function encounter(CrystalSong, who)
  local line, up = CrystalSong.line, CrystalSong.up
  local chords = CA
  local stabs, strut = {}, {}
  for i, c in ipairs(chords) do
    local p, r = PAIRS[c], ROOT[c]
    stabs[#stabs + 1] = rep(("R:2 %s:1 R:1 R:2 %s:1 R:1"):format(p[1], p[2]), 2) .. "|"
    local tail = i == #chords and "R:2 A1:2 C#2:2" or ("R:2 %s:2 %s:2"):format(up(r, 7), up(r, 12))
    strut[#strut + 1] = ("%s:2 R:1 %s:1 R:2 %s:2 %s:2 %s |"):format(r, r, up(r, 12), up(r, 7), tail)
  end
  stabs, strut = table.concat(stabs, "\n") .. "\n", table.concat(strut, "\n") .. "\n"
  local bassIntro = "nt:12:19\nD2:1 R:1 D2:1 R:1 D2:1 R:1 C2:1 D2:1 A1:8 |\nR:16 |\nL\n"
  local drumIntro = "noise:3 ds:12\nx4:1 r1 x4:1 r1 x4:1 r1 x4:1 x4:1 x11:2 r6 |\n"
    .. "x2:2 r2 x2:2 r2 x4:1 x4:1 x4:1 x4:1 r4 |\nL\n"
  local lead, harmony, drums
  if who == "chris" then
    lead = line("tempo:116 vol:77 duty:3 vib:8:12 nt:12:C2\n" .. tr(up, WALK_STING, -12) .. "L env:C2\n"
      .. tr(up, WALK, -12) .. "J")
    harmony = line("duty:2 pof:1 nt:12:81\nR:16 |\nR:16 |\nL env:81\n" .. stabs .. "J")
    drums = drumIntro .. rep("x11:2 r2 x4:2 r2 x2:2 x2:2 x4:2 r2 |", 7)
      .. " x11:2 r2 x4:2 r2 x4:1 x4:1 x4:2 x4:2 x4:2 | J"
  else
    lead = line("tempo:120 vol:77 duty:2 vib:12:24 nt:12:B2\n" .. WALK_STING .. "L env:B2\n" .. WALK .. "J")
    harmony = line("duty:1 pof:1 nt:12:71\nR:16 |\nR:16 |\nL env:71\n" .. tr(up, stabs, 12) .. "J")
    drums = drumIntro .. rep("x2:2 r2 x4:2 r2 x2:2 x2:2 x4:2 r2 |", 7)
      .. " x2:2 r2 x4:2 r2 x4:1 x4:1 x4:2 x4:2 x4:2 | J"
  end
  local bass = line(bassIntro .. strut .. "J", true)
  return (CrystalSong.build({ lead, harmony, bass, drums }))
end

function KrisSongs.defs(CrystalSong)
  return {
    [KrisSongs.KRIS] = battle(CrystalSong, "kris"),
    [KrisSongs.CHRIS] = battle(CrystalSong, "chris"),
    [KrisSongs.KRIS_CHAMPION] = champion(CrystalSong, "kris"),
    [KrisSongs.CHRIS_CHAMPION] = champion(CrystalSong, "chris"),
    [KrisSongs.KRIS_ENCOUNTER] = encounter(CrystalSong, "kris"),
    [KrisSongs.CHRIS_ENCOUNTER] = encounter(CrystalSong, "chris"),
  }
end

return KrisSongs
