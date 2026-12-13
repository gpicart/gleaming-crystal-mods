-- Gleaming Unlocks' rows in the debug menu (gleaming_debug, a development
-- tool; docs/dev/helpers-plan.md, section 5, gleaming_unlocks PR 3).  Only
-- used when that mod is installed: main.lua asks `mod.find("gleaming_debug")`
-- when the game is ready and hands its exports here.  Nothing here runs in
-- a game without it.
--
-- The rows sit on the Mods page, in the Unlocks tab, under the mod's option
-- (INFO; the debug menu lists it itself):
--
--   All keys      the eight key items into the bag
--   No keys       the eight out of it (kept out until the game restarts:
--                 a past giver's grant does not hand them straight back)
--   <item>        one row a key: Have / --, A puts it in or takes it out
--   Every TM      every TM into the bag (the radar's list empties)
--   No TMs        every TM out of it (the radar's list is full)
--   TM Radar      opens the radar
local Debug = {}

Debug.ID = "gleaming_unlocks"
Debug.TITLE = "Unlocks"

local function inventory(ctx)
  local save = ctx and ctx.game and ctx.game.save
  if not save then return nil end
  save.inventory = save.inventory or {}
  return save.inventory
end

-- The TM ids of `items` (HMs left out).
function Debug.machines(items)
  local out = {}
  for id, def in pairs(items or {}) do
    if type(def) == "table" and def.pocket == "TM_HM" and def.tmNumber and not tostring(id):match("^HM_") then
      out[#out + 1] = id
    end
  end
  table.sort(out)
  return out
end

-- Adds the Unlocks tab.  `api` is gleaming_debug's exports; deps: { ITEMS
-- (src/Unlocks.lua's rows), owned(id, save), openRadar(game), quiet(id, on)
-- (on: the grant leaves `id` out until the game restarts) }.
function Debug.register(api, deps)
  local function setKey(ctx, id, on)
    local inv = inventory(ctx)
    if not inv then return end
    ctx.touch()
    inv[id] = on and 1 or nil
    if deps.quiet then deps.quiet(id, not on) end
  end
  local function setTMs(ctx, on)
    local inv = inventory(ctx)
    if not inv then return 0 end
    ctx.touch()
    local list = Debug.machines(ctx.game.data and ctx.game.data.items)
    for _, id in ipairs(list) do inv[id] = on and 1 or nil end
    return #list
  end
  return api.addPage({
    id = Debug.ID,
    title = Debug.TITLE,
    rows = function()
      local rows = {
        { label = "All keys", value = "Give", action = function(ctx)
            for _, row in ipairs(deps.ITEMS) do setKey(ctx, row.id, true) end
            ctx.say("Eight keys in the bag")
          end },
        { label = "No keys", value = "Take", action = function(ctx)
            for _, row in ipairs(deps.ITEMS) do setKey(ctx, row.id, false) end
            ctx.say("No keys")
          end },
      }
      for _, row in ipairs(deps.ITEMS) do
        rows[#rows + 1] = {
          label = row.name,
          value = function(ctx)
            local save = ctx and ctx.game and ctx.game.save
            return deps.owned(row.id, save) and "Have" or "--"
          end,
          action = function(ctx)
            local on = not deps.owned(row.id, ctx.game and ctx.game.save)
            setKey(ctx, row.id, on)
            ctx.say(row.name .. (on and ": in the bag" or ": taken"))
          end,
        }
      end
      rows[#rows + 1] = { label = "Every TM", value = "Give", action = function(ctx)
          ctx.say(("%d TMs in the bag"):format(setTMs(ctx, true)))
        end }
      rows[#rows + 1] = { label = "No TMs", value = "Take", action = function(ctx)
          setTMs(ctx, false)
          ctx.say("No TMs")
        end }
      rows[#rows + 1] = { label = "TM Radar", value = "Open", action = function(ctx)
          if not deps.openRadar(ctx.game) then ctx.say("The radar needs Gleaming UI") end
        end }
      return rows
    end,
  })
end

return Debug
