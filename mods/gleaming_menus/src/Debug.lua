-- Gleaming Menus' rows in the debug menu (gleaming_debug, a development
-- tool; docs/dev/ui-plan.md, gleaming_menus PR 7).  Only used when that mod
-- is installed: main.lua asks `mod.find("gleaming_debug")` when the game is
-- ready and hands its exports here.  Nothing here runs in a game without it.
--
-- The rows sit on the Mods page, in the Menus tab, under the mod's options
-- (the debug menu lists those itself).  Each opens a real screen over the
-- menu, so every look can be checked without hunting for it in the game:
--
--   Sample bag     one or more of an item of every kind and drawing (balls,
--                  medicine, berries, Apricorns, stones, treasures, held
--                  items, mail, key items, TMs and HMs)
--   Bag            the bag, as START > PACK opens it
--   Bag view       switches the cards and the grid
--   Mart           Cherrygrove's mart; "TM Corner" Goldenrod's TM counter
--   Options        OPTIONS with every mod's pages
--   Save screen    the save screen, with a stand-in writer: nothing is
--                  written
--   Title menu     the title menu with this game's card; CONTINUE, NEW GAME
--                  and the rest close it and change nothing
local Debug = {}

Debug.ID = "gleaming_menus"
Debug.TITLE = "Menus"

-- The sample bag: an item of each kind the bag draws.
Debug.SAMPLE = {
  { "POKE_BALL", 5 }, { "GREAT_BALL", 3 }, { "ULTRA_BALL", 2 }, { "MASTER_BALL", 1 }, { "LURE_BALL", 1 },
  { "POTION", 4 }, { "SUPER_POTION", 2 }, { "FULL_HEAL", 1 }, { "REVIVE", 1 }, { "ETHER", 1 },
  { "RARE_CANDY", 1 }, { "HP_UP", 1 }, { "MINT_BERRY", 2 }, { "RED_APRICORN", 1 },
  { "FIRE_STONE", 1 }, { "NUGGET", 1 }, { "LEFTOVERS", 1 }, { "KINGS_ROCK", 1 }, { "SUPER_REPEL", 2 },
  { "X_ATTACK", 1 }, { "FLOWER_MAIL", 1 }, { "BICYCLE", 1 }, { "SILVER_WING", 1 }, { "TM_SUNNY_DAY", 1 },
  { "TM_ICE_BEAM", 1 }, { "HM_SURF", 1 },
}

-- Adds the sample bag's items to `save` (those Crystal's data has); the
-- count added.
function Debug.fill(Bag, save, data)
  local n = 0
  for _, row in ipairs(Debug.SAMPLE) do
    if row[2] > 0 and data and data.items and data.items[row[1]] then
      Bag.add(save, row[1], row[2], data)
      n = n + 1
    end
  end
  return n
end

-- Adds the Menus tab.  `api` is gleaming_debug's exports; `exports` this
-- mod's (toggleBagView, bagView).
function Debug.register(api, exports)
  local function screens() return require("src.ui.Screens") end
  return api.addPage({
    id = Debug.ID,
    title = Debug.TITLE,
    rows = function()
      return {
        { label = "Sample bag", value = "Fill", action = function(ctx)
            local game = ctx.game
            ctx.touch()
            local n = Debug.fill(require("src.inventory.Bag"), game.save, game.data)
            ctx.say(("%d items added"):format(n))
          end },
        { label = "Bag", value = "Open", action = function(ctx)
            local game = ctx.game
            screens().push(game, "Gen2PackMenu", { onClose = function() game.stack:pop() end })
          end },
        { label = "Bag view", value = exports.bagView and exports.bagView() == "grid" and "Grid" or "Cards",
          action = function(ctx)
            exports.toggleBagView()
            ctx.say(exports.bagView() == "grid" and "The grid" or "The cards")
          end },
        { label = "Mart", value = "Open", action = function(ctx)
            local world = ctx.game.world
            if not (world and world.openMart) then return ctx.say("No world") end
            world:openMart(0, 1)
          end },
        { label = "TM Corner", value = "Open", action = function(ctx)
            local world = ctx.game.world
            if not (world and world.openMart) then return ctx.say("No world") end
            world:openMart(0, 9)
          end },
        { label = "Options", value = "Open", action = function(ctx)
            ctx.game:showOptions()
          end },
        { label = "Save screen", value = "Open", action = function(ctx)
            local game = ctx.game
            screens().push(game, "Gen2SaveMenu", {
              save = game.snapshotSave and game:snapshotSave() or game.save,
              writer = function() return true end,
              onDone = function() game.stack:pop() end,
            })
          end },
        { label = "Title menu", value = "Open", action = function(ctx)
            local game = ctx.game
            local function close() game.stack:pop() end
            screens().push(game, "Gen2MainMenu", {
              save = game.snapshotSave and game:snapshotSave() or game.save, hasSave = true,
              onContinue = close, onNewGame = close, onOption = close, onExit = close,
            })
          end },
      }
    end,
  })
end

return Debug
