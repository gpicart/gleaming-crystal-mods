-- The own animations of wave 3 (plan, "Animations"; PR 16): the forty
-- modern moves of src/Moves.lua's MODERN block, Aerial Ace to Zen Headbutt.
--
-- Same rules as wave 1 (src/Anims.lua, which merges this file with
-- Anims.addWave): every piece is Crystal's own, called by name; what is
-- taken from Gleaming Crystal is the choreography of the move there (the
-- order of the steps, the places, the angles, the timing).  Gleaming
-- Crystal plays these forty with Polished Crystal's scripts, so that is the
-- choreography followed here, except where Gleaming Crystal has its own:
-- Earth Power's columns of lava and Bulldoze on Magnitude's rocks.
--
-- Each script is a function of the builder (src/Anims.lua, "A small
-- builder"); the comment over it says which of Crystal's moves each piece
-- comes from.  Coordinates are the player's side: the user near (48, 92),
-- the foe near (136, 56).
local W = { SCRIPTS = {}, SUBS = {} }
local S = W.SCRIPTS

-- Crystal's objects in another of Crystal's palettes, and a few on another
-- of Crystal's movements (Anims.TINTS has the format).  Wave 1's copies are
-- used by name too (BUBBLE_RISE_BLUE, WAVE_BLUE, SOUND_GREEN...).
W.TINTS = {
  DIG_SAND_BLUE = { "DIG_SAND", "BLUE" },
  SOLAR_BEAM_CHARGE_BLUE = { "SOLAR_BEAM_CHARGE", "BLUE" },
  SOLAR_BEAM_CHARGE_GRAY = { "SOLAR_BEAM_CHARGE", "GRAY" },
  SOLAR_BEAM_CHARGE_YELLOW = { "SOLAR_BEAM_CHARGE", "YELLOW" },
  FLASH_BLUE = { "FLASH", "BLUE" }, FLASH_BROWN = { "FLASH", "BROWN" },
  SHINY_BLUE = { "SHINY", "BLUE" },
  WAVE_RED = { "WAVE", "RED" },
  HYDRO_PUMP_RED = { "HYDRO_PUMP", "RED" },
  SHADOW_BALL_GREEN = { "SHADOW_BALL", "GREEN" },
  BALL_POOF_GREEN = { "BALL_POOF", "GREEN" }, SLUDGE_BOMB_GREEN = { "SLUDGE_BOMB", "GREEN" },
  FOCUS_GRAY = { "FOCUS", "GRAY" },
  OCTAZOOKA_GREEN = { "OCTAZOOKA", "GREEN" },
  BEAM_GRAY = { "BEAM", "GRAY" }, BEAM_TIP_GRAY = { "BEAM_TIP", "GRAY" },
  METRONOME_SPARKLE_BLUE = { "METRONOME_SPARKLE", "BLUE" },
  ICE_CHUNK_BIG = { "BIG_ROCK", "BLUE" }, ICE_CHUNK_SMALL = { "SMALL_ROCK", "BLUE" },
  NEEDLE_BLUE = { "NEEDLE", "BLUE" }, NEEDLE_GREEN = { "NEEDLE", "GREEN" },
  ROCK_SMASH_GRAY = { "ROCK_SMASH", "GRAY" },
  VINE_WHIP1_GREEN = { "VINE_WHIP1", "GREEN" }, VINE_WHIP2_GREEN = { "VINE_WHIP2", "GREEN" },
  SLUDGE_BOMB_BROWN = { "SLUDGE_BOMB", "BROWN" },
  -- Stone Edge's stones: Rock Slide's big rock standing still at the foe's
  -- feet, then flying up on Focus Energy's movement.
  STONE_STILL = { "BIG_ROCK", "BROWN", "NULL" }, STONE_RISE = { "BIG_ROCK", "BROWN", "MOVE_UP" },
}

---------------------------------------------------------------------------
-- Small pieces several scripts share (Crystal's own subroutines, inlined).
---------------------------------------------------------------------------

-- Quick Attack's speed lines behind the user.
local function speedLines(b, name)
  for i, param in ipairs({ 2, 1, 0, 128, 129, 130 }) do b:obj(name or "SPEED_LINE", 16 + i * 8, 88, param) end
end

-- Agility's streaks, the short set.
local function streaks(b)
  b:obj("AGILITY", 8, 24, 0x10)
  b:obj("AGILITY", 8, 48, 0x2)
  b:wait(4)
  b:obj("AGILITY", 8, 56, 0xc)
  b:obj("AGILITY", 8, 80, 0x4)
  b:obj("AGILITY", 8, 104, 0xe)
end

-- Solar Beam's particles closing in on the user (eight directions).
local function gather(b, name, x, y)
  for param = 0, 0x38, 8 do b:obj(name, x or 48, y or 84, param) end
end

-- A burst of eight rays or particles out of one point.
local function rays(b, name, x, y, from, to, step)
  for param = from or 0, to or 0x38, step or 8 do b:obj(name, x, y, param) end
end

-- Iron Tail's and Harden's sheen on the user: it turns dark and a gleam
-- runs over it twice (needs REFLECT loaded, a copy of the user, obp0 0).
local function metallic(b)
  b:sound("Shine", 0)
  b:bg("FADE_MON_TO_BLACK", 0, 1, 0x40)
  b:wait(8)
  b:obj("HARDEN", 48, 84)
  b:wait(32)
  b:obj("HARDEN", 48, 84)
  b:wait(64)
  b:incbg("FADE_MON_TO_BLACK")
end

-- Sludge's bubbling on the foe, `rounds` times, with Bubblebeam's bubbles
-- rising in green (Sludge's own draw as black blots on these screens;
-- needs BUBBLE loaded).
local function sludge(b, rounds)
  for _ = 1, rounds do
    for _, x in ipairs({ 132, 116, 148 }) do
      b:sound("Toxic", 1)
      b:obj("BUBBLE_RISE_GREEN", x, 72, 1)
      b:wait(8)
    end
  end
end

-- Moonlight's glimmers on the user (the healing ends with them).
local function glimmer(b)
  b:sound("Metronome", 0)
  b:obj("GLIMMER", 44, 64)
  b:wait(5)
  b:obj("GLIMMER", 24, 96)
  b:wait(5)
  b:obj("GLIMMER", 56, 104)
  b:wait(21)
end

---------------------------------------------------------------------------
-- The forty, in the order of Moves.lua's MODERN block.
---------------------------------------------------------------------------

-- Aerial Ace: the user vanishes in a streak and slashes the foe twice, the
-- second cut upwards in a flash (Quick Attack's dash, Slash's and Cut's
-- blades, Wing Attack's sound).
S.AERIAL_ACE = function(b)
  b:gfx("SPEED", "CUT")
  b:sound("Menu", 0)
  b:bg("HIDE_MON", 0, 1, 0)
  speedLines(b)
  b:wait(12)
  b:sound("WingAttack", 1)
  b:obj("CUT_LONG_DOWN_LEFT", 160, 40)
  b:wait(24)
  b:sound("Cut", 1)
  b:bg("FLASH_INVERTED", 0, 8, 2)
  b:obj("CUT_UP_RIGHT", 120, 68)
  b:wait(8)
  b:bg("SHOW_MON", 0, 1, 0)
  b:wait(24)
  return b:ret()
end

-- Air Slash: a cut, then blades of air come down on the foe in pairs from
-- the upper right while the screen shakes (Slash's cut, Razor Wind's blades
-- and flicker).
S.AIR_SLASH = function(b)
  b:gfx("CUT", "WHIP")
  b:bg("CYCLE_OBPALS_GRAY_AND_YELLOW", 0, 2, 0)
  b:bg("SHAKE_SCREEN_X", 10, 2, 0)
  b:sound("Cut", 1)
  b:obj("CUT_LONG_DOWN_LEFT", 152, 40)
  for i, at in ipairs({ { 144, 40 }, { 136, 48 }, { 128, 56 }, { 120, 64 } }) do
    if i % 2 == 1 then b:sound("RazorWind", 1) end
    b:obj("RAZOR_WIND2", at[1] + 8, at[2], 3)
    b:obj("RAZOR_WIND1", at[1], at[2] + 8, 0x83)
    b:wait(4)
  end
  b:wait(32)
  return b:ret()
end

-- Aqua Jet: the user vanishes in a streak and shoots at the foe in a trail
-- of water, hits running up it and splashes at each (Quick Attack's dash,
-- Hydro Pump's water, Waterfall's column of hits).
S.AQUA_JET = function(b)
  b:gfx("SPEED", "HIT", "WATER")
  b:sound("Menu", 0)
  b:bg("HIDE_MON", 0, 1, 0)
  speedLines(b, "SPEED_LINE_BLUE")
  b:wait(6)
  b:sound("Surf", 1)
  for _, at in ipairs({ { 72, 96 }, { 92, 85 }, { 112, 74 } }) do
    b:obj("HYDRO_PUMP", at[1], at[2])
    b:wait(6)
  end
  for i, y in ipairs({ 56, 48, 40, 32, 24 }) do
    if i == 5 then b:sound("WaterGun", 1) end
    b:obj("HIT_YFIX", 136, y)
    if i % 2 == 1 then b:obj("HYDRO_PUMP", 140, y + 24) end
    b:wait(3)
  end
  b:wait(8)
  b:clear()
  b:bg("SHOW_MON", 0, 1, 0)
  b:wait(16)
  return b:ret()
end

-- Aqua Tail: bubbles rise round the user, it sways, a spray of water
-- sweeps across and the tail lands on the foe in a splash (Bubblebeam's
-- bubbles rising, Mega Kick's blow, Dig's spray in blue).
S.AQUA_TAIL = function(b)
  b:gfx("HIT", "BUBBLE", "SAND")
  for _, x in ipairs({ 64, 32, 48 }) do
    b:sound("Toxic", 0)
    b:obj("BUBBLE_RISE_BLUE", x, 104, 2)
    b:wait(16)
  end
  b:wait(16)
  b:clear()
  b:wait(1)
  local copy = b:battlerCopy(false)
  b:bg("WOBBLE_MON", 0, 1, 0)
  b:wait(16)
  b:sound("Bubblebeam", 1)
  for x = 104, 160, 8 do
    b:obj("DIG_SAND_BLUE", x, 60)
    b:wait(1)
  end
  b:wait(8)
  b:bg("FLASH_INVERTED", 0, 4, 2)
  b:sound("MegaKick", 1)
  b:obj("HIT_BIG_YFIX", 136, 48)
  b:wait(8)
  b:incbg("WOBBLE_MON")
  b:wait(16)
  return b:showBattler(false, copy):ret()
end

-- Astonish: the user lunges, and the foe jumps with a start, a glint in its
-- eye, as the screen flashes (Tackle's lunge, Foresight's glint, Rage's
-- sound).
S.ASTONISH = function(b)
  b:gfx("SHINE")
  local copy = b:battlerCopy(false)
  b:bg("TACKLE", 0, 1, 0)
  b:sound("RazorWind", 0)
  b:wait(12)
  b:showBattler(false, copy)
  b:clear()
  b:wait(1)
  local foe = b:battlerCopy(true)
  b:bg("FLASH_INVERTED", 0, 4, 2)
  b:bg("VIBRATE_MON", 0, 0, 0)
  b:sound("Rage", 0)
  b:obj("FORESIGHT", 136, 48)
  b:wait(32)
  return b:showBattler(true, foe):ret()
end

-- Aura Sphere: streaks of wind gather into a blue sphere at the user, it
-- flies at the foe and bursts in blue rays as the screen shakes (Agility's
-- streaks, Solar Beam's gathering in blue, Shadow Ball's ball, Flash's rays
-- in blue).
S.AURA_SPHERE = function(b)
  b:gfx("WIND", "CHARGE")
  b:bg("CYCLE_OBPALS_GRAY_AND_YELLOW", 0, 2, 0)
  streaks(b)
  b:sound("Outrage", 0)
  for _ = 1, 2 do
    gather(b, "SOLAR_BEAM_CHARGE_BLUE", 44, 92)
    b:wait(24)
  end
  b:wait(16)
  b:clear()
  b:gfx("EGG", "SPEED", "HIT")
  b:sound("SludgeBomb", 0)
  b:obj("SHADOW_BALL", 64, 92, 2)
  b:wait(30)
  b:bg("SHAKE_SCREEN_X", 8, 2, 0)
  b:sound("Aeroblast", 1)
  b:obj("HIT_BIG_YFIX", 136, 48)
  rays(b, "FLASH_BLUE", 136, 52, 0, 0x38, 8)
  b:wait(32)
  b:clear()
  return b:ret()
end

-- Brave Bird: the user leaves its place in a flash, comes back as a
-- glowing bird and dives at the foe, the screen shaking on the blow (Sky
-- Attack's dive, shortened, Double-Edge's flash).
S.BRAVE_BIRD = function(b)
  b:gfx("SKY_ATTACK", "HIT")
  b:bg("REMOVE_MON", 0, 1, 0)
  b:wait(16)
  b:bg("FLASH_INVERTED", 0, 4, 2)
  b:sound("RazorWind", 0)
  b:obj("SKY_ATTACK", 48, 88, 0x40)
  local bird = b.objects
  b:wait(32)
  b:sound("HyperBeam", 0)
  b:incobj(bird)
  b:wait(21)
  b:bg("SHAKE_SCREEN_X", 20, 2, 0)
  b:bg("FLASH_INVERTED", 0, 4, 2)
  b:sound("HyperBeam", 1)
  b:obj("HIT_BIG_YFIX", 136, 52)
  b:wait(12)
  b:obj("HIT_BIG_YFIX", 128, 60)
  b:wait(24)
  b:incobj(bird)
  b:clear()
  b:bg("SHOW_MON", 0, 1, 0)
  b:wait(12)
  return b:ret()
end

-- Bug Buzz: the user buzzes, green sound waves pour out of it to both
-- sides while the screen trembles, and the foe shakes under the noise
-- (Screech's waves and Growl's notes in green, Supersonic's sound).
S.BUG_BUZZ = function(b)
  b:gfx("NOISE", "PSYCHIC")
  b:bg("SHAKE_SCREEN_X", 0x4a, 1, 0)
  for loop = 1, 6 do
    b:sound("Bind", 2, 6)
    if loop % 2 == 1 then
      b:obj("SOUND_GREEN", 64, 76, 0)
      b:obj("SOUND_GREEN", 64, 100, 2)
    else
      b:obj("WAVE_GREEN", 64, 88, 2)
    end
    b:wait(4)
    b:sound("Bind", 2, 6)
    b:wait(4)
  end
  b:sound("Supersonic", 2, 6)
  b:wait(6)
  b:clear()
  local foe = b:battlerCopy(true)
  b:bg("VIBRATE_MON", 0, 0, 0)
  b:wait(48)
  return b:showBattler(true, foe):ret()
end

-- Bulldoze: Gleaming Crystal plays Magnitude's script for it (the user
-- stamps, rocks are thrown up under the foe while the screen shakes), so
-- this is Magnitude's, three stamps long.
S.BULLDOZE = function(b)
  b:gfx("ROCKS")
  for _ = 1, 3 do
    b:bg("SHAKE_SCREEN_X", 0xe, 4, 0)
    b:sound("Strength", 1)
    for _, r in ipairs({ { 128, 64, 0x40 }, { 120, 68, 0x30 }, { 152, 68, 0x30 },
        { 144, 64, 0x40 }, { 136, 68, 0x30 } }) do
      b:obj("SMALL_ROCK", r[1], r[2], r[3])
      b:wait(2)
    end
  end
  b:wait(48)
  return b:ret()
end

-- Bullet Punch: the foe shakes as six quick punches land all over it
-- (Mach Punch's fists, Tackle's sound).
S.BULLET_PUNCH = function(b)
  b:gfx("HIT")
  local foe = b:battlerCopy(true)
  b:bg("VIBRATE_MON", 0, 0, 0)
  for _, at in ipairs({ { 140, 44 }, { 112, 46 }, { 150, 60 }, { 120, 30 }, { 116, 64 }, { 132, 68 } }) do
    b:obj("PUNCH", at[1], at[2])
    b:sound("Tackle", 1)
    b:wait(3)
  end
  b:wait(16)
  b:obj("HIT_YFIX", 132, 52)
  b:wait(16)
  return b:showBattler(true, foe):ret()
end

-- Dark Pulse: the screen goes dark and wavers while dark rays spread out
-- of the user in every direction, then out of the foe (Whirlpool's waver,
-- Flash's rays in brown, Spite's sound).
S.DARK_PULSE = function(b)
  b:gfx("SPEED")
  b:bg("CYCLE_OBPALS_GRAY_AND_YELLOW", 0, 2, 0)
  b:bg("WHIRLPOOL", 0, 0, 0)
  b:bgp(0x1b)
  b:sound("Spite", 1)
  rays(b, "FLASH_BROWN", 48, 92)
  b:wait(40)
  b:clear()
  b:sound("Spite", 1)
  rays(b, "FLASH_BROWN", 136, 52)
  b:wait(48)
  b:incbg("WHIRLPOOL")
  b:wait(8)
  return b:ret()
end

-- Dragon Claw: red flames rise round the user as it lights up, then three
-- claws rake the foe in a flash (Sky Attack's focus flames in red, Metal
-- Claw's cuts).
S.DRAGON_CLAW = function(b)
  b:gfx("SPEED", "CUT", "HIT")
  b:bg("FADE_MON_TO_LIGHT", 0, 1, 0x40)
  b:sound("MegaPunch", 0)
  for _ = 1, 2 do
    for i, x in ipairs({ 44, 36, 52, 28, 60, 20, 68 }) do
      b:obj("FOCUS_RED", x, 108, i % 3 == 0 and 8 or 6)
      b:wait(2)
    end
  end
  b:wait(16)
  b:incbg("FADE_MON_TO_LIGHT")
  b:wait(1)
  b:clear()
  b:bg("SHAKE_SCREEN_X", 20, 2, 0)
  b:bg("FLASH_INVERTED", 0, 4, 2)
  b:sound("Scratch", 1)
  b:obj("CUT_DOWN_LEFT", 144, 48)
  b:obj("CUT_DOWN_LEFT", 140, 44)
  b:obj("CUT_DOWN_LEFT", 136, 40)
  b:wait(8)
  b:obj("HIT_YFIX", 140, 48)
  b:wait(32)
  return b:ret()
end

-- Dragon Pulse: the screen hums and shifts hue while red rings pour out of
-- the user at the foe, which takes a blow at the end (Psybeam's rings in
-- red, Aeroblast's sound).
S.DRAGON_PULSE = function(b)
  b:gfx("PSYCHIC", "HIT")
  b:bg("CYCLE_OBPALS_GRAY_AND_YELLOW", 0, 2, 0)
  b:bg("SHAKE_SCREEN_X", 0x55, 1, 0)
  b:bg("ALTERNATE_HUES", 0, 2, 0)
  for i = 1, 12 do
    if i % 2 == 1 then b:sound("Aeroblast", 0) end
    b:obj("WAVE_RED", 64, 88, 4)
    b:wait(4)
  end
  b:wait(8)
  b:obj("HIT_BIG_YFIX", 136, 52)
  b:wait(24)
  b:clear()
  return b:ret()
end

-- Drain Punch: a punch lands on the foe and its strength flows back to the
-- user (Mega Punch's fist, Absorb's drops).
S.DRAIN_PUNCH = function(b)
  b:gfx("HIT", "CHARGE")
  b:sound("MegaPunch", 1)
  b:obj("PUNCH", 136, 52)
  b:obj("HIT_BIG_YFIX", 136, 52)
  b:wait(16)
  b:obj("ABSORB_CENTER", 44, 88)
  for _ = 1, 5 do
    for _, d in ipairs({ { 128, 48, 2 }, { 136, 64, 3 }, { 136, 32, 4 } }) do
      b:sound("WaterGun", 3, 6)
      b:obj("ABSORB", d[1], d[2], d[3])
      b:wait(3)
    end
  end
  b:wait(32)
  b:clear()
  return b:ret()
end

-- Earth Power: Gleaming Crystal's own (its project's, not Polished's): the
-- ground rumbles under a dark sky, the foe ripples, and seven columns of
-- lava burst up under it with embers at their feet (Earthquake's rumble,
-- Night Shade's ripple, Hydro Pump's columns in red, Ember's embers).
S.EARTH_POWER = function(b)
  b:gfx("WATER", "FIRE")
  b:bgp(0x1b)
  b:bg("SHAKE_SCREEN_X", 127, 4, 16)
  b:sound("Ember", 1)
  b:wait(24)
  local foe = b:battlerCopy(true, true)
  b:bg("NIGHT_SHADE", 0, 0, 8)
  b:sound("EggBomb", 1)
  local columns = {
    { 132, 132 }, { 124 }, { 140, 140, true }, { 116, nil, false, true }, { 148, 120, true }, { 108 }, { 156 },
  }
  for i, c in ipairs(columns) do
    b:obj("HYDRO_PUMP_RED", c[1], 72, 58)
    if c[4] then b:sound("Ember", 1) end
    if c[2] then b:obj("EMBER", c[2], 68, 48) end
    if c[3] then b:sound("EggBomb", 1) end
    b:wait(i == #columns and 32 or 8)
  end
  b:incbg("NIGHT_SHADE")
  b:showBattler(true, foe)
  b:bg("SHAKE_SCREEN_X", 24, 4, 16)
  b:wait(16)
  b:clear()
  return b:ret()
end

-- Energy Ball: green light gathers into the user, a green ball flies at the
-- foe and bursts there in three hits and green puffs (Solar Beam's
-- gathering, Shadow Ball in green, Octazooka's puff in green).
S.ENERGY_BALL = function(b)
  b:gfx("CHARGE", "EGG", "SMOKE", "HIT")
  b:bg("CYCLE_OBPALS_GRAY_AND_YELLOW", 0, 4, 0)
  b:obj("ABSORB_CENTER", 44, 88)
  gather(b, "SOLAR_BEAM_CHARGE", 44, 88)
  for _ = 1, 3 do
    b:sound("WarpTo", 0)
    b:wait(16)
  end
  b:sound("Present", 0)
  b:wait(24)
  b:clear()
  b:sound("SweetScent", 0)
  b:obj("SHADOW_BALL_GREEN", 64, 92, 2)
  b:wait(30)
  b:bg("SHAKE_SCREEN_X", 6, 1, 0)
  for _, at in ipairs({ { 136, 56 }, { 144, 48 }, { 128, 40 } }) do
    b:sound("Toxic", 1)
    b:obj("HIT_YFIX", at[1], at[2])
    b:obj("BALL_POOF_GREEN", at[1], at[2] + 8, 16)
    b:wait(6)
  end
  b:wait(16)
  b:clear()
  return b:ret()
end

-- Extrasensory: the screen goes dark, a glint shows in the user's eye
-- three times while the foe shivers, ripples and blinks (Foresight's
-- glint, Night Shade's ripple, Teleport's blink, all Crystal's).
S.EXTRASENSORY = function(b)
  b:gfx("SHINE")
  local foe = b:battlerCopy(true, true)
  b:sound("Cut", 1)
  b:bgp(0x1b)
  b:bg("VIBRATE_MON", 0, 0, 0)
  b:obj("GLIMMER", 44, 96)
  b:wait(40)
  b:sound("Cut", 1)
  b:bg("NIGHT_SHADE", 0, 0, 8)
  b:obj("GLIMMER", 44, 96)
  b:wait(32)
  b:incbg("NIGHT_SHADE")
  b:wait(8)
  b:sound("Cut", 1)
  b:bg("TELEPORT", 0, 0, 0)
  b:obj("GLIMMER", 44, 96)
  b:wait(4)
  b:sound("Psychic", 1)
  b:wait(48)
  b:incbg("TELEPORT")
  return b:showBattler(true, foe):ret()
end

-- Flash Cannon: a bright flash at the user, silver light gathers into it
-- with sparkles, and a silver beam shoots at the foe, which glints and
-- takes the blow (Flash's rays, Solar Beam's gathering in gray, Moonlight's
-- glimmers, Hyper Beam's beam in gray).
S.FLASH_CANNON = function(b)
  b:gfx("SPEED", "CHARGE", "SHINE")
  b:bg("CYCLE_OBPALS_GRAY_AND_YELLOW", 0, 6, 0)
  b:sound("MegaPunch", 0)
  rays(b, "FLASH", 48, 92, 0, 0x38, 16)
  b:wait(8)
  b:bg("FLASH_INVERTED", 0, 4, 2)
  b:clear()
  b:wait(1)
  for i, at in ipairs({ { 64, 80 }, { 32, 108 }, { 64, 108 }, { 32, 80 } }) do
    b:obj("GLIMMER", at[1], at[2])
    b:obj("SOLAR_BEAM_CHARGE_GRAY", 48, 92, (i - 1) * 0x10)
    b:sound("Shine", 0)
    b:wait(6)
  end
  gather(b, "SOLAR_BEAM_CHARGE_GRAY", 48, 92)
  b:sound("Shine", 0)
  b:wait(30)
  b:clear()
  b:wait(1)
  b:gfx("BEAM", "SHINE", "HIT")
  b:bg("FLASH_INVERTED", 0, 4, 3)
  b:sound("HyperBeam", 0)
  b:obj("BEAM_GRAY", 80, 84)
  b:wait(2)
  b:obj("BEAM_GRAY", 96, 76)
  b:wait(2)
  b:obj("BEAM_GRAY", 112, 68)
  b:obj("BEAM_TIP_GRAY", 126, 62)
  b:wait(24)
  b:sound("Aeroblast", 1)
  b:bg("SHAKE_SCREEN_X", 20, 2, 0)
  b:obj("HIT_BIG_YFIX", 136, 48)
  for _, at in ipairs({ { 140, 40 }, { 124, 60 }, { 148, 60 } }) do
    b:sound("Metronome", 1)
    b:obj("GLIMMER", at[1], at[2])
    b:wait(6)
  end
  b:wait(24)
  b:clear()
  return b:ret()
end

-- Focus Blast: streaks of wind gather, focus flames rise round the user,
-- a ball of energy flies at the foe and blows up in a flash (Agility's
-- streaks, Focus Energy's flames, Zap Cannon's ball, Selfdestruct's
-- explosions).
S.FOCUS_BLAST = function(b)
  b:gfx("WIND", "SPEED")
  b:bg("CYCLE_OBPALS_GRAY_AND_YELLOW", 0, 2, 0)
  streaks(b)
  b:sound("Outrage", 0)
  for _ = 1, 2 do
    for _, x in ipairs({ 44, 32, 56, 24, 64 }) do
      b:obj("FOCUS", x, 108, 6)
      b:wait(4)
    end
  end
  b:wait(32)
  b:clear()
  b:wait(1)
  b:gfx("LIGHTNING", "EXPLOSION")
  b:sound("MegaPunch", 0)
  b:obj("ZAP_CANNON", 64, 88, 2)
  b:wait(28)
  b:bg("FLASH_INVERTED", 0, 8, 0x10)
  b:bg("SHAKE_SCREEN_X", 0x60, 2, 0)
  b:sound("EggBomb", 1)
  b:obj("EXPLOSION1", 136, 52)
  b:wait(4)
  b:obj("EXPLOSION2", 124, 60)
  b:obj("EXPLOSION2", 148, 44)
  b:wait(36)
  b:clear()
  return b:ret()
end

-- Giga Impact: the screen turns white as energy rises round the user, it
-- charges into the foe in a flash and three heavy blows land as the screen
-- shakes (Growth's rising light, Double-Edge's charge, Crabhammer's blows,
-- Thunder's sound).
S.GIGA_IMPACT = function(b)
  b:gfx("HIT", "CHARGE")
  b:bg("WHITE_HUES", 0, 8, 0)
  b:sound("Outrage", 0)
  for _ = 1, 4 do
    b:obj("GROWTH", 48, 108, 0)
    b:obj("GROWTH", 48, 108, 0x20)
    b:wait(4)
  end
  b:wait(40)
  b:clear()
  b:bg("FLASH_INVERTED", 0, 4, 3)
  local copy = b:battlerCopy(false, true)
  b:bg("TACKLE", 0, 1, 0)
  b:sound("Spark", 0)
  b:wait(12)
  b:showBattler(false, copy)
  b:sound("Thunder", 1)
  b:bg("SHAKE_SCREEN_X", 0x60, 4, 0x10)
  for _ = 1, 3 do
    b:obj("HIT_BIG_YFIX", 136, 48)
    b:wait(20)
  end
  b:wait(16)
  return b:ret()
end

-- Gunk Shot: the screen darkens, poison bubbles boil up round the user,
-- then globs of poison hammer the foe in a stream and splash, and sludge
-- bubbles on it (Bubblebeam's bubbles in green, Agility's streaks,
-- Octazooka's ink in green, Sludge's bubbling).
S.GUNK_SHOT = function(b)
  b:gfx("WIND", "BUBBLE")
  b:bg("BLACK_HUES", 0, 8, 0)
  streaks(b)
  for i = 1, 6 do
    b:sound("Toxic", 0)
    b:obj("BUBBLE_RISE_GREEN", ({ 40, 56, 32, 64, 48, 44 })[i], 108, 2)
    b:wait(6)
  end
  b:wait(12)
  b:clear()
  b:gfx("EGG", "SMOKE", "BUBBLE")
  b:bg("SHAKE_SCREEN_X", 0x60, 4, 0x10)
  for _ = 1, 3 do
    b:sound("Bubblebeam", 2, 6)
    b:obj("OCTAZOOKA_GREEN", 64, 92, 4)
    b:wait(4)
    b:obj("OCTAZOOKA_GREEN", 64, 92, 4)
    b:wait(8)
    b:obj("BALL_POOF_GREEN", 136, 56, 16)
    b:wait(4)
  end
  b:wait(8)
  sludge(b, 2)
  b:wait(24)
  b:clear()
  return b:ret()
end

-- Hyper Voice: twice the user cries out, the screen flashes and shakes and
-- notes and sound rings burst out of it (Roar's cry, Growl's notes,
-- Screech's rings).
S.HYPER_VOICE = function(b)
  b:gfx("NOISE", "PSYCHIC")
  for _ = 1, 2 do
    b:row({ "cry", 0 })
    b:bg("FLASH_INVERTED", 0, 4, 2)
    b:bg("SHAKE_SCREEN_X", 0x30, 2, 0)
    b:obj("SOUND", 64, 76, 0)
    b:obj("SOUND", 64, 88, 1)
    b:obj("SOUND", 64, 100, 2)
    b:obj("WAVE", 64, 88, 2)
    b:wait(2)
    b:obj("WAVE", 64, 88, 2)
    b:wait(28)
    b:obj("SOUND", 64, 76, 0)
    b:obj("SOUND", 64, 88, 1)
    b:obj("SOUND", 64, 100, 2)
    b:wait(28)
  end
  b:wait(8)
  b:clear()
  return b:ret()
end

-- Ice Shard: the screen turns white, cold mist and ice crystals form round
-- the user, then shards fly at the foe, each hit sparkling (Mist's mist,
-- Ice Punch's crystals, Ice Beam's shards, Metronome's sparkles in blue).
S.ICE_SHARD = function(b)
  b:gfx("ICE", "HAZE", "SPEED", "HIT")
  b:bg("WHITE_HUES", 0, 8, 0)
  b:sound("SwordsDance", 0)
  b:obp0(0x54)
  for _ = 1, 3 do
    b:obj("MIST", 48, 80)
    b:wait(6)
  end
  for _, at in ipairs({ { 40, 78 }, { 56, 106 }, { 32, 92 }, { 64, 92 } }) do
    b:obj("ICE", at[1], at[2])
    b:wait(5)
  end
  b:wait(8)
  b:clear()
  b:row({ "resetobp0" })
  b:sound("MegaPunch", 0)
  for i, at in ipairs({ { 140, 44 }, { 124, 60 }, { 140, 60 }, { 124, 44 } }) do
    b:obj("ICE_BEAM", 64, 84 + (i % 2) * 8, 4)
    b:wait(4)
    b:sound("Shine", 2, 6)
    b:obj("HIT_YFIX", at[1], at[2])
    b:wait(2)
  end
  b:obj("HIT_YFIX", 132, 52)
  for _, at in ipairs({ { 148, 32 }, { 116, 64 }, { 148, 64 }, { 116, 32 } }) do
    b:obj("METRONOME_SPARKLE_BLUE", at[1], at[2])
    b:wait(6)
  end
  b:wait(24)
  b:clear()
  return b:ret()
end

-- Icicle Crash: great icicles fall on the foe one after another, each one
-- breaking in a hit and ice, the screen shaking (Rock Slide's falling rocks
-- in blue, Ice Punch's crystals, Karate Chop's sound).
S.ICICLE_CRASH = function(b)
  b:gfx("ROCKS", "ICE", "HIT")
  b:bg("SHAKE_SCREEN_X", 0x60, 2, 0)
  for i, x in ipairs({ 128, 120, 152, 144, 136 }) do
    b:sound(i == 1 and "MegaPunch" or "KarateChop", 1)
    b:obj(i % 2 == 1 and "ICE_CHUNK_BIG" or "ICE_CHUNK_SMALL", x, 66, 0x30)
    b:wait(6)
    b:obj("HIT_YFIX", x, 62)
    b:obj("ICE", x, 58)
    b:wait(4)
  end
  b:wait(32)
  b:clear()
  return b:ret()
end

-- Icicle Spear: icicles fly at the foe one by one and break on it in a hit
-- and ice (Pin Missile's needles in blue, Ice Punch's crystals, Horn
-- Attack's sound).
S.ICICLE_SPEAR = function(b)
  b:gfx("HORN", "ICE", "HIT")
  b:sound("Shine", 0)
  b:obj("NEEDLE_BLUE", 64, 92, 0x28)
  b:wait(12)
  for i, at in ipairs({ { 136, 56 }, { 128, 48 }, { 132, 52 } }) do
    if i < 3 then b:obj("NEEDLE_BLUE", ({ 56, 52 })[i], ({ 84, 88 })[i], 0x28) end
    b:sound("HornAttack", 1)
    b:obj("HIT_YFIX", at[1], at[2])
    b:obj("ICE", at[1] + 8, at[2] - 8)
    b:wait(12)
  end
  b:wait(16)
  b:clear()
  return b:ret()
end

-- Iron Head: the user turns to steel with a gleam, rams the foe head first
-- and metal bits fly off the blow in a flash (Iron Tail's sheen,
-- Headbutt's lunge, Rock Smash's burst in gray).
S.IRON_HEAD = function(b)
  b:gfx("ROCKS", "HIT", "REFLECT")
  b:obp0(0)
  b:sound("Rage", 0)
  local copy = b:battlerCopy(false)
  metallic(b)
  b:row({ "resetobp0" })
  b:bg("TACKLE", 0, 1, 0)
  b:wait(6)
  b:sound("Headbutt", 1)
  b:wait(6)
  b:showBattler(false, copy)
  b:clear()
  b:sound("KarateChop", 1)
  b:bg("FLASH_INVERTED", 0, 4, 2)
  b:bg("SHAKE_SCREEN_X", 20, 2, 0)
  b:obj("HIT_BIG_YFIX", 128, 56)
  for _, p in ipairs({ 0x28, 0x5c, 0x10, 0xe8, 0x9c, 0xd0 }) do b:obj("ROCK_SMASH_GRAY", 128, 64, p) end
  b:wait(32)
  b:clear()
  return b:ret()
end

-- Night Slash: the screen goes dark, the user streaks past and two cuts
-- tear across the foe one after the other (Agility's streaks, Slash's cuts,
-- Night Shade's dark).
S.NIGHT_SLASH = function(b)
  b:gfx("CUT", "WIND")
  b:bgp(0x1b)
  b:obp0(0xc0)
  b:obj("AGILITY", 8, 24, 0x10)
  b:obj("AGILITY", 8, 88, 0x8)
  b:wait(4)
  b:obj("AGILITY", 8, 32, 0x6)
  b:obj("AGILITY", 8, 80, 0x4)
  b:bg("SHAKE_SCREEN_X", 8, 2, 0)
  b:sound("Cut", 1)
  b:obj("CUT_LONG_DOWN_RIGHT", 118, 40)
  b:wait(32)
  b:bg("SHAKE_SCREEN_X", 8, 2, 0)
  b:sound("Cut", 1)
  b:obj("CUT_LONG_DOWN_LEFT", 152, 40)
  b:wait(32)
  b:clear()
  return b:ret()
end

-- Poison Jab: poisoned stabs rain on the foe, a hit at every other one,
-- and poison bubbles on it after (Poison Sting's needles in green, Karate
-- Chop's sound, Sludge's bubbles).
S.POISON_JAB = function(b)
  b:gfx("HORN", "HIT", "BUBBLE")
  b:bg("SHAKE_SCREEN_X", 0x60, 2, 0)
  local hits = { { 140, 44 }, { 124, 60 }, { 140, 60 }, { 124, 44 } }
  for i = 1, 8 do
    b:sound("KarateChop", 1)
    b:obj("NEEDLE_GREEN", 64, 84 + (i % 3) * 6, 0x28)
    if i % 2 == 0 then
      local at = hits[(i / 2 - 1) % 4 + 1]
      b:obj("HIT_YFIX", at[1], at[2])
    end
    b:wait(4)
  end
  b:wait(8)
  sludge(b, 2)
  b:wait(24)
  b:clear()
  return b:ret()
end

-- Power Gem: the screen darkens and gems glint all round the user, then
-- they shoot at the foe one by one, sparkling (Moonlight's glimmers,
-- Mirror Coat's shooting sparkles in red, blue and yellow).
S.POWER_GEM = function(b)
  b:gfx("SHINE", "SPEED", "HIT")
  b:bgp(0x1b)
  b:bg("CYCLE_OBPALS_GRAY_AND_YELLOW", 0, 2, 0)
  b:sound("Metronome", 0)
  local gems = { { 46, 88 }, { 24, 90 }, { 36, 72 }, { 44, 112 }, { 30, 106 }, { 64, 104 } }
  for _, at in ipairs(gems) do b:obj("GLIMMER", at[1], at[2]) end
  b:wait(40)
  b:clear()
  local colours = { "SHOOTING_SPARKLE", "SHOOTING_SPARKLE_RED", "SHOOTING_SPARKLE_BLUE" }
  for i, at in ipairs(gems) do
    if i % 2 == 1 then b:sound("Shine", 1) end
    b:obj(colours[(i - 1) % 3 + 1], at[1], at[2], 4)
    b:wait(3)
  end
  b:wait(20)
  b:obj("HIT_YFIX", 136, 52)
  b:wait(24)
  b:clear()
  return b:ret()
end

-- Power Whip: two green whips lash down on the foe and the blow lands in a
-- flash, the screen jolting (Vine Whip's whips in green, Thunder's sound).
S.POWER_WHIP = function(b)
  b:gfx("WHIP", "HIT")
  b:sound("VineWhip", 1)
  b:obj("VINE_WHIP2_GREEN", 116, 52, 0x80)
  b:wait(4)
  b:sound("VineWhip", 1)
  b:obj("VINE_WHIP1_GREEN", 128, 60)
  b:wait(12)
  b:bg("FLASH_INVERTED", 0, 6, 8)
  b:bg("SHAKE_SCREEN_Y", 0x28, 2, 0)
  b:sound("Thunder", 1)
  b:obj("HIT_BIG_YFIX", 136, 48)
  b:wait(32)
  b:clear()
  return b:ret()
end

-- Rock Blast: a rock is hurled at the foe and breaks on it into bits
-- (Barrage's throw with a brown ball, Rock Smash's burst).
S.ROCK_BLAST = function(b)
  b:gfx("EGG", "ROCKS", "HIT")
  b:sound("ThrowBall", 2, 6)
  b:obj("SLUDGE_BOMB_BROWN", 64, 92, 0x10)
  b:wait(32)
  b:sound("KarateChop", 1)
  b:obj("HIT_YFIX", 128, 56)
  for _, p in ipairs({ 0x5c, 0xe8, 0xd0, 0x50 }) do b:obj("ROCK_SMASH", 128, 56, p) end
  b:wait(32)
  b:clear()
  return b:ret()
end

-- Roost: the user glows as it lands and feathers drift down round it, then
-- glimmers (Agility's glow, Cotton Spore's down, Moonlight's glimmers).
S.ROOST = function(b)
  b:gfx("MISC")
  local copy = b:battlerCopy(false)
  b:bg("FADE_MON_TO_LIGHT_REPEATING", 0, 1, 0x40)
  b:wait(16)
  b:sound("MorningSun", 0)
  b:obp0(0x54)
  for _, x in ipairs({ 32, 56, 44, 24, 64 }) do
    b:obj("COTTON_SPORE", x, 56)
    b:wait(12)
  end
  b:wait(48)
  b:incbg("FADE_MON_TO_LIGHT_REPEATING")
  b:showBattler(false, copy)
  b:clear()
  b:row({ "resetobp0" })
  b:gfx("SHINE")
  b:bg("CYCLE_MID_OBPALS_GRAY_AND_YELLOW", 0, 0, 0)
  glimmer(b)
  return b:ret()
end

-- Scald: a stream of hot water hits the foe again and again and steam
-- rises off it, then it flushes dark with the burn as the steam goes on
-- (Water Gun's stream, Focus Energy's rising lines in gray as steam,
-- Foresight's fade).
S.SCALD = function(b)
  b:gfx("WATER", "HIT", "SPEED")
  b:bgp(0x90)
  b:sound("Surf", 1)
  for i = 1, 8 do
    b:obj("WATER_GUN", 64, 80 + (i % 3) * 6)
    if i > 2 then b:obj("HIT_YFIX", 136, 52) end
    if i % 3 == 0 then b:obj("FOCUS_GRAY", 124 + (i % 2) * 20, 56, 4) end
    b:wait(4)
  end
  b:wait(12)
  b:clear()
  local foe = b:battlerCopy(true)
  b:bg("FADE_MON_TO_BLACK_REPEATING", 0, 0, 0x40)
  b:sound("PoisonSting", 1)
  for i = 1, 6 do
    b:obj("FOCUS_GRAY", ({ 124, 144, 134 })[(i - 1) % 3 + 1], 64, 4)
    b:wait(8)
  end
  b:wait(8)
  b:incbg("FADE_MON_TO_BLACK_REPEATING")
  return b:showBattler(true, foe):ret()
end

-- Seed Bomb: seeds are lobbed at the foe one after another and blow up on
-- it in a row of blasts, the screen flashing and shaking (Barrage's throw
-- with a green ball, Egg Bomb's blasts).
S.SEED_BOMB = function(b)
  b:gfx("EGG", "EXPLOSION")
  for _, y in ipairs({ 92, 84, 96 }) do
    b:sound("VineWhip", 2, 16)
    b:obj("SLUDGE_BOMB_GREEN", 64, y, 0x10)
    b:wait(8)
  end
  b:wait(20)
  b:bg("FLASH_INVERTED", 0, 8, 3)
  b:bg("SHAKE_SCREEN_X", 0x40, 2, 0)
  for _, at in ipairs({ { 136, 56 }, { 130, 68 }, { 144, 50 }, { 132, 54 }, { 140, 62 } }) do
    b:sound("EggBomb", 1)
    b:obj("EXPLOSION2", at[1], at[2])
    b:wait(8)
  end
  b:wait(24)
  b:clear()
  return b:ret()
end

-- Shadow Claw: the screen goes dark, three claws rake the foe and blue
-- sparks fly off it (Metal Claw's cuts, Sludge Bomb's dark, Shiny's rays
-- in blue).
S.SHADOW_CLAW = function(b)
  b:gfx("CUT", "SPEED")
  b:obp0(0xef)
  b:bg("SHAKE_SCREEN_X", 20, 2, 0)
  b:bg("BLACK_HUES", 0, 8, 0)
  b:sound("Cut", 1)
  b:obj("CUT_DOWN_LEFT", 144, 48)
  b:obj("CUT_DOWN_LEFT", 140, 44)
  b:obj("CUT_DOWN_LEFT", 136, 40)
  b:wait(4)
  b:row({ "resetobp0" })
  rays(b, "SHINY_BLUE", 136, 52, 0, 0x30, 0x10)
  b:wait(32)
  b:clear()
  return b:ret()
end

-- Stone Edge: stones break through the ground all round the foe, then
-- shoot up one after another, hitting it, the screen shaking and flashing
-- (Rock Slide's rocks standing still and then rising, Karate Chop's
-- sound, Spark's crackle).
S.STONE_EDGE = function(b)
  b:gfx("ROCKS", "HIT")
  local xs = { 156, 128, 108, 148, 118, 136 }
  for _, x in ipairs(xs) do
    b:sound("Spark", 1)
    b:obj("STONE_STILL", x, 72)
    b:wait(3)
  end
  b:wait(24)
  b:clear()
  b:bg("SHAKE_SCREEN_X", 0x55, 1, 0)
  for i, x in ipairs(xs) do
    if i % 2 == 1 then b:sound("KarateChop", 1) end
    b:obj("STONE_RISE", x, 72, 8)
    if i == 4 then b:bg("FLASH_INVERTED", 0, 4, 2) end
    if i % 2 == 0 then b:obj("HIT_SMALL_YFIX", x < 136 and 120 or 152, 48) end
    b:wait(3)
  end
  b:obj("HIT_YFIX", 136, 56)
  b:wait(32)
  b:clear()
  return b:ret()
end

-- Water Pulse: the screen wavers while bubbles rise round the user, then
-- blue rings of water roll at the foe, which shivers (Whirlpool's waver,
-- Bubblebeam's bubbles, Psybeam's rings in blue, Lick's sound).
S.WATER_PULSE = function(b)
  b:gfx("BUBBLE", "PSYCHIC")
  b:bg("CYCLE_OBPALS_GRAY_AND_YELLOW", 0, 4, 0)
  b:bg("WHIRLPOOL", 0, 0, 0)
  b:sound("Bubblebeam", 2, 6)
  for _, x in ipairs({ 40, 56, 32, 64 }) do
    b:obj("BUBBLE_RISE_BLUE", x, 108, 2)
    b:wait(12)
  end
  b:wait(16)
  for _ = 1, 3 do
    b:sound("Toxic", 1)
    b:obj("WAVE_BLUE", 64, 88, 2)
    b:wait(6)
  end
  b:wait(6)
  b:incbg("WHIRLPOOL")
  b:clear()
  local foe = b:battlerCopy(true)
  b:bg("VIBRATE_MON", 0, 0, 0)
  for _ = 1, 3 do
    b:sound("Lick", 1)
    b:wait(3)
  end
  b:wait(32)
  return b:showBattler(true, foe):ret()
end

-- Wild Charge: light gathers into the user, it crackles with electricity,
-- charges into the foe and the sparks burst on it in a flash (Solar Beam's
-- gathering in yellow, Spark's charge, Thunderbolt's sparks).
S.WILD_CHARGE = function(b)
  b:gfx("CHARGE", "LIGHTNING", "EXPLOSION")
  b:bgp(0x1b)
  b:bg("CYCLE_OBPALS_GRAY_AND_YELLOW", 0, 2, 0)
  b:sound("SwordsDance", 0)
  gather(b, "SOLAR_BEAM_CHARGE_YELLOW", 48, 88)
  b:wait(24)
  b:clear()
  b:sound("ZapCannon", 0)
  b:obj("THUNDER_WAVE", 48, 92)
  local wave = b.objects
  b:wait(24)
  b:row({ "setobj", wave, 3 })
  b:wait(1)
  local copy = b:battlerCopy(false)
  b:bg("TACKLE", 0, 1, 0)
  b:sound("Spark", 0)
  b:wait(6)
  b:sound("Spark", 0)
  b:wait(10)
  b:showBattler(false, copy)
  b:clear()
  b:bg("FLASH_INVERTED", 0, 6, 0x50)
  b:sound("Thundershock", 1)
  b:obj("SPARKS_CIRCLE_BIG", 136, 56)
  b:wait(32)
  b:clear()
  return b:ret()
end

-- X-Scissor: two long cuts cross on the foe at once, the screen jolting
-- (Slash's long cuts, both ways).
S.X_SCISSOR = function(b)
  b:gfx("CUT", "HIT")
  b:sound("Cut", 1)
  b:bg("SHAKE_SCREEN_X", 8, 2, 0)
  b:obj("CUT_LONG_DOWN_LEFT", 150, 40)
  b:obj("CUT_LONG_DOWN_RIGHT", 118, 40)
  b:wait(12)
  b:obj("HIT_YFIX", 134, 52)
  b:wait(24)
  b:clear()
  return b:ret()
end

-- Zen Headbutt: the screen darkens, blue rays shine out of the user and
-- blue light gathers into it, it rams the foe and blue stars burst off the
-- blow (Flash's rays in blue, Solar Beam's gathering in blue, Headbutt's
-- lunge, Shiny's rays in blue).
S.ZEN_HEADBUTT = function(b)
  b:gfx("SPEED", "CHARGE")
  b:bg("CYCLE_OBPALS_GRAY_AND_YELLOW", 0, 6, 0)
  b:bgp(0x1b)
  b:sound("Psybeam", 0)
  rays(b, "FLASH_BLUE", 44, 92, 0, 0x38, 16)
  b:wait(12)
  gather(b, "SOLAR_BEAM_CHARGE_BLUE", 44, 92)
  b:wait(40)
  b:clear()
  b:gfx("HIT", "SPEED")
  local copy = b:battlerCopy(false)
  b:bg("TACKLE", 0, 1, 0)
  b:wait(12)
  b:showBattler(false, copy)
  b:bg("SHAKE_SCREEN_X", 20, 2, 0)
  b:sound("KarateChop", 1)
  b:obj("HIT_YFIX", 136, 56)
  rays(b, "SHINY_BLUE", 136, 56, 0, 0x38, 8)
  b:wait(32)
  b:clear()
  return b:ret()
end

W.ORDER = {
  "AERIAL_ACE", "AIR_SLASH", "AQUA_JET", "AQUA_TAIL", "ASTONISH", "AURA_SPHERE", "BRAVE_BIRD",
  "BUG_BUZZ", "BULLDOZE", "BULLET_PUNCH", "DARK_PULSE", "DRAGON_CLAW", "DRAGON_PULSE",
  "DRAIN_PUNCH", "EARTH_POWER", "ENERGY_BALL", "EXTRASENSORY", "FLASH_CANNON", "FOCUS_BLAST",
  "GIGA_IMPACT", "GUNK_SHOT", "HYPER_VOICE", "ICE_SHARD", "ICICLE_CRASH", "ICICLE_SPEAR",
  "IRON_HEAD", "NIGHT_SLASH", "POISON_JAB", "POWER_GEM", "POWER_WHIP", "ROCK_BLAST", "ROOST",
  "SCALD", "SEED_BOMB", "SHADOW_CLAW", "STONE_EDGE", "WATER_PULSE", "WILD_CHARGE",
  "X_SCISSOR", "ZEN_HEADBUTT",
}

return W
