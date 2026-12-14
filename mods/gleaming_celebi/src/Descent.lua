-- Celebi's descent at the Ilex Forest shrine, as Crystal draws it.
--
-- Crystal's `special CelebiShrineEvent` (pokecrystal engine/events/celebi.asm)
-- puts a 16x16 Celebi on the screen and moves it for 160 sprite updates, one
-- every 2 frames (320 frames), before the battle: it comes in from the right,
-- above the screen, and circles down in a spiral that narrows
-- (UpdateCelebiPosition, CelebiEvent_Cosine), until it hovers one tile to the
-- player's left.  Its 4 drawings follow each other every 3 updates
-- (GetCelebiSpriteTile), and it faces the side it flies towards.
-- gen1recomp v0.4.7 runs only the end of the special (the battle type).
--
-- This file is the movement alone, update by update, in Crystal's own 8-bit
-- arithmetic, so the path is the cart's.  Pure Lua: no love, no engine.
--
--   Descent.path()      -> list of 160 { x, y, face, frame }, screen pixels
--                          of the sprite's top-left corner in the 160x144
--                          Game Boy screen, face "left" or "right", frame 0..3
--   Descent.at(frame)   -> the entry for game frame 0..319
local Descent = {}

Descent.UPDATES = 160
Descent.FRAMES_PER_UPDATE = 2
Descent.FRAMES = Descent.UPDATES * Descent.FRAMES_PER_UPDATE
Descent.SIZE = 16

-- celebi.asm: depixel 0, 10, 7, 0; VAR4 $80; frozen from YCOORD 10 * 8 + 2.
local START_X, START_Y = 10 * 8, 7
local START_AMPLITUDE, MIN_AMPLITUDE, AMPLITUDE_STEP = 0x80, 0x3a, 3
local FREEZE_Y = 10 * 8 + 2
-- The OAM's own offsets (8, 16) and .OAMData_Celebi's tiles from (-1, -1):
-- the corner on screen is the coordinate less 16 and 24.
local OAM_DX, OAM_DY = 16, 24

local function byte(v) return v % 256 end

-- calc_sine_wave (pokecrystal macros/code.asm): d * sin(a * pi / 32), from a
-- table of 32 steps with amplitude $100, the high byte of the product, the
-- second half of the wave negated in 8 bits.
local SINE = {}
for i = 0, 31 do SINE[i] = math.floor(256 * math.sin(i * math.pi / 32) + 0.5) end
local function sineWave(a, d)
  a = a % 64
  local negative = a >= 32
  local h = math.floor(d * SINE[a % 32] / 256)
  if negative then h = byte(-h) end
  return byte(h)
end
Descent.sineWave = sineWave

-- CelebiEvent_Cosine: cos(x) = sin(x + pi / 2).
local function cosine(a, d) return sineWave(a + 16, d) end

-- GetCelebiSpriteTile: the 4 drawings, each held 3 updates.
local function drawing(update) return math.floor(update / 3) % 4 end

local cached
function Descent.path()
  if cached then return cached end
  local x, y, xoff = START_X, START_Y, 0
  local amplitude, phase = START_AMPLITUDE, 0
  local face
  local out = {}
  for u = 0, Descent.UPDATES - 1 do
    if y >= FREEZE_Y then
      face = "left"
    else
      local previous = xoff
      y = byte(y + 1)
      local d = amplitude
      if amplitude > MIN_AMPLITUDE then amplitude = amplitude - AMPLITUDE_STEP end
      xoff = cosine(phase, d)
      phase = byte(phase + 1)
      local sx = byte(x + xoff)
      if sx >= 11 * 8 + 4 or sx < 8 * 8 + 4 then
        -- Out of the middle: the far side of the circle rises, the near
        -- side sinks, as a ring seen from above.
        local movingLeft = previous >= xoff
        local up
        if movingLeft then up = sx >= 10 * 8 else up = sx < 10 * 8 end
        y = byte(up and y + 1 or y - 2)
      end
      -- .ReinitSpriteAnimFrame: right of centre, it faces right.
      face = (sx < 10 * 8 or sx >= byte(-(3 * 8 + 2))) and "left" or "right"
    end
    local sx = byte(x + xoff)
    -- Past the right edge the 8-bit coordinate wraps: still off screen.
    local px = sx - OAM_DX
    if sx >= 200 then px = sx - 256 - OAM_DX end
    out[#out + 1] = { x = px, y = y - OAM_DY, face = face, frame = drawing(u) }
  end
  cached = out
  return out
end

function Descent.at(frame)
  local path = Descent.path()
  local u = math.floor((tonumber(frame) or 0) / Descent.FRAMES_PER_UPDATE)
  u = math.max(0, math.min(#path - 1, u))
  return path[u + 1]
end

return Descent
