-- Gleaming House's tab in the debug menu (gleaming_debug, a development
-- tool; docs/dev/house-plan.md, pull request 12).  Only used when that mod
-- is installed: main.lua asks for its exports when the game is ready.
-- Nothing here runs in a game without it.
--
-- On the Mods page, in the House tab:
--
--   House          owned or for sale; A toggles
--   To the house   A goes into the room
--   Upgrades       how many are bought; A lists them, A on one toggles it
--   Pen            the visitors in the pen; A sends one more now
--   Visitor        today's; A picks who comes today (or NOBODY)
--   Day-Care       the two left at home; A walks 1,000 steps for them
local Debug = {}

Debug.ID = "gleaming_house"
Debug.TITLE = "House"
Debug.STEPS = 1000

-- `d` = main.lua's readers and setters:
--   Upgrades, owned(), setOwned(yes), store(), has(key), mark(key, yes)
--   warpRoom()                 into the room, by the door
--   penCount(), arrival()      the pen's visitors; one more now (or nil)
--   visitor(), pool(), setVisitor(key), nameOf(key)
--   dayCare() -> { names, egg }, steps(n)
function Debug.register(api, d)
  local U = d.Upgrades

  local function upgradeRows()
    local rows = {}
    for _, key in ipairs(U.ORDER) do
      rows[#rows + 1] = { label = U.LIST[key].label, key = key,
        value = function() return d.has(key) and "bought" or "-" end }
    end
    return rows
  end

  local function visitorRows()
    local rows = { { label = "NOBODY", key = false } }
    for _, key in ipairs(d.pool() or {}) do rows[#rows + 1] = { label = d.nameOf(key), key = key } end
    return rows
  end

  return api.addPage({
    id = Debug.ID,
    title = Debug.TITLE,
    rows = function()
      return {
        { label = "House", value = function() return d.owned() and "owned" or "for sale" end, action = function(ctx)
          ctx.touch()
          d.setOwned(not d.owned())
          ctx.say(d.owned() and "The house is yours" or "For sale again")
        end },
        { label = "To the house", action = function(ctx)
          if not d.owned() then return ctx.say("Own the house first") end
          ctx.touch()
          d.warpRoom()
        end },
        { label = "Upgrades", value = function()
          local n = 0
          for _, key in ipairs(U.ORDER) do if d.has(key) then n = n + 1 end end
          return ("%d/%d"):format(n, #U.ORDER)
        end, action = function()
          api.list({ title = "Upgrades", hint = "A Toggle   B Back", rows = upgradeRows, onPick = function(row, c)
            c.touch()
            local now = not d.has(row.key)
            d.mark(row.key, now)
            c.say(row.label .. (now and " bought" or " taken back"))
          end })
        end },
        { label = "Pen", value = function() return ("%d visitors"):format(d.penCount()) end, action = function(ctx)
          ctx.touch()
          local v = d.arrival()
          ctx.say(v and (d.monName(v.species) .. " arrived" .. (v.shiny and " (shiny)" or "")) or "Nobody came")
        end },
        { label = "Visitor", value = function()
          local v = d.visitor()
          if not (v and v.key) then return "nobody" end
          return d.nameOf(v.key) .. (v.done and " (done)" or "")
        end, action = function()
          api.list({ title = "Today's visitor", rows = visitorRows, onPick = function(row, c)
            c.touch()
            d.setVisitor(row.key)
            c.say(row.key and (row.label .. " comes today") or "Nobody comes today")
          end })
        end },
        { label = "Day-Care", value = function()
          local dc = d.dayCare()
          local text = #dc.names == 0 and "empty" or table.concat(dc.names, ", ")
          return dc.egg and (text .. " + EGG") or text
        end, action = function(ctx)
          ctx.touch()
          d.steps(Debug.STEPS)
          ctx.say(Debug.STEPS .. " steps walked")
        end },
      }
    end,
  })
end

return Debug
