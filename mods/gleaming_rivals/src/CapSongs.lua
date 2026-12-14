-- Cap's own songs (Gleaming Rivals): written for the mod, in Crystal's
-- music format (src/CrystalSong.lua).
--   CapSongs.BATTLE     his battle theme until his full team
--   CapSongs.CHAMPION   his battle theme with the full team (Route 26 on)
--   CapSongs.ENCOUNTER  his song as he walks up
--   CapSongs.defs(CrystalSong)   { [id] = registry def } for content.music
local CapSongs = {}

CapSongs.BATTLE = "Music_GleamingCapBattle"
CapSongs.CHAMPION = "Music_GleamingCapChampion"
CapSongs.ENCOUNTER = "Music_GleamingCapEncounter"

-- Until the full team: E minor, the hook over driving bass, soft hats.
local function battle(CrystalSong)
  local line, rep, up = CrystalSong.line, CrystalSong.rep, CrystalSong.up
  -- ---------------------------------------------------------------- lead
  local lead = line([[
  tempo:100 vol:77 duty:2 vib:16:23 nt:12:B2
  E4:2 R:2 E4:2 R:2 E4:1 R:1 E4:1 R:1 D4:2 D#4:2 |
  E4:2 R:2 G4:2 R:2 F#4:4 B4:1 C5:1 D5:1 D#5:1 |
  E5:2 R:2 E5:2 R:2 E5:1 R:1 E5:1 R:1 D5:2 D#5:2 |
  E5:2 R:2 G5:2 R:2 env:B4 F#5:4 D#5:4 |
  L
  env:B2 E5:3 F#5:1 G5:4 F#5:2 E5:2 D5:2 B4:2 |
  E5:6 D5:2 C5:4 B4:2 C5:2 |
  D5:3 E5:1 F#5:4 A5:4 F#5:2 D5:2 |
  env:B5 D#5:8 env:B2 B4:2 D#5:2 F#5:2 A5:2 |
  G5:3 F#5:1 E5:4 B5:4 G5:2 E5:2 |
  G5:4 E5:2 C5:2 G5:2 A5:2 B5:4 |
  A5:4 G5:2 E5:2 D#5:4 F#5:2 A5:2 |
  G5:2 F#5:2 env:B5 E5:8 env:B2 R:1 B4:1 C5:1 D5:1 |
  E5:3 F#5:1 G5:4 F#5:2 E5:2 D5:2 B4:2 |
  E5:6 D5:2 C5:4 B4:2 C5:2 |
  D5:3 E5:1 F#5:4 A5:4 F#5:2 D5:2 |
  env:B5 D#5:8 env:B2 B4:2 D#5:2 F#5:2 A5:2 |
  B5:3 A5:1 G5:4 E5:4 G5:2 B5:2 |
  A5:6 G5:2 E5:4 G5:4 |
  A5:4 F#5:2 D5:2 F#5:4 A5:4 |
  G5:2 A5:2 B5:4 A5:2 G5:2 F#5:2 D5:2 |
  env:B2 A4:3 C5:1 E5:4 D5:2 C5:2 B4:2 A4:2 |
  B4:3 E5:1 G5:4 F#5:2 E5:2 D5:2 B4:2 |
  C5:3 E5:1 A5:4 G5:2 E5:2 C5:2 A4:2 |
  env:B4 B4:4 D#5:4 F#5:4 D#5:4 |
  env:B2 E5:3 G5:1 E5:4 C5:4 E5:2 G5:2 |
  F#5:3 A5:1 F#5:4 D5:4 F#5:2 A5:2 |
  A5:4 F#5:2 D#5:2 F#5:4 B4:4 |
  D#5:2 E5:2 F#5:2 A5:2 G5:2 F#5:2 E5:2 D#5:2 |
  env:B1 E5:1 E5:1 B4:1 E5:1 G5:2 E5:2 F#5:1 E5:1 D5:2 E5:4 |
  F5:1 F5:1 C5:1 F5:1 A5:2 F5:2 G5:1 F5:1 E5:2 F5:4 |
  E5:1 E5:1 B4:1 E5:1 G5:2 E5:2 F#5:1 E5:1 D5:2 E5:4 |
  F5:1 F5:1 C5:1 F5:1 A5:2 G5:2 F5:1 E5:1 D5:2 F5:4 |
  env:B3 G5:4 D5:2 G5:2 B5:4 G5:4 |
  A5:4 F5:2 C5:2 F5:4 A5:4 |
  G5:2 F#5:2 E5:2 D5:2 E5:2 G5:2 B5:4 |
  B5:4 A5:2 F#5:2 D#5:4 B4:4 |
  J
  ]])

  -- ---------------------------------------------------------------- harmony
  -- eighth-note pulses between two chord tones
  local function alt(lo, hi, eighths)
    local s = {}
    for i = 1, eighths do s[#s + 1] = ((i % 2 == 1) and lo or hi) .. ":2" end
    return table.concat(s, " ")
  end
  local PAIRS = {
    Em = { "E4", "B4" }, C = { "E4", "C5" }, D = { "F#4", "D5" }, B = { "D#4", "B4" },
    Am = { "C4", "A4" }, B7 = { "D#4", "A4" }, G = { "D4", "B4" }, F = { "F4", "C5" },
  }
  local function pulses(chords)
    local bars = {}
    for _, c in ipairs(chords) do
      if type(c) == "table" then
        local p, q = PAIRS[c[1]], PAIRS[c[2]]
        bars[#bars + 1] = alt(p[1], p[2], 4) .. " " .. alt(q[1], q[2], 4) .. " |"
      else
        bars[#bars + 1] = alt(PAIRS[c][1], PAIRS[c][2], 8) .. " |"
      end
    end
    return table.concat(bars, "\n")
  end
  local A1 = { "Em", "C", "D", "B", "Em", "C", { "Am", "B7" }, "Em" }
  local A2 = { "Em", "C", "D", "B", "Em", "C", "D", "D" }

  -- the C section's riff an octave below the lead
  local riff = [[
  E4:1 E4:1 B3:1 E4:1 G4:2 E4:2 F#4:1 E4:1 D4:2 E4:4 |
  F4:1 F4:1 C4:1 F4:1 A4:2 F4:2 G4:1 F4:1 E4:2 F4:4 |
  E4:1 E4:1 B3:1 E4:1 G4:2 E4:2 F#4:1 E4:1 D4:2 E4:4 |
  F4:1 F4:1 C4:1 F4:1 A4:2 C5:2 B4:1 A4:1 G4:2 F4:4 |
  ]]

  local harmony = line([[
  duty:1 vib:16:12 pof:1 nt:12:92
  R:16 |
  R:12 F#4:1 G4:1 A4:1 B4:1 |
  B4:2 R:2 B4:2 R:2 B4:1 R:1 B4:1 R:1 B4:2 B4:2 |
  B4:2 R:2 B4:2 R:2 env:94 A4:4 F#4:4 |
  L
  env:91 ]] .. pulses(A1) .. "\n" .. pulses(A2) .. [[

  env:91 ]] .. pulses({ "Am", "Em", "Am", "B", "C", "D", "B", "B" }) .. [[

  env:A1 ]] .. riff .. [[
  env:A3 B4:4 G4:2 B4:2 D5:4 B4:4 |
  C5:4 A4:2 F4:2 A4:4 C5:4 |
  B4:2 A4:2 G4:2 F#4:2 G4:2 B4:2 E5:4 |
  D#5:4 F#4:2 A4:2 B4:4 D#4:4 |
  J
  ]])

  -- ---------------------------------------------------------------- bass
  local ROOT = { Em = "E2", C = "C2", D = "D2", B = "B1", Am = "A1", B7 = "B1", G = "G1", F = "F2" }
  local function octaves(chords)
    local bars = {}
    for _, c in ipairs(chords) do
      local function half(r, n)
        local s = {}
        for _ = 1, n do s[#s + 1] = r .. ":2 " .. up(r, 12) .. ":2" end
        return table.concat(s, " ")
      end
      if type(c) == "table" then
        bars[#bars + 1] = half(ROOT[c[1]], 2) .. " " .. half(ROOT[c[2]], 2) .. " |"
      else
        bars[#bars + 1] = half(ROOT[c], 4) .. " |"
      end
    end
    return table.concat(bars, "\n")
  end
  local function drive(chords)
    local bars = {}
    for _, c in ipairs(chords) do
      local r = ROOT[c]
      bars[#bars + 1] = rep(("%s:1 %s:1 %s:2"):format(r, r, up(r, 12)), 4) .. "|"
    end
    return table.concat(bars, "\n")
  end

  local bass = line([[
  nt:12:19
  E2:2 R:2 E2:2 R:2 E2:1 R:1 E2:1 R:1 D2:2 D#2:2 |
  E2:2 R:2 G2:2 R:2 F#2:4 B1:4 |
  E2:2 R:2 E2:2 R:2 E2:1 R:1 E2:1 R:1 D2:2 D#2:2 |
  E2:2 R:2 E2:2 R:2 B1:4 B1:4 |
  L
  ]] .. octaves(A1) .. "\n" .. octaves(A2) .. "\n"
    .. octaves({ "Am", "Em", "Am", "B", "C", "D", "B", "B" }) .. "\n"
    .. drive({ "Em", "F", "Em", "F", "G", "F", "Em", "B" }) .. [[

  J
  ]], true)

  -- ---------------------------------------------------------------- drums
  local BEAT = "x2:2 x2:2 x4:2 x2:2 x2:2 x2:2 x4:2 x2:2 |"
  local OPEN = "x2:2 x2:2 x4:2 x2:2 x2:2 x2:2 x4:2 x2:2 |"
  local FILL = "x2:2 x2:2 x4:2 x2:2 x4:1 x4:1 x4:1 x4:1 x11:2 x11:2 |"
  local DRIVE = "x2:1 x2:1 x4:2 x2:1 x2:1 x4:2 x2:1 x2:1 x4:2 x2:1 x2:1 x4:2 |"
  local DRIVEOPEN = "x2:1 x2:1 x4:2 x2:1 x2:1 x4:2 x2:1 x2:1 x4:2 x2:1 x2:1 x4:2 |"

  local drums = table.concat({
    "noise:3 ds:12",
    rep("x2:2", 8) .. "|",
    rep("x2:2", 6) .. "x4:1 x4:1 x4:1 x4:1 |",
    "x4:2 r2 x4:2 r2 x4:1 r1 x4:1 r1 x4:2 x4:2 |",
    "x4:2 r2 x4:2 r2 x4:1 x4:1 x4:1 x4:1 x4:2 x4:2 |",
    "L",
    OPEN, rep(BEAT, 6), FILL,
    OPEN, rep(BEAT, 6), FILL,
    OPEN, rep(BEAT, 6), FILL,
    DRIVEOPEN, rep(DRIVE, 6), FILL,
    "J",
  }, "\n")

  return (CrystalSong.build({ lead, harmony, bass, drums }))
end

-- With the full team: the same hook, bigger (runs, long high notes, a
-- Phrygian riff, crashes).
local function champion(CrystalSong)
  local line, rep, up = CrystalSong.line, CrystalSong.rep, CrystalSong.up
  -- ---------------------------------------------------------------- lead
  local lead = line([[
  tempo:100 vol:77 duty:2 vib:16:23 nt:12:B2
  E5:1 B4:1 G4:1 E4:1 F#5:1 C5:1 A4:1 F#4:1 G5:1 D5:1 B4:1 G4:1 A5:1 E5:1 C5:1 A4:1 |
  env:B7 B5:8 env:B2 R:4 B4:1 C5:1 D5:1 D#5:1 |
  E5:2 R:2 E5:2 R:2 E5:1 R:1 E5:1 R:1 D5:2 D#5:2 |
  E5:2 R:2 G5:2 R:2 env:B4 F#5:4 D#5:4 |
  L
  env:B2 E5:3 F#5:1 G5:4 F#5:2 E5:2 D5:2 B4:2 |
  E5:6 D5:2 C5:4 B4:2 C5:2 |
  D5:3 E5:1 F#5:4 A5:4 F#5:2 D5:2 |
  env:B5 D#5:8 env:B2 B4:2 D#5:2 F#5:2 A5:2 |
  G5:3 F#5:1 E5:4 B5:4 G5:2 E5:2 |
  G5:4 E5:2 C5:2 G5:2 A5:2 B5:4 |
  A5:4 G5:2 E5:2 D#5:4 F#5:2 A5:2 |
  G5:2 F#5:2 env:B5 E5:8 env:B2 R:1 B4:1 C5:1 D5:1 |
  E5:3 F#5:1 G5:4 F#5:2 E5:2 D5:2 B4:2 |
  E5:6 D5:2 C5:4 B4:2 C5:2 |
  D5:3 E5:1 F#5:4 A5:4 F#5:2 D5:2 |
  env:B5 D#5:8 env:B2 B4:2 D#5:2 F#5:2 A5:2 |
  B5:3 A5:1 G5:4 E5:4 G5:2 B5:2 |
  C6:6 B5:2 A5:4 G5:4 |
  A5:4 F#5:2 D5:2 F#5:4 A5:4 |
  G5:2 A5:2 B5:4 A5:2 G5:2 F#5:2 D5:2 |
  env:B7 E5:12 G5:4 |
  F#5:12 A5:4 |
  B5:8 A5:4 G5:4 |
  F#5:4 G5:4 E5:8 |
  E5:12 G5:4 |
  A5:8 B5:4 C6:4 |
  B5:12 A5:2 F#5:2 |
  env:B3 D#5:4 F#5:2 A5:2 B5:2 A5:2 F#5:2 D#5:2 |
  env:B1 E5:1 E5:1 B4:1 E5:1 G5:2 E5:2 F#5:1 E5:1 D5:2 E5:4 |
  F5:1 F5:1 C5:1 F5:1 A5:2 F5:2 G5:1 F5:1 E5:2 F5:4 |
  E5:1 E5:1 B4:1 E5:1 G5:2 E5:2 F#5:1 E5:1 D5:2 E5:4 |
  F5:1 F5:1 C5:1 F5:1 A5:2 C6:2 B5:1 A5:1 G5:2 F5:4 |
  env:B3 G5:4 D5:2 G5:2 B5:4 G5:4 |
  A5:4 F5:2 C5:2 F5:4 A5:4 |
  G5:2 F#5:2 E5:2 D5:2 E5:2 G5:2 B5:4 |
  B5:4 A5:2 F#5:2 D#5:4 B4:4 |
  J
  ]])

  -- ---------------------------------------------------------------- harmony
  -- eighth-note pulses between two chord tones
  local function alt(lo, hi, eighths)
    local s = {}
    for i = 1, eighths do s[#s + 1] = ((i % 2 == 1) and lo or hi) .. ":2" end
    return table.concat(s, " ")
  end
  local PAIRS = {
    Em = { "E4", "B4" }, C = { "E4", "C5" }, D = { "F#4", "D5" }, B = { "D#4", "B4" },
    Am = { "C4", "A4" }, B7 = { "D#4", "A4" }, G = { "D4", "B4" }, F = { "F4", "C5" },
  }
  local function pulses(chords)
    local bars = {}
    for _, c in ipairs(chords) do
      if type(c) == "table" then
        local p, q = PAIRS[c[1]], PAIRS[c[2]]
        bars[#bars + 1] = alt(p[1], p[2], 4) .. " " .. alt(q[1], q[2], 4) .. " |"
      else
        bars[#bars + 1] = alt(PAIRS[c][1], PAIRS[c][2], 8) .. " |"
      end
    end
    return table.concat(bars, "\n")
  end
  local A1 = { "Em", "C", "D", "B", "Em", "C", { "Am", "B7" }, "Em" }
  local A2 = { "Em", "C", "D", "B", "Em", "C", "D", "D" }

  -- the C section's riff an octave below the lead
  local riff = [[
  E4:1 E4:1 B3:1 E4:1 G4:2 E4:2 F#4:1 E4:1 D4:2 E4:4 |
  F4:1 F4:1 C4:1 F4:1 A4:2 F4:2 G4:1 F4:1 E4:2 F4:4 |
  E4:1 E4:1 B3:1 E4:1 G4:2 E4:2 F#4:1 E4:1 D4:2 E4:4 |
  F4:1 F4:1 C4:1 F4:1 A4:2 C5:2 B4:1 A4:1 G4:2 F4:4 |
  ]]

  local harmony = line([[
  duty:1 vib:16:12 pof:1 nt:12:92
  E4:1 B3:1 G3:1 E3:1 F#4:1 C4:1 A3:1 F#3:1 G4:1 D4:1 B3:1 G3:1 A4:1 E4:1 C4:1 A3:1 |
  env:97 D#5:8 env:92 R:4 F#4:1 G4:1 A4:1 B4:1 |
  B4:2 R:2 B4:2 R:2 B4:1 R:1 B4:1 R:1 B4:2 B4:2 |
  B4:2 R:2 B4:2 R:2 env:94 A4:4 F#4:4 |
  L
  env:91 ]] .. pulses(A1) .. "\n" .. pulses(A2) .. [[

  env:A7 C5:16 | D5:16 | G5:16 | B4:16 | C5:16 | F#5:16 | D#5:16 | B4:16 |
  env:A1 ]] .. riff .. [[
  env:A3 B4:4 G4:2 B4:2 D5:4 B4:4 |
  C5:4 A4:2 F4:2 A4:4 C5:4 |
  B4:2 A4:2 G4:2 F#4:2 G4:2 B4:2 E5:4 |
  D#5:4 F#4:2 A4:2 B4:4 D#4:4 |
  J
  ]])

  -- ---------------------------------------------------------------- bass
  local ROOT = { Em = "E2", C = "C2", D = "D2", B = "B1", Am = "A1", B7 = "B1", G = "G1", F = "F2" }
  local function octaves(chords)
    local bars = {}
    for _, c in ipairs(chords) do
      local function half(r, n)
        local s = {}
        for _ = 1, n do s[#s + 1] = r .. ":2 " .. up(r, 12) .. ":2" end
        return table.concat(s, " ")
      end
      if type(c) == "table" then
        bars[#bars + 1] = half(ROOT[c[1]], 2) .. " " .. half(ROOT[c[2]], 2) .. " |"
      else
        bars[#bars + 1] = half(ROOT[c], 4) .. " |"
      end
    end
    return table.concat(bars, "\n")
  end
  local function halftime(chords)
    local bars = {}
    for _, c in ipairs(chords) do
      local r = ROOT[c]
      bars[#bars + 1] = ("%s:6 %s:2 %s:4 %s:4 |"):format(r, r, up(r, 12), up(r, 7))
    end
    return table.concat(bars, "\n")
  end
  local function drive(chords)
    local bars = {}
    for _, c in ipairs(chords) do
      local r = ROOT[c]
      bars[#bars + 1] = rep(("%s:1 %s:1 %s:2"):format(r, r, up(r, 12)), 4) .. "|"
    end
    return table.concat(bars, "\n")
  end

  local bass = line([[
  nt:12:19
  E2:2 E3:2 F#2:2 F#3:2 G2:2 G3:2 A2:2 A3:2 |
  B1:8 R:4 B2:1 C3:1 D3:1 D#3:1 |
  E2:2 R:2 E2:2 R:2 E2:1 R:1 E2:1 R:1 D2:2 D#2:2 |
  E2:2 R:2 E2:2 R:2 B1:4 B1:4 |
  L
  ]] .. octaves(A1) .. "\n" .. octaves(A2) .. "\n"
    .. halftime({ "C", "D", "Em", "Em", "C", "D", "B", "B" }) .. "\n"
    .. drive({ "Em", "F", "Em", "F", "G", "F", "Em", "B" }) .. [[

  J
  ]], true)

  -- ---------------------------------------------------------------- drums
  local BEAT = "x3:2 x3:2 x4:2 x3:2 x3:2 x3:2 x4:2 x3:2 |"
  local OPEN = "x12:2 x3:2 x4:2 x3:2 x3:2 x3:2 x4:2 x3:2 |"
  local FILL = "x3:2 x3:2 x4:2 x3:2 x4:1 x4:1 x4:1 x4:1 x11:2 x11:2 |"
  local HALF = "x1:4 x3:4 x4:4 x3:4 |"
  local HALFOPEN = "x12:4 x3:4 x4:4 x3:4 |"
  local DRIVE = "x3:1 x3:1 x4:2 x3:1 x3:1 x4:2 x3:1 x3:1 x4:2 x3:1 x3:1 x4:2 |"
  local DRIVEOPEN = "x12:2 x4:2 x3:1 x3:1 x4:2 x3:1 x3:1 x4:2 x3:1 x3:1 x4:2 |"

  local drums = table.concat({
    "noise:3 ds:12",
    rep("x3:2", 8) .. "|",
    "x12:8 x4:1 x4:1 x4:1 x4:1 x4:4 |",
    "x4:2 r2 x4:2 r2 x4:1 r1 x4:1 r1 x4:2 x4:2 |",
    "x4:2 r2 x4:2 r2 x4:1 x4:1 x4:1 x4:1 x4:2 x4:2 |",
    "L",
    OPEN, rep(BEAT, 6), FILL,
    OPEN, rep(BEAT, 6), FILL,
    HALFOPEN, rep(HALF, 6), FILL,
    DRIVEOPEN, rep(DRIVE, 6), FILL,
    "J",
  }, "\n")

  return (CrystalSong.build({ lead, harmony, bass, drums }))
end

-- The walk-up: a sting on the hook's first notes, then a laid-back strut.
local function encounter(CrystalSong)
  local line, rep, up = CrystalSong.line, CrystalSong.rep, CrystalSong.up
  local L1 = "R:2 E5:1 F#5:1 G5:2 R:2 F#5:1 E5:1 R:2 D5:2 B4:2 |\n"
  local lead = line([[
  tempo:132 vol:77 duty:2 vib:16:23 nt:12:B2
  E5:1 F#5:1 G5:1 env:B6 B5:9 env:B2 R:4 |
  R:16 |
  L env:B2
  ]] .. L1 .. [[
  E5:4 R:4 B4:1 R:1 D5:1 R:1 E5:2 R:2 |
  R:2 C5:1 E5:1 G5:2 R:2 F#5:1 G5:1 R:2 E5:4 |
  env:B4 D#5:4 env:B2 R:2 F#5:2 B4:4 R:4 |
  ]] .. L1 .. [[
  G5:4 R:2 F#5:1 E5:1 D5:2 E5:2 R:4 |
  R:2 C5:1 E5:1 G5:2 R:2 A5:2 G5:2 E5:2 R:2 |
  F#5:2 R:2 D#5:2 R:2 B4:2 R:6 |
  J
  ]])

  local PAIRS = { Em = { "E4", "B4" }, C = { "E4", "C5" }, B = { "D#4", "B4" } }
  local CH = { "Em", "Em", "C", "B", "Em", "Em", "C", "B" }
  local stabs = {}
  for _, c in ipairs(CH) do
    local p = PAIRS[c]
    stabs[#stabs + 1] = ("R:4 %s:1 %s:1 R:6 %s:1 %s:1 R:2 |"):format(p[1], p[2], p[1], p[2])
  end
  local harmony = line([[
  duty:1 vib:16:12 pof:1 nt:12:97
  R:3 D#5:9 R:4 |
  R:16 |
  L env:91
  ]] .. table.concat(stabs, "\n") .. "\nJ")

  local ROOT = { Em = "E2", C = "C2", B = "B1" }
  local struts = {}
  for i, c in ipairs(CH) do
    local r = ROOT[c]
    if i == #CH then
      struts[#struts + 1] = ("%s:2 R:1 %s:1 R:2 %s:2 %s:2 R:2 D2:2 D#2:2 |"):format(r, r, up(r, 12), up(r, 7))
    else
      struts[#struts + 1] = ("%s:2 R:1 %s:1 R:2 %s:2 %s:2 R:2 %s:2 %s:2 |")
        :format(r, r, up(r, 12), up(r, 7), up(r, 7), up(r, 12))
    end
  end
  local bass = line([[
  nt:12:19
  E2:1 F#2:1 G2:1 B2:9 R:4 |
  B1:2 R:2 B1:2 R:2 D2:2 R:2 D#2:2 R:2 |
  L
  ]] .. table.concat(struts, "\n") .. "\nJ", true)

  local STRUT = "x2:2 r2 x4:2 r2 x2:2 x2:2 x4:2 r2 |"
  local FILL = "x2:2 r2 x4:2 r2 x4:1 x4:1 x4:2 x4:2 x4:2 |"
  local drums = table.concat({
    "noise:3 ds:12",
    "x4:1 x4:1 x4:1 x4:9 r4 |",
    "x2:2 r2 x2:2 r2 x4:1 x4:1 x4:2 x4:2 x4:2 |",
    "L",
    rep(STRUT, 7), FILL,
    "J",
  }, "\n")

  return (CrystalSong.build({ lead, harmony, bass, drums }))
end

function CapSongs.defs(CrystalSong)
  return {
    [CapSongs.BATTLE] = battle(CrystalSong),
    [CapSongs.CHAMPION] = champion(CrystalSong),
    [CapSongs.ENCOUNTER] = encounter(CrystalSong),
  }
end

return CapSongs
