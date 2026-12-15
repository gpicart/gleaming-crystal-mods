-- Puts the caps and the Hyper Trainer in the game (src/Caps.lua,
-- src/HyperTrainer.lua): the two items, the man in Goldenrod's Pokemon
-- Center and his talk (his cap mart with CASUAL); and, when no installed
-- mod gives caps, a BOTTLE CAP among Goldenrod Game Corner's prizes
-- (src/Prize.lua).
--
--   Goldenrod.install(mod, deps)
--
-- He stands there only with CASUAL and Whitney's PLAINBADGE
-- (HyperTrainer.open); the map is checked each time it is entered.
--
-- deps: Patch, exports (this mod's: get, set, MAX), game() (the running
-- game or nil), capsElsewhere() (true when a mod that gives caps is
-- installed: Gleaming Frontier's BP shop), casual() (Gleaming Comforts'
-- CASUAL row is on).
local base = (...):gsub("Goldenrod$", "")
local Caps = require(base .. "Caps")
local HyperTrainer = require(base .. "HyperTrainer")
local ListBox = require(base .. "ListBox")
local Prize = require(base .. "Prize")
local Call = require(base .. "Call")

local Goldenrod = {}

Goldenrod.SCRIPT = "gleaming_ivs:hyper_trainer"
Goldenrod.TALK = "gleaming_ivs:hyper_trainer_talk"

function Goldenrod.install(mod, deps)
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
    -- Only with CASUAL and the PLAINBADGE: taken off the map otherwise.
    local open = HyperTrainer.open(g.save, deps.casual and deps.casual())
    for i = #def.objects, 1, -1 do
      local o = def.objects[i]
      if type(o) == "table" and o.gleamingIvs == "hyper_trainer" then
        if open then return end
        table.remove(def.objects, i)
      end
    end
    if not open then return end
    local s = sprite(data)
    if not s then return end
    data.gen2Scripts = data.gen2Scripts or {}
    data.gen2Scripts[Goldenrod.SCRIPT] = {
      { op = "faceplayer" },
      { op = "opentext" },
      { op = "modcommand", verb = Goldenrod.TALK, args = {} },
      { op = "closetext" },
      { op = "end" },
    }
    local n = 0
    for _, other in ipairs(def.objects) do n = math.max(n, other.index or 0) end
    table.insert(def.objects, {
      index = n + 1, type = 0, sprite = s, movement = at.npc.movement,
      x = at.npc.x, y = at.npc.y, radius = { x = 0, y = 0 }, hours = { -1, -1 },
      palette = HyperTrainer.PALETTE, sight = 0, eventFlag = 0xFFFF, scriptKey = Goldenrod.SCRIPT,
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

  -- ------------------------------------------------------------ his mart
  -- The engine's own STANDARD mart on the caps, at his prices (the rows'
  -- price only: the items keep theirs, 0).
  local okM, MartMenu = pcall(require, "src.ui.gen2.MartMenu")
  if okM and type(MartMenu) == "table" then
    deps.Patch.wrap(MartMenu, "new", "gleaming_ivs.caps_mart", function(original, g, opts, ...)
      local menu = original(g, opts, ...)
      if type(opts) == "table" and opts.gleamingCaps and type(menu) == "table" and type(menu.entries) == "table" then
        for _, e in ipairs(menu.entries) do e.price = HyperTrainer.PRICES[e.id] or e.price end
      end
      return menu
    end)
  end
  local function shop(vm, S)
    local g = game()
    if not (g and g.stack and g.data) then return end
    local list = {}
    for _, entry in ipairs(Caps.LIST) do
      if g.data.items and g.data.items[entry.id] then list[#list + 1] = entry.id end
    end
    S.block(vm, function(done)
      require("src.ui.Screens").push(g, "Gen2MartMenu", {
        save = g.save, items = g.data.items, marts = { lists = { list }, default = list },
        martType = 0, martId = 0, text = g.world and g.world.text, gleamingCaps = true,
        onClose = function()
          g.stack:pop()
          done()
        end,
      })
    end)
  end

  -- ------------------------------------------------------------ the talk
  mod.commands:register(Goldenrod.TALK, function(ctx)
    local vm = ctx and ctx.vm
    local g = game()
    if not (vm and g and g.save) then return nil end
    local S = require("src.script.gen2.Specials").shared
    local Bag = require("src.inventory.Bag")
    local ex = deps.exports
    local env = {
      max = ex.MAX,
      casual = function() return deps.casual and deps.casual() or false end,
      shop = function() shop(vm, S) end,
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

  -- ------------------------------------------------------------ the call
  -- Once in a save, on a step outside with nothing else going on, once he
  -- is there (src/Call.lua): Kris, else Elm.
  local sinceCall = Call.GAP
  -- Any call (another mod's, Crystal's) restarts the count (src/CallGap.lua).
  local CallGap = require(base .. "CallGap")
  CallGap.install()
  local callGap = CallGap.new()
  local function told()
    return mod.save and mod.save:get("told_" .. Call.ID) == true
  end
  -- Nothing on screen, outside: a call can ring now (nil, or why not).
  local function busy(g, world)
    if world:busy() or world:scriptRunning() or world.queuedScript then return "busy" end
    if g.stack and g.overworld and g.stack:top() ~= g.overworld then return "a screen is open" end
    local okMap, Map = pcall(require, "src.world.gen2.Map")
    if not (okMap and Map.isOutside(world.map.def or {})) then return "inside" end
    return nil
  end
  -- Kris (Gleaming Rivals', with the number held), else Elm.
  local function caller(save)
    local rivals = mod.find and mod.find("gleaming_rivals")
    local rx = rivals and rivals.exports or {}
    local Phone = require("src.core.gen2.Phone")
    local holds = {
      elm = function() return Phone.hasContact(save, Call.ELM) end,
      kris = function() return type(rx.hasNumber) == "function" and rx.hasNumber(save) == true end,
    }
    return Call.who(function(key) return holds[key] ~= nil and holds[key]() end,
      { kris = rx.Kris and rx.Kris.PHONE_INDEX })
  end
  local function notYet(save)
    if told() then return "told" end
    if not HyperTrainer.open(save, deps.casual and deps.casual()) then return "not there" end
    return nil
  end
  local function ring()
    local g = game()
    local world = g and g.world
    local save = g and g.save
    if not (world and world.map and world.vm and save) then return nil, "no world" end
    local why = notYet(save)
    if why then return nil, why end
    why = busy(g, world)
    if why then return nil, why end
    local who = caller(save)
    sinceCall = 0
    if not who then return nil, "nobody to call" end
    local efficient = mod.find ~= nil and mod.find("gleaming_evs") ~= nil
    local rows, texts = Call.script(who.key, efficient)
    local data = g.data
    data.gen2Text = data.gen2Text or {}
    data.gen2Scripts = data.gen2Scripts or {}
    for k, v in pairs(texts) do data.gen2Text[k] = v end
    local key = Call.KEY .. ":" .. Call.ID
    data.gen2Scripts[key] = rows
    if mod.save then mod.save:set("told_" .. Call.ID, true) end
    self.called = who.key
    return world:receivePhoneCall({ contact = who.contact, scriptKey = key }), who.key
  end
  self.ring = ring
  mod.events:on("world.stepped", function()
    if callGap.rang(game() and game().world) then sinceCall = 0 return end
    sinceCall = sinceCall + 1
    if sinceCall < Call.GAP then return end
    local ok, err = pcall(ring)
    if not ok and mod.log then mod.log:warn("call: %s", tostring(err)) end
  end)

  return self
end

return Goldenrod
