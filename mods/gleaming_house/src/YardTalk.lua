-- The yard's talks in the game (pull request 5): the plots and the
-- gardener.  The words and the rules are src/Garden.lua's; this file gives
-- them the game's bag, menus and sounds, and redraws a plot that changed.
--
--   YardTalk.install(mod, deps)
--
-- deps: game() (the game, once ready), today().
local base = (...):gsub("YardTalk$", "")
local Garden = require(base .. "Garden")
local Yard = require(base .. "Yard")
local ListBox = require(base .. "ListBox")

local YardTalk = {}
YardTalk.state = {}

function YardTalk.install(mod, deps)
  local function game() return deps.game() end
  local function S() return require("src.script.gen2.Specials").shared end

  local function itemName(id)
    local g = game()
    local def = g and g.data and g.data.items and g.data.items[id]
    return (def and def.name) or tostring(id)
  end

  local function menu(vm, text, labels)
    local g = game()
    if not (g and g.stack) then return 0 end
    return S().block(vm, function(done)
      local TextBox = require("src.render.TextBox")
      local box = TextBox.new(g, text, nil, { instant = true, stay = {} })
      g.stack:push(box)
      if g.world then g.world.lastText = text end
      g.stack:push(ListBox.new(g, { labels = labels, onDone = function(index)
        if g.stack:top() == box then g.stack:pop() end
        done(index or 0)
      end }))
    end) or 0
  end

  local function env(vm)
    local g = game()
    local save = g.save
    local Bag = require("src.inventory.Bag")
    return {
      store = mod.save,
      today = deps.today(),
      tid = tonumber(save.player and save.player.id) or 0,
      player = tostring((save.player or {}).name or "YOU"),
      itemName = itemName,
      plural = Garden.plural,
      yesNo = function(text)
        S().showRawHeld(vm, text)
        return coroutine.yield({ kind = "yesorno" }) and true or false
      end,
      menu = function(text, labels) return menu(vm, text, labels) end,
      held = function() return Garden.held(save.inventory) end,
      count = function(item) return tonumber((save.inventory or {})[item]) or 0 end,
      take = function(item) Bag.remove(save, item, 1, g.data) end,
      add = function(item, n) return Bag.add(save, item, n, g.data) and true or false end,
      hasSquirtbottle = function() return (tonumber((save.inventory or {}).SQUIRTBOTTLE) or 0) > 0 end,
      sfx = function(name)
        local w = g.world
        if w and w.playSfxNamed then pcall(w.playSfxNamed, w, name) end
      end,
    }
  end

  -- The field as the save says now, on the map shown (and on the map's
  -- record, for the next time it is built).
  local function redraw()
    local g = game()
    local world = g and g.world
    if not (world and world.map and world.map.id == Yard.ID and world.changeBlock) then return end
    local ts = g.data.gen2Tilesets[Yard.TILESET]
    for _, c in ipairs(Yard.changes(ts, Garden.looks(mod.save, deps.today()))) do
      pcall(world.changeBlock, world, c.x, c.y, c.block)
    end
  end
  YardTalk.redraw = redraw

  mod.commands:register(Yard.PLOT_COMMAND, function(ctx, i)
    local vm = ctx and ctx.vm
    local g = game()
    if not (vm and g and g.save and tonumber(i)) then return nil end
    YardTalk.state.last = Garden.scene(vm, env(vm), tonumber(i))
    redraw()
    return nil
  end)
  mod.commands:register(Yard.GARDENER_COMMAND, function(ctx)
    local vm = ctx and ctx.vm
    local g = game()
    if not (vm and g and g.save) then return nil end
    YardTalk.state.last = Garden.gardener(vm, env(vm))
    redraw()
    return nil
  end)
  return YardTalk
end

return YardTalk
