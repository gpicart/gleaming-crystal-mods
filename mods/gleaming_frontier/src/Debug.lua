-- Gleaming Frontier's tab in the debug menu (gleaming_debug, a development
-- tool; docs/dev/frontier-plan.md, pull request 9).  Only used when that
-- mod is installed: main.lua asks `mod.find("gleaming_debug")` when the
-- game is ready.  Nothing here runs in a game without it.
--
-- On the Mods page, in the Frontier tab:
--
--   BP               the count; A sets it
--   To Trial Isle    A goes to the tower's lobby
--   Run floor        the run's floor; A jumps to another and to its hallway
--   Doors            the floor's doors; A makes all three one kind
--   ??? holds        what a ??? door holds (rolled, or the pick); A picks
--   Boss             the boss (rolled, or the pick); A picks one, and the
--                    run jumps to its floor
--   Tower records    best floor, wins; A clears them
--   Hall rank        A picks a type, then its rank
--   Hall streak      the streak and its record; A sets the streak
--   Arcade streak    the same for the Arcade
--   Cup rule         the weekly cup's rule; A picks one (or the calendar's)
--   Cup rival        Kris in the final: every other week, or forced in/out
--   Cup entry        this week's entry spent or free; A frees it
local Debug = {}

Debug.ID = "gleaming_frontier"
Debug.TITLE = "Frontier"

Debug.KINDS = { "trainer", "wild", "heal", "item", "mystery" }
Debug.MYSTERY = { "vendor", "hard", "strong", "trainee", "empty" }

