-- The day's MIST in battle (docs/dev/weather-plan.md PR 2): a weather of
-- its own, battle.weather "mist", that works as the move Mist on both
-- sides for as long as it lasts: no Pokemon's stats can be lowered by the
-- other side (Growl, Screech, Intimidate...), while a Pokemon's own drops
-- (Overheat, Close Combat) still happen, Crystal's CheckMist.
--
--   * Battle:volatile marks every Pokemon `mist = "weather"` while it is
--     misty and takes the mark off after, so every check the engine and
--     the other mods make on Mist (the stat moves, changeStageAgainstMist,
--     Gleaming Abilities' Intimidate, Gleaming AI) sees it, a switch-in
--     too.  A Pokemon that used the move Mist keeps its own (true).
--   * Battle:tickWeather leaves the engine's three weathers alone: MIST
--     counts its turns with no line each turn (255 from the daily weather)
--     and says when it lifts.  A weather move replaces it, as any weather.
local Mist = {}

Mist.WEATHER = "mist"
Mist.MARK = "weather"
Mist.TEXT = {
  start = "A thick MIST\ncovers the field!",
  stop = "The MIST\nlifted.",
}

-- The mark on one Pokemon's volatile state, for `weather`.
function Mist.mark(state, weather)
  if type(state) ~= "table" then return state end
  if weather == Mist.WEATHER then
    if not state.mist then state.mist = Mist.MARK end
  elseif state.mist == Mist.MARK then
    state.mist = nil
  end
  return state
end

-- The end of a turn in MIST, in place of Battle:tickWeather.
function Mist.tick(battle)
  battle.weatherTurns = (battle.weatherTurns or 1) - 1
  if battle.weatherTurns > 0 then return end
  battle.weather = nil
  for _, mon in ipairs({ battle.player, battle.enemy }) do
    if type(mon) == "table" then Mist.mark(mon.volatile, nil) end
  end
  battle:emit({ kind = "weather", weather = nil, text = Mist.TEXT.stop })
end

function Mist.install(Patch, Battle)
  Patch.wrap(Battle, "volatile", "gleaming_daily.mist", function(original, self, mon)
    return Mist.mark(original(self, mon), self.weather)
  end)
  Patch.wrap(Battle, "tickWeather", "gleaming_daily.mist", function(original, self, ...)
    if self.weather ~= Mist.WEATHER then return original(self, ...) end
    return Mist.tick(self)
  end)
end

return Mist
