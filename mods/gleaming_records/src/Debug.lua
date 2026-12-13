-- Gleaming Records' tab in the debug menu (gleaming_debug, a development
-- tool; docs/dev/events-plan.md, gleaming_records PR 5).  Only used when
-- that mod is installed: main.lua asks `mod.find("gleaming_debug")` when the
-- game is ready and hands its exports here.  Nothing here runs in a game
-- without it.
--
-- The rows sit on the Mods page, in the Records tab:
--
--   Counters     a list of the own counters with the next tier ("25 / 50");
--                A sets one (a number page): the prize then pays on the
--                map as in a game
--   Prizes paid  the tiers paid, of all; A pays none again (every tier due
--                anew)
--   Red beaten   the mod's own record of Red's defeat; A flips it
--   Marks        how many of the marks are done; A lists them
--   Completion   the COMPLETION share; A lists its rows
local Debug = {}

Debug.ID = "gleaming_records"
Debug.TITLE = "Records"

-- "25 / 50" (the count and the next tier), or the count alone once every
-- tier is paid or the counter has none.
function Debug.counterText(count, at)
  if at then return ("%d / %d"):format(count or 0, at) end
  return tostring(count or 0)
end

-- `deps` = { counters() -> { { key, label, count, at } }, setCounter(key, n),
-- paid() -> n, all, resetPaid(), red(), setRed(v), marks() -> rows,
-- completion() -> { rows, total } }.
function Debug.register(api, deps)
  api.addPage({ id = Debug.ID, title = Debug.TITLE, rows = {
    { label = "Counters", value = function() return #deps.counters() .. " counters" end,
      action = function()
        api.list({ title = "Counters", rows = function()
          local rows = {}
          for _, c in ipairs(deps.counters()) do
            local value = Debug.counterText(c.count, c.at)
            rows[#rows + 1] = { label = c.label, key = c.key, count = c.count, value = value }
          end
          return rows
        end, onPick = function(row)
          api.number({ title = row.label, label = row.label, min = 0, max = 100000, value = row.count,
            onSet = function(v, c)
              c.touch()
              deps.setCounter(row.key, v)
              c.say(row.label .. ": " .. v)
            end })
        end })
      end },
    { label = "Prizes paid", value = function() return ("%d / %d"):format(deps.paid(), deps.all) end,
      action = function(c)
        c.touch()
        deps.resetPaid()
        c.say("Every tier reached pays again")
      end },
    { label = "Red beaten", value = function() return deps.red() and "Yes" or "No" end,
      action = function(c)
        c.touch()
        deps.setRed(not deps.red())
        c.say(deps.red() and "Red beaten" or "Red not beaten")
      end },
    { label = "Marks", value = function()
        local done, rows = 0, deps.marks()
        for _, m in ipairs(rows) do if m.done then done = done + 1 end end
        return ("%d / %d"):format(done, #rows)
      end,
      action = function()
        api.list({ title = "Marks", rows = function()
          local rows = {}
          for _, m in ipairs(deps.marks()) do
            rows[#rows + 1] = { label = m.label, value = m.done and "Done" or "-" }
          end
          return rows
        end })
      end },
    { label = "Completion", value = function() return deps.completion().total .. "%" end,
      action = function()
        api.list({ title = "Completion", rows = function()
          local rows = {}
          for _, r in ipairs(deps.completion().rows) do
            rows[#rows + 1] = { label = r.label, value = ("%d / %d"):format(r.have, r.all) }
          end
          return rows
        end })
      end },
  } })
end

return Debug
