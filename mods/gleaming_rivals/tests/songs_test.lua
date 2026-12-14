-- Cap's and Laser's songs: src/CrystalSong.lua (Crystal's music bytes),
-- src/CapSongs.lua and src/LaserSongs.lua.  Pure Lua, no ROM.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local CS = require("mods.gleaming_rivals.src.CrystalSong")
local CapSongs = require("mods.gleaming_rivals.src.CapSongs")
local LaserSongs = require("mods.gleaming_rivals.src.LaserSongs")
local KrisSongs = require("mods.gleaming_rivals.src.KrisSongs")

local function bytes(def)
  local t = {}
  for i = 1, #def.chip.blob do t[i] = def.chip.blob:byte(i) end
  return t
end

-- Crystal's commands (pokecrystal macros/scripts/audio.asm).
do
  local def = CS.build({ "tempo:100 duty:2 nt:12:B2 o3 e4 c#2 r18 x3:1" })
  T.eq(table.concat(bytes(def), ","), table.concat({
    0xDA, 0x00, 100,      -- tempo, big-endian
    0xDB, 2,              -- duty_cycle
    0xD8, 12, 0xB2,       -- note_type 12, volume 11, fade 2
    0xD5,                 -- octave 3
    0x53, 0x21,           -- E len 4, C# len 2
    0x0F, 0x01,           -- rest 16 + rest 2
    0x30,                 -- drum 3 len 1
    0xFF,                 -- sound_ret: no loop
  }, ","), "note, octave, rest, drum and command bytes")
  T.eq(def.chip.channels[1].number, 1, "channel 1")
  T.eq(def.chip.channels[1].address, 0x4000, "at the blob's start ($4000)")
end

-- Loops: [ ]n is sound_loop n, L/J the endless loop; addresses are the
-- blob's, little-endian.
do
  local def, len = CS.build({ "o4 c1 L [ d1 ]3 e1 J", "o2 r1 L r4 J" })
  local b = bytes(def)
  T.eq(table.concat(b, ",", 1, 9), table.concat({
    0xD4, 0x10, 0xD4, 0x30, 0xFD, 3, 0x02, 0x40, 0x50,
  }, ","), "an octave again inside the loop, sound_loop 3 back to $4002")
  T.eq(table.concat(b, ",", 10, 13), table.concat({ 0xFD, 0, 0x02, 0x40 }, ","), "endless loop back to L")
  T.eq(def.chip.channels[2].address, 0x4000 + 13, "channel 2 after channel 1")
  T.eq(len.intro, 1, "intro length")
  T.eq(len.loop, 4, "loop length counts the repeats")
end

-- Every channel must loop together.
do
  local ok, err = pcall(CS.build, { "o4 c4 L d4 J", "o4 c4 L d2 J" })
  T.check(not ok and tostring(err):find("loop") ~= nil, "channels of different lengths refused")
  local okBar = pcall(CS.build, { "o4 c4 |" })
  T.check(not okBar, "an incomplete bar refused")
  local okTok = pcall(CS.build, { "o4 h4" })
  T.check(not okTok, "an unknown token refused")
end

-- Pitch names: pulse `octave n` plays C(n+1), the wave an octave lower.
do
  T.eq(CS.line("E5:3 R:2 Bb3:1"), "o4 e3 r2 o2 a#1", "pulse octaves")
  T.eq(CS.line("E2:2", true), "o2 e2", "wave octaves")
  T.eq(CS.up("B1", 12), "B2", "up an octave")
  T.eq(CS.up("E2", 7), "B2", "up a fifth")
end

-- Cap's three songs assemble, four channels each, looping together.
do
  local defs = CapSongs.defs(CS)
  for _, id in ipairs({ CapSongs.BATTLE, CapSongs.CHAMPION, CapSongs.ENCOUNTER }) do
    local def = defs[id]
    T.check(def and def.chip and #def.chip.blob > 0, id .. " assembles")
    T.eq(#def.chip.channels, 4, id .. ": two pulses, wave and noise")
    T.check(#def.chip.blob < 0x4000, id .. ": fits in a bank")
  end
end

-- Laser's three songs assemble, three channels each (no drums).
do
  local defs = LaserSongs.defs(CS)
  for _, id in ipairs({ LaserSongs.BATTLE, LaserSongs.CHAMPION, LaserSongs.ENCOUNTER }) do
    local def = defs[id]
    T.check(def and def.chip and #def.chip.blob > 0, id .. " assembles")
    T.eq(#def.chip.channels, 3, id .. ": two pulses and wave")
    T.check(#def.chip.blob < 0x4000, id .. ": fits in a bank")
  end
end

-- Kris's songs, two arrangements each, assemble, four channels each.
do
  local defs = KrisSongs.defs(CS)
  for _, id in ipairs({ KrisSongs.KRIS, KrisSongs.CHRIS, KrisSongs.KRIS_CHAMPION, KrisSongs.CHRIS_CHAMPION,
    KrisSongs.KRIS_ENCOUNTER, KrisSongs.CHRIS_ENCOUNTER }) do
    local def = defs[id]
    T.check(def and def.chip and #def.chip.blob > 0, id .. " assembles")
    T.eq(#def.chip.channels, 4, id .. ": two pulses, wave and noise")
    T.check(#def.chip.blob < 0x4000, id .. ": fits in a bank")
  end
  T.check(defs[KrisSongs.KRIS].chip.blob ~= defs[KrisSongs.CHRIS].chip.blob, "two arrangements")
end

T.finish("gleaming_rivals songs")
