-- CRITICAL CATCH: the later games' critical capture, added to Crystal's
-- single roll (docs/dev/helpers-plan.md, section 3).
--
-- Before Crystal's roll, a critical capture is rolled: the final catch rate
-- (Crystal's own, 0..255) times a factor that grows with the species caught,
-- over six, against a byte.  Gen 5's steps are counted on a Pokedex of 649;
-- Crystal has 251, so the steps sit at the same share of it:
--
--   Gen 5 caught   >30   >150   >300   >450   >600
--   Crystal         12     58    116    174    232
--   factor         x0.5   x1    x1.5   x2     x2.5
--
-- A critical capture always catches.  It shows: four little stars fly out of
-- the ball when it shuts, the ball shakes once, and "A critical capture!"
-- comes before "Gotcha!".  CATCH RATE's number counts it.
--
-- The rule wraps Catching.vanillaAttempt, which Crystal's battle runs with
-- or without a catch.rate hook (another mod that answers the hook outright
-- gets no critical capture, as it asked).  The screen side wraps
-- BattleState:pushCaught (the line), BattleState:pokeballWobble (one shake)
-- and BattleAnimView:drawObjects (the stars).
local CriticalCatch = {}

CriticalCatch.TEXT = "A critical capture!"

-- Caught species -> factor, highest step first.
CriticalCatch.STEPS = {
  { 232, 2.5 }, { 174, 2 }, { 116, 1.5 }, { 58, 1 }, { 12, 0.5 },
}

function CriticalCatch.factor(caught)
  caught = tonumber(caught) or 0
  for _, step in ipairs(CriticalCatch.STEPS) do
    if caught >= step[1] then return step[2] end
  end
  return 0
end

-- Species marked caught in the save's Pokedex.
function CriticalCatch.caughtCount(save)
  local caught = save and save.pokedex and save.pokedex.caught
  local n = 0
  for _, yes in pairs(caught or {}) do
    if yes then n = n + 1 end
  end
  return n
end

-- The byte a roll has to come in under: floor(min(255, rate) * factor / 6).
function CriticalCatch.threshold(rate, factor)
  rate = math.max(0, math.min(255, tonumber(rate) or 0))
  return math.floor(rate * (factor or 0) / 6)
end

-- The engine's own random (0..n-1) when the battle has one.
local function rand(random, n)
  if random then return random(n) end
  if love and love.math and love.math.random then return love.math.random(n) - 1 end
  return math.random(n) - 1
end

function CriticalCatch.roll(random, threshold)
  if not threshold or threshold <= 0 then return false end
  return rand(random, 256) < threshold
end

-- A preview in percent with the critical capture in it: a critical one, or
-- else Crystal's roll.
function CriticalCatch.chance(base, threshold)
  if type(base) ~= "number" or not threshold or threshold <= 0 then return base end
  if base >= 100 then return base end
  local c = threshold / 256
  return (c + (1 - c) * base / 100) * 100
end

-- The debug menu's "Next ball critical": the next ball that rolls (CRITICAL
-- CATCH on, not a sure catch) is a critical capture, whatever the Pokedex.
CriticalCatch.forceNext = nil

-- Battles whose last ball was a critical capture (weak: a battle that ends
-- takes its mark with it).  battle -> { shake = n, starsAt = time, x, y }.
local critical = setmetatable({}, { __mode = "k" })
CriticalCatch.marks = critical

function CriticalCatch.isCritical(battle)
  return battle ~= nil and critical[battle] ~= nil
end

-- The four stars: a 5x5 sparkle, dark rim and yellow heart, in GB pixels.
CriticalCatch.STAR = {
  "..#..",
  ".#Y#.",
  "#YYY#",
  ".#Y#.",
  "..#..",
}
CriticalCatch.STAR_COLORS = {
  ["#"] = { 0.13, 0.13, 0.19 },
  Y = { 1, 0.85, 0.19 },
}
-- How long the stars fly, in seconds, and how far, in GB pixels.
CriticalCatch.STAR_TIME = 0.45
CriticalCatch.STAR_REACH = 20

local function now()
  if love and love.timer and love.timer.getTime then return love.timer.getTime() end
  return os.clock()
end

