-- The own battle animations, wave 2 (plan, "Animations"; PR 15): the
-- moves of PRs 5 to 8 that are not data-only modern moves (the small-rule
-- moves, Mechanics I and II, and the Fairy moves).
--
-- Same rules as wave 1 (src/Anims.lua): every piece is one of Crystal's
-- own, called by name; what is kept of the animation the move has in
-- Gleaming Crystal is its choreography (the order of the steps, the places,
-- the angles and the timing), never its graphics.  Draining Kiss has no
-- script there and is composed here from Sweet Kiss and Giga Drain.
--
-- Each script gets the builder of src/Anims.lua (`b`); its methods are
-- documented there.  Coordinates are the player's side: the user near
-- (48, 92), the foe near (136, 56).
--
-- Kept in mind while composing (measured in PR 14):
--   * a battler copy's pic sits at tile 53 (whole pic) or 66 (lower rows),
--     so the sheets loaded while a copy is up end below that;
--   * Crystal's objects drawn in another palette can come out black
--     (PALM, KICK, SLUDGE): those are only used in their own colour;
--   * clearobjs clears seven of the ten object slots only, so no more than
--     seven objects are up at once where a clear follows.
local W = { SCRIPTS = {}, SUBS = {} }
local S = W.SCRIPTS

-- Crystal's objects in another of Crystal's palettes, or on another of
-- Crystal's movements: { object, palette[, movement] }.
W.TINTS = {
  -- Fire in ghostly blue (Will-O-Wisp, Hex).
  DRAGON_RAGE_BLUE = { "DRAGON_RAGE", "BLUE" }, SACRED_FIRE_BLUE = { "SACRED_FIRE", "BLUE" },
  BURNED_BLUE = { "BURNED", "BLUE" },
  -- Charm's heart flying at the foe the way Octazooka's ink does.
  HEART_SHOT = { "HEART", "RED", "USER_TO_TARGET_DISAPPEAR" },
  -- Pay Day's coin thrown at the foe (Trick).
  PAY_DAY_SHOT = { "PAY_DAY", "BROWN", "USER_TO_TARGET" },
  -- Master Ball's sparkles, closing in on a spot, in yellow (Psystrike).
  SPARKLE_IN = { "MASTER_BALL_SPARKLE", "YELLOW" },
  -- Absorb's orbs in red (Draining Kiss).
  ABSORB_RED = { "ABSORB", "RED" },
  -- Ice falling at Rain Dance's slant (Hail).
  HAIL_STONE = { "ICE", "BLUE", "RAIN_SANDSTORM" },
  -- Light Screen's panel in red (Trick Room).
  SCREEN_RED = { "SCREEN", "RED" },
  -- Moonlight's rays in red (Moonblast's pink moon).
  MOONLIGHT_RED = { "MOONLIGHT", "RED" },
}

---------------------------------------------------------------------------
-- Small pieces several scripts share.
---------------------------------------------------------------------------

