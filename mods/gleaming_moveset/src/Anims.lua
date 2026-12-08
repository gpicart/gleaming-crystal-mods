-- The own battle animations of the new moves (plan, "Animations"; PR 14 is
-- the first wave: Wave Crash and Gleaming Crystal's 23 of its own).
--
-- Every script is composed of Crystal's own pieces, the ones the player's
-- imported data already holds: its animation objects, their graphics
-- sheets, the BG effects and the sound effects, called by name.  Gleaming
-- Crystal's own scripts are made of another ROM's pieces and are not
-- copied: what is kept of them is their choreography, which is our own
-- writing (the order of the steps, the places, the angles, the timing).
--
-- A script is a list of the rows gen1recomp's Gen 2 runner takes
-- (src/battle/gen2/AnimRunner.lua), written with names:
--   "obj:NAME"   an animation object, BATTLE_ANIM_OBJ_NAME, or one of this
--                mod's recoloured copies (Anims.TINTS);
--   "gfx:NAME"   a graphics sheet, BATTLE_ANIM_GFX_NAME;
--   "bg:NAME"    a BG effect, BATTLE_BG_EFFECT_NAME;
--   "sfx:Name"   a sound effect, Sfx_Name (the runner wants its index in
--                the game's own sound list, found when installed);
--   "sub:NAME"   another script of this file, for the branches a two-turn
--                move takes on its animation parameter.
-- Anims.install turns the names into what the game's data calls them and
-- writes the scripts, the copies and the moves' pointers into the data.  A
-- name the data does not have leaves that move on its borrowed animation.
--
-- Coordinates are the player's side, as Crystal's scripts write them: the
-- user stands near (48, 92), the foe near (136, 56); the runner mirrors
-- them when the foe uses the move.
local Anims = {}

-- The keys this mod writes under, apart from Crystal's own.
Anims.SCRIPT_PREFIX = "gleaming_moveset:"
Anims.OBJECT_PREFIX = "GLEAMING_MOVESET_OBJ_"

-- Crystal's objects in another of Crystal's object palettes, and a few on
-- another of Crystal's movements: the object's frameset and graphics stay
-- its own.  { object, palette[, movement] }.
Anims.TINTS = {
  BITE_GREEN = { "BITE", "GREEN" }, BITE_RED = { "BITE", "RED" }, BITE_BLUE = { "BITE", "BLUE" },
  BITE_YELLOW = { "BITE", "YELLOW" }, BITE_BROWN = { "BITE", "BROWN" },
  -- Bubblebeam's bubbles rising straight up (Sludge's own bubbles draw
  -- black in any colour but gray), in water blue and in poison green.
  BUBBLE_RISE_BLUE = { "BUBBLE", "BLUE", "MOVE_UP" }, BUBBLE_RISE_GREEN = { "BUBBLE", "GREEN", "MOVE_UP" },
  OCTAZOOKA_BROWN = { "OCTAZOOKA", "BROWN" }, BALL_POOF_BROWN = { "BALL_POOF", "BROWN" },
  CUT_LONG_DOWN_LEFT_GREEN = { "CUT_LONG_DOWN_LEFT", "GREEN" },
  CUT_LONG_DOWN_RIGHT_GREEN = { "CUT_LONG_DOWN_RIGHT", "GREEN" },
  CUT_LONG_DOWN_LEFT_BLUE = { "CUT_LONG_DOWN_LEFT", "BLUE" },
  CUT_LONG_DOWN_RIGHT_BLUE = { "CUT_LONG_DOWN_RIGHT", "BLUE" },
  RAZOR_WIND1_BLUE = { "RAZOR_WIND1", "BLUE" }, RAZOR_WIND2_BLUE = { "RAZOR_WIND2", "BLUE" },
  WAVE_GREEN = { "WAVE", "GREEN" }, WAVE_BROWN = { "WAVE", "BROWN" }, WAVE_BLUE = { "WAVE", "BLUE" },
  SOUND_GREEN = { "SOUND", "GREEN" }, SOUND_BROWN = { "SOUND", "BROWN" },
  SHOOTING_SPARKLE_RED = { "SHOOTING_SPARKLE", "RED" }, SHOOTING_SPARKLE_BLUE = { "SHOOTING_SPARKLE", "BLUE" },
  SPEED_LINE_BLUE = { "SPEED_LINE", "BLUE" },
  FOCUS_RED = { "FOCUS", "RED" }, FOCUS_BLUE = { "FOCUS", "BLUE" },
  GLIMMER_RED = { "GLIMMER", "RED" },
  -- Rock Slide's rocks in red, falling at a slant the way Rain Dance's
  -- drops fall (its movement wraps after 28 frames, so a script clears
  -- them before).
  METEOR_BIG = { "BIG_ROCK", "RED", "RAIN_SANDSTORM" }, METEOR_SMALL = { "SMALL_ROCK", "RED", "RAIN_SANDSTORM" },
}

---------------------------------------------------------------------------
-- A small builder: each method adds rows, and the object count is kept so
-- that `incobj` names the battler copy a BG effect spawned.
---------------------------------------------------------------------------

local B = {}
B.__index = B

local function new() return setmetatable({ rows = {}, objects = 0 }, B) end

function B:row(r) self.rows[#self.rows + 1] = r return self end
function B:wait(n) return self:row({ "wait", n }) end
function B:gfx(...)
  local names = { ... }
  local r = { #names .. "gfx" }
  for i, n in ipairs(names) do r[i + 1] = "gfx:" .. n end
  return self:row(r)
end
function B:obj(name, x, y, param)
  self.objects = self.objects + 1
  return self:row({ "obj", "obj:" .. name, x, y, param or 0 })
end
function B:bg(name, a, b, c) return self:row({ "bgeffect", "bg:" .. name, a or 0, b or 0, c or 0 }) end
function B:incbg(name) return self:row({ "incbgeffect", "bg:" .. name }) end
function B:incobj(index) return self:row({ "incobj", index }) end
function B:clear() return self:row({ "clearobjs" }) end
function B:bgp(v) return self:row({ "bgp", v }) end
function B:obp0(v) return self:row({ "obp0", v }) end
function B:obp1(v) return self:row({ "obp1", v }) end
-- `side` 0 plays on the user's side, 1 on the target's, 2 pans from one to
-- the other over `duration` (Crystal's anim_sound).
function B:sound(name, side, duration)
  return self:row({ "sound", (duration or 0) * 4 + (side or 0), "sfx:" .. name })
end
function B:ifParam(value, sub) return self:row({ "if_param_equal", value, "sub:" .. sub }) end
function B:ret() return self:row({ "ret" }) end

-- A copy of a battler's pic as an object, which the body BG effects move
-- (Crystal's own two calls before Tackle and before Outrage).  Returns the
-- copy's object index, for `showBattler`.
function B:battlerCopy(target, wholePic)
  if wholePic then
    self:row({ "battlergfx_1row" })
    self:bg("BATTLEROBJ_2ROW", 0, target and 1 or 0, 0)
  else
    self:row({ "battlergfx_2row" })
    self:bg("BATTLEROBJ_1ROW", 0, target and 1 or 0, 0)
  end
  self.objects = self.objects + 1
  self:wait(target and 4 or 6)
  return self.objects
end

-- The battler back in its own place, its copy taken away.
function B:showBattler(target, index)
  self:wait(1)
  self:bg("SHOW_MON", 0, target and 1 or 0, 0)
  self:wait(target and 4 or 5)
  self:incobj(index)
  return self:wait(1)
end

-- The user charging at the foe: Tackle's body blow, with `hit` run at the
-- moment of contact.
function B:lunge(hit)
  local copy = self:battlerCopy(false, true)
  self:bg("TACKLE", 0, 1, 0)
  self:wait(4)
  hit(self)
  self:showBattler(false, copy)
  return self
end

---------------------------------------------------------------------------
-- The scripts.  Each answers a builder; `Anims.SUBS` holds the branches.
--
-- Each follows the choreography of the move's animation in Gleaming
-- Crystal (cart/runtime/battle/anims/NewMoveAnims.lua there: the order of
-- the steps, the places, the angles and the timing), with every piece
-- swapped for the nearest one Crystal has; the comment of each says which.
---------------------------------------------------------------------------

local S = {}
Anims.SCRIPTS = S
local SUBS = {}
Anims.SUBS = SUBS

-- Wave Crash: the user glows while bubbles rise round it, it charges into
-- the foe and the hit bursts into a column of hits and water on it while
-- the screen shakes (Outrage's glow, Bubblebeam's bubbles rising, Tackle's
-- blow, Hydro Pump's water).
S.WAVE_CRASH = function(b)
  b:gfx("BUBBLE")
  local copy = b:battlerCopy(false, true)
  b:bg("CYCLE_MON_LIGHT_DARK_REPEATING", 0, 1, 32)
  b:sound("Surf", 0)
  for loop = 1, 2 do
    for i, x in ipairs({ 40, 64, 24, 52, 72 }) do
      if i % 3 == 1 then b:sound("Bubblebeam", 0) end
      b:obj("BUBBLE_RISE_BLUE", x + (loop - 2) * 4, 108, 2)
      b:wait(3)
    end
  end
  b:wait(12)
  b:incbg("CYCLE_MON_LIGHT_DARK_REPEATING")
  b:wait(1)
  b:clear()
  b:gfx("HIT", "WATER")
  b:bg("TACKLE", 0, 1, 0)
  b:wait(8)
  b:showBattler(false, copy)
  b:bg("SHAKE_SCREEN_X", 48, 3, 0)
  b:sound("WaterGun", 1)
  b:obj("HYDRO_PUMP", 136, 80)
  for i, y in ipairs({ 72, 64, 56, 48, 40, 32 }) do
    b:obj("HIT_YFIX", 136, y)
    if i == 3 then
      b:sound("Surf", 1)
      b:obj("HYDRO_PUMP", 128, 80)
      b:obj("HYDRO_PUMP", 144, 80)
    end
    b:wait(3)
  end
  b:wait(24)
  b:clear()
  return b:ret()
end

-- Liquidation: water gathers round the user in rising bubbles, it charges,
-- and the foe is crushed under a slam of water: Crabhammer's flash and
-- jolt, hits falling down on it and three bursts (Bubblebeam's bubbles in
-- blue, Tackle's blow, Hydro Pump's water).
S.LIQUIDATION = function(b)
  b:gfx("BUBBLE")
  for i, x in ipairs({ 36, 60, 48, 28, 68 }) do
    if i % 2 == 1 then b:sound("Bubblebeam", 0) end
    b:obj("BUBBLE_RISE_BLUE", x, 108, 2)
    b:wait(5)
  end
  b:wait(12)
  b:clear()
  b:gfx("HIT", "WATER")
  b:lunge(function(h)
    h:sound("Surf", 1)
    h:wait(4)
  end)
  b:clear()
  b:bg("SHAKE_SCREEN_Y", 48, 2, 32)
  b:sound("MegaPunch", 1)
  b:bg("FLASH_INVERTED", 0, 6, 3)
  for _, y in ipairs({ 16, 24, 32, 40, 48 }) do
    b:obj("HIT_YFIX", 136, y)
    b:wait(1)
  end
  for _, at in ipairs({ { 136, 56 }, { 128, 64 }, { 144, 48 } }) do
    b:obj("HIT_BIG_YFIX", at[1], at[2])
    b:obj("HYDRO_PUMP", at[1], at[2] + 24)
    b:sound("WaterGun", 1)
    b:wait(10)
  end
  b:wait(24)
  b:clear()
  return b:ret()
end

-- Lava Plume: the screen darkens, the user glows red-hot while the ground
-- rumbles, two rings of flames roll out of it one after the other, and the
-- flames wash over the foe, embers at its feet (Outrage's glow, Flame
-- Wheel's ring, Flamethrower's flames).
S.LAVA_PLUME = function(b)
  b:gfx("FIRE")
  b:bgp(27)
  local copy = b:battlerCopy(false)
  b:bg("CYCLE_MON_LIGHT_DARK_REPEATING", 0, 1, 32)
  b:bg("SHAKE_SCREEN_X", 40, 2, 16)
  b:sound("EggBomb", 0)
  b:wait(24)
  b:sound("Ember", 0)
  b:wait(12)
  b:incbg("CYCLE_MON_LIGHT_DARK_REPEATING")
  b:showBattler(false, copy)
  for ring = 1, 2 do
    for i = 0, 7 do b:obj("FLAME_WHEEL", 48, 92, i * 8) end
    b:sound("Ember", 0)
    b:wait(ring == 1 and 10 or 18)
    b:clear()
  end
  b:bg("CYCLE_BGPALS_INVERTED", 0, 4, 0)
  b:bg("SHAKE_SCREEN_X", 40, 2, 0)
  for i = 0, 7 do b:obj("FLAME_WHEEL", 136, 56, i * 8) end
  b:sound("Ember", 1)
  b:wait(8)
  b:clear()
  for _, x in ipairs({ 120, 132, 144 }) do b:obj("EMBER", x, 68, 48) end
  b:sound("Ember", 1)
  b:wait(32)
  b:clear()
  return b:ret()
end

-- Mud Shot: the user spits a stream of mud balls and each lands in a
-- splash of mud on the foe, which shakes under it (Octazooka's ink balls
-- and their poofs in mud brown).
S.MUD_SHOT = function(b)
  b:gfx("EGG", "SMOKE")
  for i = 1, 6 do
    if i % 2 == 1 then b:sound("Bubblebeam", 2, 4) end
    b:obj("OCTAZOOKA_BROWN", 64, 92, 4)
    b:wait(5)
  end
  b:wait(8)
  b:bg("SHAKE_SCREEN_X", 32, 2, 0)
  for _, at in ipairs({ { 136, 56 }, { 128, 48 }, { 144, 64 } }) do
    b:sound("Stomp", 1)
    b:obj("BALL_POOF_BROWN", at[1], at[2], 16)
    b:wait(8)
  end
  b:wait(24)
  b:clear()
  return b:ret()
end

-- Poison Fang: fangs close on the foe twice and poison bubbles rise from
-- it while it shivers (Bite's fangs and Bubblebeam's bubbles, both in poison
-- green; Crystal has no purple).
S.POISON_FANG = function(b)
  b:gfx("CUT", "HIT", "BUBBLE")
  b:bg("SHAKE_SCREEN_X", 32, 2, 0)
  b:obj("BITE_GREEN", 136, 56, 168)
  b:obj("BITE_GREEN", 136, 56, 40)
  b:wait(8)
  b:sound("Bite", 1)
  b:obj("HIT_BIG_YFIX", 144, 48, 24)
  b:wait(16)
  b:sound("Bite", 1)
  b:obj("HIT_BIG_YFIX", 128, 64, 24)
  b:wait(10)
  b:clear()
  b:wait(2)
  for _ = 1, 2 do
    for _, x in ipairs({ 132, 116, 148 }) do
      b:sound("Toxic", 1)
      b:obj("BUBBLE_RISE_GREEN", x, 72, 1)
      b:wait(8)
    end
  end
  b:wait(24)
  b:clear()
  return b:ret()
end

-- Discharge: the user lights up and sparks burst from it all around (the
-- rings of sparks of Thunderbolt on the user, the screen flashing), then
-- three bolts fall on the foe (Thunder's) and the sparks ring it too.
S.DISCHARGE = function(b)
  b:gfx("LIGHTNING")
  b:bg("CYCLE_OBPALS_GRAY_AND_YELLOW", 0, 2, 0)
  local copy = b:battlerCopy(false)
  b:bg("CYCLE_MON_LIGHT_DARK_REPEATING", 0, 1, 32)
  b:sound("ZapCannon", 0)
  b:obj("SPARKS_CIRCLE", 48, 92)
  b:wait(16)
  b:bg("FLASH_INVERTED", 0, 4, 3)
  b:sound("Thundershock", 0)
  b:obj("SPARKS_CIRCLE_BIG", 48, 92)
  b:wait(40)
  b:incbg("CYCLE_MON_LIGHT_DARK_REPEATING")
  b:clear()
  b:showBattler(false, copy)
  b:bg("FLASH_INVERTED", 0, 6, 32)
  for _, bolt in ipairs({ { "THUNDER_LEFT", 120 }, { "THUNDER_RIGHT", 152 }, { "THUNDER_CENTER", 136 } }) do
    b:sound("Thunder", 1)
    b:obj(bolt[1], bolt[2], 68)
    b:wait(10)
  end
  b:clear()
  b:sound("Spark", 1)
  b:bg("FLASH_INVERTED", 0, 4, 2)
  b:obj("SPARKS_CIRCLE_BIG", 136, 56)
  b:wait(40)
  b:clear()
  return b:ret()
end

-- Leaf Blade: leaves whirl round the user (Razor Leaf's), it charges, and
-- two long green cuts cross on the foe (Slash's, in green) with a hit.
S.LEAF_BLADE = function(b)
  b:gfx("PLANT", "CUT", "HIT")
  b:sound("VineWhip", 0)
  for _, p in ipairs({ 40, 92, 16, 232, 156, 208 }) do b:obj("RAZOR_LEAF", 48, 80, p) end
  b:wait(32)
  b:clear()
  b:lunge(function(h) h:wait(4) end)
  b:clear()
  b:bg("SHAKE_SCREEN_X", 16, 2, 0)
  b:sound("Cut", 1)
  b:obj("CUT_LONG_DOWN_LEFT_GREEN", 150, 40)
  b:wait(6)
  b:sound("Cut", 1)
  b:obj("CUT_LONG_DOWN_RIGHT_GREEN", 118, 40)
  b:wait(8)
  b:bg("FLASH_INVERTED", 0, 4, 2)
  b:obj("HIT_BIG_YFIX", 136, 52)
  b:wait(24)
  return b:ret()
end

-- Shadow Sneak: the user sinks into its shadow (fades to black and is
-- gone), the shadow streaks over the ground (Mach Punch's speed lines, in
-- Shadow Ball's blue) and strikes the foe from below, a column of hits
-- rising up it, before the user comes back.
S.SHADOW_SNEAK = function(b)
  b:gfx("SPEED", "HIT")
  local copy = b:battlerCopy(false)
  b:sound("Curse", 0)
  b:bg("FADE_MON_TO_BLACK_REPEATING", 0, 1, 64)
  b:wait(24)
  b:incbg("FADE_MON_TO_BLACK_REPEATING")
  b:wait(1)
  b:bg("HIDE_MON", 0, 1, 0)
  b:wait(4)
  b:incobj(copy)
  b:sound("Menu", 0)
  for _, x in ipairs({ 40, 64, 88, 112 }) do
    for _, param in ipairs({ 2, 1, 0 }) do
      b:obj("SPEED_LINE_BLUE", x + param * 8, 100 - math.floor((x - 40) / 3), param)
    end
    b:wait(3)
    b:clear()
  end
  b:bg("SHAKE_SCREEN_Y", 24, 2, 32)
  for i, y in ipairs({ 72, 64, 56, 48, 40 }) do
    if i % 2 == 1 then b:sound("CometPunch", 1) end
    b:obj("HIT_YFIX", 136, y)
    b:wait(3)
  end
  b:wait(16)
  b:clear()
  b:bg("SHOW_MON", 0, 1, 0)
  b:wait(8)
  return b:ret()
end

-- Dual Chop: dragon flames rise round the user, it charges, and two chops
-- come down on the foe one after the other, each with a hit and a jolt
-- (Sky Attack's focus flames in red, Karate Chop's palm).
S.DUAL_CHOP = function(b)
  b:gfx("SPEED", "HIT")
  local copy = b:battlerCopy(false, true)
  b:bg("FADE_MON_TO_LIGHT", 0, 1, 64)
  b:sound("SwordsDance", 0)
  for _, x in ipairs({ 44, 36, 52, 28, 60, 20, 68 }) do
    b:obj("FOCUS_RED", x, 108, 6)
    b:wait(2)
  end
  b:wait(12)
  b:incbg("FADE_MON_TO_LIGHT")
  b:wait(1)
  b:clear()
  b:bg("TACKLE", 0, 1, 0)
  b:wait(8)
  b:showBattler(false, copy)
  for i, x in ipairs({ 128, 144 }) do
    b:obj("PALM", x, 40)
    b:wait(8)
    b:sound("KarateChop", 1)
    b:bg("SHAKE_SCREEN_Y", 8, 2, 0)
    b:bg("FLASH_INVERTED", 0, 4, 2)
    b:obj("HIT_YFIX", x, 56)
    b:wait(i == 1 and 14 or 24)
    b:clear()
  end
  return b:ret()
end

-- Struggle Bug: the user shakes and buzzes, and the buzz rolls over to the
-- foe in waves while it shivers: a special move, no blow lands (Growl's
-- notes and Screech's waves, in green).
S.STRUGGLE_BUG = function(b)
  b:gfx("NOISE", "PSYCHIC")
  b:bg("SHAKE_SCREEN_X", 40, 1, 0)
  for i = 1, 3 do
    b:sound("Supersonic", 0)
    b:obj("SOUND_GREEN", 64, 76, 0)
    b:obj("SOUND_GREEN", 64, 88, 1)
    b:obj("SOUND_GREEN", 64, 100, 2)
    b:wait(i == 3 and 8 or 6)
  end
  b:clear()
  b:sound("Supersonic", 2, 4)
  for i = 1, 8 do
    b:obj("WAVE_GREEN", 64, 88, 2)
    if i % 3 == 0 then b:sound("Supersonic", 1) end
    b:wait(4)
  end
  b:wait(32)
  b:clear()
  return b:ret()
end

-- Signal Beam: a beam of lights, red and blue in turn, streams to the foe
-- while the screen flickers, and bursts on it (Mirror Coat's shooting
-- sparkles in red and blue, Psybeam's flicker, hits).
S.SIGNAL_BEAM = function(b)
  b:gfx("SPEED", "HIT")
  b:bg("CYCLE_OBPALS_GRAY_AND_YELLOW", 0, 2, 0)
  b:bg("CYCLE_BGPALS_INVERTED", 0, 6, 0)
  b:sound("Psybeam", 0)
  b:wait(12)
  for i = 1, 8 do
    if i % 2 == 1 then b:sound("HyperBeam", 2, 4) end
    b:obj(i % 2 == 1 and "SHOOTING_SPARKLE_RED" or "SHOOTING_SPARKLE_BLUE", 64, 92, 4)
    b:wait(4)
  end
  b:wait(16)
  b:incbg("CYCLE_BGPALS_INVERTED")
  for _, at in ipairs({ { 136, 56 }, { 144, 44 }, { 128, 64 } }) do
    b:sound("Psybeam", 1)
    b:obj("HIT_YFIX", at[1], at[2])
    b:wait(5)
  end
  b:bg("SHAKE_SCREEN_X", 16, 2, 0)
  b:wait(24)
  b:clear()
  return b:ret()
end

-- Snarl: the user lets out a cry and dark sound waves roll out of it, and
-- the foe shivers under them, small hits on it (Growl's cry and notes and
-- Screech's waves, in dark brown).
S.SNARL = function(b)
  b:gfx("NOISE", "PSYCHIC", "HIT")
  b:row({ "cry", 0 })
  b:bg("SHAKE_SCREEN_X", 48, 2, 0)
  for _ = 1, 3 do
    b:obj("SOUND_BROWN", 64, 76, 0)
    b:obj("SOUND_BROWN", 64, 88, 1)
    b:obj("SOUND_BROWN", 64, 100, 2)
    b:obj("WAVE_BROWN", 64, 88, 2)
    b:wait(12)
  end
  for _, at in ipairs({ { 128, 48 }, { 144, 60 }, { 136, 40 } }) do
    b:sound("Bite", 1)
    b:obj("HIT_SMALL_YFIX", at[1], at[2])
    b:wait(8)
  end
  b:wait(16)
  b:clear()
  return b:ret()
end

-- Mirror Shot: the user gathers a gleam, a glint flies to the foe and
-- bursts in a blinding flash (Light Screen's sparkles, Mirror Coat's
-- shooting sparkle, Flash's rays on a dark screen, Moonlight's glimmers).
S.MIRROR_SHOT = function(b)
  b:gfx("SPEED", "SHINE")
  b:bg("CYCLE_OBPALS_GRAY_AND_YELLOW", 0, 4, 0)
  for i, param in ipairs({ 0, 48, 12, 36, 24 }) do
    if i > 1 then b:sound("Charge", 0) end
    b:obj("SHINY", 48, 96, param)
    b:wait(5)
  end
  b:wait(12)
  b:clear()
  b:wait(1)
  b:sound("Shine", 2, 4)
  b:obj("SHOOTING_SPARKLE", 64, 92, 4)
  b:wait(20)
  b:clear()
  b:sound("Flash", 1)
  b:bgp(27)
  b:bg("FLASH_INVERTED", 0, 8, 32)
  for param = 0, 56, 8 do
    b:obj("FLASH", 136, 56, param)
    b:wait(3)
  end
  b:sound("Metronome", 1)
  b:obj("GLIMMER", 124, 44)
  b:wait(4)
  b:obj("GLIMMER", 148, 60)
  b:wait(24)
  b:bgp(228)
  b:clear()
  return b:ret()
end

-- Psycho Cut: the screen darkens and psychic light gathers round the user,
-- blades of it fly at the foe and two long cuts cross on it (Shine's
-- sparkles, Razor Wind's blades and Slash's cuts, in blue).
S.PSYCHO_CUT = function(b)
  b:gfx("SPEED")
  b:bg("CYCLE_OBPALS_GRAY_AND_YELLOW", 0, 6, 0)
  b:bgp(27)
  b:sound("Psybeam", 0)
  for _, param in ipairs({ 0, 16, 32, 48 }) do
    b:obj("SHINY", 44, 88, param)
    b:obj("SHINY", 44, 88, param + 8)
    b:wait(6)
  end
  b:wait(8)
  b:clear()
  b:gfx("CUT", "WHIP")
  b:wait(1)
  b:bg("SHAKE_SCREEN_X", 16, 2, 0)
  b:sound("RazorWind", 1)
  for _, at in ipairs({ { 144, 40 }, { 136, 48 }, { 128, 56 } }) do
    b:obj("RAZOR_WIND1_BLUE", at[1], at[2])
    b:obj("RAZOR_WIND2_BLUE", at[1] + 8, at[2] + 8)
    b:wait(4)
  end
  b:sound("Cut", 1)
  b:obj("CUT_LONG_DOWN_LEFT_BLUE", 152, 40)
  b:wait(6)
  b:sound("Cut", 1)
  b:obj("CUT_LONG_DOWN_RIGHT_BLUE", 120, 40)
  b:wait(32)
  b:bgp(228)
  b:clear()
  return b:ret()
end

-- Vacuum Wave: the user spins the air into a swirl, the swirl darts at the
-- foe and lands as a punch of air (Rapid Spin's whirl, Agility's streaks,
-- a punch).
S.VACUUM_WAVE = function(b)
  b:gfx("WIND")
  b:sound("RazorWind", 0)
  b:obj("RAPID_SPIN", 44, 96)
  b:wait(22)
  b:clear()
  b:obj("AGILITY", 8, 24, 16)
  b:obj("AGILITY", 8, 48, 2)
  b:obj("AGILITY", 8, 80, 4)
  b:sound("Menu", 0)
  b:wait(4)
  b:obj("AGILITY", 8, 56, 12)
  b:obj("AGILITY", 8, 104, 14)
  b:wait(10)
  b:clear()
  b:gfx("HIT")
  b:bg("SHAKE_SCREEN_X", 16, 2, 0)
  b:sound("MegaPunch", 1)
  b:obj("PUNCH", 136, 56)
  b:wait(6)
  b:obj("HIT_YFIX", 136, 56)
  b:wait(24)
  b:clear()
  return b:ret()
end

-- Triple Axel: the user spins on the spot with ice glittering round it,
-- then three kicks land on the foe, each one harder: a hit and a crystal of
-- ice, two, and a last big hit with three, the screen shaking and flashing
-- (Rapid Spin's whirl, Ice Punch's crystals, Triple Kick's kicks).
S.TRIPLE_AXEL = function(b)
  b:gfx("WIND", "HIT", "ICE")
  b:sound("Menu", 0)
  for i, at in ipairs({ { 40, 84 }, { 60, 100 }, { 32, 104 }, { 64, 82 }, { 48, 112 } }) do
    b:obj("RAPID_SPIN", 44, 112)
    b:obj("ICE", at[1], at[2])
    if i % 2 == 1 then b:sound("Shine", 0) end
    b:wait(4)
  end
  b:wait(12)
  b:clear()
  -- The kick and the hits draw in the darkest shade; one lighter they are
  -- the grey palette's mid tone (Gleaming's own trick).
  b:obp0(0x94)
  local kicks = { { 128, 64, "HIT_YFIX" }, { 144, 48, "HIT_YFIX" }, { 136, 56, "HIT_BIG_YFIX" } }
  local ice = { { 8, -8 }, { -8, 8 }, { 8, 8 } }
  for k, kick in ipairs(kicks) do
    b:obj("KICK", kick[1], kick[2])
    b:sound(k == 3 and "MegaKick" or "DoubleKick", 1)
    b:wait(6)
    if k == 3 then
      b:bg("SHAKE_SCREEN_X", 32, 2, 0)
      b:bg("FLASH_INVERTED", 0, 4, 2)
    end
    b:obj(kick[3], kick[1], kick[2])
    for n = 1, k do b:obj("ICE", kick[1] + ice[n][1], kick[2] + ice[n][2]) end
    b:sound("Shine", 1)
    b:wait(k == 3 and 32 or 12)
    b:clear()
  end
  b:obp0(0xe4)
  return b:ret()
end

-- Phantom Force, on Fly's two turns (param 1 on the first turn, 0 on the
-- second, 2 when the second is cut short): first the user fades into the
-- dark and is gone in a puff of shadow; then it strikes out of nowhere,
-- two cuts crossing on the foe in the dark, and comes back (Curse's fade,
-- Smokescreen's smoke, Slash's cuts in blue).
S.PHANTOM_FORCE = function(b)
  b:ifParam(1, "PHANTOM_FORCE_VANISH")
  b:ifParam(2, "PHANTOM_FORCE_BACK")
  b:gfx("CUT", "HIT")
  b:bgp(27)
  b:wait(8)
  b:bg("SHAKE_SCREEN_X", 32, 2, 0)
  b:sound("Cut", 1)
  b:obj("CUT_LONG_DOWN_LEFT_BLUE", 152, 40)
  b:wait(6)
  b:sound("Cut", 1)
  b:obj("CUT_LONG_DOWN_RIGHT_BLUE", 120, 40)
  b:wait(8)
  b:sound("CometPunch", 1)
  b:bg("FLASH_INVERTED", 0, 4, 2)
  b:obj("HIT_BIG_YFIX", 136, 52)
  b:wait(24)
  b:bgp(228)
  b:clear()
  b:bg("SHOW_MON", 0, 1, 0)
  b:wait(16)
  return b:ret()
end
SUBS.PHANTOM_FORCE_VANISH = function(b)
  b:gfx("HAZE")
  local copy = b:battlerCopy(false)
  b:bg("FADE_MON_TO_BLACK_REPEATING", 0, 1, 64)
  b:sound("Curse", 0)
  b:wait(24)
  b:incbg("FADE_MON_TO_BLACK_REPEATING")
  b:wait(1)
  b:bg("HIDE_MON", 0, 1, 0)
  b:incobj(copy)
  b:obj("SMOKE", 44, 100)
  b:obj("SMOKE", 52, 92)
  b:wait(40)
  b:clear()
  return b:ret()
end
SUBS.PHANTOM_FORCE_BACK = function(b)
  b:bg("SHOW_MON", 0, 1, 0)
  return b:wait(32):ret()
end

-- The elemental fangs: the fangs close on the foe twice, in the element's
-- colour, and the element bursts on it: flames rising at its feet
-- (Flamethrower's), crystals of ice (Ice Punch's) or a ring of sparks
-- (Thunderbolt's).
local function fang(colour, element)
  return function(b)
    local sheet = element == "FIRE" and "FIRE" or element == "ICE" and "ICE" or "LIGHTNING"
    b:gfx("CUT", "HIT", sheet)
    b:bg("SHAKE_SCREEN_X", 32, 2, 0)
    b:obj("BITE_" .. colour, 136, 56, 168)
    b:obj("BITE_" .. colour, 136, 56, 40)
    b:wait(8)
    b:sound("Bite", 1)
    b:obj("HIT_BIG_YFIX", 144, 48, 24)
    b:wait(16)
    b:sound("Bite", 1)
    b:obj("HIT_BIG_YFIX", 128, 64, 24)
    b:wait(8)
    b:clear()
    if element == "FIRE" then
      b:sound("Ember", 1)
      for _, x in ipairs({ 120, 136, 152, 128, 144 }) do
        b:obj("EMBER", x, 68, 48)
        b:wait(2)
      end
    elseif element == "ICE" then
      b:sound("Shine", 1)
      for _, at in ipairs({ { 128, 56 }, { 144, 48 }, { 136, 64 } }) do
        b:obj("ICE", at[1] - 8, at[2] - 8)
        b:obj("ICE", at[1] + 8, at[2] + 8)
        b:wait(4)
      end
      b:bg("FLASH_INVERTED", 0, 4, 2)
    else
      b:sound("Thundershock", 1)
      b:bg("CYCLE_OBPALS_GRAY_AND_YELLOW", 0, 2, 0)
      b:bg("FLASH_INVERTED", 0, 4, 2)
      b:obj("SPARKS_CIRCLE_BIG", 136, 56)
    end
    b:wait(32)
    b:clear()
    return b:ret()
  end
end
S.FIRE_FANG = fang("RED", "FIRE")
S.ICE_FANG = fang("BLUE", "ICE")
S.THUNDER_FANG = fang("YELLOW", "THUNDER")

-- Draco Meteor: the user glows, a bolt of power shoots up off the screen,
-- the sky darkens and meteors rain down on the foe from the upper left,
-- each one bursting in a hit as the screen shakes (Outrage's glow, Sky
-- Attack's focus flames rising, Rock Slide's rocks in red falling at Rain
-- Dance's slant).
S.DRACO_METEOR = function(b)
  b:gfx("SPEED", "ROCKS", "HIT")
  local copy = b:battlerCopy(false)
  b:bg("CYCLE_MON_LIGHT_DARK_REPEATING", 0, 1, 32)
  b:sound("Outrage", 0)
  b:wait(24)
  b:incbg("CYCLE_MON_LIGHT_DARK_REPEATING")
  b:showBattler(false, copy)
  b:clear()
  b:sound("Shine", 0)
  b:obj("FOCUS_BLUE", 48, 88, 6)
  b:obj("FOCUS_BLUE", 40, 96, 6)
  b:obj("FOCUS_BLUE", 56, 96, 6)
  b:wait(16)
  b:clear()
  b:bgp(144)
  b:bg("SHAKE_SCREEN_Y", 96, 1, 0)
  -- Two volleys; a meteor lands 20 frames after it is thrown, 40 pixels
  -- right of and 80 below where it starts.
  for _, volley in ipairs({
      { { "METEOR_BIG", 136, 56 }, { "METEOR_SMALL", 120, 64 }, { "METEOR_BIG", 152, 48 } },
      { { "METEOR_SMALL", 128, 60 }, { "METEOR_BIG", 144, 52 } } }) do
    for _, m in ipairs(volley) do
      b:obj(m[1], m[2] - 40, (m[3] - 80) % 256)
      b:wait(2)
    end
    b:sound("Strength", 1)
    b:wait(20 - 2 * #volley)
    b:clear()
    b:sound("EggBomb", 1)
    for _, m in ipairs(volley) do b:obj("HIT_BIG_YFIX", m[2], m[3] + 4) end
    b:wait(6)
  end
  b:bg("FLASH_INVERTED", 0, 6, 3)
  b:wait(32)
  b:bgp(228)
  b:clear()
  return b:ret()
end

-- Foul Play: the screen goes dark and stays so while the user lunges, and
-- the blow lands in a burst of dark pulses round the foe (Tackle's blow,
-- Shine's sparkles in the dark).
S.FOUL_PLAY = function(b)
  b:gfx("SPEED", "HIT")
  b:bgp(27)
  b:bg("CYCLE_OBPALS_GRAY_AND_YELLOW", 0, 2, 0)
  b:sound("Curse", 0)
  b:wait(20)
  b:lunge(function(h) h:wait(4) end)
  b:sound("MegaPunch", 1)
  b:bg("SHAKE_SCREEN_X", 32, 2, 0)
  b:obj("HIT_BIG_YFIX", 136, 56)
  for i = 0, 7 do b:obj("SHINY", 136, 56, i * 8) end
  b:sound("Bite", 1)
  b:wait(40)
  b:bgp(228)
  b:clear()
  return b:ret()
end

-- Spirit Break: the user glows, rushes in and lands one heavy blow: a big
-- hit with hearts and sparkles bursting out of it, the screen shaking and
-- flashing (Outrage's glow, Mach Punch's speed lines, Charm's hearts,
-- Moonlight's glimmers in red).
S.SPIRIT_BREAK = function(b)
  b:gfx("SPEED", "HIT", "OBJECTS")
  local copy = b:battlerCopy(false)
  b:bg("CYCLE_MON_LIGHT_DARK_REPEATING", 0, 1, 32)
  b:sound("SweetKiss", 0)
  b:wait(24)
  b:incbg("CYCLE_MON_LIGHT_DARK_REPEATING")
  b:wait(1)
  b:bg("HIDE_MON", 0, 1, 0)
  b:incobj(copy)
  b:sound("Menu", 0)
  for i, param in ipairs({ 2, 1, 0, 128, 129, 130 }) do b:obj("SPEED_LINE", 16 + i * 8, 88, param) end
  b:wait(12)
  b:clear()
  b:bg("SHAKE_SCREEN_Y", 32, 3, 0)
  b:bg("FLASH_INVERTED", 0, 4, 3)
  b:sound("MegaPunch", 1)
  b:obj("HIT_BIG_YFIX", 136, 56)
  for _, at in ipairs({ { 120, 48 }, { 152, 52 }, { 136, 40 } }) do b:obj("HEART", at[1], at[2]) end
  b:sound("SweetKiss2", 1)
  b:wait(32)
  b:clear()
  b:bg("SHOW_MON", 0, 1, 0)
  b:wait(8)
  return b:ret()
end

-- Pixie Slap: sparkles twinkle round the user, then two quick slaps on the
-- foe with a little twinkle on each (Moonlight's glimmers, Doubleslap's
-- palm).
S.PIXIE_SLAP = function(b)
  b:gfx("HIT", "SHINE")
  b:sound("SweetKiss", 0)
  for _, at in ipairs({ { 36, 84 }, { 60, 92 }, { 44, 104 } }) do
    b:obj("GLIMMER_RED", at[1], at[2])
    b:wait(6)
  end
  b:wait(12)
  b:clear()
  for _, at in ipairs({ { 144, 48 }, { 128, 60 } }) do
    b:sound("Doubleslap", 1)
    b:obj("PALM", at[1], at[2])
    b:wait(6)
    b:obj("HIT_YFIX", at[1], at[2])
    b:obj("GLIMMER_RED", at[1] - 8, at[2] - 12)
    b:wait(10)
    b:clear()
  end
  b:wait(16)
  return b:ret()
end
-- The moves this wave gives an own animation, in the order they are shown.
Anims.ORDER = {
  "WAVE_CRASH", "LIQUIDATION", "LAVA_PLUME", "MUD_SHOT", "POISON_FANG", "DISCHARGE",
  "LEAF_BLADE", "SHADOW_SNEAK", "DUAL_CHOP", "STRUGGLE_BUG", "SIGNAL_BEAM", "SNARL",
  "MIRROR_SHOT", "PSYCHO_CUT", "VACUUM_WAVE", "TRIPLE_AXEL", "PHANTOM_FORCE",
  "FIRE_FANG", "ICE_FANG", "THUNDER_FANG", "DRACO_METEOR", "FOUL_PLAY",
  "SPIRIT_BREAK", "PIXIE_SLAP",
}

---------------------------------------------------------------------------
-- Building and installing
---------------------------------------------------------------------------

-- The named rows of one script (or branch).
function Anims.build(id)
  local fn = S[id] or SUBS[id]
  if not fn then return nil end
  local b = new()
  fn(b)
  return b.rows
end

-- Every script and branch a move needs, by its own name: the move's and
-- the branches it names, recursively.
function Anims.scriptsOf(id)
  local out, order = {}, {}
  local function visit(name)
    if out[name] then return end
    local rows = Anims.build(name)
    if not rows then return end
    out[name] = rows
    order[#order + 1] = name
    for _, row in ipairs(rows) do
      for _, arg in ipairs(row) do
        if type(arg) == "string" and arg:sub(1, 4) == "sub:" then visit(arg:sub(5)) end
      end
    end
  end
  visit(id)
  return out, order
end

local function indexOf(list, value)
  for i, v in ipairs(list or {}) do
    if v == value then return i - 1 end
  end
  return nil
end

-- One name to what the data calls it; nil when the data has no such thing.
-- `anims` the game's gen2BattleAnims, `sfxOrder` its audio.sfxOrder.
function Anims.resolve(arg, anims, sfxOrder)
  local kind, name = arg:match("^(%a+):(.+)$")
  if kind == "obj" then
    if Anims.TINTS[name] then
      local key = Anims.OBJECT_PREFIX .. name
      return anims.objects and (anims.objects[key] or anims.objects["BATTLE_ANIM_OBJ_" .. Anims.TINTS[name][1]])
        and key or nil
    end
    local key = "BATTLE_ANIM_OBJ_" .. name
    return anims.objects and anims.objects[key] and key or nil
  elseif kind == "gfx" then
    local key = "BATTLE_ANIM_GFX_" .. name
    return anims.gfx and anims.gfx[key] and key or nil
  elseif kind == "bg" then
    return "BATTLE_BG_EFFECT_" .. name
  elseif kind == "sfx" then
    return indexOf(sfxOrder, "Sfx_" .. name)
  elseif kind == "sub" then
    return Anims.SCRIPT_PREFIX .. name
  end
  return nil
end

-- A move's scripts with every name resolved, keyed as they go in the data;
-- nil and the first missing name when the data lacks one.
function Anims.compile(id, anims, sfxOrder)
  local scripts, order = Anims.scriptsOf(id)
  if not scripts[id] then return nil, "no script for " .. tostring(id) end
  local out = {}
  for _, name in ipairs(order) do
    local rows = {}
    for i, row in ipairs(scripts[name]) do
      local r = {}
      for j, arg in ipairs(row) do
        if j > 1 and type(arg) == "string" then
          local v = Anims.resolve(arg, anims, sfxOrder)
          if v == nil then return nil, arg end
          r[j] = v
        else
          r[j] = arg
        end
      end
      rows[i] = r
    end
    out[Anims.SCRIPT_PREFIX .. name] = rows
  end
  return out
end

-- The copies: Crystal's object with another of its palettes (and, for a
-- few, another of its movements).
function Anims.tints(anims)
  local out = {}
  for name, tint in pairs(Anims.TINTS) do
    local base = anims.objects and anims.objects["BATTLE_ANIM_OBJ_" .. tint[1]]
    if base then
      local copy = {}
      for k, v in pairs(base) do copy[k] = v end
      copy.palette = "PAL_BATTLE_OB_" .. tint[2]
      if tint[3] then copy.func = "BATTLE_ANIM_FUNC_" .. tint[3] end
      out[Anims.OBJECT_PREFIX .. name] = copy
    end
  end
  return out
end

-- Writes the copies, the scripts and the moves' pointers into the game's
-- data (data.gen2BattleAnims; the battle screen reads it when a battle
-- starts).  Returns the moves that got their own animation and, for the
-- others, the name the data lacked.  Running it again changes nothing.
function Anims.install(data)
  local anims = data and data.gen2BattleAnims
  local sfxOrder = data and data.audio and data.audio.sfxOrder
  if type(anims) ~= "table" or type(anims.scripts) ~= "table" or type(anims.moves) ~= "table" then
    return {}, { all = "no battle animations in the data" }
  end
  anims.objects = anims.objects or {}
  for key, record in pairs(Anims.tints(anims)) do anims.objects[key] = record end
  local done, missing = {}, {}
  for _, id in ipairs(Anims.ORDER) do
    local scripts, lacking = Anims.compile(id, anims, sfxOrder)
    if scripts then
      for key, rows in pairs(scripts) do anims.scripts[key] = rows end
      anims.moves[id] = Anims.SCRIPT_PREFIX .. id
      done[#done + 1] = id
    else
      missing[id] = lacking
    end
  end
  return done, missing
end

local PREFIX = ((...) or "src.Anims"):match("^(.-)[^%.]+$")
-- The later waves (PRs 15 and 16), each in a file of its own.
function Anims.addWave(wave)
  for name, tint in pairs(wave.TINTS or {}) do Anims.TINTS[name] = tint end
  for id, fn in pairs(wave.SCRIPTS or {}) do S[id] = fn end
  for id, fn in pairs(wave.SUBS or {}) do SUBS[id] = fn end
  for _, id in ipairs(wave.ORDER or {}) do Anims.ORDER[#Anims.ORDER + 1] = id end
end
Anims.newBuilder = new
Anims.addWave(require(PREFIX .. "anims.Wave2"))
Anims.addWave(require(PREFIX .. "anims.Wave3"))

return Anims
