-- Gleaming Celebi's tab in the debug menu (gleaming_debug, a development
-- tool; docs/dev/celebi-plan.md, pull request 5).  Only used when that mod
-- is installed: main.lua asks `mod.find("gleaming_debug")` when the game is
-- ready and hands its exports here.  Nothing here runs in a game without it.
--
-- The rows sit on the Mods page, in the Celebi tab, under the mod's option
-- (the debug menu lists it itself):
--
--   Event now        the stage (src/Progress.lua)
--   Jump to          a list of the stages: A sets the save as the event
--                    stands there (the flags, the GS Ball, Celebi)
--   Trip             the trip's outcome kept by the mod: A turns it
--                    none -> lost -> won -> none
--   Go to            a list of the event's places: A warps there
--   Ring a call      Kris's two calls now (with Gleaming Agenda and
--                    Gleaming Rivals)
--
-- The later pull requests add their own rows with `Debug.add(row)` before
-- the page is built (the page is one: addPage with the same id replaces it).
local Progress = require((...):gsub("Debug$", "Progress"))

local Debug = {}

Debug.ID = "gleaming_celebi"
Debug.TITLE = "Celebi"

-- The stages a jump can set, in order, with what the debug menu says.
-- Before the Hall of Fame is not one: a jump enters the Hall of Fame and
-- never takes it back.
Debug.JUMPS = { "ball", "kurt", "shrine", "again", "done" }

-- The trip's next value on A.
function Debug.nextTrip(trip)
  if trip == nil then return "lost" end
  if trip == "lost" then return "won" end
  return nil
end

function Debug.tripText(trip)
  return trip == nil and "-" or trip
end

-- What a jump to `stage` sets, as plain data (main.lua applies it):
--   events   { name -> bool }   Crystal's event flags
--   engine   { name -> bool }   Crystal's engine flags
--   ball     the GS Ball in the bag (true) or not
--   hof      the Hall of Fame entered (always: a jump never unsets it)
--   celebi   a Celebi caught at the shrine (the Pokedex, Crystal's record
--            and one in the party)
--   trip     the trip's outcome (nil, "lost", "won")
function Debug.jump(stage)
  local P = Progress
  local plan = {
    events = { [P.EVENT_GOT_BALL] = false, [P.EVENT_CAN_GIVE_TO_KURT] = false,
      [P.EVENT_GAVE_TO_KURT] = false, [P.EVENT_FOREST_RESTLESS] = false },
    engine = { [P.ENGINE_RESTLESS] = false },
    ball = false, hof = true, celebi = false, trip = nil,
  }
  if stage == "ball" then return plan end
  plan.events[P.EVENT_GOT_BALL] = true
  if stage == "kurt" then
    plan.events[P.EVENT_CAN_GIVE_TO_KURT] = true
    plan.ball = true
    return plan
  end
  plan.events[P.EVENT_GAVE_TO_KURT] = true
  if stage == "shrine" then
    -- As Kurt leaves it outside his house: the ball back, the forest
    -- restless (the shrine checks EVENT_FOREST_IS_RESTLESS).
    plan.events[P.EVENT_FOREST_RESTLESS] = true
    plan.engine[P.ENGINE_RESTLESS] = true
    plan.ball = true
    return plan
  end
  plan.celebi = true
  if stage == "done" then plan.trip = "won" end
  return plan
end

Debug.extra = {}
-- A row of a later pull request, put after the own rows.
function Debug.add(row)
  if type(row) ~= "table" or type(row.label) ~= "string" then return false end
  for i, r in ipairs(Debug.extra) do
    if r.label == row.label then
      Debug.extra[i] = row
      return true
    end
  end
  Debug.extra[#Debug.extra + 1] = row
  return true
end

-- `deps` = { stage(), trip(), setTrip(value), apply(plan) (true or nil and
-- why), places ({ { label, go = function() -> true or nil, why } }),
-- ring(id) (true or nil and why), calls ({ { label, id } }) }.
function Debug.rows(api, deps)
  local rows = {
    { label = "Event now", value = function() return Progress.TEXT[deps.stage()] or "?" end },
    { label = "Jump to", value = function() return Progress.TEXT[deps.stage()] or "?" end,
      action = function()
        api.list({ title = "Jump to", rows = function()
          local out = {}
          for _, s in ipairs(Debug.JUMPS) do out[#out + 1] = { label = Progress.TEXT[s], stage = s } end
          return out
        end, onPick = function(row, c)
          c.touch()
          local ok, why = deps.apply(Debug.jump(row.stage))
          c.say(ok and ("Now: " .. row.label) or tostring(why))
        end })
      end },
    { label = "Trip", value = function() return Debug.tripText(deps.trip()) end,
      action = function(c)
        c.touch()
        deps.setTrip(Debug.nextTrip(deps.trip()))
        c.say("Trip: " .. Debug.tripText(deps.trip()))
      end },
    { label = "Go to", action = function()
        api.list({ title = "Go to", rows = function()
          local out = {}
          for _, p in ipairs(deps.places) do out[#out + 1] = { label = p.label, place = p } end
          return out
        end, onPick = function(row, c)
          local ok, why = row.place.go()
          if not ok then c.say(tostring(why)) end
        end })
      end },
    { label = "Ring a call", action = function()
        api.list({ title = "Ring a call", rows = function()
          local out = {}
          for _, call in ipairs(deps.calls) do out[#out + 1] = { label = call.label, id = call.id } end
          return out
        end, onPick = function(row, c)
          local ok, why = deps.ring(row.id)
          if not ok then c.say(tostring(why)) end
        end })
      end },
  }
  for _, r in ipairs(Debug.extra) do rows[#rows + 1] = r end
  return rows
end

function Debug.register(api, deps)
  api.addPage({ id = Debug.ID, title = Debug.TITLE, rows = function() return Debug.rows(api, deps) end })
end

return Debug
