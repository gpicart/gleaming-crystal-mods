-- The two hooks of PR 2 (src/Works.lua says which moves cannot work).
--
-- battle.enemy_action: the moves that cannot work are taken out of the list
-- Crystal's AI scores, so the class's own layers (or its random pick, for
-- a class with none) choose among the rest.  When nothing is left the list
-- is Crystal's, untouched: the switch below had its chance first.
--
-- battle.enemy_switch_or_item: runs before the move is chosen.  When no move
-- of the active Pokemon can work it switches to a bench Pokemon that has
-- one, whatever the class's switch style (Gleaming Crystal #753).
local BASE = (...):gsub("%.Moves$", "")
local Works = require(BASE .. ".Works")

local Moves = {}

-- Outside PR 3's hooks (src/Choices.lua, priority 50): this one runs first.
Moves.PRIORITY = 100

-- What the last battles did, for the tests and the simulator.
Moves.stats = { dismissed = {}, stuckSwitches = 0 }

local function count(reason)
  Moves.stats.dismissed[reason] = (Moves.stats.dismissed[reason] or 0) + 1
end

function Moves.actionHook(enabled)
  return function(next, battle)
    if not enabled(battle) or Works.locked(battle) then return next(battle) end
    local ok, gone = Works.split(battle, battle.enemy)
    if #gone == 0 or #ok == 0 then return next(battle) end
    for _, g in ipairs(gone) do count(g.reason) end
    -- Crystal's AI scores battle:usableMoves(enemy); it reads the method off
    -- the battle, so a field on this battle narrows it for this one call.
    local own = rawget(battle, "usableMoves")
    local method = battle.usableMoves
    local enemy = battle.enemy
    battle.usableMoves = function(self, mon)
      if mon == enemy then return ok end
      return method(self, mon)
    end
    local done, chosen = pcall(next, battle)
    battle.usableMoves = own
    if not done then error(chosen, 0) end
    return chosen
  end
end

-- The Pokemon each battle already switched out because nothing worked.
local stuckOut = setmetatable({}, { __mode = "k" })

function Moves.switchHook(enabled)
  return function(next, battle)
    if enabled(battle) and not battle.wild then
      local out = stuckOut[battle] or setmetatable({}, { __mode = "k" })
      local ok, index = pcall(Works.stuckSwitch, battle, out)
      if ok and index then
        out[battle.enemy] = true
        stuckOut[battle] = out
        Moves.stats.stuckSwitches = Moves.stats.stuckSwitches + 1
        return { kind = "switch", index = index }
      end
    end
    return next(battle)
  end
end

return Moves