-- Quick Attack's dash: the user is gone and speed lines streak where it
-- stood (Crystal's own rows).
local function dash(b)
  b:bg("HIDE_MON", 0, 1, 0)
  b:sound("Menu", 0)
  for i, param in ipairs({ 2, 1, 0, 128, 129, 130 }) do b:obj("SPEED_LINE", 16 + i * 8, 88, param) end
  return b:wait(12)
end

-- Agility's streaks across the screen.
local function streaks(b)
  b:obj("AGILITY", 8, 24, 16)
  b:obj("AGILITY", 8, 48, 2)
  b:obj("AGILITY", 8, 88, 8)
  b:wait(4)
  b:obj("AGILITY", 8, 32, 6)
  b:obj("AGILITY", 8, 56, 12)
  b:obj("AGILITY", 8, 80, 4)
  return b:wait(4)
end

-- Curse's flames rising round a spot, one row of seven.
local function risingRow(b, name, x, y)
  for i, dx in ipairs({ 0, -8, 8, -16, 16, -24, 24 }) do
    b:obj(name, x + dx, y, i % 2 == 1 and 6 or 8)
    b:wait(2)
  end
  return b
end

-- Poison bubbles rising on the foe, `times` rounds of three (Bubblebeam's
-- bubbles rising in poison green, as wave 1's Poison Fang: Sludge's own
-- bubbles draw black in another colour and vanish on a dark screen).
local function poisonOnFoe(b, times)
  for _ = 1, times do
    for _, x in ipairs({ 132, 116, 148 }) do
      b:sound("Toxic", 1)
      b:obj("BUBBLE_RISE_GREEN", x, 72, 1)
      b:wait(8)
    end
  end
  return b
end

---------------------------------------------------------------------------
-- The small-rule moves (PR 5).
---------------------------------------------------------------------------

-- Close Combat: the user rushes in (Agility's streaks), the screen darkens
-- and shakes, and a storm of punches lands all over the foe, five places
-- four times over (Mega Punch's fist, hits).
S.CLOSE_COMBAT = function(b)
  b:gfx("WIND", "HIT")
  b:sound("RazorWind", 0)
  streaks(b)
  b:wait(8)
  b:clear()
  b:bg("SHAKE_SCREEN_X", 96, 2, 0)
  b:bgp(0x90)
  for _ = 1, 4 do
    for _, at in ipairs({ { 148, 56 }, { 122, 34 }, { 132, 64 }, { 140, 42 }, { 114, 52 } }) do
      b:sound("KarateChop", 1)
      b:obj("PUNCH", at[1], at[2])
      b:wait(1)
      b:obj("HIT_YFIX", at[1], at[2])
      b:wait(2)
    end
    b:clear()
  end
  b:bgp(228)
  return b:wait(16):ret()
end

-- Calm Mind: the screen dims and a glow lights on the user, then rings of
-- light close in on it, four times, the colours pulsing (Moonlight's
-- glimmer, Recover's lights closing in).
S.CALM_MIND = function(b)
  b:gfx("SHINE", "BUBBLE")
  b:bgp(27)
  b:bg("CYCLE_OBPALS_GRAY_AND_YELLOW", 0, 2, 0)
  b:sound("Attract", 0)
  b:obj("GLIMMER", 48, 96)
  b:wait(32)
  b:clear()
  b:sound("GameFreakLogoGs", 0)
  -- A ring is four lights (radius 16, an angle every quarter); the next
  -- ring turns an eighth, and each one is gone before the third comes.
  for ring = 1, 4 do
    for k = 0, 3 do b:obj("RECOVER", 48, 92, 0x10 + k * 2 + (ring % 2)) end
    b:wait(20)
  end
  b:wait(16)
  b:bgp(228)
  return b:wait(16):ret()
end

-- Bulk Up: the user squeaks and tenses, pulsing, twice it swells with a
-- jolt of the screen, and it ends in a swagger (Outrage's pulse on the
-- user, Horn Attack's thud, Swagger's puffs).
S.BULK_UP = function(b)
  b:gfx("MISC", "WIND")
  b:sound("Squeak", 0)
  local copy = b:battlerCopy(false)
  b:bg("CYCLE_MON_LIGHT_DARK_REPEATING", 0, 1, 32)
  b:wait(26)
  for i = 1, 2 do
    b:bg("SHAKE_SCREEN_X", 8, 2, 0)
    b:sound("HornAttack", 0)
    b:wait(i == 1 and 24 or 32)
  end
  b:incbg("CYCLE_MON_LIGHT_DARK_REPEATING")
  b:showBattler(false, copy)
  b:sound("Menu", 0)
  b:obj("SWAGGER", 72, 88, 0x44)
  return b:wait(32):clear():ret()
end

-- Dragon Dance: the user glows while dragon flames rise round it, eight
-- times, with a roar each time (Sharpen's glow, Curse's rising flames in
-- red and blue, Outrage's roar).
S.DRAGON_DANCE = function(b)
  b:gfx("SPEED")
  local copy = b:battlerCopy(false)
  b:bg("FADE_MON_TO_LIGHT_REPEATING", 0, 1, 64)
  for i = 1, 8 do
    if i % 2 == 1 then b:sound("Outrage", 0) end
    b:obj(i % 2 == 1 and "FOCUS_RED" or "FOCUS_BLUE", 48 + ((i % 4) - 2) * 8, 104, 6)
    b:wait(8)
  end
  b:wait(24)
  b:incbg("FADE_MON_TO_LIGHT_REPEATING")
  b:showBattler(false, copy)
  return b:clear():ret()
end

-- Hone Claws: the user scrapes its claws, right then left, each scrape
-- leaving sparkles, three times over (Scratch's cuts, Light Screen's
-- sparkles).
S.HONE_CLAWS = function(b)
  b:gfx("CUT", "SPEED")
  b:bg("CYCLE_OBPALS_GRAY_AND_YELLOW", 0, 2, 0)
  for round = 0, 3 do
    b:sound("Scratch", 0)
    b:obj("CUT_DOWN_RIGHT", 24, 84)
    b:wait(2)
    if round > 0 then b:obj("SHINY", 20, 72, 0) end
    b:wait(5)
    b:sound("Shine", 0)
    if round > 0 then b:obj("SHINY", 28, 104, 32) end
    b:wait(5)
    b:sound("Scratch", 0)
    b:obj("CUT_DOWN_LEFT", 72, 84)
    b:wait(2)
    if round > 0 then b:obj("SHINY", 76, 72, 16) end
    b:wait(5)
    b:sound("Shine", 0)
    if round > 0 then b:obj("SHINY", 68, 104, 48) end
    b:wait(5)
    b:clear()
  end
  return b:wait(8):ret()
end

-- Shell Smash: the user pulls back into a shell, the shell shudders while
-- the screen shakes and the colours flicker, then it bursts: a flash, a
-- big hit and shards flying four ways, and the user comes out (Withdraw's
-- shell, Rock Smash's shards).
S.SHELL_SMASH = function(b)
  b:gfx("REFLECT", "HIT", "ROCKS")
  b:bg("RETURN_MON", 0, 1, 0)
  b:wait(6)
  b:sound("Shine", 0)
  b:obj("WITHDRAW", 48, 96)
  b:wait(16)
  b:bg("CYCLE_MID_OBPALS_GRAY_AND_YELLOW", 0, 0, 0)
  b:bg("SHAKE_SCREEN_X", 88, 2, 0)
  b:sound("Outrage", 0)
  b:wait(56)
  b:clear()
  b:bg("FLASH_INVERTED", 0, 4, 2)
  b:bg("ENTER_MON", 0, 1, 0)
  b:sound("KarateChop", 0)
  b:obj("HIT_BIG_YFIX", 48, 96)
  for _, param in ipairs({ 0x5c, 0xe8, 0xd0, 0x50 }) do b:obj("ROCK_SMASH", 48, 100, param) end
  b:wait(32)
  return b:clear():ret()
end

-- Flame Charge: flames swirl up round the glowing user, then it charges
-- and the foe bursts into flame (Flame Wheel's own charge and blast, with
-- the swirl of the burned flames).
S.FLAME_CHARGE = function(b)
  b:gfx("FIRE")
  local copy = b:battlerCopy(false, true)
  b:bg("FADE_MON_TO_LIGHT_REPEATING", 0, 1, 64)
  for _ = 1, 3 do
    b:sound("Ember", 0)
    b:obj("BURNED", 40, 86, 0x10)
    b:wait(6)
    b:sound("Ember", 0)
    b:obj("BURNED", 56, 86, 0x90)
    b:wait(6)
  end
  b:wait(32)
  b:incbg("FADE_MON_TO_LIGHT_REPEATING")
  b:wait(1)
  b:clear()
  b:showBattler(false, copy)
  b:lunge(function(h)
    h:bg("FLASH_INVERTED", 0, 4, 3)
    h:sound("Ember", 1)
    for _, param in ipairs({ 1, 4, 5 }) do h:obj("FIRE_BLAST", 136, 48, param) end
    h:wait(8)
  end)
  return b:wait(8):clear():ret()
end

-- Flare Blitz: the user pulses red-hot while flames shoot up round it,
-- three bursts, it charges, and the foe is struck in a ring of flames
-- with the screen flashing and shaking (Outrage's pulse, Curse's rising
-- flames in red, Tackle's blow, Flame Wheel's ring).
S.FLARE_BLITZ = function(b)
  b:gfx("SPEED", "FIRE", "HIT")
  local copy = b:battlerCopy(false, true)
  b:bg("CYCLE_MON_LIGHT_DARK_REPEATING", 0, 1, 32)
  for _ = 1, 3 do
    b:sound("MegaPunch", 0)
    risingRow(b, "FOCUS_RED", 44, 108)
  end
  b:wait(16)
  b:incbg("CYCLE_MON_LIGHT_DARK_REPEATING")
  b:wait(1)
  b:clear()
  b:showBattler(false, copy)
  b:lunge(function(h) h:wait(4) end)
  b:clear()
  b:bg("CYCLE_BGPALS_INVERTED", 0, 4, 0)
  b:bg("SHAKE_SCREEN_X", 48, 2, 0)
  b:sound("KarateChop", 1)
  b:obj("HIT_YFIX", 136, 56)
  b:wait(4)
  b:sound("KarateChop", 1)
  for i = 0, 5 do b:obj("FLAME_WHEEL", 136, 56, i * 10) end
  b:wait(2)
  b:sound("KarateChop", 1)
  b:wait(32)
  b:incbg("CYCLE_BGPALS_INVERTED")
  return b:clear():ret()
end

-- Will-O-Wisp: the screen darkens, a ghostly blue flame drifts to the foe
-- and blue flames flicker up on it, four times (Dragon Rage's flame and
-- Sacred Fire's, in blue).
S.WILL_O_WISP = function(b)
  b:gfx("FIRE")
  b:bgp(27)
  b:sound("SludgeBomb", 2, 6)
  b:obj("DRAGON_RAGE_BLUE", 64, 92)
  b:wait(40)
  b:clear()
  b:sound("Curse", 1)
  for _ = 1, 4 do
    b:obj("SACRED_FIRE_BLUE", 132, 68)
    b:wait(8)
  end
  b:wait(48)
  b:bgp(228)
  return b:clear():ret()
end

-- Hex: the foe shivers as a curse falls on it, the screen goes dark, blue
-- flames circle it and ghost-fire rises all round it (Crystal's shiver on
-- a copy of the foe, Spite's sound, the burned flames and Curse's rising
-- flames, in blue).
S.HEX = function(b)
  b:gfx("FIRE", "SPEED")
  local copy = b:battlerCopy(true)
  b:bgp(0xf8)
  b:sound("SludgeBomb", 2, 6)
  b:bg("VIBRATE_MON", 0, 0, 0)
  b:wait(40)
  b:bgp(27)
  b:sound("Spite", 1)
  b:showBattler(true, copy)
  b:obj("BURNED_BLUE", 116, 52, 0x10)
  b:obj("BURNED_BLUE", 148, 52, 0x90)
  b:bg("SHAKE_SCREEN_X", 85, 1, 0)
  for _ = 1, 2 do risingRow(b, "FOCUS_BLUE", 136, 72) end
  b:wait(24)
  b:bgp(228)
  return b:clear():ret()
end

-- Venoshock: the screen goes black, the user spits a glob of poison at the
-- foe, a crack of thunder and the poison boils on the shivering foe
-- (Acid's glob, poison bubbles, Crystal's shiver on a copy of the foe).
S.VENOSHOCK = function(b)
  b:gfx("POISON", "BUBBLE")
  b:bg("BLACK_HUES", 0, 8, 0)
  b:sound("SludgeBomb", 2, 6)
  b:obj("ACID", 64, 92, 0x10)
  b:wait(36)
  b:sound("Thunder", 1)
  b:wait(8)
  b:clear()
  local copy = b:battlerCopy(true)
  b:bg("VIBRATE_MON", 0, 0, 0)
  poisonOnFoe(b, 2)
  b:wait(16)
  b:showBattler(true, copy)
  return b:clear():ret()
end

-- Acrobatics: the user bounces about, three squeaks, vanishes in a dash
-- and lands five quick hits round the foe while the colours flicker
-- (Tail Whip's wobble, Quick Attack's dash).
S.ACROBATICS = function(b)
  b:gfx("SPEED", "HIT")
  local copy = b:battlerCopy(false, true)
  b:bg("WOBBLE_MON", 0, 1, 0)
  for _ = 1, 3 do
    b:sound("Squeak", 0)
    b:wait(8)
  end
  b:incbg("WOBBLE_MON")
  b:showBattler(false, copy)
  b:sound("RazorWind", 0)
  dash(b)
  b:clear()
  b:bg("CYCLE_MID_OBPALS_GRAY_AND_YELLOW", 0, 0, 0)
  for i, at in ipairs({ { 140, 44 }, { 124, 60 }, { 140, 60 }, { 124, 44 }, { 132, 52 } }) do
    b:sound("KarateChop", 1)
    b:obj("HIT_YFIX", at[1], at[2])
    b:wait(i == 5 and 8 or 4)
  end
  b:wait(8)
  b:clear()
  b:bg("SHOW_MON", 0, 1, 0)
  return b:wait(16):ret()
end

-- Gyro Ball: the user glows and spins in a whirl, charges, and the foe is
-- hit hard and caught in the spin (Rapid Spin's whirl, Tackle's blow).
S.GYRO_BALL = function(b)
  b:gfx("WIND", "HIT")
  local copy = b:battlerCopy(false, true)
  b:bg("FADE_MON_TO_LIGHT_REPEATING", 0, 1, 64)
  b:bg("CYCLE_OBPALS_GRAY_AND_YELLOW", 0, 2, 0)
  b:sound("Outrage", 0)
  for _ = 1, 5 do
    b:obj("RAPID_SPIN", 44, 104)
    b:wait(2)
  end
  b:wait(40)
  b:incbg("FADE_MON_TO_LIGHT_REPEATING")
  b:wait(1)
  b:clear()
  b:showBattler(false, copy)
  b:lunge(function(h) h:wait(4) end)
  b:clear()
  b:bg("CYCLE_MID_OBPALS_GRAY_AND_YELLOW", 0, 4, 0)
  b:sound("KarateChop", 1)
  b:obj("HIT_BIG_YFIX", 136, 48)
  b:wait(8)
  b:sound("RazorWind", 1)
  for _ = 1, 5 do
    b:obj("RAPID_SPIN", 136, 72)
    b:wait(2)
  end
  b:wait(40)
  return b:clear():ret()
end

-- Psystrike: the screen shakes, its colours swaying, and a ball of power
-- flies from the user; the foe warps as sparks of it close in from all
-- round, and then glimmers burst over it with flames rising (Shadow Ball's
-- flight, Psychic's warp and sway, Master Ball's sparkles closing in, in
-- yellow, Moonlight's glimmers, Curse's rising flames).
S.PSYSTRIKE = function(b)
  b:gfx("EGG", "SPEED", "SHINE")
  b:bg("SHAKE_SCREEN_X", 64, 1, 0)
  b:bg("ALTERNATE_HUES", 0, 2, 0)
  b:bg("CYCLE_OBPALS_GRAY_AND_YELLOW", 0, 4, 0)
  b:sound("Bind", 0)
  b:obj("SHADOW_BALL", 64, 88, 0x12)
  b:wait(32)
  b:clear()
  b:bg("FLASH_INVERTED", 0, 6, 1)
  b:sound("Psychic", 1)
  b:bg("PSYCHIC", 0, 0, 0)
  -- Eight sparkles round the foe (radius 24, the angles in Gleaming's
  -- order), each gone when it reaches the middle.
  for _, angle in ipairs({ 7, 4, 1, 2, 5, 0, 3, 6 }) do
    b:obj("SPARKLE_IN", 136, 48, 0x18 + angle)
    b:wait(3)
  end
  b:wait(28)
  b:clear()
  b:bg("FLASH_INVERTED", 0, 6, 2)
  b:sound("Psybeam", 1)
  for _, at in ipairs({ { 148, 36 }, { 116, 48 }, { 132, 60 } }) do
    b:obj("GLIMMER", at[1], at[2])
    b:obj("FOCUS", at[1], 72, 6)
    b:wait(4)
  end
  b:wait(24)
  b:incbg("PSYCHIC")
  b:incbg("ALTERNATE_HUES")
  b:wait(1)
  return b:clear():ret()
end

-- Hurricane: the screen shakes hard and its colours sway while a whirlwind
-- spins on the foe and the wind streaks past, thunder rumbling all along
-- (Gust's whirlwind, Agility's streaks).
S.HURRICANE = function(b)
  b:gfx("WIND", "HIT")
  b:bg("SHAKE_SCREEN_X", 0x90, 4, 16)
  b:bg("ALTERNATE_HUES", 0, 4, 0)
  b:bg("CYCLE_OBPALS_GRAY_AND_YELLOW", 0, 4, 0)
  for i = 1, 6 do
    b:obj("GUST", 136, 72)
    if i % 2 == 1 then b:sound("Thunder", 1) end
    b:wait(6)
  end
  for i = 1, 4 do
    b:sound(i % 2 == 1 and "RazorWind" or "Thunder", 1)
    b:wait(8)
  end
  b:obj("HIT_YFIX", 144, 64, 24)
  b:wait(8)
  b:obj("HIT_YFIX", 128, 32, 24)
  b:wait(16)
  b:incbg("ALTERNATE_HUES")
  b:wait(1)
  return b:clear():ret()
end

-- Nasty Plot: the user's face darkens while anger marks pop up round it,
-- one, two, three, and then it wags a finger with a sly glint
-- (Sharpen's fade, Swagger's anger mark, Metronome's finger).
S.NASTY_PLOT = function(b)
  b:gfx("MISC")
  local copy = b:battlerCopy(false)
  b:bg("FADE_MON_TO_BLACK_REPEATING", 0, 1, 64)
  for _, at in ipairs({ { 68, 76 }, { 28, 76 }, { 48, 68 } }) do
    b:sound("Lick", 0)
    b:obj("ANGER", at[1], at[2])
    b:wait(16)
  end
  b:wait(16)
  b:incbg("FADE_MON_TO_BLACK_REPEATING")
  b:wait(1)
  b:clear()
  b:showBattler(false, copy)
  b:sound("Foresight", 0)
  b:obj("METRONOME_HAND", 48, 72)
  return b:wait(40):clear():ret()
end

---------------------------------------------------------------------------
-- Mechanics I (PR 6).
---------------------------------------------------------------------------

-- U-turn: the user is gone in a dash, strikes the foe, flies up off it and
-- slides back into its place (Quick Attack's dash, Sky Attack's rising
-- streaks, Crystal's send-out slide).
S.U_TURN = function(b)
  b:gfx("SPEED", "HIT")
  b:sound("ThrowBall", 2, 6)
  dash(b)
  b:clear()
  b:sound("DoubleKick", 1)
  b:obj("HIT_BIG_YFIX", 132, 56)
  b:wait(8)
  b:clear()
  b:sound("Return", 1)
  for _, x in ipairs({ 124, 132, 140 }) do b:obj("FOCUS", x, 56, 8) end
  b:wait(24)
  b:clear()
  b:bg("ENTER_MON", 0, 1, 0)
  return b:wait(24):ret()
end

-- Volt Switch: sparks gather round the user, a bolt shoots to the foe, and
-- the foe shakes in a crackle of sparks while the screen flashes
-- (Thunderbolt's sparks, Zap Cannon's bolt, Crystal's shiver on a copy of
-- the foe).
S.VOLT_SWITCH = function(b)
  b:gfx("LIGHTNING")
  b:bg("CYCLE_OBPALS_GRAY_AND_YELLOW", 0, 4, 0)
  b:sound("WarpTo", 0)
  b:obj("SPARKS_CIRCLE", 48, 92)
  b:wait(20)
  b:clear()
  b:sound("ZapCannon", 2, 6)
  b:obj("ZAP_CANNON", 64, 92, 4)
  b:wait(16)
  b:clear()
  b:sound("Thundershock", 1)
  b:bg("FLASH_INVERTED", 0, 16, 0xff)
  local copy = b:battlerCopy(true)
  b:bg("VIBRATE_MON", 0, 0, 0)
  for i = 1, 3 do
    b:obj("SPARKS_CIRCLE_BIG", 136, 56)
    if i > 1 then b:sound("Spark", 1) end
    b:wait(12)
  end
  b:wait(8)
  b:showBattler(true, copy)
  return b:clear():ret()
end

-- Knock Off: a hand sweeps down on the foe from above, knocks into it and
-- carries on down (Doubleslap's hand, a big hit).
S.KNOCK_OFF = function(b)
  b:gfx("HIT")
  b:sound("RazorWind", 0, 3)
  for y = 8, 40, 8 do
    b:obj("PALM", 136, y)
    b:wait(1)
  end
  b:bg("SHAKE_SCREEN_Y", 16, 1, 32)
  b:sound("Tackle", 1)
  b:obj("HIT_BIG_YFIX", 136, 48)
  for y = 56, 64, 8 do
    b:obj("PALM", 136, y)
    b:wait(1)
  end
  return b:wait(16):clear():ret()
end

-- Trick: two items swap places, one tossed from the foe to the user and
-- the other thrown back, while the slot reels spin (Thief's bag, Pay Day's
-- coin thrown the other way, the slot machine's sounds).
S.TRICK = function(b)
  b:gfx("STATUS")
  b:sound("GetCoinFromSlots", 1)
  b:obj("THIEF", 120, 76, 1)
  b:obj("PAY_DAY_SHOT", 64, 80, 2)
  b:wait(16)
  for _ = 1, 3 do
    b:sound("StopSlot", 1)
    b:wait(16)
  end
  b:sound("SlotMachineStart", 1)
  b:wait(6)
  return b:clear():wait(6):ret()
end

-- Bug Bite: the foe shivers while bites land round it with bits flying off
-- it, three rounds (Crystal's shiver on a copy of the foe, Bite's sound,
-- Rock Smash's flying bits).
S.BUG_BITE = function(b)
  b:gfx("ROCKS", "HIT")
  local copy = b:battlerCopy(true)
  b:bg("VIBRATE_MON", 0, 0, 0)
  local spots = { { 140, 44, 0x5c }, { 124, 60, 0xd0 }, { 140, 60, 0xe8 }, { 124, 44, 0x50 } }
  for _ = 1, 3 do
    for _, at in ipairs(spots) do
      b:sound("Bite", 1)
      b:obj("HIT_SMALL_YFIX", at[1], at[2])
      b:obj("ROCK_SMASH", 136, 56, at[3])
      b:wait(4)
    end
  end
  b:wait(24)
  b:showBattler(true, copy)
  return b:clear():ret()
end

-- Sucker Punch: the user is gone in a dash, a fist feints from one side,
-- then the real blow comes from the other with a flash, and the user is
-- back (Quick Attack's dash, Mega Punch's fist).
S.SUCKER_PUNCH = function(b)
  b:gfx("SPEED", "HIT")
  dash(b)
  b:clear()
  b:sound("CometPunch", 1)
  b:obj("PUNCH", 160, 36)
  b:wait(16)
  b:clear()
  b:sound("CometPunch", 1)
  b:obj("PUNCH", 112, 52)
  b:wait(6)
  b:bg("FLASH_INVERTED", 0, 4, 2)
  b:sound("KarateChop", 1)
  b:obj("HIT_BIG_YFIX", 136, 48)
  b:wait(12)
  b:clear()
  b:bg("SHOW_MON", 0, 1, 0)
  return b:wait(8):ret()
end

---------------------------------------------------------------------------
-- Fairy (PR 8).
---------------------------------------------------------------------------

-- Moonblast: the screen goes dark, a pink moon shines over the user and
-- sparkles rise round it, the moon's power shoots at the foe and it
-- bursts there in glimmers (Moonlight's rays in red, Curse's rising
-- flames as sparkles, Mirror Coat's shooting sparkle, Giga Drain's
-- glimmers).
S.MOONBLAST = function(b)
  b:gfx("SHINE", "SPEED")
  b:bg("CYCLE_OBPALS_GRAY_AND_YELLOW", 0, 4, 0)
  b:bgp(27)
  b:sound("GameFreakLogoGs", 0)
  for i = 0, 3 do b:obj("MOONLIGHT_RED", 16 + i * 16, 56 + i * 16) end
  b:wait(40)
  b:clear()
  for _ = 1, 2 do risingRow(b, "FOCUS", 44, 108) end
  b:wait(8)
  b:clear()
  b:sound("GigaDrain", 2, 6)
  b:obj("SHOOTING_SPARKLE", 64, 92, 4)
  b:wait(16)
  b:clear()
  b:bg("SHAKE_SCREEN_X", 20, 2, 0)
  b:sound("Metronome", 1)
  for _, at in ipairs({ { 132, 28 }, { 112, 60 }, { 144, 68 }, { 148, 32 }, { 116, 64 }, { 132, 48 } }) do
    b:obj("GLIMMER", at[1], at[2])
    b:wait(5)
  end
  b:wait(24)
  b:bgp(228)
  return b:clear():ret()
end

-- Play Rough: the user is gone in a dash and a scuffle breaks out on the
-- foe, stars, hearts and hits popping all over it twice round, the screen
-- shaking (Quick Attack's dash, Encore's stars, Charm's hearts).
S.PLAY_ROUGH = function(b)
  b:gfx("SPEED", "HIT", "OBJECTS")
  b:sound("ThrowBall", 2, 6)
  dash(b)
  b:clear()
  b:bg("SHAKE_SCREEN_X", 85, 2, 0)
  local spots = { { 128, 48, "BoneClub" }, { 144, 64 }, { 120, 52, "Doubleslap" }, { 152, 48, "SludgeBomb" },
    { 136, 56, "KarateChop" } }
  for _ = 1, 2 do
    for i, at in ipairs(spots) do
      if at[3] then b:sound(at[3], 1) end
      b:obj("ENCORE_STAR", at[1], at[2])
      b:obj("HIT_YFIX", at[1], at[2])
      b:wait(3)
      if i % 2 == 0 then b:obj("HEART", at[1], at[2] - 8) end
      b:wait(3)
    end
    b:clear()
  end
  b:bg("SHOW_MON", 0, 1, 0)
  return b:wait(8):ret()
end

-- Dazzling Gleam: rays of light open out round the user while the colours
-- sway, then a blinding flash: the foe is hit and glimmers sparkle by the
-- user (Flash's rays, Giga Drain's glimmers).
S.DAZZLINGLEAM = function(b)
  b:gfx("SPEED", "SHINE", "HIT")
  b:sound("Moonlight", 0)
  b:bg("CYCLE_OBPALS_GRAY_AND_YELLOW", 0, 2, 0)
  b:bg("ALTERNATE_HUES", 0, 2, 0)
  for param = 0, 48, 8 do b:obj("FLASH", 44, 88, param) end
  b:wait(48)
  b:clear()
  b:incbg("ALTERNATE_HUES")
  b:sound("Flash", 1)
  b:bg("FLASH_INVERTED", 0, 6, 32)
  b:wait(4)
  for i, at in ipairs({ { 24, 64 }, { 56, 104 }, { 24, 104 }, { 56, 64 }, { 40, 84 } }) do
    b:obj("GLIMMER", at[1], at[2])
    if i == 3 then b:obj("HIT_BIG_YFIX", 136, 56) end
    b:wait(5)
  end
  b:wait(32)
  return b:clear():ret()
end

-- Disarming Voice: the user calls out, hearts fly at the foe with waves of
-- sound, three times, and the foe shivers (Charm's hearts flying like
-- Mirror Coat's sparkle, Psychic's waves, Crystal's shiver on a copy of
-- the foe).
S.DISARM_VOICE = function(b)
  b:gfx("OBJECTS", "PSYCHIC")
  b:bg("CYCLE_OBPALS_GRAY_AND_YELLOW", 0, 4, 0)
  for _ = 1, 3 do
    b:sound("Attract", 0)
    b:obj("HEART_SHOT", 64, 88, 4)
    b:wait(6)
    b:obj("HEART_SHOT", 64, 80, 4)
    b:obj("WAVE", 64, 88, 2)
    b:wait(6)
    b:obj("HEART_SHOT", 64, 96, 4)
    b:wait(6)
  end
  b:wait(16)
  b:clear()
  local copy = b:battlerCopy(true)
  b:bg("VIBRATE_MON", 0, 0, 0)
  b:wait(32)
  b:showBattler(true, copy)
  return b:clear():ret()
end

-- Draining Kiss (no script in Gleaming Crystal; our own): a kiss lands on
-- the foe with a heart, the colours dim, and red orbs of its strength
-- stream back to the user, which sparkles (Sweet Kiss, Absorb's orbs in
-- red, Giga Drain's glimmers).
S.DRAINING_KISS = function(b)
  b:gfx("OBJECTS", "ANGELS")
  b:bg("CYCLE_MID_OBPALS_GRAY_AND_YELLOW", 0, 2, 0)
  b:obj("SWEET_KISS", 96, 40)
  b:sound("SweetKiss", 1)
  b:wait(32)
  b:sound("SweetKiss2", 1)
  b:obj("HEART", 120, 40)
  b:wait(24)
  b:clear()
  b:gfx("CHARGE", "SHINE")
  for _ = 1, 2 do
    b:sound("WaterGun", 3, 6)
    b:obj("ABSORB_RED", 128, 48, 2)
    b:wait(6)
    b:sound("WaterGun", 3, 6)
    b:obj("ABSORB_RED", 136, 64, 3)
    b:wait(6)
    b:sound("WaterGun", 3, 6)
    b:obj("ABSORB_RED", 136, 32, 4)
    b:wait(6)
  end
  b:wait(24)
  b:clear()
  b:sound("Metronome", 0)
  for _, at in ipairs({ { 24, 64 }, { 56, 104 }, { 24, 104 }, { 56, 64 }, { 40, 84 } }) do
    b:obj("GLIMMER", at[1], at[2])
    b:wait(5)
  end
  b:wait(24)
  return b:clear():ret()
end

---------------------------------------------------------------------------
-- Mechanics II (PR 7).
---------------------------------------------------------------------------

-- Hail: the screen goes white and hailstones pour down slanting, three
-- volleys (Blizzard's white, Rain Dance's slanting fall with Ice Punch's
-- crystals).
S.HAIL = function(b)
  b:gfx("ICE")
  b:bg("WHITE_HUES", 0, 8, 0)
  for _ = 1, 3 do
    for param = 0, 2 do
      b:sound("Shine", 1)
      b:obj("HAIL_STONE", 88, 0, param)
      b:obj("HAIL_STONE", 40, 0, param)
      b:wait(8)
    end
    b:wait(4)
    b:clear()
  end
  return b:wait(8):ret()
end

-- Toxic Spikes: three spikes are thrown to the foe's side, then poison
-- bubbles boil up there twice round (Spikes' own throw, poison bubbles;
-- the spikes stay in their own colour: in another they draw black).
S.TOXIC_SPIKES = function(b)
  b:gfx("MISC", "BUBBLE")
  for _, param in ipairs({ 0x20, 0x30, 0x28 }) do
    b:sound("Menu", 2, 6)
    b:obj("SPIKES", 48, 88, param)
    b:wait(8)
  end
  b:wait(40)
  poisonOnFoe(b, 2)
  b:wait(32)
  return b:clear():ret()
end

-- Trick Room: the screen warps while panels of a strange room flicker up
-- all over it, two rounds (Psychic's warp, Light Screen's panels in red).
S.TRICK_ROOM = function(b)
  b:gfx("REFLECT")
  b:bg("CYCLE_OBPALS_GRAY_AND_YELLOW", 0, 6, 0)
  b:bg("PSYCHIC", 0, 0, 0)
  local spots = { { 80, 72 }, { 156, 36 }, { 40, 24 }, { 140, 100 }, { 164, 64 }, { 48, 66 }, { 96, 24 },
    { 60, 96 }, { 102, 86 }, { 150, 14 }, { 26, 80 }, { 12, 50 }, { 72, 30 }, { 110, 62 } }
  for _ = 1, 2 do
    for i, at in ipairs(spots) do
      if i % 2 == 1 then b:sound("Unknown66", 0) end
      b:obj("SCREEN_RED", at[1], at[2])
      b:wait(3)
      if i % 7 == 0 then b:clear() end
    end
  end
  b:wait(32)
  b:incbg("PSYCHIC")
  b:wait(4)
  return b:clear():ret()
end

W.ORDER = {
  "CLOSE_COMBAT", "CALM_MIND", "BULK_UP", "DRAGON_DANCE", "HONE_CLAWS", "SHELL_SMASH",
  "FLAME_CHARGE", "FLARE_BLITZ", "WILL_O_WISP", "HEX", "VENOSHOCK", "ACROBATICS",
  "GYRO_BALL", "PSYSTRIKE", "HURRICANE", "NASTY_PLOT",
  "U_TURN", "VOLT_SWITCH", "KNOCK_OFF", "TRICK", "BUG_BITE", "SUCKER_PUNCH",
  "MOONBLAST", "PLAY_ROUGH", "DAZZLINGLEAM", "DISARM_VOICE", "DRAINING_KISS",
  "HAIL", "TOXIC_SPIKES", "TRICK_ROOM",
}

return W