-- `d` = main.lua's readers and setters (see main.lua's DEBUG part):
--   R, Bosses, Hall          the run's rules, the bosses, the Hall's rules
--   count(), setCount(n)     the BP
--   run()                    the run's state in the save (R.state)
--   hall(), arcade()         the Hall's and the Arcade's states, as kept
--   saveHall(s), saveArcade(s)
--   types()                  the Hall's types
--   hasKris()                Gleaming Rivals installed
--   rivalLooks()             Cap's and Laser's looks (Gleaming Rivals)
--   warp(map, x, y)          into a map of the mod's own
--   LOBBY, HALL, AT          the run's maps and cells
function Debug.register(api, d)
  local R = d.R
  local function upper(v) return tostring(v):upper() end

  local function needRun(ctx)
    if d.run().active then return true end
    ctx.say("Start a run first")
    return false
  end

  -- The run on floor `n`: its doors rolled again (a boss floor's boss).
  local function toFloor(ctx, n)
    local s = d.run()
    s.floor = math.max(1, math.min(R.FLOORS, n))
    s.best = math.max(s.best or 0, s.floor)
    s.doors = R.rollDoors(s.seed, s.floor)
    s.room = nil
    d.warp(d.HALL, d.AT.hallLanding[1], d.AT.hallLanding[2])
    ctx.say("Floor " .. s.floor)
  end

  local function pickList(title, rows, onPick)
    return api.list({ title = title, rows = rows, onPick = onPick })
  end

  local function streakRow(label, get, save, max)
    return { label = label, value = function()
      local s = get()
      return ("%d  best %d"):format(s.streak or 0, s.record or 0)
    end, action = function()
      api.number({ title = label, label = "Streak", min = 0, max = max, value = get().streak or 0,
        onSet = function(v, ctx)
          ctx.touch()
          local s = get()
          s.streak = v
          s.record = math.max(s.record or 0, v)
          save(s)
          ctx.say(label .. " " .. v)
        end })
    end }
  end

  return api.addPage({
    id = Debug.ID,
    title = Debug.TITLE,
    rows = function()
      return {
        { label = "BP", value = function() return tostring(d.count()) end, action = function()
          api.number({ title = "Battle Points", label = "BP", min = 0, max = d.MAX_BP, value = d.count(),
            onSet = function(v, ctx)
              ctx.touch()
              d.setCount(v)
              ctx.say(v .. " BP")
            end })
        end },
        { label = "To Trial Isle", action = function(ctx)
          ctx.touch()
          d.warp(d.LOBBY, d.AT.lobbyLanding[1], d.AT.lobbyLanding[2])
        end },
        { label = "Run floor", value = function()
          local s = d.run()
          if not s.active then return "no run" end
          return ("%d  %d BP%s"):format(s.floor or 1, s.bp or 0, s.bag and "" or "  no PACK")
        end, action = function(ctx)
          if not needRun(ctx) then return end
          api.number({ title = "Run floor", label = "Floor", min = 1, max = R.FLOORS, value = d.run().floor or 1,
            onSet = function(v, c)
              c.touch()
              toFloor(c, v)
            end })
        end },
        { label = "Doors", value = function()
          local s = d.run()
          if not s.active then return "-" end
          local out = {}
          for i, k in ipairs(s.doors or {}) do out[i] = R.LABELS[k] or upper(k) end
          return table.concat(out, " ")
        end, action = function(ctx)
          if not needRun(ctx) then return end
          if R.BOSS_FLOORS[d.run().floor] then return ctx.say("A boss floor") end
          local rows = {}
          for i, k in ipairs(Debug.KINDS) do rows[i] = { label = R.LABELS[k], kind = k } end
          pickList("Doors", rows, function(row, c)
            c.touch()
            local s = d.run()
            s.doors = { row.kind, row.kind, row.kind }
            s.room = nil
            c.say("Three " .. row.label .. " doors")
          end)
        end },
        { label = "??? holds", value = function()
          local m = d.run().debugMystery
          return m and upper(m) or "rolled"
        end, action = function()
          local rows = { { label = "ROLLED" } }
          for _, k in ipairs(Debug.MYSTERY) do rows[#rows + 1] = { label = upper(k), kind = k } end
          pickList("??? holds", rows, function(row, c)
            c.touch()
            d.run().debugMystery = row.kind
            c.say("??? holds " .. row.label)
          end)
        end },
        { label = "Boss", value = function()
          local b = d.run().debugBoss
          return b and upper(b) or "rolled"
        end, action = function(ctx)
          if not needRun(ctx) then return end
          local rows = { { label = "ROLLED" } }
          for _, floor in ipairs({ 5, 10 }) do
            for _, b in ipairs(d.Bosses.list(floor, d.hasKris(), d.rivalLooks and d.rivalLooks())) do
              rows[#rows + 1] = { label = upper(b.key):gsub("_", " ") .. "  F" .. floor, key = b.key, floor = floor }
            end
          end
          pickList("Boss", rows, function(row, c)
            c.touch()
            local s = d.run()
            s.debugBoss = row.key
            if row.floor then return toFloor(c, row.floor) end
            c.say("Boss rolled")
          end)
        end },
        { label = "Tower records", value = function()
          local s = d.run()
          return ("best %d  wins %d"):format(s.best or 0, s.wins or 0)
        end, action = function(ctx)
          ctx.touch()
          local s = d.run()
          s.best, s.wins, s.runs, s.noBag, s.mostBp = s.active and (s.floor or 1) or 0, 0, s.active and 1 or 0, 0, 0
          ctx.say("Records cleared")
        end },
        { label = "Hall rank", value = function()
          local s = d.hall()
          local n = 0
          for _, r in pairs(s.ranks or {}) do if (tonumber(r) or 1) > 1 then n = n + 1 end end
          return n .. " types ranked"
        end, action = function()
          local rows = {}
          for i, t in ipairs(d.types()) do
            rows[i] = { label = t, typeId = t, value = function() return tostring(d.Hall.rank(d.hall(), t)) end }
          end
          pickList("Hall rank", rows, function(row)
            api.number({ title = "Hall rank", label = row.typeId, min = 1, max = d.Hall.MAX_RANK,
              value = d.Hall.rank(d.hall(), row.typeId),
              onSet = function(v, c)
                c.touch()
                local s = d.hall()
                s.ranks[row.typeId] = v
                d.saveHall(s)
                c.say(row.typeId .. " rank " .. v)
              end })
          end)
        end },
        streakRow("Hall streak", d.hall, d.saveHall, d.Hall.MAX_STREAK),
        streakRow("Arcade streak", d.arcade, d.saveArcade, d.MAX_ARCADE),
        { label = "Cup rule", value = function()
          local c = d.cup
          return c.Cup.NAMES[c.rule()] .. (c.debug.debugRule() and "" or " (week)")
        end, action = function()
          local c = d.cup
          local rows = { { label = "THE WEEK'S" } }
          for _, r in ipairs(c.Cup.RULES) do rows[#rows + 1] = { label = c.Cup.NAMES[r], rule = r } end
          pickList("Cup rule", rows, function(row, ctx)
            ctx.touch()
            c.debug.setRule(row.rule)
            ctx.say("Cup rule " .. c.Cup.NAMES[c.rule()])
          end)
        end },
        { label = "Cup rival", value = function()
          local forced = d.cup.debug.debugRival()
          local now = d.cup.debug.rivalIn() and "in" or "out"
          return forced == nil and (now .. " (week)") or now
        end, action = function()
          pickList("Cup rival", { { label = "EVERY OTHER WEEK" }, { label = "IN", v = true },
            { label = "OUT", v = false } }, function(row, ctx)
            ctx.touch()
            d.cup.debug.setRival(row.v)
            ctx.say("Rival " .. row.label)
          end)
        end },
        { label = "Cup entry", value = function()
          local c = d.cup
          return c.Cup.entered(c.record(), c.day()) and "spent" or "free"
        end, action = function(ctx)
          ctx.touch()
          d.cup.debug.clearEntry()
          ctx.say("Entry free")
        end },
      }
    end,
  })
end

return Debug
