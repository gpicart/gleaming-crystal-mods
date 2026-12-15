-- Gleaming Rockets' tab in the debug menu (gleaming_debug, a development
-- tool; docs/dev/events-plan.md, gleaming_rockets PR 5).  Only used when
-- that mod is installed: main.lua asks `mod.find("gleaming_debug")` when the
-- game is ready and hands its exports here.  Nothing here runs in a game
-- without it.
--
-- The rows sit on the Mods page, in the Rockets tab, under the mod's
-- options (the debug menu lists those itself):
--
--   Heist now      the place and the days left ("Radio Tower 2d"), the
--                  place and "out" once driven out, "None yet"
--                  (the Radio Tower not free) or "Off"
--   Squad          the four slots: G beaten grunt, g standing, E/e the
--                  executive
--   Prize          the executive's prize this period
--   Move heist     a list of the places: A puts this period's heist there
--   Fresh squad    the four standing again (this period, same place)
--   Fight a member a list of the squad (the executive by name): A fights
--                  it as a test battle
--   Story teams    "Gleaming" or "Crystal" (ROCKET TEAMS)
--   Executives     "Names" or "Crystal" (EXECUTIVES)
local Debug = {}

Debug.ID = "gleaming_rockets"
Debug.TITLE = "Rockets"

-- The "Heist now" value.  `heist` is the mod's today().
function Debug.heistText(on, started, heist)
  if not on then return "Off" end
  if not heist then return started and "None" or "None yet" end
  if heist.done then return heist.place.name .. " out" end
  return ("%s %dd"):format(heist.place.name, heist.daysLeft)
end

-- "G g g e": the squad's slots, upper case once beaten.
function Debug.squadText(heist)
  if not (heist and heist.record) then return "-" end
  local out = {}
  for slot = 1, 4 do
    local letter = slot == 4 and "e" or "g"
    out[slot] = heist.record.beaten and heist.record.beaten[slot] and letter:upper() or letter
  end
  return table.concat(out, " ")
end

-- `deps` = { on(), started(), today(), places, force(placeId),
-- prize() ({ item, quantity } or nil), member(slot) ({ class, member } or
-- nil), gleamingTeams() }.
function Debug.register(api, deps)
  api.addPage({ id = Debug.ID, title = Debug.TITLE, rows = {
    { label = "Heist now", value = function() return Debug.heistText(deps.on(), deps.started(), deps.today()) end },
    { label = "Squad", value = function() return Debug.squadText(deps.today()) end },
    { label = "Prize", value = function()
        local p = deps.prize()
        if not p then return "-" end
        return (p[2] or 1) > 1 and (p[1] .. " x" .. p[2]) or p[1]
      end },
    { label = "Move heist", value = function()
        local heist = deps.today()
        return heist and heist.place.name or "-"
      end,
      action = function(c)
        if not deps.today() then return c.say("No heist now") end
        api.list({ title = "Move heist", rows = function()
          local rows = {}
          for _, place in ipairs(deps.places) do
            rows[#rows + 1] = { label = place.name, id = place.id, value = place.kanto and "Kanto" or "Johto" }
          end
          return rows
        end, onPick = function(row, c2)
          c2.touch()
          c2.say(deps.force(row.id) and ("Heist at " .. row.label) or "Could not move it")
        end })
      end },
    { label = "Fresh squad", action = function(c)
        local heist = deps.today()
        if not heist then return c.say("No heist now") end
        c.touch()
        c.say(deps.force(heist.place.id) and "All four standing again" or "Could not")
      end },
    { label = "Fight a member", action = function(c)
        if not deps.today() then return c.say("No heist now") end
        api.list({ title = "Fight a member", rows = function()
          local rows = {}
          for slot = 1, 4 do
            local person = slot == 4 and deps.person and deps.person()
            local exec = person and ("Executive " .. person:sub(1, 1) .. person:sub(2):lower()) or "Executive"
            rows[#rows + 1] = { label = slot == 4 and exec or ("Grunt " .. slot), slot = slot }
          end
          return rows
        end, onPick = function(row, c2)
          local m = deps.member(row.slot)
          if not m then return c2.say("No such member") end
          local ok, why = api.battle({ trainer = m })
          if not ok then c2.say(tostring(why)) end
        end })
      end },
    { label = "Story teams", value = function() return deps.gleamingTeams() and "Gleaming" or "Crystal" end },
    { label = "Executives", value = function() return deps.named and not deps.named() and "Crystal" or "Names" end },
  } })
end

return Debug
