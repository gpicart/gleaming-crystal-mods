-- Paying the achievements (src/Achievements.lua) on the map: once the
-- world is idle (no menu, no battle, no script, the player standing), the
-- tiers due are shown one after another, "Achievement!" first, then each
-- item, put in the bag as its box shows (in the PC when its pocket is
-- full).  A tier is marked paid when its first box shows, so a reload in
-- the middle never pays it twice.
local Prizes = {}

-- The world is idle: nothing on the stack, no battle, warp or script.
function Prizes.idle(game)
  if type(game) ~= "table" then return false end
  local world = game.world
  if not (world and world.map and world.player) then return false end
  if game.stack and game.stack.top and game.stack:top() ~= nil then return false end
  if world.battleActive or world.pendingWarp ~= nil then return false end
  if world.busy and world:busy() then return false end
  if world.player.moving then return false end
  return true
end

-- Shows a tier's boxes on `world`; `give(id, n)` returns true for the bag,
-- false for the PC.
function Prizes.show(world, tier, Achievements, name, player, give, onDone)
  local boxes = {}
  local toPc = {}
  for i = 1, #tier.items do toPc[i] = false end
  local function step(i)
    if i > #tier.items + 1 then
      if onDone then onDone() end
      return
    end
    local text
    if i == 1 then
      text = Achievements.lines(tier, name, player, toPc)[1]
    else
      local item = tier.items[i - 1]
      toPc[i - 1] = not give(item[1], item[2])
      text = Achievements.lines(tier, name, player, toPc)[i]
    end
    boxes[#boxes + 1] = text
    world:showText(text, function() step(i + 1) end)
  end
  step(1)
  return boxes
end

return Prizes