-- Where each star is `t` seconds after the ball shut, or nil once they are
-- gone: four diagonals out of (x, y).
function CriticalCatch.starPositions(x, y, t)
  if t < 0 or t > CriticalCatch.STAR_TIME then return nil end
  local d = 3 + CriticalCatch.STAR_REACH * (t / CriticalCatch.STAR_TIME)
  local out = {}
  for _, dir in ipairs({ { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }) do
    out[#out + 1] = { math.floor(x + dir[1] * d + 0.5), math.floor(y + dir[2] * d + 0.5) }
  end
  return out
end

local function drawStar(cx, cy)
  local G = love.graphics
  for j, row in ipairs(CriticalCatch.STAR) do
    for i = 1, #row do
      local c = CriticalCatch.STAR_COLORS[row:sub(i, i)]
      if c then
        G.setColor(c[1], c[2], c[3], 1)
        G.rectangle("fill", cx - 2 + i - 1, cy - 2 + j - 1, 1, 1)
      end
    end
  end
end

-- The thrown ball's struct, once it has shut (the jumptable past .three:
-- the mon is in and the ball falls closed).
local BALL_FUNC = "BATTLE_ANIM_FUNC_POKEBALL"
local SHUT_JT = 4
local OAM_X_BIAS, OAM_Y_BIAS = 8, 16

function CriticalCatch.shutBall(runner)
  local objects = runner and runner.objects
  for _, st in ipairs((objects and objects.structs) or {}) do
    if st.index ~= 0 and st.func == BALL_FUNC and (st.jt or 0) >= SHUT_JT then return st end
  end
  return nil
end

-- The middle of the ball as drawn: the struct's place and its bounce, less
-- the OAM bias (8, 16); the ball's sprites hang 4 above to 12 below it.
local function signed(v) v = v or 0 return v >= 128 and v - 256 or v end
function CriticalCatch.ballCenter(st)
  return st.x + signed(st.xOffset) - OAM_X_BIAS, st.y + signed(st.yOffset) - OAM_Y_BIAS + 4
end

function CriticalCatch.drawStars(runner, battle)
  local mark = battle and critical[battle]
  if not mark or mark.starsDone then return end
  local st = CriticalCatch.shutBall(runner)
  if st then mark.x, mark.y = CriticalCatch.ballCenter(st) end
  if not mark.starsAt then
    if not st then return end
    mark.starsAt = now()
  end
  local stars = CriticalCatch.starPositions(mark.x, mark.y, now() - mark.starsAt)
  if not stars then
    mark.starsDone = true
    return
  end
  local G = love.graphics
  local pr, pg, pb, pa = G.getColor()
  local shader = G.getShader and G.getShader() or nil
  if G.setShader then G.setShader() end
  for _, p in ipairs(stars) do drawStar(p[1], p[2]) end
  if G.setShader then G.setShader(shader) end
  G.setColor(pr, pg, pb, pa)
end

-- `on()` answers whether CRITICAL CATCH is on; `saveOf(opts)` the save whose
-- Pokedex counts.
function CriticalCatch.install(Patch, on, saveOf)
  local Catching = require("src.battle.gen2.Catching")
  local BattleState = require("src.ui.gen2.BattleState")
  local BattleAnimView = require("src.ui.gen2.BattleAnimView")
  local TAG = "gleaming_comforts.critical"

  local function thresholdFor(opts)
    if not on() then return 0 end
    local factor = CriticalCatch.factor(CriticalCatch.caughtCount(saveOf(opts)))
    if factor <= 0 then return 0 end
    local rate, guaranteed = Catching.rate(opts)
    if guaranteed or rate >= 255 then return 0 end
    return CriticalCatch.threshold(rate, factor)
  end

  Patch.wrap(Catching, "vanillaAttempt", TAG, function(original, opts, ...)
    local battle = opts and opts.battle
    if battle then critical[battle] = nil end
    local threshold = opts and thresholdFor(opts) or 0
    local forced = CriticalCatch.forceNext and opts and on() and not select(2, Catching.rate(opts))
    if forced then CriticalCatch.forceNext = nil end
    if forced or (threshold > 0 and CriticalCatch.roll(opts.random, threshold)) then
      if battle then critical[battle] = { shake = 0 } end
      return true, (Catching.rate(opts))
    end
    return original(opts, ...)
  end)

  Patch.wrap(Catching, "chance", TAG, function(original, opts, ...)
    local base = original(opts, ...)
    if base == nil or not opts then return base end
    return CriticalCatch.chance(base, thresholdFor(opts))
  end)

  -- "A critical capture!" before Text_BallCaught.
  Patch.wrap(BattleState, "pushCaught", TAG, function(original, self, ...)
    if CriticalCatch.isCritical(self.battle) then
      self:push({ kind = "message", text = CriticalCatch.TEXT })
    end
    return original(self, ...)
  end)

  -- One shake, then the click: the first call wobbles, the second clicks.
  Patch.wrap(BattleState, "pokeballWobble", TAG, function(original, self, ...)
    local mark = self.battle and critical[self.battle]
    if not mark then return original(self, ...) end
    mark.shake = mark.shake + 1
    if self.ballThrow then self.ballThrow.wobble = mark.shake end
    return mark.shake >= 2 and 1 or 0
  end)

  Patch.wrap(BattleAnimView, "drawObjects", TAG, function(original, self, runner, battle, ...)
    local r = { original(self, runner, battle, ...) }
    if battle and critical[battle] then pcall(CriticalCatch.drawStars, runner, battle) end
    return unpack(r)
  end)
end

return CriticalCatch
