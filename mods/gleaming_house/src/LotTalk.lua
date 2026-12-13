-- The lot's talks in the game (pull request 7): the day's four boxed
-- Pokemon in the yard.  The rules are src/Lot.lua's; this file gives them
-- the game's boxes, clock, cries and bag.
--
--   LotTalk.install(mod, deps) -> LotTalk
--     deps: game(), today()
--   LotTalk.objects(world)     Yard.apply's `lot`
local base = (...):gsub("LotTalk$", "")
local Lot = require(base .. "Lot")
local Pen = require(base .. "Pen")
local Yard = require(base .. "Yard")

local LotTalk = {}
LotTalk.state = {}

function LotTalk.install(mod, deps)
  local function game() return deps.game() end
  local function tid()
    local g = game()
    return tonumber(g and g.save and g.save.player and g.save.player.id) or 0
  end

  function LotTalk.objects(world)
    local g = game()
    local out = {}
    if not (g and g.save and world and world.breedmonSpriteDef) then return out end
    local cells = Lot.cells(mod.save, g.save, deps.today(), tid())
    for i = 1, Lot.COUNT do
      local p = cells[i]
      local sprite = p and world:breedmonSpriteDef(p.mon.species)
      if sprite then out[#out + 1] = { cell = Lot.CELLS[i], n = i, sprite = sprite } end
    end
    return out
  end

  mod.commands:register(Yard.LOT_COMMAND, function(ctx, i)
    local vm = ctx and ctx.vm
    local g = game()
    if not (vm and g and g.save and tonumber(i)) then return nil end
    local save = g.save
    local Bag = require("src.inventory.Bag")
    local okC, Clock = pcall(require, "src.core.gen2.Clock")
    local hour = okC and Clock.hour and Clock.hour(save) or 12
    local function itemName(id)
      local def = g.data.items and g.data.items[id]
      return (def and def.name) or tostring(id)
    end
    LotTalk.state.last = Lot.scene(vm, {
      store = mod.save, save = save, today = deps.today(), tid = tid(),
      player = tostring((save.player or {}).name or "YOU"),
      period = Pen.periodOf(hour),
      name = function(mon)
        local def = g.data.pokemon and g.data.pokemon[mon.species]
        return mon.nickname or (def and def.name) or tostring(mon.species)
      end,
      cry = function(mon)
        local def = g.data.pokemon and g.data.pokemon[mon.species]
        local w = g.world
        if def and def.index and w and w.playCry then pcall(w.playCry, w, def.index) end
      end,
      itemName = itemName,
      give = function(id)
        if not (g.data.items and g.data.items[id]) then return nil end
        if Bag.add(save, id, 1, g.data) then return "bag" end
        if Bag.pcAdd(save, id, 1, g.data) then return "pc" end
        return nil
      end,
      sfx = function(name)
        local w = g.world
        if w and w.playSfxNamed then pcall(w.playSfxNamed, w, name) end
      end,
    }, tonumber(i))
    return nil
  end)
  return LotTalk
end

return LotTalk
