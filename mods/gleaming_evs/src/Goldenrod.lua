-- Puts Mr. Efficient (src/Efficient.lua) in Goldenrod's Pokemon Center and
-- runs his talk with the game: the party menu, the editor (src/Effort.lua),
-- the money.  The editor is drawn with Gleaming UI's kit, so without
-- Gleaming UI he is not there; nor without CASUAL and the PLAINBADGE
-- (Efficient.open).  Without Gleaming IVs (whose call names him) the call
-- that says he is there is this file's (src/Call.lua).
--
--   Goldenrod.install(mod, deps)
--
-- deps: Patch, exports (this mod's: get, set), game() (the running game or
-- nil), kit() (Gleaming UI's exports or nil), price(n) (CASUAL's price,
-- Gleaming Comforts), casual() (CASUAL is on), scope() (false while Gleaming Unlocks' STAT SCOPE is
-- missing).
local base = (...):gsub("Goldenrod$", "")
local Efficient = require(base .. "Efficient")
local Effort = require(base .. "Effort")
local Call = require(base .. "Call")

local Goldenrod = {}

Goldenrod.SCRIPT = "gleaming_evs:mr_efficient"
Goldenrod.TALK = "gleaming_evs:mr_efficient_talk"
Goldenrod.TAG = "mr_efficient"

function Goldenrod.install(mod, deps)
  local game = deps.game
  local self = { last = nil }

  local function sprite(data)
    for _, s in ipairs(Efficient.SPRITES) do
      if data.gen2Sprites and data.gen2Sprites[s] then return s end
    end
    return nil
  end

  -- Puts him on the map once; nothing without Gleaming UI.
  local function place(mapId)
    local g = game()
    local data = g and g.data
    local maps = data and data.gen2Maps
    local def = type(maps) == "table" and maps[Efficient.MAP]
    if type(def) ~= "table" or mapId ~= Efficient.MAP then return end
    def.objects = def.objects or {}
    -- Only with Gleaming UI, CASUAL and the PLAINBADGE: off the map otherwise.
    local open = deps.kit and deps.kit() and Efficient.open(g.save, deps.casual and deps.casual())
    for i = #def.objects, 1, -1 do
      local o = def.objects[i]
      if type(o) == "table" and o.gleamingEvs == Goldenrod.TAG then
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
      index = n + 1, type = 0, sprite = s, movement = Efficient.NPC.movement,
      x = Efficient.NPC.x, y = Efficient.NPC.y, radius = { x = 0, y = 0 }, hours = { -1, -1 },
      palette = Efficient.PALETTE, sight = 0, eventFlag = 0xFFFF, scriptKey = Goldenrod.SCRIPT,
      gleamingEvs = Goldenrod.TAG,
    })
  end
  self.place = place

  local okW, World = pcall(require, "src.world.gen2.World")
  if okW and type(World) == "table" then
    deps.Patch.wrap(World, "setMap", "gleaming_evs.mr_efficient", function(original, w, mapId, ...)
      local g = game()
      if g and w == g.world then
        local ok, err = pcall(place, mapId)
        if not ok and mod.log then mod.log:warn("mr. efficient: %s", tostring(err)) end
      end
      return original(w, mapId, ...)
    end)
  end
  -- A save loaded in the center: the map was set before the mod had the game.
  mod.events:on("game.ready", function()
    local g = game()
    local world = g and g.world
    local map = world and world.map
    if map and map.id == Efficient.MAP and world.rebuildPeople then
      pcall(place, map.id)
      pcall(world.rebuildPeople, world)
    end
  end)

  mod.commands:register(Goldenrod.TALK, function(ctx)
    local vm = ctx and ctx.vm
    local g = game()
    local kit = deps.kit and deps.kit()
    if not (vm and g and g.save and g.stack and kit) then return nil end
    local S = require("src.script.gen2.Specials").shared
    local ex = deps.exports
    local player = g.save.player or {}
    local env = {
      say = function(text) vm:showRaw(text) end,
      yesNo = function(text)
        S.showRawHeld(vm, text)
        return coroutine.yield({ kind = "yesorno" }) and true or false
      end,
      scope = deps.scope,
      price = deps.price,
      money = function() return tonumber(player.money) or 0 end,
      pay = function(n)
        player.money = math.max(0, (tonumber(player.money) or 0) - n)
        local w = g.world
        if w and w.playSfxNamed then pcall(w.playSfxNamed, w, "Sfx_Transaction") end
      end,
      pickMon = function()
        local _, mon = S.selectMon(vm, "choose")
        return type(mon) == "table" and mon or nil
      end,
      get = function(mon) return ex.get(mon, g.data) end,
      set = function(mon, evs) return ex.set(mon, evs, nil, g.data) end,
      name = function(mon)
        local def = g.data.pokemon and g.data.pokemon[mon.species]
        return mon.nickname or (def and def.name) or tostring(mon.species)
      end,
    }
    function env.edit(mon, current)
      -- What the edited EVs would give: worked out on a copy.
      local function preview(e)
        local copy = {}
        for k, v in pairs(mon) do copy[k] = v end
        copy.stats = nil
        local ok = pcall(ex.set, copy, e, nil, g.data)
        return ok and copy.stats or mon.stats
      end
      local picked = S.block(vm, function(done)
        g.stack:push(Effort.new(g, { kit = kit, name = env.name(mon):upper(), level = mon.level,
          evs = current, base = mon.stats, stats = preview, onDone = function(e) done({ evs = e }) end }))
      end) or {}
      return picked.evs
    end
    self.last = Efficient.talk(env)
    return nil
  end)

  -- Once in a save, on a step outside, once he is there, when Gleaming IVs
  -- (whose call names him) is not installed: Kris, else Elm.
  local sinceCall = Call.GAP
  -- Any call (another mod's, Crystal's) restarts the count (src/CallGap.lua).
  local CallGap = require(base .. "CallGap")
  CallGap.install()
  local callGap = CallGap.new()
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
    if deps.ivs and deps.ivs() then return "gleaming_ivs calls" end
    if mod.save and mod.save:get("told_" .. Call.ID) == true then return "told" end
    if not (deps.kit and deps.kit() and Efficient.open(save, deps.casual and deps.casual())) then
      return "not there"
    end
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
    local rows, texts = Call.script(who.key)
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
