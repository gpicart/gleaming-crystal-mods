-- Gleaming Rematch's tab in the debug menu (gleaming_debug, a development
-- tool; docs/dev/events-plan.md, gleaming_rematch PR 3).  Only used when
-- that mod is installed: main.lua asks `mod.find("gleaming_debug")` when the
-- game is ready and hands its exports here.  Nothing here runs in a game
-- without it.
--
-- The rows sit on the Mods page, in the Rematch tab, under the mod's two
-- options (the debug menu lists those itself):
--
--   Gym rematches  "Open", "Off" (the row) or "After Red"
--   Red beaten     the mod's own record of Red's defeat; A flips it
--   Teams          "Normal" or "Hard" (Gleaming Difficulty above NORMAL)
--   Today          the day number and where it comes from (Clock or PC)
--   Leaders        a list of the sixteen, each "Ready", "Done today" or
--                  "Never": A fights that leader's second team as a test
--                  battle (nothing is marked)
--   Reset today    every leader ready again today
local Agenda = require((...):gsub("Debug$", "Agenda"))

local Debug = {}

Debug.ID = "gleaming_rematch"
Debug.TITLE = "Rematch"

-- "Open", "Off" or "After Red".
function Debug.stateText(on, red)
  if not on then return "Off" end
  return red and "Open" or "After Red"
end

-- "Ready", "Done today" or "Never" (with "Ready" also for a leader beaten
-- before, on another day).
function Debug.leaderText(class, days, ever, today)
  if (days or {})[class] == today then return "Done today" end
  if (ever or {})[class] then return "Ready" end
  return "Never"
end

-- `deps` = { leadersOn(), redBeaten(), setRedBeaten(v), today(), clock(),
-- list, members(), days(), ever(), resetDays() }.
function Debug.register(api, deps)
  api.addPage({ id = Debug.ID, title = Debug.TITLE, rows = {
    { label = "Gym rematches",
      value = function() return Debug.stateText(deps.leadersOn(), deps.redBeaten()) end },
    { label = "Red beaten", value = function() return deps.redBeaten() and "Yes" or "No" end,
      action = function(c)
        c.touch()
        deps.setRedBeaten(not deps.redBeaten())
        c.say(deps.redBeaten() and "Red beaten: leaders open" or "Red not beaten")
      end },
    { label = "Teams", value = function() return deps.hard and deps.hard() and "Hard" or "Normal" end },
    { label = "Today",
      value = function() return ("%d  %s"):format(deps.today(), deps.clock() and "Clock" or "PC") end },
    { label = "Leaders", value = function()
        local n = 0
        for _, row in ipairs(deps.list) do
          if deps.days()[row[1]] ~= deps.today() then n = n + 1 end
        end
        return n .. " ready"
      end,
      action = function()
        api.list({ title = "Leaders", rows = function()
          local rows = {}
          for _, row in ipairs(deps.list) do
            local class = row[1]
            rows[#rows + 1] = { label = Agenda.name(class), class = class,
              value = Debug.leaderText(class, deps.days(), deps.ever(), deps.today()) }
          end
          return rows
        end, onPick = function(row, c)
          local member = deps.members()[row.class]
          if not member then return c.say("No second team") end
          local ok, why = api.battle({ trainer = { class = row.class, member = member } })
          if not ok then c.say(tostring(why)) end
        end })
      end },
    { label = "Reset today", action = function(c)
        c.touch()
        deps.resetDays()
        c.say("Every leader ready again")
      end },
  } })
end

return Debug
