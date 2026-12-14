-- Gleaming Pokegear's rows in the debug menu (gleaming_debug, a development
-- tool; docs/dev/ui-plan.md, gleaming_pokegear PR 5).  Only used when that
-- mod is installed: main.lua asks `mod.find("gleaming_debug")` when the game
-- is ready and hands its exports here.  Nothing here runs in a game without
-- it.
--
-- The rows sit on the Mods page, in the Pokegear tab, under the mod's
-- options (the debug menu lists those itself):
--
--   Pokegear       opens it over the menu, as START does
--   All cards      the gear, the map, the phone and the radio cards, and
--                  the EXPN card (Kanto's Poke Flute station)
--   Every number   every number of the game in the phone (PHONE BOOK NO
--                  LIMIT holds them all; CRYSTAL stops at ten)
--   Offers waiting every trainer held ready for a rematch, and the gifts
--                  waiting (PHONE OFFERS and the phone's marks)
--   Station        the extra station on now and its song; A plays the next
--   Fly map        Fly's map with the party's first Pokemon (FLY MAP),
--                  to look at: A names the place and goes back, no flight
--   Town map       the town map on the wall (FLY MAP)
local Debug = {}

Debug.ID = "gleaming_pokegear"
Debug.TITLE = "Pokegear"
Debug.CARDS = { "ENGINE_POKEGEAR", "ENGINE_MAP_CARD", "ENGINE_PHONE_CARD", "ENGINE_RADIO_CARD", "ENGINE_EXPN_CARD" }

-- The engine flags of `order` (engineFlagOrder) that mark an offer waiting:
-- a rematch or a gift held.
function Debug.offerFlags(order)
  local out = {}
  for _, name in ipairs(order or {}) do
    if name:match("_READY_FOR_REMATCH$") or name:match("_HAS_") then out[#out + 1] = name end
  end
  return out
end

-- Adds the Pokegear tab.  `api` is gleaming_debug's exports; `deps` comes
-- from main.lua: { Stations }.
function Debug.register(api, deps)
  local Stations = deps.Stations
  local function engine(name) return require("src.core.gen2." .. name) end

  local function setFlags(ctx, names)
    local EngineFlags = engine("EngineFlags")
    local n = 0
    for _, name in ipairs(names) do
      local ok, id = pcall(EngineFlags.id, name)
      if ok and id then
        ctx.game.world:setEngineFlag(id, true)
        n = n + 1
      end
    end
    return n
  end

  return api.addPage({
    id = Debug.ID,
    title = Debug.TITLE,
    rows = function()
      return {
        { label = "Pokegear", value = "Open", action = function(ctx)
            local game = ctx.game
            require("src.ui.Screens").push(game, "Gen2Pokegear", {
              onClose = function() game.stack:pop() end,
              currentLandmark = game:currentLandmark(),
              onCall = function(call) return game:runPokegearCall(call) end,
            })
          end },
        { label = "All cards", value = "Give", action = function(ctx)
            ctx.touch()
            setFlags(ctx, Debug.CARDS)
            ctx.say("Map, phone, radio and EXPN")
          end },
        { label = "Every number", value = "Add", action = function(ctx)
            ctx.touch()
            local Phone = engine("Phone")
            local ids = {}
            for id in pairs(Phone.CONTACTS) do ids[#ids + 1] = id end
            table.sort(ids)
            local added = 0
            for _, id in ipairs(ids) do
              local ok, done = pcall(Phone.addContact, ctx.game.save, id)
              if ok and done ~= false then added = added + 1 end
            end
            ctx.say(("%d numbers tried"):format(added))
          end },
        { label = "Offers waiting", value = "Set", action = function(ctx)
            ctx.touch()
            local c = ctx.game.data and ctx.game.data.gen2Constants
            local n = setFlags(ctx, Debug.offerFlags(c and c.engineFlagOrder))
            ctx.say(("%d rematches and gifts"):format(n))
          end },
        { label = "Station", dim = false, value = function()
            local now = Stations.current()
            return now and now.title or "Off"
          end, action = function(ctx)
            if not Stations.current() then return ctx.say("Tune Chill or Battle first") end
            Stations.next(ctx.game.data)
            ctx.say(Stations.current().title)
          end },
        { label = "Fly map", value = "Open", action = function(ctx)
            local game = ctx.game
            local mon = game.save and game.save.party and game.save.party[1]
            if not mon then return ctx.say("No Pokemon in the party") end
            local points, region = game.world:flyPoints()
            if #points == 0 then return ctx.say("No flypoint visited yet") end
            require("src.ui.Screens").push(game, "Gen2Pokegear", {
              save = game.save,
              currentLandmark = game:currentLandmark(),
              fly = points,
              flyRegion = region,
              flyMon = mon,
              onFly = function(spawn)
                game.stack:pop()
                ctx.say("Fly would go to " .. tostring(spawn))
              end,
              onClose = function() game.stack:pop() end,
            })
          end },
        { label = "Town map", value = "Open", action = function(ctx)
            require("src.ui.Screens").push(ctx.game, "Gen2Pokegear", {
              townMap = true,
              currentLandmark = ctx.game:currentLandmark(),
              onClose = function() end,
            })
          end },
      }
    end,
  })
end

return Debug
