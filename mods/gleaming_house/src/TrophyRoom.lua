-- The trophy case in the game (docs/dev/house-plan.md, decision 9; pull
-- request 11): the mod command the table's TROPHIES and the case itself
-- run.  With gleaming_ui the case's screen (src/TrophyCase.lua); without
-- it a line in the text box: how many trophies are won.
--
--   TrophyRoom.install(mod, deps) -> { states(), env() }
--
-- deps: Room, game() (the game, once ready).
local base = (...):gsub("TrophyRoom$", "")
local Trophies = require(base .. "Trophies")
local TrophyCase = require(base .. "TrophyCase")
local Nora = require(base .. "Nora")

local TrophyRoom = {}

function TrophyRoom.install(mod, deps)
  local Room = deps.Room
  local function game() return deps.game() end
  local function find(id)
    local found = mod.find and mod.find(id)
    return (found and found.exports) or nil
  end
  local function env()
    local g = game()
    local save = g and g.save
    local records = find("gleaming_records")
    if records and type(records.marks) ~= "function" then records = nil end
    return { save = save, data = g and g.data, hof = Nora.hof(save), badges = Nora.badges(save), records = records }
  end
  local function states() return Trophies.state(env()) end

  local function S() return require("src.script.gen2.Specials").shared end
  if mod.commands then
    mod.commands:register(Room.TROPHIES, function(ctx)
      local vm = ctx and ctx.vm
      local g = game()
      if not vm then return nil end
      local list = states()
      local kit = find("gleaming_ui")
      if not (g and g.stack and kit and kit.Draw) then
        local won = Trophies.wonCount(list)
        vm:showRaw(("The TROPHY CASE.\n%d of %d\vtrophies won."):format(won, #list))
        return nil
      end
      S().block(vm, function(done)
        g.stack:push(TrophyCase.new(g, { kit = kit, states = list, onClose = function() done(0) end }))
      end)
      return nil
    end)
    -- The Champion Photo: the PC's Hall of Fame view (CenterPcMenu's).
    mod.commands:register(Room.PHOTO, function(ctx)
      local vm = ctx and ctx.vm
      local g = game()
      if not (vm and g and g.stack) then return nil end
      S().block(vm, function(done)
        local okS, Screens = pcall(require, "src.ui.Screens")
        if not okS then return done(0) end
        local ok = pcall(Screens.push, g, "Gen2HallOfFame", { save = g.save, mode = "view",
          onDone = function() g.stack:pop() done(0) end })
        if not ok then done(0) end
      end)
      return nil
    end)
  end

  return { states = states, env = env }
end

return TrophyRoom
