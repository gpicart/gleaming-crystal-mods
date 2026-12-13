-- The weekly cup in the game (docs/dev/casual-cup-shiny-plan.md, part 1):
-- the steward put in the Indigo Plateau's Pokemon Center from the Hall of
-- Fame on, his script, and his talk (src/cup/Steward.lua) on the game's
-- menus and party screen.  The battles are pull request 2.
--
-- `deps` (main.lua): game(), store() (the mod's save), exportsOf(id),
-- Patch, warn(msg), S (the engine's shared specials), Mon.
-- Answers the exports: Cup, Steward, day(), open(), record(),
-- saveRecord(r), rule().
local Cup = require((...):gsub("Install$", "Cup"))
local Steward = require((...):gsub("Install$", "Steward"))

local Install = {}

local function sprite(d)
  local sprites = d and (rawget(d, "gen2Sprites") or d.sprites) or {}
  for _, s in ipairs(Steward.SPRITES) do
    if sprites[s] then return s end
  end
  return nil
end

function Install.install(mod, deps)
  local S, Mon = deps.S, deps.Mon
  local function game() return deps.game() end
  local function world() local g = game(); return g and g.world end
  local function day() return Cup.today(deps.exportsOf("gleaming_clock")) end
  local function open()
    local g = game()
    local save = g and g.save
    local okH, HallOfFame = pcall(require, "src.core.gen2.HallOfFame")
    return okH and save ~= nil and HallOfFame.hasEntered(save) and true or false
  end

  -- The steward in the Center's list (or out of it), and his script.
  local function place(mapId)
    local g = game()
    local d = g and g.data
    local maps = d and d.gen2Maps
    if mapId ~= Steward.MAP or type(maps) ~= "table" then return false end
    d.gen2Scripts = d.gen2Scripts or {}
    d.gen2Scripts[Steward.SCRIPT] = Steward.script()
    return Steward.place(maps[Steward.MAP], sprite(d), open())
  end
  local okW, World = pcall(require, "src.world.gen2.World")
  if okW and type(World) == "table" then
    deps.Patch.wrap(World, "setMap", "gleaming_frontier.cup", function(original, self, mapId, ...)
      local g = game()
      if g and self == g.world then
        local ok, err = pcall(place, mapId)
        if not ok then deps.warn("the cup's steward: " .. tostring(err)) end
      end
      return original(self, mapId, ...)
    end)
  end
  -- A save loaded in the Center: the map was set before the mod had the game.
  mod.events:on("game.ready", function()
    local w = world()
    local map = w and w.map
    if map and map.id == Steward.MAP and w.rebuildPeople then
      local ok, changed = pcall(place, map.id)
      if ok and changed then pcall(w.rebuildPeople, w) end
    end
  end)

  -- Kris (Chris) with Gleaming Rivals: the finals' line in RESULTS.
  local function rivalName()
    local r = deps.exportsOf("gleaming_rivals")
    local g = game()
    local save = g and g.save
    if not (r and r.Kris and r.Kris.who and save) then return nil end
    local ok, who = pcall(r.Kris.who, save.player and save.player.gender)
    return ok and type(who) == "table" and who.name or nil
  end

  mod.commands:register(Steward.VERB, function(ctx)
    local vm = ctx and ctx.vm
    local g, w = game(), world()
    if not (vm and w and g.save) then return nil end
    local Breeding = require("src.core.gen2.Breeding")
    Steward.scene({
      say = function(text) vm:showRaw(text) end,
      -- B on the menu is CANCEL.
      menu = function(text, labels)
        local width = 0
        for _, l in ipairs(labels) do width = math.max(width, #l) end
        local header = { left = 0, top = 0, right = width + 3, bottom = #labels * 2 + 1,
          dataFlags = 0x80, cursor = 1, items = labels }
        vm:showRaw(text, true)
        return tonumber(S.block(vm, function(done) w:openScriptMenu(header, "vertical", done) end)) or 0
      end,
      pick = function()
        local slot = S.block(vm, function(done)
          if not w:selectPartyMon("choose", function(index) done(index or false) end) then done(false) end
        end)
        return slot or nil
      end,
      party = g.save.party or {},
      pokemon = g.data and g.data.pokemon or {},
      name = function(m) return Mon.displayName(m) end,
      egg = function(m) return Breeding.isEgg(m) end,
      store = deps.store(),
      day = day(),
      rivalName = rivalName(),
    })
    return nil
  end)

  return {
    Cup = Cup, Steward = Steward, day = day, open = open,
    record = function() return Cup.record(deps.store()) end,
    saveRecord = function(r) Cup.save(deps.store(), r) end,
    rule = function() return Cup.rule(day()) end,
  }
end

return Install
