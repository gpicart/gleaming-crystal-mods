-- Gleaming Agenda's tab in the debug menu (gleaming_debug, a development
-- tool; docs/dev/events-plan.md, gleaming_agenda PR 7).  Only used when
-- that mod is installed: main.lua asks `mod.find("gleaming_debug")` when
-- the game is ready.  Nothing here runs in a game without it.
--
-- On the Mods page, in the Agenda tab:
--
--   Today          the weekday, the time and the day's number
--   Rows           how many rows Today and You have
--   Guide          how many GUIDE entries
--   News           how many lines the news station reads
--   Caller         Kris's number held, or what is missing
--   Calls          every call of the registry, each told, due or later:
--                  A rings it now (told again), wherever you are
--   Calls again    every call can ring again
local Debug = {}

Debug.ID = "gleaming_agenda"
Debug.TITLE = "Agenda"

function Debug.callText(id, told, dueSet)
  if (told or {})[id] then return "told" end
  if (dueSet or {})[id] then return "due" end
  return "later"
end

-- `d` = main.lua's readers and actions: today(), rows(page), guide(),
-- news(), caller() ("held", "no number", "no Gleaming Rivals"), calls()
-- (the registry's call entries), told(), due() (the due ones' ids as a
-- set), ringNow(id), again().
function Debug.register(api, d)
  return api.addPage({
    id = Debug.ID,
    title = Debug.TITLE,
    rows = function()
      return {
        { label = "Today", dim = true, value = function() return d.today() end },
        { label = "Rows", value = function()
          return ("%d today, %d you"):format(#(d.rows("today") or {}), #(d.rows("you") or {}))
        end },
        { label = "Guide", value = function() return #(d.guide() or {}) .. " entries" end },
        { label = "News", value = function() return #(d.news() or {}) .. " lines" end },
        { label = "Caller", value = function() return d.caller() end },
        { label = "Calls", value = function() return #(d.calls() or {}) .. " in all" end,
          action = function()
            api.list({ title = "Calls", rows = function()
              local rows = {}
              local told, due = d.told(), d.due()
              for _, e in ipairs(d.calls() or {}) do
                rows[#rows + 1] = { label = e.id, id = e.id, value = Debug.callText(e.id, told, due) }
              end
              return rows
            end, onPick = function(row, c)
              c.touch()
              local ok, why = d.ringNow(row.id)
              if not ok then c.say(tostring(why)) end
            end })
          end },
        { label = "Calls again", action = function(c)
          c.touch()
          d.again()
          c.say("Every call can ring again")
        end },
      }
    end,
  })
end

return Debug
