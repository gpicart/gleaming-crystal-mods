-- Gleaming Items' rows in the debug menu (gleaming_debug, a development
-- tool; docs/dev/items-plan.md, pull request 1).  Only used when that mod
-- is installed: main.lua asks `mod.find("gleaming_debug")` when the game is
-- ready and hands its exports here.  Nothing here runs in a game without it.
--
-- On the Mods page, in the Items tab:
--
--   All battle items   one of each of the twelve into the bag
--   No battle items    the twelve out of it
local Debug = {}

Debug.ID = "gleaming_items"
Debug.TITLE = "Items"

local function inventory(ctx)
  local save = ctx and ctx.game and ctx.game.save
  if not save then return nil end
  save.inventory = save.inventory or {}
  return save.inventory
end

-- Puts one of each item in `inv` (on) or takes them all out.  Returns how
-- many rows changed.
function Debug.fill(inv, items, on)
  local n = 0
  for _, row in ipairs(items) do
    local want = on and math.max(1, tonumber(inv[row.id]) or 0) or nil
    if inv[row.id] ~= want then n = n + 1 end
    inv[row.id] = want
  end
  return n
end

-- Adds the Items tab.  `api` is gleaming_debug's exports; deps: { ITEMS
-- (src/Items.lua's LIST) }.
function Debug.register(api, deps)
  local function set(ctx, on)
    local inv = inventory(ctx)
    if not inv then return ctx.say("No save") end
    ctx.touch()
    Debug.fill(inv, deps.ITEMS, on)
    ctx.say(on and ("%d battle items in the bag"):format(#deps.ITEMS) or "No battle items")
  end
  return api.addPage({
    id = Debug.ID,
    title = Debug.TITLE,
    rows = function()
      return {
        { label = "All battle items", value = "Give", action = function(ctx) set(ctx, true) end },
        { label = "No battle items", value = "Take", action = function(ctx) set(ctx, false) end },
      }
    end,
  })
end

return Debug
