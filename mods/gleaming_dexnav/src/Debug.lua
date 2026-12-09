-- Gleaming DexNav's rows in the debug menu (gleaming_debug, a development
-- tool; docs/dev/dex-dexnav-box-plan.md, gleaming_dexnav PR 5).  Only used
-- when that mod is installed: main.lua asks `mod.find("gleaming_debug")`
-- when the game is ready and hands its exports here.
--
-- The rows sit on the Mods page, in the DexNav tab, under the mod's options
-- (DEXNAV CALL and DEXNAV CHAIN; the debug menu lists those itself):
--
--   DexNav here    the area screen of the map the player stands on
--   DexNav of      a list of every map with wild Pokemon: A opens its area
--   Chain          the chain now; A steps it 5, 10, 20, 30, none, on the
--                  chain's species or the first one of the map here
--   Wild chained   a test battle against the chain's species (its bonuses
--                  on), through the debug menu's battle
local Debug = {}

Debug.ID = "gleaming_dexnav"
Debug.TITLE = "DexNav"
Debug.STEPS = { 5, 10, 20, 30 }
Debug.LEVEL = 20

-- The next count of the Chain row's cycle (nil: none).
function Debug.nextCount(count)
  for _, c in ipairs(Debug.STEPS) do
    if (count or 0) < c then return c end
  end
  return nil
end

-- Every map with a wild table, sorted: { id }.
function Debug.wildMaps(encounters)
  local seen, out = {}, {}
  for _, key in ipairs({ "grass", "water", "trees", "rocks" }) do
    for id in pairs(type(encounters) == "table" and encounters[key] or {}) do
      if type(id) == "string" and not seen[id] then
        seen[id] = true
        out[#out + 1] = id
      end
    end
  end
  table.sort(out)
  return out
end

-- Adds the DexNav tab.  `api` is gleaming_debug's exports; deps: { exports
-- (the mod's), Chain, chain() (the save's, CHAIN on or off), setChain }.
function Debug.register(api, deps)
  local ex = deps.exports
  local function firstHere(game)
    local world = game.world
    local ways = world and world.map and ex.rows(world.map.id) or {}
    return ways[1] and ways[1].rows[1] and ways[1].rows[1].species or nil
  end

  return api.addPage({
    id = Debug.ID,
    title = Debug.TITLE,
    rows = function()
      return {
        { label = "DexNav here", value = "Open", action = function(ctx)
            if not ex.open(ctx.game) then ctx.say("No DexNav: gleaming_ui missing?") end
          end },
        { label = "DexNav of", value = "Pick", action = function(ctx)
            local game = ctx.game
            api.list({
              title = "DexNav of", hint = "A Open   B Back",
              rows = function()
                local rows = {}
                for _, id in ipairs(Debug.wildMaps(game.data and game.data.gen2Encounters)) do
                  rows[#rows + 1] = { label = id:gsub("_", " "), mapId = id }
                end
                return rows
              end,
              onPick = function(row) ex.open(game, row.mapId) end,
            })
          end },
        { label = "Chain", value = function()
            local chain = deps.chain()
            return chain and (chain.species .. " x" .. chain.count) or "None"
          end, action = function(ctx)
            ctx.touch()
            local chain = deps.chain()
            local count = Debug.nextCount(chain and chain.count)
            local species = chain and chain.species or firstHere(ctx.game)
            if not (count and species) then
              deps.setChain(nil)
              return ctx.say(species and "Chain cleared" or "No wild Pokemon here")
            end
            local world = ctx.game.world
            deps.setChain({ species = species, count = count, map = world and world.map and world.map.id })
            ctx.say(("%s x%d"):format(species, count))
          end },
        { label = "Wild chained", value = "Fight", action = function(ctx)
            local chain = deps.chain()
            if not chain then return ctx.say("Set a chain first") end
            local ok, why = api.battle({ wild = { species = chain.species, level = Debug.LEVEL } })
            if not ok then ctx.say("Cannot fight: " .. tostring(why)) end
          end },
      }
    end,
  })
end

return Debug
