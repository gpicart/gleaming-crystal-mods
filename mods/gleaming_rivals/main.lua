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
-- Cap and Laser on the way (src/Encounters.lua, src/CapLaserPlaces.lua):
-- their objects and flags are set with Kris's before each map is built,
-- their trigger cells and catch-up steps go through the same
-- World.tryCoordScript wrap, and five mod commands work out their walks
-- while a scene plays.
--
-- Cap and Laser together (src/Scenes.lua, src/CapLaserScenes.lua): their
-- objects and flags go with the battles', the same wrap starts a scene on
-- its cells (or Saffron's first step), and four more mod commands turn and
-- walk them while it plays.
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
  local CrystalSong = require(src .. "CrystalSong")
  local CapSongs = require(src .. "CapSongs")
  local LaserSongs = require(src .. "LaserSongs")
  local KrisSongs = require(src .. "KrisSongs")
  local Lab = require(src .. "Lab")
  local Meetings = require(src .. "Meetings")
  local Encounters = require(src .. "Encounters")
  local Scenes = require(src .. "Scenes")
  local CapLaserPhone = require(src .. "CapLaserPhone")
  local Tips = require(src .. "Tips")
  local SavedFlags = require(src .. "SavedFlags")
  local MOD_ID = mod.id or "gleaming_rivals"
  local Phone = require("src.core.gen2.Phone")
  local exports = mod.exports or {}
  mod.exports = exports
  local function warn(msg) if mod.log and mod.log.warn then mod.log:warn(msg) end end
  local game

  exports.API = 1
  exports.Kris = Kris
  exports.Lab = Lab
  exports.Meetings = Meetings
  exports.Encounters = Encounters
  exports.Scenes = Scenes
  exports.CapLaserPhone = CapLaserPhone
  exports.Tips = Tips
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
  local placeRivals
  local function placeKris(mapId)
    local data = game and game.data
    if not data then return end
    pcall(syncFlags)
    local ok, err = pcall(Kris.apply, data, gender())
    if not ok then warn("Kris is not at home: " .. tostring(err)) end
    local c = Phone.CONTACTS[Kris.PHONE_INDEX]
    local who = Kris.who(gender())
    if c then c.name, c.sprite, c.trainerClass = who.name, who.sprite, who.class end
    local okLab, lab = pcall(Lab.apply, data, Kris.who(gender()), {
      music = musicId(), phone = Kris.PHONE_INDEX, heal = specialId("HealParty"), state = labState(),
    })
    if not okLab then warn("Kris is not in Elm's lab: " .. tostring(lab)) end
    local okMeet, meet = pcall(Meetings.apply, data, Kris.who(gender()), { music = musicId() })
    if not okMeet then warn("Kris's meetings are off: " .. tostring(meet)) end
    local okEnc, enc = pcall(placeRivals, mapId)
    if not okEnc then warn("Cap and Laser are off: " .. tostring(enc)) end
  end

  -- PAL_NPC_* (constants/sprite_data_constants.asm): 8 + the PAL_OW_ row.
  local PAL_NPC_ROWS = { PAL_NPC_RED = 8, PAL_NPC_BLUE = 9, PAL_NPC_GREEN = 10, PAL_NPC_BROWN = 11, PAL_NPC_PINK = 12 }
  -- How Cap or Laser looks in the Pokégear: the sprite and colours he walks with.
  local function phoneLook(key)
    local look = CapLaserTrainer.SPRITE[key] or {}
    return {
      sprite = look.sprite, palette = PAL_NPC_ROWS[look.palette],
      colors = look.dark and function(colors) return CapLaserTrainer.objectColors(key, colors) end or nil,
      class = CapLaserTrainer.CLASS_OF[key],
    }
  end

  if mod.content and mod.content.phone_contacts then
    local ok, err = pcall(function()
      mod.content.phone_contacts:register(Kris.PHONE_ID, Kris.contact())
      for _, key in ipairs(CapLaserPhone.KEYS) do
        mod.content.phone_contacts:register(CapLaserPhone.ID[key], CapLaserPhone.contact(key, false, phoneLook(key)))
      end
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

  -- The rivals' own songs (src/CapSongs.lua, src/LaserSongs.lua, src/KrisSongs.lua),
  -- assembled at load; a song that does not assemble leaves Crystal's in its
  -- place (CapLaserTrainer.ready, KrisTrainer.ready).
  local function registerSongs(content)
    local music = content and content.music
    if not music then return end
    for who, module in pairs({ Cap = CapSongs, Laser = LaserSongs, Kris = KrisSongs }) do
      local okSongs, songs = pcall(module.defs, CrystalSong)
      if not okSongs then warn(who .. "'s songs did not assemble: " .. tostring(songs)) end
      for id, def in pairs(okSongs and songs or {}) do
        local okReg, errReg = pcall(music.register, music, id, def)
        if not okReg then warn(who .. "'s song " .. id .. " is not in the game: " .. tostring(errReg)) end
      end
    end
  end
  registerSongs(mod.content)
  -- Cap's or Laser's member for battle `n` (key "cap" or "laser").
  function exports.rivalMember(key, n) return CapLaserTrainer.member(key, n) end

  -- Cap or Laser as Gleaming House's visitor: { sprite, palette, who,
  -- started (the first battle fought), done (the last one), last (the last
  -- battle fought, or nil), trainer = { class, member } for that battle's
  -- team, away (waiting at the summit), ask (the ask line after the
  -- ending's first win, or nil) }, or nil for another key.
  function exports.houseGuest(key)
    local rival = Encounters.byKey(key)
    local look = CapLaserTrainer.SPRITE[key]
    if not (rival and look) then return nil end
    local last
    for n = 1, #rival.battles do
      if event(Encounters.wonFlag(key, n)) then last = n end
    end
    local m = last and CapLaserTrainer.member(key, last)
    return {
      sprite = look.sprite, palette = PAL_NPC_ROWS[look.palette] or 0, who = key,
      started = last ~= nil, done = last == #rival.battles, last = last,
      away = exports.finaleStage ~= nil and exports.finaleStage() == "invited",
      ask = exports.finaleAsk ~= nil and exports.finaleAsk(key) or nil,
      trainer = m and { class = m.class, member = m.member, classId = m.classId } or nil,
    }
  end

  -- Both last story battles won (Gleaming Frontier's cup asks).
  function exports.retired()
    for _, key in ipairs({ "cap", "laser" }) do
      local rival = Encounters.byKey(key)
      if not (rival and event(Encounters.wonFlag(key, #rival.battles))) then return false end
    end
    return true
  end
  -- Cap or Laser as another mod's boss (Gleaming Frontier): the last story
  -- battle's member, the trainer's name, the look on the map and the
  -- nicknames by species.
  function exports.rivalBoss(key)
    local rival = Encounters.byKey(key)
    local look = CapLaserTrainer.SPRITE[key]
    local m = rival and CapLaserTrainer.member(key, #rival.battles)
    if not (m and look) then return nil end
    return {
      classId = m.classId, member = m.member, id = m.id, name = CapLaserTrainer.CLASSES[m.classId].name,
      sprite = look.sprite, palette = PAL_NPC_ROWS[look.palette] or 0, who = key,
      nicknames = CapLaserTeams.NICKNAMES[key],
    }
  end
  -- The story battles' dress for a party another mod built from the
  -- member's rows: Gleaming's moves (with Gleaming Moveset), nicknames,
  -- EVs (with Gleaming EVs).  Not raised.
  function exports.dressRival(classId, memberId, party)
    local ev = mod.find and mod.find("gleaming_evs")
    local set = ev and ev.exports and ev.exports.set
    local data = game and game.data
    local nat = mod.find and mod.find("gleaming_natures")
    local setNat = nat and nat.exports and nat.exports.set
    return CapLaserTrainer.dress(classId, memberId, party, {
      moves = data and data.moves,
      setEvs = set and function(mon, evs) set(mon, evs, nil, data) end,
      -- Gleaming's natures too, with Gleaming Natures, as in the story.
      setNature = setNat and function(mon, name) setNat(mon, name, data) end,
    })
  end

  -- Gleaming Records' RECORDS 2: both last story battles won; the summit
  -- won.  Once, at game.ready.
  function exports.addMarks()
    local records = mod.find and mod.find("gleaming_records")
    local addMark = records and records.exports and records.exports.addMark
    if not addMark or exports.marksAdded then return end
    exports.marksAdded = true
    addMark({ key = "rivals", label = "Rivals", met = function() return exports.retired() end })
    addMark({ key = "summit", label = "Summit", met = function()
      return exports.finaleStage ~= nil and exports.finaleStage() == "won"
    end })
  end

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
        local classes = game and game.data and game.data.trainers and game.data.trainers.classes
        local class = m and m.classId and classes and classes[m.classId]
        if class then class.battleTheme = KrisTrainer.battleMusic(m.classId, n) end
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

  -- Cap and Laser on the way (src/Encounters.lua, src/CapLaserPlaces.lua):
  -- the story as they read it, their objects, flags and catch-up, the four
  -- commands their scripts run and the trigger cells.
  local finaleIs -- (name): the ending's stage (src/Finale.lua), set below
  local function rivalEnv()
    local ids = eventIds()
    local env
    env = {
      event = function(name) return event(ids[name]) end,
      badge = badge,
      won = function(key, n) return event(Encounters.wonFlag(key, n)) end,
      seen = function(scene) return event(Scenes.seenFlag(scene)) end,
      finale = function(name) return finaleIs ~= nil and finaleIs(name) end,
    }
    env.sceneOn = function(mapId) return Scenes.activeOn(mapId, env) ~= nil end
    return env
  end
  exports.rivalEnv = rivalEnv
  local PAL_NPC = PAL_NPC_ROWS
  local function songId(label)
    local order = game and game.data and game.data.audio and game.data.audio.musicOrder
    for i, name in ipairs(order or {}) do if name == label then return i - 1 end end
    return nil
  end
  local steps = { map = nil, n = 0 }
  local function rivalOpts()
    local sprites = {}
    for key, look in pairs(CapLaserTrainer.SPRITE) do
      sprites[key] = { sprite = look.sprite, palette = PAL_NPC[look.palette] or 0 }
    end
    local song = songId(CapLaserTrainer.ENCOUNTER_MUSIC)
    local capSong = songId(CapLaserTrainer.encounterSong("cap")) or song
    local laserSong = songId(CapLaserTrainer.encounterSong("laser")) or song
    local ui = mod.find and mod.find("gleaming_ui")
    local tabOn = ui and ui.exports and ui.exports.tabOn
    local okTab, tab = pcall(function() return tabOn and tabOn() end)
    return {
      kris = Kris.who(gender()).name, music = { cap = capSong, laser = laserSong },
      heal = specialId("HealParty"), sprites = sprites, song = song, tab = okTab and tab or false,
      number = CapLaserPhone.giveRow,
    }
  end
  placeRivals = function(mapId)
    local data = game and game.data
    if not data then return end
    local world = game.world
    local opts = rivalOpts()
    Encounters.apply(data, opts)
    Scenes.apply(data, { music = opts.song, sprites = opts.sprites, tab = opts.tab })
    local env = rivalEnv()
    if mapId then
      Encounters.leftScene(mapId)
      Scenes.leftScene(mapId)
      Encounters.placeLate(data, mapId, env, opts)
      if steps.map ~= mapId then steps.map, steps.n, steps.cell = mapId, 0, nil end
    end
    if exports.placeSummit then
      local okS, errS = pcall(exports.placeSummit, mapId)
      if not okS then warn("the summit: " .. tostring(errS)) end
    end
    Encounters.sync(world and world.events, env)
    Scenes.sync(world and world.events, env)
    CapLaserPhone.apply(data)
    local okPhone, errPhone = pcall(exports.refreshPhone, mapId)
    if not okPhone then warn("Cap and Laser's phone: " .. tostring(errPhone)) end
  end

  if mod.commands then
    local function world() return game and game.world end
    mod.commands:register(Encounters.PREP, function(ctx, key, n, place, obj, mode)
      local vm = ctx and ctx.vm
      if vm and world() then Encounters.runPrep(world(), vm, key, n, place, obj, mode) end
      return nil
    end)
    mod.commands:register(Encounters.FACE, function(_, obj)
      if world() then Encounters.runFace(world(), obj) end
      return nil
    end)
    mod.commands:register(Encounters.BATTLE, function(ctx, key, n, mode)
      local vm = ctx and ctx.vm
      local m = CapLaserTrainer.member(key, n)
      if not (vm and m and vm.lookupTrainer) then return nil end
      local classes = game and game.data and game.data.trainers and game.data.trainers.classes
      local class = classes and classes[m.classId]
      if class then class.battleTheme = CapLaserTrainer.battleMusic(key, n) end
      vm.trainer = vm:lookupTrainer(m.class, m.member)
      local b = CapLaserTeams.battles(key)[n]
      if type(vm.trainer) == "table" and b and b.items then
        local items = {}
        for i, id in ipairs(b.items) do items[i] = id end
        vm.trainer.items = items
      end
      Encounters.state.raise = mode == Encounters.LATE or nil
      return nil
    end)
    mod.commands:register(Encounters.WON, function(ctx, key, n, obj)
      local vm = ctx and ctx.vm
      local w = world()
      if vm and w then Encounters.runWon(w, vm, w.events, key, n, obj) end
      return nil
    end)
    mod.commands:register(Encounters.DONE, function()
      Encounters.runDone()
      return nil
    end)
    -- The two together (src/Scenes.lua).
    mod.commands:register(Scenes.PREP, function(ctx, key, mode)
      local vm = ctx and ctx.vm
      if vm and world() then Scenes.runPrep(world(), vm, key, mode) end
      return nil
    end)
    mod.commands:register(Scenes.LINE, function(_, key, i)
      if world() then Scenes.runLine(world(), key, i) end
      return nil
    end)
    mod.commands:register(Scenes.LEAVE, function(ctx, key, who)
      local vm = ctx and ctx.vm
      if vm and world() then Scenes.runLeave(world(), vm, key, who) end
      return nil
    end)
    mod.commands:register(Scenes.DONE, function(_, key)
      local w = world()
      Scenes.runDone(w and w.events, key)
      -- The invitation: a visit of each in Gleaming House's guest book.
      local house = key == "invitation" and mod.find and mod.find("gleaming_house")
      local guests = house and house.exports and house.exports.guests
      if guests and type(guests.countVisit) == "function" then
        pcall(guests.countVisit, "cap")
        pcall(guests.countVisit, "laser")
      end
      return nil
    end)
  end

  -- A catch-up's team: the highest level the player's highest.
  local Mon = require("src.battle.gen2.Mon")
  local function raiseParty(party)
    local data = game and game.data
    local save = game and game.save
    if not (data and save and Encounters.state.raise) then return end
    local top = 0
    for _, mon in ipairs(save.party or {}) do top = math.max(top, mon.level or 0) end
    top = math.max(top, Encounters.state.raiseTop or 0)
    Encounters.raise(party, top, function(mon, level)
      local def = data.pokemon and data.pokemon[mon.species]
      if not def then return end
      mon.level = level
      mon.experience = Mon.experienceForLevel(Mon.growthFor(data, def.growthRate), level)
      mon.hp = nil
      Mon.refreshStats(mon, data)
    end)
  end

  -- Cap and Laser in the phone (src/CapLaserPhone.lua) and their tips
  -- (src/Tips.lua): the number after the first battle (or on the next map
  -- for a save past it), the call each way, the tips' record in the mod's
  -- save, the random draw while a tip waits, Laser's AGENDA calls.
  local function store(name, value)
    if not mod.save then return nil end
    if value ~= nil then mod.save:set(name, value) end
    return mod.save:get(name)
  end
  local function other(id)
    local m = mod.find and mod.find(id)
    return m and m.exports
  end
  local function ask(id, fn, ...)
    local ex = other(id)
    local f = ex and ex[fn]
    if type(f) ~= "function" then return nil end
    local ok, v = pcall(f, ...)
    return ok and v or nil
  end
  -- Johto's and Kanto's, through the world (Kanto's live in another table).
  local function badgeCount()
    local n = 0
    for _, list in ipairs({ JOHTO, KANTO }) do
      for _, b in ipairs(list) do if badge(b) then n = n + 1 end end
    end
    return n
  end
  local function tipsEnv()
    local visited = store("visited") or {}
    return {
      installed = function(id) return other(id) ~= nil end,
      badges = badgeCount,
      hof = function() return event(eventIds().EVENT_BEAT_ELITE_FOUR) end,
      house = function() return ask("gleaming_house", "owned") == true end,
      upgrade = function(key)
        local ex = other("gleaming_house")
        if not (ex and ex.Upgrades and ex.store) then return false end
        return ex.Upgrades.has(ex.store(), key)
      end,
      effectiveness = function() return ask("gleaming_comforts", "effectivenessOn") == true end,
      lastItem = function() return ask("gleaming_comforts", "lastItemOn") == true end,
      radar = function() return ask("gleaming_unlocks", "owned", "TM_RADAR") == true end,
      tea = function() return ask("gleaming_natures", "teaUsed") == true end,
      rematch = function() return ask("gleaming_rematch", "on") == true end,
      hard = function()
        local ex = other("gleaming_difficulty")
        local d = ask("gleaming_difficulty", "difficulty")
        return ex and ex.LEVELS and d ~= nil and d ~= ex.LEVELS.NORMAL or false
      end,
      sharp = function()
        local ex = other("gleaming_ai")
        return ex and ex.LEVELS and ask("gleaming_ai", "chosen") == ex.LEVELS.SHARP or false
      end,
      visited = function(mapId) return visited[mapId] == true end,
    }
  end
  local function hasNumberOf(key)
    local save = game and game.save
    return save ~= nil and Phone.hasContact(save, CapLaserPhone.INDEX[key])
  end
  exports.hasNumberOf = hasNumberOf
  local phoneDeps = {
    has = function(index) return game and game.save and Phone.hasContact(game.save, index) end,
    add = function(index) return game and game.save and Phone.addContact(game.save, index) == true end,
    setGiven = function(key)
      local events = game and game.world and game.world.events
      if events then events:set(CapLaserPhone.GIVEN_FLAG[key], true) end
    end,
  }
  -- On every map: the visits the tips read, the numbers a save past the
  -- first battle is owed, the tips opened or found, and who calls.
  function exports.refreshPhone(mapId)
    if not (game and game.save) then return end
    if mapId == "GLEAMING_TRIAL_ISLE" or mapId == "GLEAMING_TRIAL_ISLE_HALL" or mapId == "GOLDENROD_CITY" then
      local visited = store("visited") or {}
      visited[mapId] = true
      store("visited", visited)
    end
    for _, key in ipairs(CapLaserPhone.KEYS) do
      local fought = false
      for n = 1, #(Encounters.byKey(key) or { battles = {} }).battles do
        if event(Encounters.wonFlag(key, n)) then fought = true end
      end
      if fought and not event(CapLaserPhone.GIVEN_FLAG[key]) and not Encounters.state.scene then
        CapLaserPhone.give(key, phoneDeps)
      end
    end
    local e = tipsEnv()
    local rec = Tips.refresh(store("tips"), e)
    store("tips", rec)
    for _, key in ipairs(CapLaserPhone.KEYS) do
      local c = Phone.CONTACTS[CapLaserPhone.INDEX[key]]
      if c then
        c.name = CapLaserPhone.NAMES[key]
        c.callerTime = Tips.pending(rec, key, e) and CapLaserPhone.ANYTIME or 0
      end
    end
  end
  -- Laser says three of the AGENDA's calls once his number is held:
  -- { contact = index, lines = { box... } } for call `id`, or nil.
  function exports.callerFor(id)
    local lines = Tips.laserCall(id)
    if not (lines and hasNumberOf("laser")) then return nil end
    return { contact = CapLaserPhone.INDEX.laser, lines = lines }
  end
  if mod.commands then
    mod.commands:register(CapLaserPhone.GIVE, function(ctx, key)
      local vm = ctx and ctx.vm
      local ok, given = pcall(CapLaserPhone.give, key, phoneDeps)
      if vm then vm.scriptVar = (ok and given) and 1 or 0 end
      return nil
    end)
    mod.commands:register(CapLaserPhone.CALL, function(ctx, key, way)
      local vm = ctx and ctx.vm
      local data = game and game.data
      local ok, greet, tip = pcall(function()
        local e = tipsEnv()
        local rec = Tips.refresh(store("tips"), e)
        local g, t = Tips.tell(rec, key, way, e)
        store("tips", rec)
        return g, t
      end)
      local told = ok and greet and data and data.gen2Text
      if told then
        data.gen2Text[CapLaserPhone.k(key, "greet")] = greet
        data.gen2Text[CapLaserPhone.k(key, "tip")] = tip
      end
      if vm then vm.scriptVar = told and 1 or 0 end
      pcall(exports.refreshPhone)
      return nil
    end)
  end

  -- Cap and Laser's ending (src/Finale.lua): the calendar, RED beaten,
  -- the room's invitation (a scene) or Cap's call, the summit's two fights
  -- and the first win's prizes.
  local Finale = require(src .. "Finale")
  exports.Finale = Finale
  local function finaleRec() return Finale.record(store(Finale.SAVE)) end
  local function invitationSeen()
    local scene = Scenes.byKey("invitation")
    return scene ~= nil and event(Scenes.seenFlag(scene))
  end
  finaleIs = function(name) return Finale.is(finaleRec(), invitationSeen(), name) end
  -- RED beaten: Crystal writes no flag for it, so the mod keeps one (as
  -- Gleaming Rematch does); a save that beat him before asks those mods.
  local function redBeaten()
    if store("redBeaten") == true then return true end
    for _, id in ipairs({ "gleaming_rematch", "gleaming_daily", "gleaming_exp" }) do
      if ask(id, "redBeaten") == true then return true end
    end
    return false
  end
  exports.redBeaten = redBeaten
  local function lastWon(key)
    local rival = Encounters.byKey(key)
    return rival ~= nil and event(Encounters.wonFlag(key, #rival.battles))
  end
  local function today()
    local clock = other("gleaming_clock")
    return Finale.today(clock)
  end
  local function houseOwned() return ask("gleaming_house", "owned") == true end
  -- The calendar brought to today.
  function exports.finaleUpdate()
    if not mod.save then return Finale.record(nil) end
    local rec = Finale.update(store(Finale.SAVE), today(), redBeaten() and lastWon("cap") and lastWon("laser"))
    store(Finale.SAVE, rec)
    return rec
  end
  function exports.finaleStage()
    return Finale.stage(exports.finaleUpdate(), invitationSeen())
  end
  -- Their house visits' ask line after the first win, or nil.
  function exports.finaleAsk(key)
    if not mod.save then return nil end
    return Finale.askLine(finaleRec(), key)
  end
  -- Gleaming Agenda: the You page's row while they wait at the summit, and
  -- the news for three days from the day they beat RED.
  function exports.finaleAgenda(a)
    if not (a and a.API == 1 and type(a.add) == "function") then return 0 end
    local n = 0
    if a.add({ id = "gleaming_rivals.summit", kind = "row", page = "you", rows = function()
      if not mod.save then return nil end
      return Finale.agendaRow(exports.finaleUpdate(), invitationSeen(), today())
    end }) then n = n + 1 end
    if a.add({ id = "gleaming_rivals.news", kind = "news", lines = function()
      if not mod.save then return nil end
      return Finale.news(exports.finaleUpdate(), today())
    end }) then n = n + 1 end
    return n
  end
  -- The house's room is theirs today (Gleaming House asks: no visitor).
  function exports.roomTaken()
    local scene = Scenes.byKey("invitation")
    return scene ~= nil and Scenes.active(scene, rivalEnv())
  end
  if mod.events and mod.events.on then
    mod.events:on("battle.ended", function(payload)
      local b = type(payload) == "table" and payload.battle
      if type(b) == "table" and b.battle then b = b.battle end
      local trainer = type(b) == "table" and b.trainer
      if trainer and payload.result == "win" and (trainer.classId or trainer.class) == "RED" then
        store("redBeaten", true)
      end
    end)
    -- The mod's flags past Crystal's 2048 are dropped by a save load
    -- (src/SavedFlags.lua): kept in the mod's store on save, put back on load.
    mod.events:on("save.writing", function(payload)
      local save = type(payload) == "table" and payload.save
      if type(save) == "table" and mod.save then
        mod.save:set(SavedFlags.KEY, SavedFlags.capture(save.events))
      end
    end)
    mod.events:on("save.loading", function(payload)
      local raw = type(payload) == "table" and payload.raw
      local bucket = type(raw) == "table" and type(raw.modData) == "table" and raw.modData[MOD_ID]
      local list = type(bucket) == "table" and bucket[SavedFlags.KEY]
      if type(list) == "table" then
        if type(raw.events) ~= "table" then raw.events = {} end
        SavedFlags.restore(raw.events, list)
      end
    end)
    mod.events:on("save.loaded", function()
      local events = game and game.world and game.world.events
      if not events then return end
      local fixed = SavedFlags.repair({
        keys = CapLaserPhone.KEYS,
        hasNumber = hasNumberOf,
        wonAny = function(key)
          for n = 1, #(Encounters.byKey(key) or { battles = {} }).battles do
            if events:get(Encounters.wonFlag(key, n)) then return true end
          end
          return false
        end,
        setWon = function(key, n) events:set(Encounters.wonFlag(key, n), true) end,
        setGiven = function(key) events:set(CapLaserPhone.GIVEN_FLAG[key], true) end,
      })
      -- A catch-up already set up on this map for a battle now marked won.
      local late = Encounters.state.late
      for _, key in ipairs(fixed) do
        if late and late.key == key then late.none = true end
      end
    end)
  end

  -- The summit: its two objects, the walk-up start, the commands.
  local summit = { run = nil, entered = nil }
  local function summitObjects(data)
    local def = data and data.gen2Maps and (data.gen2Maps.maps or data.gen2Maps)[Finale.MAP]
    if type(def) ~= "table" then return nil end
    def.objects = def.objects or {}
    local opts = rivalOpts()
    local made = Finale.objects(Finale.k("summit"), opts.sprites)
    local objs = {}
    for _, who in ipairs({ "cap", "laser" }) do
      local found
      for _, o in ipairs(def.objects) do if o.gleamingRivals == made[who].gleamingRivals then found = o end end
      if not found then
        local top = #def.objects
        for _, o in ipairs(def.objects) do top = math.max(top, o.index or 0) end
        found = made[who]
        found.index = top + 1
        table.insert(def.objects, found)
      end
      found.movement = Encounters.STANDING[Finale.SUMMIT[who][3]]
      objs[who] = found.index + 1
    end
    return objs
  end
  local function placeSummit(mapId)
    local data = game and game.data
    if not data then return end
    data.gen2Scripts = data.gen2Scripts or {}
    data.gen2Text = data.gen2Text or {}
    for k, rows in pairs(Finale.scripts(specialId("HealParty"))) do data.gen2Scripts[k] = rows end
    summit.objs = summitObjects(data)
    local events = game.world and game.world.events
    local on = Finale.atSummit(exports.finaleUpdate(), invitationSeen(), today())
    if events and not (summit.run and summit.run.map == mapId) then
      for _, flag in pairs(Finale.OBJECT_FLAG) do events:set(flag, not on) end
    end
    if mapId ~= Finale.MAP then summit.run = nil end
    summit.entered = mapId
    summit.tried = mapId == Finale.MAP and summit.tried or nil
  end
  exports.placeSummit = placeSummit
  -- The walk-up start: once a visit, near either of the two.
  local function summitStep(world)
    if summit.tried or summit.run then return nil end
    local mapId = world.map.def and world.map.def.id or world.map.id
    if mapId ~= Finale.MAP or not Finale.atSummit(finaleRec(), invitationSeen(), today()) then return nil end
    if not Finale.near(world.player.cellX, world.player.cellY) then return nil end
    summit.tried = true
    return Finale.k("summit")
  end
  exports.summitStep = summitStep
  local function playerTop()
    local top = 0
    for _, mon in ipairs(game and game.save and game.save.party or {}) do
      if type(mon) == "table" and not mon.isEgg then top = math.max(top, tonumber(mon.level) or 0) end
    end
    return top
  end
  local function redTop()
    local classes = game and game.data and game.data.trainers and game.data.trainers.classes
    local red = classes and classes.RED
    local top = 0
    for _, t in ipairs(red and red.trainers or {}) do
      for _, mon in ipairs(t.party or t.pokemon or {}) do top = math.max(top, tonumber(mon.level) or 0) end
    end
    return top
  end
  exports.redTop = redTop
  local function say(vm, text)
    local name = game and game.save and game.save.player and game.save.player.name or "YOU"
    vm:showRaw((text:gsub("{PLAYER}", name)))
  end
  local function giveItem(vm, name, count)
    local data = game and game.data
    local item = data and data.items and data.items[name]
    if not (item and vm.giveItemFn) then return nil end
    if vm.giveItemFn(item.index, count or 1) == false then return nil end
    local label = (vm.getItemNameFn and vm.getItemNameFn(item.index)) or item.name or name
    say(vm, (Finale.TEXT.item:gsub("{WHAT}", label)))
    return true
  end
  -- A decoration not owned yet (DECOFLAG 0 to 42, as Gleaming House's
  -- visitors' prize), or nil.
  local function decoration(vm, salt)
    local events = game and game.world and game.world.events
    local okD, Decorations = pcall(require, "src.core.gen2.Decorations")
    if not (okD and events) then return end
    local unowned = {}
    for flag = 0, 42 do
      local id = Decorations.idForFlag(flag)
      if id and not Decorations.owns(events, id) then unowned[#unowned + 1] = id end
    end
    if #unowned == 0 then return end
    local id = unowned[(salt % #unowned) + 1]
    if Decorations.give(events, id) then say(vm, (Finale.TEXT.deco:gsub("{WHAT}", Decorations.name(id)))) end
  end
  if mod.commands then
    local ui = function()
      local u = mod.find and mod.find("gleaming_ui")
      local tabOn = u and u.exports and u.exports.tabOn
      local ok, on = pcall(function() return tabOn and tabOn() end)
      return ok and on and true or false
    end
    local function writeTexts(run, loser)
      local data = game and game.data
      if not data then return end
      local tab = ui()
      local texts = Finale.texts(run.order, function(who, text) return Scenes.spoken(who, text, tab) end, loser)
      for k, v in pairs(texts) do data.gen2Text[k] = v end
    end
    mod.commands:register(Finale.PREP, function()
      local world = game and game.world
      local rec = exports.finaleUpdate()
      summit.run = { map = Finale.MAP, order = Finale.order(rec), refused = false }
      rec.runs = rec.runs + 1
      store(Finale.SAVE, rec)
      writeTexts(summit.run)
      for _, obj in pairs(summit.objs or {}) do
        local npc = world and world:objectEntity(obj)
        if npc and world.player then
          local dx, dy = world.player.cellX - npc.cellX, world.player.cellY - npc.cellY
          local dir = math.abs(dx) >= math.abs(dy) and (dx < 0 and "left" or "right") or (dy < 0 and "up" or "down")
          pcall(world.turnObject, world, obj, dir)
        end
      end
      return nil
    end)
    mod.commands:register(Finale.LOAD, function(ctx, i)
      local vm = ctx and ctx.vm
      local run = summit.run
      local who = run and run.order[i]
      local rival = who and Encounters.byKey(who)
      local m = rival and CapLaserTrainer.member(who, #rival.battles)
      if not (vm and m and vm.lookupTrainer) then return nil end
      local classes = game.data.trainers and game.data.trainers.classes
      local class = classes and classes[m.classId]
      if class then class.battleTheme = CapLaserTrainer.battleMusic(who, #rival.battles) end
      vm.trainer = vm:lookupTrainer(m.class, m.member)
      local b = CapLaserTeams.battles(who)[#rival.battles]
      if type(vm.trainer) == "table" and b and b.items then
        local items = {}
        for j, id in ipairs(b.items) do items[j] = id end
        vm.trainer.items = items
      end
      Encounters.state.raise = true
      Encounters.state.raiseTop = Finale.top(redTop(), playerTop())
      return nil
    end)
    -- startbattle left 0 for a win: scriptVar 1 when won.
    mod.commands:register(Finale.RESULT, function(ctx, i)
      local vm = ctx and ctx.vm
      Encounters.state.raise, Encounters.state.raiseTop = nil, nil
      if not vm then return nil end
      local won = (vm.scriptVar or 0) == 0
      if not won and summit.run then writeTexts(summit.run, summit.run.order[i]) end
      vm.scriptVar = won and 1 or 0
      return nil
    end)
    mod.commands:register(Finale.HEAL, function(_, yes)
      if summit.run and not yes then summit.run.refused = true end
      return nil
    end)
    -- Both won: the record (its prizes come after the closing lines, the
    -- first time).  scriptVar 1 for the first win, 0 for a weekly one.
    mod.commands:register(Finale.CLOSE, function(ctx)
      local rec = finaleRec()
      summit.firstWin = rec.wins == 0
      rec.wins = rec.wins + 1
      rec.lastWin = today()
      if summit.run and summit.run.refused then rec.refused = true end
      store(Finale.SAVE, rec)
      if ctx and ctx.vm then ctx.vm.scriptVar = summit.firstWin and 1 or 0 end
      return nil
    end)
    mod.commands:register(Finale.PRIZES, function(ctx)
      local vm = ctx and ctx.vm
      if not vm then return nil end
      if summit.firstWin then
        if other("gleaming_house") then
          local salt = (game.save and game.save.player and tonumber(game.save.player.id)) or 0
          decoration(vm, salt)
          decoration(vm, salt + 7)
        end
        local ivs = other("gleaming_ivs")
        if ivs and ivs.GOLD_CAP then giveItem(vm, ivs.GOLD_CAP, 1) end
      end
      local fr = other("gleaming_frontier")
      local given = fr and fr.give and fr.give(summit.firstWin and Finale.BP_FIRST or Finale.BP_WEEK) or 0
      if given > 0 then say(vm, (Finale.TEXT.bp:gsub("{N}", tostring(given)))) end
      summit.run, summit.firstWin = nil, nil
      local events = game.world and game.world.events
      if events then for _, flag in pairs(Finale.OBJECT_FLAG) do events:set(flag, true) end end
      return nil
    end)
    mod.commands:register(Finale.LOST, function()
      summit.run = nil
      return nil
    end)
  end
  -- Cap's call with the invitation: on a step outside, once due.
  local function inviteCall()
    local world = game and game.world
    if not (world and world.map and world.vm and game.data) then return end
    if world:busy() or world:scriptRunning() or world.queuedScript then return end
    if game.stack and game.overworld and game.stack:top() ~= game.overworld then return end
    if not hasNumberOf("cap") then return end
    local okM, Map = pcall(require, "src.world.gen2.Map")
    if not (okM and Map.isOutside(world.map.def or {})) then return end
    local house = houseOwned()
    local rec = exports.finaleUpdate()
    if not Finale.callDue(rec, invitationSeen(), today(), house) then return end
    rec.phoned = today()
    store(Finale.SAVE, rec)
    game.data.gen2Text[Finale.k("call")] = Finale.CALL[house and "house" or "noHouse"]
    world:receivePhoneCall({ contact = CapLaserPhone.INDEX.cap, scriptKey = Finale.k("call") })
  end
  exports.inviteCall = inviteCall
  if mod.events and mod.events.on then
    mod.events:on("world.stepped", function()
      local ok, err = pcall(inviteCall)
      if not ok then warn("Cap's invitation call: " .. tostring(err)) end
    end)
  end

  -- Gleaming Debug's rows for Cap and Laser (src/Debug.lua).
  local function warpTo(map, cell)
    local world = game and game.world
    if not (world and cell) then return nil, "No game" end
    if game.stack and game.stack.clear then game.stack:clear() end
    world:warpToMapId(map, cell[1], cell[2], "down")
    return true
  end
  function exports.debugCapLaser()
    local Debug = require(src .. "Debug")
    return {
      battles = function()
        local env, out = rivalEnv(), {}
        for _, rival in ipairs(Encounters.list()) do
          local owed = Encounters.owed(rival, env)
          for n, b in ipairs(rival.battles) do
            out[#out + 1] = { key = rival.key, n = n, map = b.map, state = Debug.battleText({
              won = env.won(rival.key, n), active = Encounters.active(rival, n, env), owed = owed == n,
              pending = Encounters.pending(rival, n, env),
              later = b.lapse == nil or not Encounters.holds(b.lapse, env),
            }) }
          end
        end
        return out
      end,
      next = function()
        local env, parts = rivalEnv(), {}
        for _, rival in ipairs(Encounters.list()) do
          local now = "done"
          for n = 1, #rival.battles do
            if not env.won(rival.key, n) then now = tostring(n) break end
          end
          parts[#parts + 1] = (rival.key == "cap" and "Cap " or "Laser ") .. now
        end
        return table.concat(parts, ", ")
      end,
      member = function(key, n) return CapLaserTrainer.member(key, n) end,
      go = function(key, n)
        local rival = Encounters.byKey(key)
        local b = rival and rival.battles[n]
        if not b then return nil, "No battle" end
        return warpTo(b.map, b.triggers[1])
      end,
      scenes = function()
        local env, out = rivalEnv(), {}
        for _, scene in ipairs(Scenes.list()) do
          out[#out + 1] = { key = scene.key, map = scene.map,
            state = Debug.sceneText(env.seen(scene), Scenes.active(scene, env)) }
        end
        return out
      end,
      goScene = function(key)
        local scene = Scenes.byKey(key)
        if not scene then return nil, "No scene" end
        return warpTo(scene.map, scene.triggers[1])
      end,
      scenesAgain = function()
        local events = game and game.world and game.world.events
        if not events then return end
        for _, scene in ipairs(Scenes.list()) do events:set(Scenes.seenFlag(scene), false) end
      end,
      stage = function() return exports.finaleStage() end,
      dayOn = function()
        local rec = finaleRec()
        for _, k in ipairs({ "start", "beat", "phoned", "lastWin" }) do
          if rec[k] then rec[k] = rec[k] - 1 end
        end
        store(Finale.SAVE, rec)
      end,
      rematchNow = function()
        local rec = finaleRec()
        if rec.wins == 0 then return false end
        rec.lastWin = today() - Finale.WEEK
        store(Finale.SAVE, rec)
        return true
      end,
      toSummit = function() return warpTo(Finale.MAP, { 9, 15 }) end,
    }
  end

  -- Before a map is built, so its objects come up right.
  local okW, World = pcall(require, "src.world.gen2.World")
  if okW and type(World) == "table" then
    require(src .. "Patch").wrap(World, "setMap", "gleaming_rivals.place", function(original, self, ...)
      if game and self == game.world then placeKris(select(1, ...)) end
      return original(self, ...)
    end)
    -- Laser's purple: his objects' colours (Crystal has no purple palette).
    local okP, Palettes = pcall(require, "src.world.gen2.Palettes")
    if okP and type(Palettes) == "table" then
      require(src .. "Patch").wrap(Palettes, "spritePalette", "gleaming_rivals.purple",
        function(original, pdata, daytime, spriteDef, objDef, ...)
          local colors = original(pdata, daytime, spriteDef, objDef, ...)
          local who = type(objDef) == "table" and objDef.gleamingRivalsWho
          if who then return CapLaserTrainer.objectColors(who, colors) end
          return colors
        end)
    end
    -- A meeting starts where the player steps on one of its cells, whatever
    -- the map's scene (Crystal's coord events check it).
    require(src .. "Patch").wrap(World, "tryCoordScript", "gleaming_rivals.meet", function(original, self, ...)
      if game and self == game.world and self.map and self.player and self.vm
          and not self.player.moving and not self:busy() then
        local mapId = self.map.def and self.map.def.id or self.map.id
        local cell = self.player.cellX .. "," .. self.player.cellY
        if steps.map == mapId and steps.cell ~= cell then
          steps.n, steps.cell = steps.n + (steps.cell and 1 or 0), cell
        end
        local env = rivalEnv()
        local rival, rn, place = Encounters.triggerAt(mapId, self.player.cellX, self.player.cellY, env)
        if rival then
          self.talkNpc = nil
          return self.vm:start(Encounters.scriptKey(rival, rn, place, "seen"))
        end
        local scene = Scenes.triggerAt(mapId, self.player.cellX, self.player.cellY, env)
          or (steps.map == mapId and steps.n >= 1 and Scenes.anywhereOn(mapId, env))
        if scene then
          self.talkNpc = nil
          return self.vm:start(Scenes.scriptKey(scene, "seen"))
        end
        local top = exports.summitStep and exports.summitStep(self)
        if top then
          self.talkNpc = nil
          return self.vm:start(top)
        end
        local late = Encounters.lateStep(self, steps.n)
        if late then
          self.talkNpc = nil
          return self.vm:start(late)
        end
        local okDue, n = pcall(exports.meetingDue, mapId)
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
        capLaser = exports.debugCapLaser(),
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
        -- With Gleaming Natures, the natures Gleaming writes (Cap's and
        -- Laser's) and Kris's last two meetings'.
        local nat = mod.find and mod.find("gleaming_natures")
        local setNat = nat and nat.exports and nat.exports.set
        local data = game and game.data
        local setNature = setNat and function(mon, name) setNat(mon, name, data) end
        if KrisTrainer.CLASSES[classId] then
          local ab = mod.find and mod.find("gleaming_abilities")
          KrisTrainer.dress(party, ab and ab.exports, memberId, setNature)
        elseif CapLaserTrainer.CLASSES[classId] then
          local ev = mod.find and mod.find("gleaming_evs")
          local set = ev and ev.exports and ev.exports.set
          CapLaserTrainer.dress(classId, memberId, party, {
            moves = data and data.moves,
            setEvs = set and function(mon, evs) set(mon, evs, nil, data) end,
            setNature = setNature,
          })
          raiseParty(party)
        end
        return party
      end, 5)
    end
    exports.addMarks()
    local agenda = mod.find and mod.find("gleaming_agenda")
    if agenda and agenda.exports and not exports.agendaAdded then
      exports.agendaAdded = exports.finaleAgenda(agenda.exports) > 0
    end
    if not exports.deleteGuarded then
      exports.deleteGuarded = true
      require(src .. "Patch").wrap(Phone, "canDelete", "gleaming_rivals", function(canDelete, id, ...)
        if id == Kris.PHONE_INDEX or CapLaserPhone.keyOf(id) then return false end
        return canDelete(id, ...)
      end)
    end
  end)
  mod.events:on("map.entered", function()
    placeKris()
  end)
end
