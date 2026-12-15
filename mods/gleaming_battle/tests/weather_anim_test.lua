-- Gleaming Battle: the weather's animation on its lines (src/WeatherAnim.lua)
-- and the weather square on the flat screen (src/Flat.lua).  The real
-- game's run is the driver tests/drivers/weather.lua.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local WeatherAnim = require("mods.gleaming_battle.src.WeatherAnim")
local Flat = require("mods.gleaming_battle.src.Flat")
local Weather = require("mods.gleaming_battle.src.Weather")
local Cards = require("mods.gleaming_battle.src.Cards")

local lines = { ["Rain continues\nto fall."] = "rain", ["HAIL continues to\nfall."] = "hail" }
local function on() return true end

-- ------------------------------------------------------------ which line

do
  T.eq(WeatherAnim.moveFor({ kind = "message", text = "Rain continues\nto fall." }, nil, lines), "RAIN_DANCE",
    "the rain's line plays Rain Dance")
  T.eq(WeatherAnim.moveFor({ kind = "message", text = "HAIL continues to\nfall." }, nil, lines), "HAIL",
    "Gleaming Moveset's hail line plays Hail")
  T.eq(WeatherAnim.moveFor({ kind = "message", text = "Wild RATTATA fled!" }, nil, lines), nil,
    "any other line plays nothing")
  T.eq(WeatherAnim.moveFor({ kind = "weather", weather = "sun", text = "x" }, { kind = "send" }, lines), "SUNNY_DAY",
    "a weather starting without a move (the map's, an ability's) plays its animation")
  local move = { kind = "move", move = "SUNNY_DAY" }
  T.eq(WeatherAnim.moveFor({ kind = "weather", weather = "sun", text = "x" }, move, lines), nil,
    "a weather move already played its own")
  T.eq(WeatherAnim.moveFor({ kind = "weather", weather = nil, text = "The rain stopped." }, nil, lines), nil,
    "a weather ending plays nothing")
  T.eq(WeatherAnim.moveFor({ kind = "message", text = "Rain continues\nto fall.", moveAnim = "X" }, nil, lines), nil,
    "an event that already has an animation is left alone")
  T.eq(WeatherAnim.MOVES.sandstorm, "SANDSTORM", "the sand plays Sandstorm")
  T.eq(WeatherAnim.moveFor({ kind = "weather", weather = "mist", text = "x" }, { kind = "send" }, lines), "MIST",
    "Gleaming Daily's MIST starting plays Mist")
end

-- ------------------------------------------------------------ the screen

do
  local hit = { kind = "damage", side = "enemy", anim = "ANIM_IN_SANDSTORM" }
  local line = { kind = "message", text = "Rain continues\nto fall." }
  local state = { queue = { hit, line }, gleamingWeatherLines = lines, battle = {} }
  T.eq(WeatherAnim.before(state, on), nil, "the sand's hit is not a line")
  T.eq(hit.anim, false, "the sand's own hit animation is dropped")
  table.remove(state.queue, 1)
  T.eq(WeatherAnim.before(state, on), "RAIN_DANCE", "the line is tagged")
  T.eq(line.moveAnim, "RAIN_DANCE", "with the move whose animation the screen plays")

  local off = { kind = "message", text = "Rain continues\nto fall." }
  T.eq(WeatherAnim.before({ queue = { off }, gleamingWeatherLines = lines }, function() return false end), nil,
    "BATTLE HUD CRYSTAL: nothing")
  T.eq(off.moveAnim, nil, "and the event untouched")

  local anim = { animId = "RAIN_DANCE", clearsHud = true }
  local shown = { anim = anim }
  WeatherAnim.after(shown, "RAIN_DANCE")
  T.eq(anim.clearsHud, false, "the player's card stays up")
  T.eq(anim.gleamingWeatherLeft, WeatherAnim.FRAMES, "the cut is armed")
  local frames = 0
  while shown.anim and frames < 200 do
    if not WeatherAnim.step(shown) then frames = frames + 1 end
  end
  T.eq(frames, WeatherAnim.FRAMES, "it runs about a second, then stops")
  T.eq(shown.anim, nil, "the animation is gone")

  local other = { animId = "TACKLE" }
  local busy = { anim = other }
  WeatherAnim.after(busy, "RAIN_DANCE")
  T.eq(other.gleamingWeatherLeft, nil, "another animation (BATTLE SCENE OFF: none started) is not cut")
  T.eq(WeatherAnim.step(busy), false, "nor stopped")
end

-- ------------------------------------------------------------ the 2D square

do
  local x, y = Flat.weatherAt(0)
  local L = Flat.hudLayout(0)
  T.eq(x + Weather.CHIP + 2, L.enemy.x + Flat.W2D, "at the right end of the foe's card")
  local bottom = L.enemy.y + Cards.ENEMY_H
  T.check(y < bottom and y + Weather.CHIP > bottom, "tucked under its bottom edge")
  T.check(x + Weather.CHIP + 1 <= 96, "left of the foe's picture (x 96)")
  T.check(x >= 64, "right of the player's picture (up to x 64)")
  T.check(y + Weather.CHIP + 2 <= L.player.y, "over the player's card")
end

T.finish("gleaming_battle weather animation")
