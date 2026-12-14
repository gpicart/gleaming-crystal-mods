-- Gleaming Runs' tab in the debug menu (gleaming_debug, a development tool;
-- docs/dev/runs-plan.md, pull request 6).  Only used when that mod is
-- installed: main.lua asks `mod.find("gleaming_debug")` when the game is
-- ready.  Nothing here runs in a game without it.
--
-- On the Mods page, in the Runs tab:
--
--   Rules         this save's rules, one line ("none" for a save without)
--   Run rules     opens the New Game screen over the game: START writes the
--                 rules into this save (the game is not started again)
--   Nuzlocke      ON, ENDED or COMPLETE: A ends a running Nuzlocke as a
--                 loss with nobody left would
--   Nuzlocke again  the record cleared (catches, fallen, end, completion)
--   Complete      marks this save's runs complete, as the Hall of Fame does
--                 (the Nuzlocke and the challenge that are on)
--   Uncomplete    clears `completed`
local Debug = {}

Debug.ID = "gleaming_runs"
Debug.TITLE = "Runs"

-- `api` is gleaming_debug's exports; `env`:
--   rules()        this save's rules or nil
--   summary(r)     the rules' lines (Rules.summary)
--   save()         the mod's save bucket now (get/set)
--   open(game, opts) the Run rules screen
--   relabel()      OPTIONS' read-only rows (and the LEVEL CAP hold) again
function Debug.register(api, env)

  local function nuzlocke()
    local rec = env.save():get("nuzlocke")
    return type(rec) == "table" and rec or nil
  end
  local function nuzlockeText()
    local r = env.rules()
    if not (r and r.nuzlocke) then return "OFF" end
    local rec = nuzlocke()
    if rec and rec.ended then return "ENDED" end
    if rec and rec.completed then return "COMPLETE" end
    return "ON"
  end
  local function rulesText()
    local lines = env.summary(env.rules())
    if #lines == 0 then return env.rules() and "all off" or "none" end
    return table.concat(lines, ", ")
  end
  local function completedText()
    local c = env.save():get("completed")
    local keys = {}
    for k, v in pairs(type(c) == "table" and c or {}) do if v then keys[#keys + 1] = k end end
    table.sort(keys)
    return #keys > 0 and table.concat(keys, " ") or "none"
  end

  return api.addPage({
    id = Debug.ID,
    title = Debug.TITLE,
    rows = function()
      return {
        { label = "Rules", value = rulesText, action = function(ctx) ctx.say(rulesText()) end },
        { label = "Run rules", value = "Open", action = function(ctx)
            env.open(ctx.game, {
              rules = env.rules(),
              onStart = function(rules)
                ctx.touch()
                env.save():set("rules", rules)
                env.relabel()
              end,
            })
          end },
        { label = "Nuzlocke", value = nuzlockeText, action = function(ctx)
            if nuzlockeText() ~= "ON" then return ctx.say("No Nuzlocke running") end
            ctx.touch()
            local rec = nuzlocke() or {}
            rec.ended = os.time()
            env.save():set("nuzlocke", rec)
            env.relabel()
            ctx.say("The Nuzlocke has ended")
          end },
        { label = "Nuzlocke again", value = "Clear", action = function(ctx)
            ctx.touch()
            env.save():set("nuzlocke", {})
            env.relabel()
            ctx.say("The Nuzlocke starts again")
          end },
        { label = "Complete", value = completedText, action = function(ctx)
            local r = env.rules()
            if not r then return ctx.say("This save has no rules") end
            ctx.touch()
            local c = env.save():get("completed")
            c = type(c) == "table" and c or {}
            if r.nuzlocke then
              c.nuzlocke = true
              local rec = nuzlocke() or {}
              rec.completed = rec.completed or os.time()
              env.save():set("nuzlocke", rec)
            end
            if r.challenge and r.challenge ~= "off" then c[r.challenge] = true end
            env.save():set("completed", c)
            env.relabel()
            ctx.say("Complete: " .. completedText())
          end },
        { label = "Uncomplete", value = "Clear", action = function(ctx)
            ctx.touch()
            env.save():set("completed", {})
            local rec = nuzlocke()
            if rec then rec.completed = nil env.save():set("nuzlocke", rec) end
            env.relabel()
            ctx.say("No run complete")
          end },
      }
    end,
  })
end

return Debug
