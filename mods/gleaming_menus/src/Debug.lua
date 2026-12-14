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
--   Every item     one of every item of Crystal's Items pocket (Held items
--                  among them): more kinds than Crystal's 20, as no pocket
--                  is full (helpers plan, PR 1)
--   Mix the bag    turns the bag's order round, for START's sort menu to
--                  sort (helpers plan, PR 2)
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

-- Adds one of every item of the ITEM pocket the data has (by index, as
-- Crystal numbers them; badges and unnamed ids aside); the count added.
function Debug.fillAll(Bag, save, data)
  local ids = {}
  for id, def in pairs(data and data.items or {}) do
    if type(def) == "table" and (def.pocket or "ITEM") == "ITEM" and def.name
        and not tostring(id):find("BADGE", 1, true) then
      ids[#ids + 1] = id
    end
  end
  table.sort(ids, function(a, b)
    local ia, ib = tonumber(data.items[a].index) or 0, tonumber(data.items[b].index) or 0
    if ia ~= ib then return ia < ib end
    return tostring(a) < tostring(b)
  end)
  local n = 0
  for _, id in ipairs(ids) do
    if Bag.add(save, id, 1, data) then n = n + 1 end
  end
  return n
end

-- Turns the bag's order round (save.bagOrder); how many entries.
function Debug.mix(save)
  local order = save and save.bagOrder
  if type(order) ~= "table" then return 0 end
  local n = #order
  for i = 1, math.floor(n / 2) do order[i], order[n + 1 - i] = order[n + 1 - i], order[i] end
  return n
end

-- The Elevator row's floors: Goldenrod's department store.
Debug.LIFT = { "GOLDENROD_DEPT_STORE_B1F", "GOLDENROD_DEPT_STORE_1F", "GOLDENROD_DEPT_STORE_2F",
  "GOLDENROD_DEPT_STORE_3F", "GOLDENROD_DEPT_STORE_4F", "GOLDENROD_DEPT_STORE_5F", "GOLDENROD_DEPT_STORE_6F" }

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
        { label = "Every item", value = "Fill", action = function(ctx)
            local game = ctx.game
            ctx.touch()
            local n = Debug.fillAll(require("src.inventory.Bag"), game.save, game.data)
            ctx.say(("%d items added"):format(n))
          end },
        { label = "Mix the bag", value = "Mix", action = function(ctx)
            ctx.touch()
            Debug.mix(ctx.game.save)
            ctx.say("The bag is mixed")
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
        -- The naming screen and the mail's keyboard: what is written there is
        -- thrown away.
        { label = "Nickname", value = "Open", action = function(ctx)
            local game = ctx.game
            local mon = game.save and game.save.party and game.save.party[1]
            screens().push(game, "Gen2NamingScreen", {
              type = mon and "nickname" or "player", mon = mon, monName = mon and (mon.name or mon.species),
              menuGfx = game.data and game.data.gen2MenuGfx, onDone = function() game.stack:pop() end,
            })
          end },
        { label = "Box name", value = "Open", action = function(ctx)
            local game = ctx.game
            screens().push(game, "Gen2NamingScreen", {
              type = "box", boxName = "BOX1", menuGfx = game.data and game.data.gen2MenuGfx,
              onDone = function() game.stack:pop() end,
            })
          end },
        { label = "Mail keys", value = "Open", action = function(ctx)
            local game = ctx.game
            screens().push(game, "Gen2MailCompose", {
              menuGfx = game.data and game.data.gen2MenuGfx, onDone = function() game.stack:pop() end,
            })
          end },
        { label = "Item PC", value = "Open", action = function(ctx)
            local world = ctx.game.world
            if not (world and world.openPc) then return ctx.say("No world") end
            world:openPc({ house = true })
          end },
        { label = "Bank of Mom", value = "Open", action = function(ctx)
            local world = ctx.game.world
            if not (world and world.bankOfMomAmount) then return ctx.say("No world") end
            local money = ctx.game.save and ctx.game.save.player and ctx.game.save.player.money or 0
            world:bankOfMomAmount("deposit", 1000, money, function() end)
          end },
        { label = "Elevator", value = "Open", action = function(ctx)
            local world = ctx.game.world
            if not (world and world.openElevator) then return ctx.say("No world") end
            -- Goldenrod's store from 1F: B1F to 6F (FLOOR_B1F is 3).
            local floors = {}
            for i, map in ipairs(Debug.LIFT) do floors[i] = { floorId = i + 2, warp = 4, destMap = map } end
            local back = world.backupMapId
            world.backupMapId = Debug.LIFT[2]
            world:openElevator(floors, function() world.backupMapId = back end)
          end },
      }
    end,
  })
end

return Debug
