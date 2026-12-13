-- Gleaming Rivals' tab in the debug menu (gleaming_debug, a development
-- tool; docs/dev/rivals-plan.md, pull request 6).  Only used when that mod
-- is installed: main.lua asks `mod.find("gleaming_debug")` when the game is
-- ready.  Nothing here runs in a game without it.
--
-- On the Mods page, in the Rivals tab:
--
--   Kris             KRIS or CHRIS (the protagonist you did not choose)
--   Number           held or not yet
--   Lab              waiting, in the lab or done
--   Next meeting     the meeting due now and its map, or none
--   Meetings         the seven meetings on the way, each due, done, later
--                    or missed: A goes onto its first cell and starts it,
--                    whatever the story says (the present is given too)
--   Teams            Kris's eight teams: A fights one as a test battle
--                    (nothing is marked)
--   Meetings again   every meeting can happen again
local Debug = {}

Debug.ID = "gleaming_rivals"
Debug.TITLE = "Rivals"

function Debug.labText(st)
  st = st or {}
  if st.done then return "done" end
  if st.met then return "in the lab" end
  return "waiting"
end

-- "due", "done", "later" (its moment has not come) or "missed".
function Debug.meetingText(n, holds, done, due)
  if done(n) then return "done" end
  if due(n) then return "due" end
  if not holds(n) then return "later" end
  return "missed"
end

-- `d` = main.lua's readers and actions: who(), hasNumber(), labState(),
-- holds(n), done(n), due(n), start(n), member(n), again(), Meetings.
function Debug.register(api, d)
  local Meetings = d.Meetings
  return api.addPage({
    id = Debug.ID,
    title = Debug.TITLE,
    rows = function()
      return {
        { label = "Kris", dim = true, value = function() return d.who() end },
        { label = "Number", value = function() return d.hasNumber() and "held" or "not yet" end },
        { label = "Lab", value = function() return Debug.labText(d.labState()) end },
        { label = "Next meeting", value = function()
          for _, n in ipairs(Meetings.ORDER) do
            if d.due(n) then return ("%d %s"):format(n, Meetings.LIST[n].map) end
          end
          return "none"
        end },
        { label = "Meetings", action = function()
          api.list({ title = "Meetings", rows = function()
            local rows = {}
            for _, n in ipairs(Meetings.ORDER) do
              rows[#rows + 1] = { label = ("%d %s"):format(n, Meetings.LIST[n].map), n = n,
                value = Debug.meetingText(n, d.holds, d.done, d.due) }
            end
            return rows
          end, onPick = function(row, c)
            c.touch()
            local ok, why = d.start(row.n, c)
            if not ok then c.say(tostring(why)) end
          end })
        end },
        { label = "Teams", action = function()
          api.list({ title = "Teams", rows = function()
            local rows = {}
            for n = 1, 8 do
              rows[#rows + 1] = { label = n == 1 and "1 ELMS_LAB" or ("%d %s"):format(n, Meetings.LIST[n].map),
                n = n }
            end
            return rows
          end, onPick = function(row, c)
            local m = d.member(row.n)
            if not (m and m.member) then return c.say("No team") end
            local ok, why = api.battle({ trainer = { class = m.class, member = m.member } })
            if not ok then c.say(tostring(why)) end
          end })
        end },
        { label = "Meetings again", action = function(c)
          c.touch()
          d.again()
          c.say("Every meeting can happen again")
        end },
      }
    end,
  })
end

return Debug
