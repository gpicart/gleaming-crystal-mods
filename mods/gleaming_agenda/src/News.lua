-- The news station (docs/dev/events-plan.md, gleaming_agenda PR 7): one
-- more row on the Pokegear's radio, 17.5 GLEAMING NEWS (knob 68, between
-- Places and People and Let's All Sing), a talk station like Gleaming
-- Crystal's: Oak's talk's song and, in the card's box, the registry's news
-- one row at a time, the bottom row moving up as Crystal's shows do.
--
--   News.rows(lines, weekday, period)
--                         the rows of one round: the station's call, the
--                         day, then each line cut to the box's 18 columns
--                         (a line already broken keeps its breaks)
--   News.new(fetch)       a show for the gear: { stationName, music, top,
--                         bottom, cur, step }; `fetch()` answers the rows
--                         of the next round
--   News.install(Patch, Pokegear, deps)
--                         the station in the dial, the show when tuned
local base = tostring(...):gsub("News$", "")
local Calls = require(base .. "Calls")

local News = {}

News.TAG = "gleaming_agenda.news"
News.ROW = { knob = 68, frequency = "17.5", station = "GLEAMING_NEWS", name = "GLEAMING NEWS" }
News.SONG = "Music_ProfOaksPokemonTalk"
-- Frames between two rows.
News.FRAMES = 110
News.WEEKDAYS = { [0] = "Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday" }
News.PERIODS = { morn = "morning", day = "afternoon", nite = "night" }
News.NOTHING = { "Nothing new today.", "Have a good day!" }

local function split(text, out)
  for row in (Calls.wrap(text) .. "\n"):gmatch("(.-)[\n\v\f]") do
    if row ~= "" then out[#out + 1] = row end
  end
end

function News.rows(lines, weekday, period)
  local out = { "GLEAMING NEWS!" }
  local day = News.WEEKDAYS[weekday or -1]
  if day then out[#out + 1] = day .. " " .. (News.PERIODS[period] or "afternoon") .. "." end
  local any = false
  for _, l in ipairs(lines or {}) do
    if type(l) == "string" and l ~= "" then
      split(l, out)
      any = true
    end
  end
  if not any then
    for _, r in ipairs(News.NOTHING) do out[#out + 1] = r end
  end
  return out
end

function News.new(fetch)
  local show = { stationName = News.ROW.name, music = News.SONG, cur = News.ROW.station, top = "", bottom = "" }
  local rows, at, wait = nil, 0, 0
  function show.step()
    if wait > 0 then
      wait = wait - 1
      return
    end
    if not rows or at >= #rows then
      rows = fetch() or {}
      at = 0
    end
    at = at + 1
    show.top, show.bottom = show.bottom, rows[at] or ""
    -- A round starts on a clean box.
    if at == 1 then show.top = "" end
    wait = News.FRAMES
  end
  show.step()
  return show
end

-- `deps` = { on(), lines(), context(), quiet() (another mod's station
-- stops: Gleaming Pokegear's extra ones) }.
function News.install(Patch, Pokegear, deps)
  local function mine(gear)
    local row = gear:currentStation()
    return row and row.station == News.ROW.station
  end
  Patch.wrap(Pokegear, "stations", News.TAG, function(stations, self, ...)
    local out = stations(self, ...)
    if not deps.on() or type(out) ~= "table" then return out end
    out[#out + 1] = { knob = News.ROW.knob, frequency = News.ROW.frequency, station = News.ROW.station,
      name = News.ROW.name }
    table.sort(out, function(a, b) return a.knob < b.knob end)
    return out
  end)
  Patch.wrap(Pokegear, "tuneRadio", News.TAG, function(tuneRadio, self, ...)
    if not (deps.on() and mine(self)) then return tuneRadio(self, ...) end
    if deps.quiet then pcall(deps.quiet) end
    if self.game then
      self.game.radioTuningKnob = self.tuningKnob
      self.game.radioTuningSave = self.save
    end
    if type(self.save) == "table" then self.save.radioTuningKnob = self.tuningKnob end
    self.radioTuned = true
    self.radioShow = News.ROW.station
    self.radio = News.new(function()
      local c = deps.context() or {}
      return News.rows(deps.lines(), c.weekday, c.period)
    end)
    self.radioOn = true
    self:playRadioMusic()
  end)
  return true
end

return News
