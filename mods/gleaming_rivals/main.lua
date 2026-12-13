-- Gleaming Rivals: rivals for Pokemon Crystal beside Silver
-- (docs/dev/rivals-plan.md).  The first is Kris (src/Kris.lua): the
-- protagonist the player did not choose, at home next door in New Bark
-- Town, with a number that cannot be deleted and a line that follows the
-- badges, in person and on the phone.
--
-- The object, its scripts and texts follow the save's player: they are put
-- in place again on every map entered.
--
-- Kris in Elm's lab (src/Lab.lua): walks in at Elm's "choose", takes the
-- ball weak against the player's, battles at the door, gives the number and
-- a Potion; the lab and the house are set before each map is built (a wrap
-- of World.setMap), the flags in Crystal's event table.
--
-- Kris on the way (src/Meetings.lua): meetings 2 to 5 start when the
-- player steps on their cells (a wrap of World.tryCoordScript), one at a
-- time.
--
-- Cap and Laser as trainers (src/CapLaserTrainer.lua, src/CapLaserTeams.lua;
-- docs/dev/cap-laser-plan.md): Gleaming Crystal's two rivals, their story
-- teams with Crystal stand-ins for the moves Gleaming Moveset adds.
--
-- Kris as a trainer (src/KrisTrainer.lua, src/KrisTeams.lua): the classes
-- KRIS and CHRIS (the portrait is Crystal's own picture of that
-- protagonist), eight meetings, nicknames and abilities; the first meeting
-- is kept out of Gleaming Scaling and Gleaming Difficulty, like Silver's
-- first battle.  The number is a contact of the
-- engine's phone_contacts registry; a wrap of Phone.canDelete keeps it out
-- of Delete.
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Kris = require(src .. "Kris")
  local KrisTeams = require(src .. "KrisTeams")
  local KrisTrainer = require(src .. "KrisTrainer")
  local CapLaserTeams = require(src .. "CapLaserTeams")
  local CapLaserTrainer = require(src .. "CapLaserTrainer")
  local Lab = require(src .. "Lab")
  local Meetings = require(src .. "Meetings")
  local Phone = require("src.core.gen2.Phone")
  local exports = mod.exports or {}
  mod.exports = exports
  local function warn(msg) if mod.log and mod.log.warn then mod.log:warn(msg) end end
  local game

  exports.API = 1
  exports.Kris = Kris
  exports.Lab = Lab
  exports.Meetings = Meetings
  local function gender()
    return game and game.save and game.save.player and game.save.player.gender
  end
  local FlagIds = require("src.core.gen2.FlagIds")
  local function eventIds()
    local data = game and game.data
    local ok, ids = pcall(FlagIds.events, data and data.gen2Constants)
    return ok and ids or {}
  end
  local function event(id)
    local events = game and game.world and game.world.events
    return id ~= nil and events ~= nil and events:get(id) == true
  end
  -- Where Kris is in the story: walked into the lab, the player has a
  -- starter, the battle is over.
  local function labState()
    return {
      met = event(Lab.FLAG_MET),
      got = event(eventIds().EVENT_GOT_A_POKEMON_FROM_ELM or Lab.EVENT_GOT_A_POKEMON),
      done = event(Lab.FLAG_DONE),
    }
  end
  exports.labState = labState
  -- The objects' flags for the state: Kris is in the lab only once they
  -- walked in, at home once the player has a starter and the lab is behind.
  local function syncFlags()
    local events = game and game.world and game.world.events
    if not events then return end
    local st = labState()
    if not st.met then events:set(Lab.FLAG_HIDDEN, true) end
    -- A meeting's Kris shows only inside its script.
    for _, n in ipairs(Meetings.ORDER) do events:set(Meetings.hiddenFlag(n), true) end
    events:set(Kris.FLAG_AWAY, not (st.got and (not st.met or st.done)))
  end
  -- Kris's song: the class's encounter music, as a playmusic id.
  local function musicId()
    local data = game and game.data
    local classes = data and data.trainers and data.trainers.classes
    local class = classes and classes[KrisTrainer.classFor(gender())]
    local order = data and data.audio and data.audio.musicOrder
    for i, name in ipairs(order or {}) do
      if class and name == class.encounterMusic then return i - 1 end
    end
    return nil
  end
  local function specialId(name)
    local order = game and game.data and game.data.gen2Constants and game.data.gen2Constants.specialOrder
    for i, n in ipairs(order or {}) do if n == name then return i - 1 end end
    return nil
  end
  local function placeKris()
    local data = game and game.data
    if not data then return end
    pcall(syncFlags)
    local ok, err = pcall(Kris.apply, data, gender())
    if not ok then warn("Kris is not at home: " .. tostring(err)) end
    local c = Phone.CONTACTS[Kris.PHONE_INDEX]
    if c then c.name = Kris.who(gender()).name end
    local okLab, lab = pcall(Lab.apply, data, Kris.who(gender()), {
      music = musicId(), phone = Kris.PHONE_INDEX, heal = specialId("HealParty"), state = labState(),
    })
    if not okLab then warn("Kris is not in Elm's lab: " .. tostring(lab)) end
    local okMeet, meet = pcall(Meetings.apply, data, Kris.who(gender()), { music = musicId() })
    if not okMeet then warn("Kris's meetings are off: " .. tostring(meet)) end
  end

  if mod.content and mod.content.phone_contacts then
    local ok, err = pcall(function()
      mod.content.phone_contacts:register(Kris.PHONE_ID, Kris.contact())
    end)
    if not ok then warn("Kris's number is not in the phone book: " .. tostring(err)) end
  end

  -- The two trainer classes, registered before the game reads its rosters.
  exports.KrisTeams, exports.KrisTrainer = KrisTeams, KrisTrainer
  if mod.content and mod.content.trainers then
    local ok, err = pcall(KrisTrainer.register, mod.content.trainers)
    if not ok then warn("Kris is not a trainer: " .. tostring(err)) end
    local okCL, errCL = pcall(CapLaserTrainer.register, mod.content.trainers)
    if not okCL then warn("Cap and Laser are not trainers: " .. tostring(errCL)) end
  end
  exports.CapLaserTeams, exports.CapLaserTrainer = CapLaserTeams, CapLaserTrainer
  -- Cap's or Laser's member for battle `n` (key "cap" or "laser").
  function exports.rivalMember(key, n) return CapLaserTrainer.member(key, n) end

  local JOHTO = { "ZEPHYR", "HIVE", "PLAIN", "FOG", "STORM", "MINERAL", "GLACIER", "RISING" }
  local KANTO = { "BOULDER", "CASCADE", "THUNDER", "RAINBOW", "SOUL", "MARSH", "VOLCANO", "EARTH" }
  local EngineFlags = require("src.core.gen2.EngineFlags")
  -- Badges through the world: they live in save.player, not the flag table.
  local function badge(name)
    local world = game and game.world
    local ok, id = pcall(EngineFlags.id, "ENGINE_" .. name .. "BADGE")
    if not (ok and id and world and world.engineFlag) then return false end
    return world:engineFlag(id) == true
  end
  local function beatLeague()
    local world = game and game.world
    local events = world and world.events
    local ok, ids = pcall(FlagIds.events, game.data.gen2Constants)
    local id = ok and ids and ids.EVENT_BEAT_ELITE_FOUR
    return id ~= nil and events ~= nil and events:get(id) == true
  end
  -- 0 before the number is given, else the line's number (Kris.TIERS).
  local function krisState()
    local save = game and game.save
    if not (save and Phone.hasContact(save, Kris.PHONE_INDEX)) then return 0 end
    local function count(list)
      local n = 0
      for _, b in ipairs(list) do if badge(b) then n = n + 1 end end
      return n
    end
    local tier = Kris.tier(count(JOHTO), count(KANTO), beatLeague())
    for i, name in ipairs(Kris.TIERS) do if name == tier then return i end end
    return 1
  end
  exports.krisState = krisState
  -- Kris's number is held (for gleaming_agenda's calls).
  function exports.hasNumber(save)
    save = save or (game and game.save)
    return save ~= nil and Phone.hasContact(save, Kris.PHONE_INDEX)
  end

  if mod.commands then
    mod.commands:register(Kris.STATE, function(ctx)
      local vm = ctx and ctx.vm
      local ok, v = pcall(krisState)
      if vm then vm.scriptVar = ok and v or 0 end
      return nil
    end)
  end

  -- Kris's class and member for meeting `n`, with the starter Kris took
  -- and the difficulty: { class = index, member = number, id = member id }.
  local function difficulty()
    local d = mod.find and mod.find("gleaming_difficulty")
    local ex = d and d.exports
    return ex and type(ex.difficulty) == "function" and ex.difficulty() or nil
  end
  function exports.member(n)
    local ids = eventIds()
    local function got(name) return event(ids["EVENT_GOT_" .. name .. "_FROM_ELM"]) end
    return KrisTrainer.member(n, gender(), got, difficulty())
  end

  if mod.commands then
    -- Which ball Kris takes: the one weak against the player's.
    mod.commands:register(Lab.PICK, function(ctx)
      local vm = ctx and ctx.vm
      local ids = eventIds()
      local mine = KrisTrainer.playerStarter(function(name)
        return event(ids["EVENT_GOT_" .. name .. "_FROM_ELM"])
      end)
      if vm then vm.scriptVar = Lab.ballFor(KrisTeams.krisStarter(mine or "")) end
      return nil
    end)
    -- The first battle: meeting 1's team.
    mod.commands:register(Lab.BATTLE, function(ctx)
      local vm = ctx and ctx.vm
      local m = exports.member(1)
      if vm and m and m.member and vm.lookupTrainer then
        vm.trainer = vm:lookupTrainer(m.class, m.member)
      end
      return nil
    end)
  end

  -- The meetings' conditions (src/Meetings.lua): badges and story events.
  local function anyEvent(...)
    local ids = eventIds()
    for _, name in ipairs({ ... }) do
      if event(ids[name]) then return true end
    end
    return false
  end
  local HOLDS = {
    [2] = function() return badge("ZEPHYR") end,
    [3] = function() return badge("HIVE") end,
    [4] = function() return anyEvent("EVENT_RELEASED_THE_BEASTS") end,
    [5] = function() return anyEvent("EVENT_DECIDED_TO_HELP_LANCE", "EVENT_REFUSED_TO_HELP_LANCE_AT_LAKE_OF_RAGE") end,
    [6] = function() return badge("RISING") end,
    [7] = function() return anyEvent("EVENT_BEAT_ELITE_FOUR") end,
    [8] = function() return anyEvent("EVENT_OPENED_MT_SILVER") end,
  }
  local function holds(n)
    local f = HOLDS[n]
    return f ~= nil and f() == true
  end
  local function done(n) return event(Meetings.doneFlag(n)) end
  local startMeeting
  exports.meetingDue = function(map)
    return Meetings.dueOn(map, holds, done)
  end

  if mod.commands then
    for _, n in ipairs(Meetings.ORDER) do
      mod.commands:register(Meetings.battleVerb(n), function(ctx)
        local vm = ctx and ctx.vm
        local m = exports.member(n)
        if vm and m and m.member and vm.lookupTrainer then
          vm.trainer = vm:lookupTrainer(m.class, m.member)
        end
        return nil
      end)
    end
  end

  -- The debug tab's start: onto meeting n's first cell, the way the story
  -- walks there, and its script runs once the map is up (whatever is due).
  startMeeting = function(n)
    local world = game and game.world
    local m = Meetings.LIST[n]
    if not (world and m) then return nil, "No game" end
    if game.stack and game.stack.clear then game.stack:clear() end
    local cell = m.triggers[1]
    world.events:set(Meetings.doneFlag(n), false)
    world:warpToMapId(m.map, cell.x, cell.y, Meetings.WALK[n])
    world.queuedScript = Meetings.scriptAt(n, cell.x, cell.y)
    return true
  end

  -- Before a map is built, so its objects come up right.
  local okW, World = pcall(require, "src.world.gen2.World")
  if okW and type(World) == "table" then
    require(src .. "Patch").wrap(World, "setMap", "gleaming_rivals.place", function(original, self, ...)
      if game and self == game.world then placeKris() end
      return original(self, ...)
    end)
    -- A meeting starts where the player steps on one of its cells, whatever
    -- the map's scene (Crystal's coord events check it).
    require(src .. "Patch").wrap(World, "tryCoordScript", "gleaming_rivals.meet", function(original, self, ...)
      if game and self == game.world and self.map and self.player and self.vm
          and not self.player.moving and not self:busy() then
        local okDue, n = pcall(exports.meetingDue, self.map.def and self.map.def.id or self.map.id)
        local key = okDue and n and Meetings.scriptAt(n, self.player.cellX, self.player.cellY)
        if key then
          self.talkNpc = nil
          return self.vm:start(key)
        end
      end
      return original(self, ...)
    end)
  end

  mod.events:on("game.ready", function(payload)
    game = payload and payload.game
    placeKris()
    -- A save loaded in the house or the lab: the map was built before.
    local world = game and game.world
    local here = world and world.map and world.map.id
    if (here == Kris.MAP or here == Lab.MAP) and world.rebuildPeople then
      pcall(world.rebuildPeople, world)
    end
    KrisTrainer.ready(game and game.data, mod.find)
    CapLaserTrainer.ready(game and game.data, mod.find)
    local debugMod = mod.find and mod.find("gleaming_debug")
    if debugMod and debugMod.exports and debugMod.exports.addPage and not exports.debugAdded then
      exports.debugAdded = true
      require(src .. "Debug").register(debugMod.exports, {
        Meetings = Meetings, holds = holds, done = done, member = exports.member,
        who = function() return Kris.who(gender()).name end,
        hasNumber = function() return exports.hasNumber() end,
        labState = labState,
        due = function(n) return Meetings.due(n, holds, done) end,
        start = function(n) return startMeeting(n) end,
        again = function()
          local events = game and game.world and game.world.events
          for _, n in ipairs(Meetings.ORDER) do
            if events then events:set(Meetings.doneFlag(n), false) end
          end
        end,
      })
    end
    if not exports.partyWrapped and mod.hooks and mod.hooks.wrap then
      exports.partyWrapped = true
      -- Nicknames and abilities; further out than Gleaming Scaling (0), so a
      -- Pokemon it evolved gets its own nickname, further in than Gleaming
      -- Difficulty (10).
      mod.hooks:wrap("trainer.party", function(nextFn, classId, memberId, party)
        party = nextFn(classId, memberId, party)
        if KrisTrainer.CLASSES[classId] then
          local ab = mod.find and mod.find("gleaming_abilities")
          KrisTrainer.dress(party, ab and ab.exports)
        elseif CapLaserTrainer.CLASSES[classId] then
          local ev = mod.find and mod.find("gleaming_evs")
          local set = ev and ev.exports and ev.exports.set
          local data = game and game.data
          CapLaserTrainer.dress(classId, memberId, party, {
            moves = data and data.moves,
            setEvs = set and function(mon, evs) set(mon, evs, nil, data) end,
          })
        end
        return party
      end, 5)
    end
    if not exports.deleteGuarded then
      exports.deleteGuarded = true
      require(src .. "Patch").wrap(Phone, "canDelete", "gleaming_rivals", function(canDelete, id, ...)
        if id == Kris.PHONE_INDEX then return false end
        return canDelete(id, ...)
      end)
    end
  end)
  mod.events:on("map.entered", function()
    placeKris()
  end)
end
