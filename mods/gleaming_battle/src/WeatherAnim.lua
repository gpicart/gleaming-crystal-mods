-- The weather's animation on its lines (gpicart, 2026-12-15), as the later
-- games play the rain, the sun, the sand or the hail every turn.
--
--   * When the weather's end-of-turn line is read ("Rain continues to
--     fall."), the animation of the move that makes that weather plays:
--     RAIN_DANCE, SUNNY_DAY, SANDSTORM, and HAIL with Gleaming Moveset.
--     Gleaming Daily's MIST has no end-of-turn line: Crystal's MIST plays
--     only when it starts.
--   * The same when a weather starts without a move: the map's weather
--     at a battle's start (gleaming_daily), an ability's (Drizzle).  A
--     weather move already played its own animation, so its line gets none.
--   * Cut to about a second (Weather.FRAMES), not the move's whole length
--     (1.6 to 2.8 s): it comes every turn.  The player's card stays up.
--   * The sand's own hit (Crystal's ANIM_IN_SANDSTORM on each Pokemon it
--     hurts) is left out: the line's animation already showed the storm.
--   * BATTLE SCENE OFF plays none, as for any move.
--
-- Everything happens on the battle screen (BattleState) as its queue
-- advances, after every mod has written the turn's events: the battle
-- itself is not touched.
local WeatherAnim = {}

WeatherAnim.FRAMES = 60
WeatherAnim.MOVES = { rain = "RAIN_DANCE", sun = "SUNNY_DAY", sandstorm = "SANDSTORM", hail = "HAIL", mist = "MIST" }
-- The end-of-turn lines: Crystal's three, and Gleaming Moveset's hail.
WeatherAnim.HAIL_LINE = "GleamingHailContinuesText"
WeatherAnim.SAND_HIT = "ANIM_IN_SANDSTORM"

-- The weather whose end-of-turn line `text` is, or nil.  `lines` maps a
-- line to its weather (WeatherAnim.lines).
function WeatherAnim.lineWeather(lines, text)
  if type(text) ~= "string" or type(lines) ~= "table" then return nil end
  return lines[text]
end

-- The end-of-turn lines of `battle`'s game: { [text] = weather }.
function WeatherAnim.lines(battle)
  local out = {}
  local okE, Effects = pcall(require, "src.battle.gen2.Effects")
  local data = type(battle) == "table" and battle.data
  if okE and type(Effects) == "table" and type(Effects.weatherText) == "function" and data then
    for _, w in ipairs({ "rain", "sun", "sandstorm" }) do
      local ok, text = pcall(Effects.weatherText, data, "turn", w)
      if ok and type(text) == "string" then out[text] = w end
    end
  end
  if type(battle) == "table" and type(battle.romText) == "function" then
    local ok, text = pcall(battle.romText, battle, WeatherAnim.HAIL_LINE)
    if ok and type(text) == "string" and text ~= "" then out[text] = "hail" end
  end
  return out
end

-- The move whose animation goes with `event`, or nil.  `last` is the
-- event shown before it, `lines` as above.
function WeatherAnim.moveFor(event, last, lines)
  if type(event) ~= "table" or event.moveAnim then return nil end
  if event.kind == "message" then
    local w = WeatherAnim.lineWeather(lines, event.text)
    return w and WeatherAnim.MOVES[w] or nil
  end
  if event.kind == "weather" and event.weather then
    -- A weather move's line follows the move, which played its animation.
    if type(last) == "table" and last.kind == "move" then return nil end
    return WeatherAnim.MOVES[event.weather]
  end
  return nil
end

-- Whether `event` is the sand's hit on a Pokemon.
function WeatherAnim.sandHit(event)
  return type(event) == "table" and event.kind == "damage" and event.anim == WeatherAnim.SAND_HIT
end

-- The screen `state` before it shows its next event: tags the event.
-- Answers the move it tagged, or nil.
function WeatherAnim.before(state, on)
  if not on() then return nil end
  local queue = rawget(state, "queue")
  local event = type(queue) == "table" and queue[1] or nil
  if not event then return nil end
  local last = rawget(state, "gleamingWeatherLast")
  state.gleamingWeatherLast = event
  if WeatherAnim.sandHit(event) then
    event.anim = false
    return nil
  end
  local lines = rawget(state, "gleamingWeatherLines")
  if not lines then
    lines = WeatherAnim.lines(state.battle)
    state.gleamingWeatherLines = lines
  end
  local move = WeatherAnim.moveFor(event, last, lines)
  if move then
    event.moveAnim = move
    WeatherAnim.tagged = (WeatherAnim.tagged or 0) + 1
  end
  return move
end

-- After the event: the animation it started keeps the player's card up
-- and is counted down to its cut.
function WeatherAnim.after(state, move)
  local anim = move and rawget(state, "anim")
  if not (anim and anim.animId == move) then return end
  anim.clearsHud = false
  anim.gleamingWeatherLeft = WeatherAnim.FRAMES
  WeatherAnim.played = (WeatherAnim.played or 0) + 1
end

-- A frame of the animation: true when the cut came and it was stopped.
function WeatherAnim.step(state)
  local anim = rawget(state, "anim")
  local left = anim and anim.gleamingWeatherLeft
  if not left then return false end
  if left <= 0 then
    state.anim = nil
    WeatherAnim.cut = (WeatherAnim.cut or 0) + 1
    return true
  end
  anim.gleamingWeatherLeft = left - 1
  return false
end

function WeatherAnim.install(Patch, on, log)
  local okB, BattleState = pcall(require, "src.ui.gen2.BattleState")
  if not (okB and type(BattleState) == "table" and type(BattleState.advanceQueue) == "function"
      and type(BattleState.stepAnim) == "function") then
    return false
  end
  local failed = false
  Patch.wrap(BattleState, "advanceQueue", "gleaming_battle.weatherAnim", function(original, self, ...)
    local move
    if not failed then
      local ok, res = pcall(WeatherAnim.before, self, on)
      if ok then move = res else failed = true log("weather animation off: %s", tostring(res)) end
    end
    local r = original(self, ...)
    if move then pcall(WeatherAnim.after, self, move) end
    return r
  end)
  Patch.wrap(BattleState, "stepAnim", "gleaming_battle.weatherAnim", function(original, self, ...)
    if WeatherAnim.step(self) then return end
    return original(self, ...)
  end)
  return true
end

return WeatherAnim
