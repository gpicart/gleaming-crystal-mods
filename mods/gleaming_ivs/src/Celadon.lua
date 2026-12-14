-- Puts the caps and the Hyper Trainer in the game (src/Caps.lua,
-- src/HyperTrainer.lua): the two items, the man in Celadon Mansion 2F and
-- his talk; and, when no installed mod gives caps, a BOTTLE CAP among
-- Goldenrod Game Corner's prizes (src/Prize.lua).
--
--   Celadon.install(mod, deps)
--
-- deps: Patch, exports (this mod's: get, set, MAX), game() (the running
-- game or nil), capsElsewhere() (true when a mod that gives caps is
-- installed: Gleaming Frontier's BP shop).
local base = (...):gsub("Celadon$", "")
local Caps = require(base .. "Caps")
local HyperTrainer = require(base .. "HyperTrainer")
local ListBox = require(base .. "ListBox")
local Prize = require(base .. "Prize")

local Celadon = {}

Celadon.SCRIPT = "gleaming_ivs:hyper_trainer"
Celadon.TALK = "gleaming_ivs:hyper_trainer_talk"

function Celadon.install(mod, deps)
  local game = deps.game
  local self = { last = nil }

  -- ------------------------------------------------------------ the items
  local template = mod.content.items:get(Caps.TEMPLATE)
  for _, entry in ipairs(Caps.LIST) do
    mod.content.items:register(entry.id, Caps.item(template, entry))
  end

  -- ------------------------------------------------------------ the man
  local function sprite(data)
    for _, s in ipairs(HyperTrainer.SPRITES) do
      if data.gen2Sprites and data.gen2Sprites[s] then return s end
    end
    return nil
  end

  local function where()
    local ok, GameVersion = pcall(require, "src.core.GameVersion")
    return HyperTrainer.placeFor(ok and GameVersion.get() or "crystal")
  end

  local function place(mapId)
    local g = game()
    local data = g and g.data
    local maps = data and data.gen2Maps
    local at = where()
    local def = type(maps) == "table" and maps[at.map]
    if type(def) ~= "table" or mapId ~= at.map then return end
    def.objects = def.objects or {}
    for _, o in ipairs(def.objects) do
      if type(o) == "table" and o.gleamingIvs == "hyper_trainer" then return end
    end
    local s = sprite(data)
    if not s then return end
    data.gen2Scripts = data.gen2Scripts or {}
    data.gen2Scripts[Celadon.SCRIPT] = {
      { op = "faceplayer" },
      { op = "opentext" },
      { op = "modcommand", verb = Celadon.TALK, args = {} },
      { op = "closetext" },
      { op = "end" },
    }
    local n = 0
    for _, other in ipairs(def.objects) do n = math.max(n, other.index or 0) end
    table.insert(def.objects, {
      index = n + 1, type = 0, sprite = s, movement = at.npc.movement,
      x = at.npc.x, y = at.npc.y, radius = { x = 0, y = 0 }, hours = { -1, -1 },
      palette = 0, sight = 0, eventFlag = 0xFFFF, scriptKey = Celadon.SCRIPT,
      gleamingIvs = "hyper_trainer",
    })
  end

  -- ------------------------------------------------------------ the prize
  local function prize(mapId)
    if mapId ~= Prize.MAP or self.prize ~= nil then return end
    if deps.capsElsewhere and deps.capsElsewhere() then self.prize = false return end
    local g = game()
    local data = g and g.data
    local cap = data and data.items and data.items[Caps.BOTTLE]
    if not (cap and cap.index and data.gen2Scripts) then return end
    self.prize = Prize.apply(data.gen2Scripts, data.gen2Maps, cap.index, Prize.COINS)
    if not self.prize and mod.log then mod.log:warn("no prize counter found in %s", Prize.MAP) end
  end

  local okW, World = pcall(require, "src.world.gen2.World")
  if okW and type(World) == "table" then
    deps.Patch.wrap(World, "setMap", "gleaming_ivs.hyper_trainer", function(original, w, mapId, ...)
      local g = game()
      if g and w == g.world then
        local ok, err = pcall(place, mapId)
        if not ok and mod.log then mod.log:warn("hyper trainer: %s", tostring(err)) end
        ok, err = pcall(prize, mapId)
        if not ok and mod.log then mod.log:warn("prize: %s", tostring(err)) end
      end
      return original(w, mapId, ...)
    end)
  end
  -- A save loaded in the room: the map was set before the mod had the game.
  mod.events:on("game.ready", function()
    local g = game()
    local world = g and g.world
    local map = world and world.map
    if map and map.id == where().map and world.rebuildPeople then
      pcall(place, map.id)
      pcall(world.rebuildPeople, world)
    end
    if map then pcall(prize, map.id) end
  end)

  -- ------------------------------------------------------------ the talk
  mod.commands:register(Celadon.TALK, function(ctx)
    local vm = ctx and ctx.vm
    local g = game()
    if not (vm and g and g.save) then return nil end
    local S = require("src.script.gen2.Specials").shared
    local Bag = require("src.inventory.Bag")
    local ex = deps.exports
    local env = {
      max = ex.MAX,
      say = function(text) vm:showRaw(text) end,
      ask = function(text, labels) return ListBox.ask(g, S, vm, text, labels) end,
      count = function(item) return (g.save.inventory and g.save.inventory[item]) or 0 end,
      take = function(item) Bag.remove(g.save, item, 1, g.data) end,
      pickMon = function()
        local _, mon = S.selectMon(vm, "choose")
        return type(mon) == "table" and mon or nil
      end,
      get = function(mon) return ex.get(mon, g.data) end,
      set = function(mon, ivs) return ex.set(mon, ivs, g.data) end,
      name = function(mon)
        local def = g.data.pokemon and g.data.pokemon[mon.species]
        return mon.nickname or (def and def.name) or tostring(mon.species)
      end,
    }
    self.last = HyperTrainer.talk(env)
    return nil
  end)

  return self
end

return Celadon
