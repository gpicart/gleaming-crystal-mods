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
--
-- Cap and Laser (docs/dev/cap-laser-plan.md, pull request 9):
--
--   Cap & Laser      the battle each waits for now (or "done")
--   Rival battles    their eleven story battles, each won, due, owed (a
--                    catch-up waits), missed or later: A warps beside its
--                    first cell (the story decides whether it starts)
--   Rival teams      Cap's six and Laser's five teams: A fights one as a
--                    test battle (nothing is marked)
--   Scenes           the five scenes together, each seen, now or later: A
--                    warps to its first cell
--   Scenes again     every scene can be seen again
--   Ending           the ending's stage (none, climbing, beaten, invited,
--                    won)
--   Ending: day on   the ending's calendar a day further on
--   Summit rematch   after a win: the weekly rematch waits now
--   To the summit    to MT.SILVER's top, below them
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

-- A story battle's state: "won", "due" (active), "owed" (a catch-up
-- waits for it), "missed" (its moment passed, never fought) or "later".
-- `st` = { won, active, owed, pending, later }.
function Debug.battleText(st)
  if st.won then return "won" end
  if st.owed then return "owed" end
  if st.active then return "due" end
  if st.pending and not st.later then return "missed" end
  return "later"
end

-- A scene's state: "seen", "now" or "later".
function Debug.sceneText(seen, active)
  if seen then return "seen" end
  return active and "now" or "later"
end

-- The rows for Cap and Laser.  `c` = d.capLaser: battles() -> { { key,
-- n, map, state } }, next() -> text, member(key, n) -> { class, member },
-- go(key, n), scenes() -> { { key, map, state } }, goScene(key),
-- scenesAgain(), stage(), dayOn(), rematchNow(), toSummit().
function Debug.capLaserRows(api, c)
  return {
    { label = "Cap & Laser", value = function() return c.next() end },
    { label = "Rival battles", action = function()
      api.list({ title = "Rival battles", rows = function()
        local rows = {}
        for _, b in ipairs(c.battles()) do
          rows[#rows + 1] = { label = ("%s %d %s"):format(b.key == "cap" and "Cap" or "Laser", b.n, b.map),
            key = b.key, n = b.n, value = b.state }
        end
        return rows
      end, onPick = function(row, ctx)
        ctx.touch()
        local ok, why = c.go(row.key, row.n)
        if not ok then ctx.say(tostring(why)) end
      end })
    end },
    { label = "Rival teams", action = function()
      api.list({ title = "Rival teams", rows = function()
        local rows = {}
        for _, b in ipairs(c.battles()) do
          rows[#rows + 1] = { label = ("%s %d"):format(b.key == "cap" and "Cap" or "Laser", b.n), key = b.key, n = b.n }
        end
        return rows
      end, onPick = function(row, ctx)
        local m = c.member(row.key, row.n)
        if not (m and m.member) then return ctx.say("No team") end
        local ok, why = api.battle({ trainer = { class = m.class, member = m.member } })
        if not ok then ctx.say(tostring(why)) end
      end })
    end },
    { label = "Scenes", action = function()
      api.list({ title = "Scenes", rows = function()
        local rows = {}
        for _, sc in ipairs(c.scenes()) do
          rows[#rows + 1] = { label = ("%s %s"):format(sc.key, sc.map), key = sc.key, value = sc.state }
        end
        return rows
      end, onPick = function(row, ctx)
        ctx.touch()
        local ok, why = c.goScene(row.key)
        if not ok then ctx.say(tostring(why)) end
      end })
    end },
    { label = "Scenes again", action = function(ctx)
      ctx.touch()
      c.scenesAgain()
      ctx.say("Every scene can be seen again")
    end },
    { label = "Ending", value = function() return c.stage() end },
    { label = "Ending: day on", action = function(ctx)
      ctx.touch()
      c.dayOn()
      ctx.say("A day on: " .. tostring(c.stage()))
    end },
    { label = "Summit rematch", action = function(ctx)
      ctx.touch()
      if c.rematchNow() then ctx.say("They wait at the summit") else ctx.say("Not won yet") end
    end },
    { label = "To the summit", action = function(ctx)
      ctx.touch()
      c.toSummit()
    end },
  }
end

-- `d` = main.lua's readers and actions: who(), hasNumber(), labState(),
-- holds(n), done(n), due(n), start(n), member(n), again(), Meetings, and
-- capLaser (Debug.capLaserRows) or nil.
function Debug.register(api, d)
  local Meetings = d.Meetings
  return api.addPage({
    id = Debug.ID,
    title = Debug.TITLE,
    rows = function()
      local rows = {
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
      if d.capLaser then
        for _, row in ipairs(Debug.capLaserRows(api, d.capLaser)) do rows[#rows + 1] = row end
      end
      return rows
    end,
  })
end

return Debug
