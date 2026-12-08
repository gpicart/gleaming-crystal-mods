-- The switches of the debug menu (docs/dev/debug-plan.md, pull request 3):
--
--   No wild encounters        walking in grass, caves and water starts no
--                             wild battle, a roaming beast's included
--   Walk through walls        the player walks through walls, water and
--                             people, inside the map (its edge still leads
--                             to the next map)
--   Trainers do not see you   a trainer's line of sight starts nothing;
--                             talking to one still fights
--
-- All three are off every time the game starts: they live in this
-- session's memory, never in the save.
--
-- The walls go through the engine's public `movement.collision` hook.  The
-- other two have no hook that covers them: `encounter.roll` is asked only
-- after the roamers' own check, and a trainer's sight has no hook at all, so
-- they wrap World:tryWildEncounter and World:checkTrainerBattle
-- (src/Patch.lua, permission engine_internals).
local Switches = {}

Switches.ORDER = 60
Switches.LIST = {
  { key = "noWild", label = "No wild encounters" },
  { key = "walls", label = "Walk through walls" },
  { key = "blind", label = "Trainers do not see you" },
}
-- After the other mods' collision links: the last word on the player's step.
Switches.COLLISION_PRIORITY = 1000

function Switches.reset()
  Switches.on = { noWild = false, walls = false, blind = false }
end
Switches.reset()

function Switches.count()
  local n = 0
  for _, s in ipairs(Switches.LIST) do if Switches.on[s.key] then n = n + 1 end end
  return n
end

-- The `movement.collision` link.  `worldOf()` answers the running world.
function Switches.collision(worldOf)
  return function(nextFn, allowed, ctx)
    local out = nextFn(allowed, ctx)
    if out or not Switches.on.walls then return out end
    local world = worldOf and worldOf()
    if not (ctx and world and ctx.mover ~= nil and ctx.mover == world.player) then return out end
    if ctx.reason == "bounds" then return out end
    local map = ctx.map
    if map and map.inBounds and not map:inBounds(ctx.toX, ctx.toY) then return out end
    ctx.reason = nil
    return true
  end
end

-- Puts the three in the game (main.lua, once).
function Switches.install(mod, World, Patch, worldOf)
  mod.hooks:wrap("movement.collision", Switches.collision(worldOf), Switches.COLLISION_PRIORITY)
  Patch.wrap(World, "tryWildEncounter", "gleaming_debug.no_wild", function(original, self, ...)
    if Switches.on.noWild then return false end
    return original(self, ...)
  end)
  Patch.wrap(World, "checkTrainerBattle", "gleaming_debug.blind", function(original, self, ...)
    if Switches.on.blind then return false end
    return original(self, ...)
  end)
end

-- The root's row and its page.
function Switches.register(api, deps)
  local List = deps.List
  local function open()
    api.list({
      title = "Switches", hint = "A Toggle   B Back",
      rows = function()
        local rows = {}
        for _, s in ipairs(Switches.LIST) do
          local on = Switches.on[s.key]
          rows[#rows + 1] = { label = s.label, value = on and "On" or "Off", colour = on and List.COL.green or nil,
            action = function(ctx)
              Switches.on[s.key] = not Switches.on[s.key]
              ctx.say(s.label .. (Switches.on[s.key] and ": on" or ": off"))
            end }
        end
        return rows
      end,
    })
  end
  api.addRow({ order = Switches.ORDER, label = "Switches",
    value = function() return Switches.count() .. " on" end, action = open })
end

return Switches
