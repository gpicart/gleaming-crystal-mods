-- Nora's number and her calls in the game (docs/dev/house-plan.md,
-- decision 10; pull request 11).  The rules and the words are
-- src/Phone.lua's.
--
--   NoraPhone.install(mod, deps) -> { number(vm, again), ring(force), due(),
--     hasNumber(), answer() }
--
-- deps: Patch, game() (the game, once ready), on() (the option HOUSE),
-- progress() (Nora's: badges, hof, installed), today() (the garden's day).
--
--   * the contact: a row of the engine's phone_contacts registry (index
--     39, after Gleaming Rivals' Kris); a wrap of the engine's
--     Phone.canDelete keeps it out of Delete;
--   * her number: Nora's talk (src/Agent.lua) asks `number` after the sale
--     and, while it is not in the phone, at every talk after;
--   * the calls: on a step outside (a town or a route), with nothing else
--     going on and 64 steps after the last, the call due rings (the
--     engine's World:receivePhoneCall, as Gleaming Agenda's calls);
--   * calling her: her answer is written when the call opens (a mod
--     command before the line);
--   * the house for sale (src/SaleCall.lua): once Nora is at her desk and
--     the house is not owned, Kris (Gleaming Rivals') or Elm calls to say
--     so, once in a save, on the same steps as her own calls;
--   * with Gleaming Agenda: rows on YOU, the upgrades Nora sells now and
--     the garden's ripe plots.
local base = (...):gsub("NoraPhone$", "")
local Phone = require(base .. "Phone")
local Upgrades = require(base .. "Upgrades")
local Garden = require(base .. "Garden")
local Desk = require(base .. "Desk")
local Room = require(base .. "Room")
local SaleCall = require(base .. "SaleCall")

local NoraPhone = {}

NoraPhone.CALL = "gleaming_house:nora_call"
NoraPhone.CALLEE = "gleaming_house:nora_callee"
NoraPhone.ANSWER = "gleaming_house:nora_answer"
-- Steps between two calls, and from a load to the first.
NoraPhone.GAP = 64
-- Crystal's SFX_REGISTER_PHONE_NUMBER.
NoraPhone.SFX_REGISTER = 147

function NoraPhone.install(mod, deps)
  local function game() return deps.game() end
  local function save() return game() and game().save end
  local function warn(msg) if mod.log and mod.log.warn then mod.log:warn(msg) end end
  local function find(id)
    local found = mod.find and mod.find(id)
    return (found and found.exports) or nil
  end
  local okP, EnginePhone = pcall(require, "src.core.gen2.Phone")
  if not okP then EnginePhone = nil end
  local api = {}

  -- ---------------------------------------------------------- the contact
  if mod.content and mod.content.phone_contacts then
    local ok, err = pcall(function()
      mod.content.phone_contacts:register(Phone.ID, Phone.contact(NoraPhone.CALLEE, Desk.MAP))
    end)
    if not ok then warn("Nora's number is not in the phone book: " .. tostring(err)) end
  end
  if EnginePhone and deps.Patch then
    deps.Patch.wrap(EnginePhone, "canDelete", "gleaming_house.nora_phone", function(original, id, ...)
      if tonumber(id) == Phone.INDEX then return false end
      return original(id, ...)
    end)
  end

  local function hasNumber()
    local s = save()
    return EnginePhone ~= nil and s ~= nil and EnginePhone.hasContact(s, Phone.INDEX) == true
  end
  api.hasNumber = hasNumber

  local function fill(text)
    local s = save()
    local name = s and s.player and s.player.name or "YOU"
    return (text:gsub("{PLAYER}", function() return tostring(name) end))
  end

  -- Her number in Nora's talk.  `again`: the house is already yours (a
  -- phone that was full the day it was bought).
  function api.number(vm, again)
    local s = save()
    if not (EnginePhone and s and vm) or hasNumber() then return end
    local T = Phone.TEXT
    if again and Phone.registered(mod.save) then return end
    local first = not again
    if again then
      -- Said "full" before: offered again only once there is room.
      if not EnginePhone.openSlot(s, Phone.INDEX) then return end
      vm:showRaw(fill(T.again))
    else
      vm:showRaw(fill(T.number))
    end
    local ok, why = EnginePhone.addContact(s, Phone.INDEX)
    if not ok and why ~= "already" then
      if first then vm:showRaw(fill(T.full)) end
      return
    end
    local w = game() and game().world
    if w and w.playSfxNamed then pcall(w.playSfxNamed, w, "Sfx_RegisterPhoneNumber", NoraPhone.SFX_REGISTER) end
    vm:showRaw(fill(T.registered))
    Phone.register(mod.save, deps.progress())
  end

  -- ---------------------------------------------------------- the scripts
  local function scripts()
    local data = game() and game().data
    if not data then return end
    data.gen2Scripts = data.gen2Scripts or {}
    data.gen2Text = data.gen2Text or {}
    data.gen2Text[NoraPhone.ANSWER] = data.gen2Text[NoraPhone.ANSWER] or Phone.TEXT.outNothing
    data.gen2Scripts[NoraPhone.CALLEE] = {
      { op = "modcommand", verb = NoraPhone.ANSWER }, { op = "writetext", text = NoraPhone.ANSWER }, { op = "end" },
    }
  end
  local function open()
    local o = Upgrades.offers(mod.save, deps.progress())
    return o
  end
  function api.answer() return Phone.answerText(open()) end
  if mod.commands then
    mod.commands:register(NoraPhone.ANSWER, function()
      local data = game() and game().data
      if data then
        data.gen2Text = data.gen2Text or {}
        data.gen2Text[NoraPhone.ANSWER] = api.answer()
      end
      return nil
    end)
  end

  -- ---------------------------------------------------------- the calls
  local function due()
    if not (deps.on() and Upgrades.owned(mod.save) and hasNumber()) then return {} end
    return Phone.due(mod.save, deps.progress())
  end
  api.due = due

  local sinceCall = 0
  -- Any call (another mod's, Crystal's) restarts the count (src/CallGap.lua).
  local CallGap = require(base .. "CallGap")
  CallGap.install()
  local callGap = CallGap.new()
  -- `force`: wherever the player is (the debug tab's, the drivers').
  function api.ring(force)
    local g = game()
    local world = g and g.world
    if not (world and world.map and world.vm) then return false end
    local keys = due()
    if #keys == 0 then return false end
    if not force then
      if world:busy() or world:scriptRunning() or world.queuedScript then return false end
      if g.stack and g.overworld and g.stack:top() ~= g.overworld then return false end
      local okM, Map = pcall(require, "src.world.gen2.Map")
      if not (okM and Map.isOutside(world.map.def or {})) then return false end
    end
    local data = g.data
    data.gen2Text = data.gen2Text or {}
    data.gen2Scripts = data.gen2Scripts or {}
    data.gen2Text[NoraPhone.CALL] = Phone.callText(keys)
    data.gen2Scripts[NoraPhone.CALL] = { { op = "writetext", text = NoraPhone.CALL }, { op = "end" } }
    Phone.markTold(mod.save, keys)
    sinceCall = 0
    world:receivePhoneCall({ contact = Phone.INDEX, scriptKey = NoraPhone.CALL })
    return true
  end

  -- The house for sale: Kris's or Elm's call (src/SaleCall.lua).
  local function saleTold() return mod.save and mod.save:get(SaleCall.SAVE) == true end
  local function markSale() if mod.save then mod.save:set(SaleCall.SAVE, true) end end
  local function saleCaller(s)
    local rx = find("gleaming_rivals") or {}
    local holds = {
      elm = function() return EnginePhone ~= nil and EnginePhone.hasContact(s, SaleCall.ELM) == true end,
      kris = function() return type(rx.hasNumber) == "function" and rx.hasNumber(s) == true end,
    }
    return SaleCall.who(function(key) return holds[key] ~= nil and holds[key]() end,
      { kris = rx.Kris and rx.Kris.PHONE_INDEX })
  end
  -- Answers true when it rang; `force`: wherever the player is.
  function api.ringSale(force)
    local g = game()
    local world = g and g.world
    local s = save()
    if not (world and world.map and world.vm and s) then return false end
    local owned = Upgrades.owned(mod.save)
    if SaleCall.moot(owned, saleTold()) then markSale() return false end
    local here = Upgrades.noraHere(deps.on(), mod.save, deps.progress().badges)
    if not SaleCall.due(here, owned, saleTold()) then return false end
    if not force then
      if world:busy() or world:scriptRunning() or world.queuedScript then return false end
      if g.stack and g.overworld and g.stack:top() ~= g.overworld then return false end
      local okM, Map = pcall(require, "src.world.gen2.Map")
      if not (okM and Map.isOutside(world.map.def or {})) then return false end
    end
    local who = saleCaller(s)
    if not who then return false end
    local rows, texts = SaleCall.script(who)
    local data = g.data
    data.gen2Text = data.gen2Text or {}
    data.gen2Scripts = data.gen2Scripts or {}
    for k, v in pairs(texts) do data.gen2Text[k] = v end
    data.gen2Scripts[SaleCall.KEY] = rows
    markSale()
    sinceCall = 0
    world:receivePhoneCall({ contact = who.contact, scriptKey = SaleCall.KEY })
    return true, who.key
  end

  if mod.events then
    mod.events:on("world.stepped", function()
      if callGap.rang(game() and game().world) then sinceCall = 0 return end
      sinceCall = sinceCall + 1
      if sinceCall < NoraPhone.GAP then return end
      local ok, err = pcall(api.ring)
      if not ok then warn("Nora's call failed: " .. tostring(err)) end
      if ok and sinceCall >= NoraPhone.GAP then
        local okS, errS = pcall(api.ringSale)
        if not okS then warn("The house-for-sale call failed: " .. tostring(errS)) end
      end
    end)
  end

  -- ---------------------------------------------------------- the AGENDA
  local agendaAdded = false
  local function agenda()
    local a = find("gleaming_agenda")
    if agendaAdded or not (a and a.API == 1 and type(a.add) == "function") then return end
    agendaAdded = true
    a.add({ id = "gleaming_house.upgrades", kind = "row", page = "you", rows = function()
      if not (deps.on() and Upgrades.owned(mod.save)) then return nil end
      local n = #open()
      if n == 0 then return nil end
      return { icon = "market", title = "House upgrades", detail = "Nora - Goldenrod Dept.Store", count = n,
        map = Desk.MAP }
    end })
    a.add({ id = "gleaming_house.garden", kind = "row", page = "you", rows = function()
      if not (deps.on() and Upgrades.owned(mod.save)) then return nil end
      local ripe = Garden.counts(mod.save, deps.today())
      if ripe == 0 then return nil end
      return { icon = "lucky", title = "Garden", detail = ripe == 1 and "A plot is ripe" or (ripe .. " plots are ripe"),
        count = ripe, map = Room.TOWN }
    end })
  end

  if mod.events then
    mod.events:on("game.ready", function()
      pcall(scripts)
      pcall(agenda)
      sinceCall = 0
    end)
  end
  api.scripts = scripts

  return api
end

return NoraPhone
