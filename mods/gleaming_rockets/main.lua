-- Gleaming Rockets: Team Rocket's heists in Pokemon Crystal
-- (docs/dev/events-plan.md, gleaming_rockets).
--
-- This file only puts the pieces in place:
--   * the option: ROCKET HEISTS ON/OFF (the mod's page under START > MODS);
--   * "today" (src/Day.lua): Gleaming Clock's day when it is installed,
--     else the computer's date;
--   * the rotation (src/Rotation.lua over src/Places.lua): once the Radio
--     Tower is free, Team Rocket holds one place for three days, then
--     another; the record of the period lives in the mod's save data;
--   * the exports other mods and the next pull requests read: today(),
--     beat(slot), on().
--
--   * the squads (src/Install.lua over src/Posts.lua, src/Teams.lua,
--     src/Squad.lua, src/Lines.lua): trainer objects on the places' maps,
--     shown, hidden and dressed for the period before each map loads;
--     Team Rocket's song on the place's maps while the squad is there; the
--     parting line and the Rocket leaving after each battle; the
--     executive's prize.
--
--   * ROCKET TEAMS (GLEAMING / CRYSTAL, src/Story.lua): the story's Rocket
--     battles with teams written again from Crystal's 251, on the
--     `trainer.party` hook, and the executives' HARD sets handed to
--     Gleaming Difficulty when it is installed.
--
--   * EXECUTIVES (NAMES / CRYSTAL, src/Executives.lua): Archer, Ariana,
--     Proton and Petrel by name and portrait, in the story and the heists;
--     their scenes' lines on Gleaming UI's speaker tab.
--
--   * with Gleaming Debug installed, its Rockets tab (src/Debug.lua); with
--     Gleaming Agenda, the Today row, the map's mark, the news, a GUIDE
--     entry and the neighbour's call (src/Agenda.lua).
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Day = require(src .. "Day")
  local Places = require(src .. "Places")
  local Rotation = require(src .. "Rotation")
  local Install = require(src .. "Install")
  local Squad = require(src .. "Squad")
  local Story = require(src .. "Story")
  local Executives = require(src .. "Executives")
  local Sprites = require(src .. "Sprites")
  local Mon = require("src.battle.gen2.Mon")

  mod.options:define({
    { key = "heists", type = "toggle", label = "ROCKET HEISTS", default = true },
    { key = "teams", type = "choice", label = "ROCKET TEAMS", default = Story.GLEAMING,
      choices = { { "GLEAMING", Story.GLEAMING }, { "CRYSTAL", Story.CRYSTAL } } },
    { key = "executives", type = "choice", label = "EXECUTIVES", default = Executives.NAMES,
      choices = { { "NAMES", Executives.NAMES }, { "CRYSTAL", Executives.CRYSTAL } } },
  })
  local function on() return mod.options:get("heists") ~= false end
  -- ROCKET TEAMS as it counts now: read when each team is built, so a
  -- change counts from the next battle.
  local function gleamingTeams() return mod.options:get("teams") ~= Story.CRYSTAL end
  -- EXECUTIVES as it counts now (true: NAMES), read on every map and
  -- battle.
  local function named() return mod.options:get("executives") ~= Executives.CRYSTAL end

  local game

  -- An event flag's number from its name in constants/event_flags.asm:
  -- its place in the imported game's eventFlagOrder, counted from 0 (as
  -- the engine's FlagIds does).  Built once per dataset.
  local flagIds = setmetatable({}, { __mode = "k" })
  local function flagId(constants, name)
    local order = type(constants) == "table" and constants.eventFlagOrder
    if type(order) ~= "table" then return nil end
    local ids = flagIds[order]
    if not ids then
      ids = {}
      for i, flag in ipairs(order) do ids[flag] = i - 1 end
      flagIds[order] = ids
    end
    return ids[name]
  end

  -- An event flag by its name, read from the live world (false with no
  -- world loaded or an unknown name).
  local function eventSet(name)
    local world = game and game.world
    local events = world and world.events
    local id = flagId(game and game.data and game.data.gen2Constants, name)
    if not (events and type(id) == "number") then return false end
    local okGet, set = pcall(events.get, events, id)
    return okGet and set == true
  end

  -- Whether the Hall of Fame has been entered (the engine's record, read
  -- without creating it).
  local function hallOfFame(save)
    local record = type(save) == "table" and save.hallOfFame
    if type(record) ~= "table" then return false end
    return (tonumber(record.count) or 0) > 0 or record.entered == true
  end

  local function clock()
    local other = mod.find and mod.find("gleaming_clock")
    return other and other.exports or nil
  end

  -- Rotation.today's input for now.
  local function context()
    local save = game and game.save
    local world = game and game.world
    return {
      day = Day.today(clock()),
      trainerId = save and save.player and tonumber(save.player.id) or 0,
      started = eventSet(Places.START_EVENT),
      kanto = hallOfFame(save),
      event = eventSet,
      mapId = world and world.map and world.map.id or nil,
    }
  end

  -- The heist now (Rotation.today's table), or nil: none with ROCKET
  -- HEISTS OFF, before the Radio Tower is free, or with no save loaded.
  -- The period's record is written to the save data when it changes.
  local function today()
    if not on() or not (game and game.save) then return nil end
    local stored = mod.save and mod.save:get("heist")
    local heist, rec = Rotation.today(context(), stored)
    if rec ~= stored and mod.save then mod.save:set("heist", rec) end
    return heist
  end

  -- Slot `slot` of today's squad beaten (1..3 the grunts, 4 the
  -- executive, who ends the heist).  Returns true when it counted.
  local function beat(slot)
    local heist = today()
    if not heist or heist.done then return false end
    local counted = Rotation.beat(heist.record, slot)
    if counted and mod.save then mod.save:set("heist", heist.record) end
    return counted
  end

  local function badges(save)
    local n = 0
    for _, v in pairs(save and save.player and save.player.badges or {}) do if v then n = n + 1 end end
    return n
  end
  local function topLevel(save)
    local top = 5
    for _, mon in ipairs(save and save.party or {}) do
      if type(mon) == "table" and (tonumber(mon.level) or 0) > top then top = mon.level end
    end
    return top
  end

  -- The executives' own sprites on the maps (src/Sprites.lua): the
  -- records and palettes once, the story's executives dressed as
  -- EXECUTIVES says, before each map loads its objects.  `kept` holds
  -- Crystal's own sprite of each one, for CRYSTAL.
  local spritesIn, kept = false, {}
  local function dressExecutives()
    local data = game and game.data
    if not data then return end
    spritesIn = Sprites.apply(data, Executives.PEOPLE, Executives.STORY, named(), kept) ~= nil
  end

  -- The squads' objects, flags, rows and songs for now (src/Install.lua).
  -- Run before each map loads and when the game is ready.
  local songs, scripts = {}, {}
  local installed = false
  local function sync()
    local data, world, save = game and game.data, game and game.world, game and game.save
    if not (installed and data and world and world.events and save) then return nil end
    return Install.sync(today(), {
      data = data, events = world.events, member = Install.member,
      top = topLevel(save), badges = badges(save), trainerId = save.player and save.player.id or 0,
      named = named(), sprites = spritesIn, songs = songs, scripts = scripts,
    })
  end

  local lendTeams, addPages, nameExecutives, heistPerson
  mod.events:on("game.ready", function(payload)
    game = payload and payload.game
    local data = game and game.data
    if data then installed = Install.apply(data) end
    pcall(nameExecutives)
    pcall(dressExecutives)
    pcall(sync)
    pcall(lendTeams)
    pcall(addPages)
  end)
  -- Before the next map loads its objects (and its song), and once it has
  -- loaded (a new period starts its heist; a squad kept past its days
  -- leaves once the player is out).
  mod.events:on("map.exited", function() pcall(nameExecutives) pcall(dressExecutives) pcall(sync) end)
  mod.events:on("map.entered", function() pcall(nameExecutives) pcall(dressExecutives) pcall(sync) end)

  -- After a battle won: the Rocket leaves (its script then hides it).  The
  -- third grunt down brings the executive out to fight; the executive down
  -- ends the heist and gives the place its own song back.
  local function toggle(placeId, slot, visible)
    local world = game and game.world
    local _, index, mapId = Install.object(world and world.maps, placeId, slot)
    if index and world.map and world.map.id == mapId and mod.world and mod.world.toggleObject then
      pcall(mod.world.toggleObject, mod.world, mapId, index, visible)
    end
  end
  mod.commands:register(Install.LEAVE, function(_, slot)
    slot = tonumber(slot)
    local heist = today()
    if not (heist and slot) then return nil end
    beat(slot)
    local state = sync()
    local s = state and state[heist.place.id]
    toggle(heist.place.id, slot, false)
    if s and slot < Rotation.SQUAD and s.show[Rotation.SQUAD] then
      toggle(heist.place.id, "wait", false)
      toggle(heist.place.id, Rotation.SQUAD, true)
    end
    if slot == Rotation.SQUAD and game.world and game.world.playMapMusic then
      pcall(game.world.playMapMusic, game.world)
    end
    return nil
  end)
  -- Whether the executive also gives coins back: 1 in the Game Corner.
  mod.commands:register(Install.COINS, function(ctx)
    local heist = today()
    local vm = ctx and ctx.vm
    if vm then vm.scriptVar = (heist and heist.place and heist.place.id == "game_corner") and 1 or 0 end
    return nil
  end)
  -- Which prize the executive gives: its place in Squad.allPrizes().
  mod.commands:register(Install.PRIZE, function(ctx)
    local heist = today()
    local vm = ctx and ctx.vm
    if not vm then return nil end
    local save = game and game.save
    local prize = heist and Squad.prize(heist.period, save and save.player and save.player.id or 0)
    vm.scriptVar = 0
    for i, p in ipairs(Squad.allPrizes()) do if prize and p[1] == prize[1] then vm.scriptVar = i end end
    return nil
  end)

  -- ---------------------------------------------------- ROCKET TEAMS (PR 4)

  -- The story's Rocket teams (src/Story.lua), written over the team Crystal
  -- built before any other mod sees it (the lowest priority runs first):
  -- Gleaming Scaling then raises it, Gleaming Difficulty trains it.
  Story.PRIORITY = -10
  mod.hooks:wrap("trainer.party", function(nextFn, classId, memberId, party)
    party = nextFn(classId, memberId, party)
    local data = game and game.data
    if not (data and gleamingTeams()) then return party end
    Story.rewrite(memberId, party, function(species, level, moves)
      local list
      if moves then
        list = {}
        for _, id in ipairs(moves) do
          local def = data.moves and data.moves[id]
          list[#list + 1] = { id = id, pp = def and def.pp or 0, maxPp = def and def.pp or 0 }
        end
      end
      return Mon.new(data, species, level, { moves = list,
        dvs = { attack = 9, defense = 8, speed = 8, special = 8 } })
    end)
    return party
  end, Story.PRIORITY)

  -- Gleaming Difficulty's HARD and ULTRA: the executives' own sets
  -- (Story.hard) while ROCKET TEAMS is GLEAMING, through its Teams
  -- registry (the newest wave is asked first).  Once, when the game is
  -- ready (every mod has run).
  local registered = false
  function lendTeams()
    if registered then return end
    local other = mod.find and mod.find("gleaming_difficulty")
    local Teams = other and other.exports and other.exports.Teams
    if not (Teams and Teams.register) then return end
    Teams.register(Story.wave(gleamingTeams))
    if type(Teams.ABILITIES) == "table" then
      for species, id in pairs(Story.ABILITIES) do
        if Teams.ABILITIES[species] == nil then Teams.ABILITIES[species] = id end
      end
    end
    registered = true
  end

  -- ------------------------------------- EXECUTIVES (executives plan, PR 1)

  local function classes()
    local data = game and game.data
    return data and data.trainers and data.trainers.classes or nil
  end
  -- The classes' and the story rows' names for EXECUTIVES now.
  function nameExecutives() Executives.apply(classes(), named()) end

  -- Names as EXECUTIVES says now for every battle and speaker tab: the
  -- engine reads a trainer's names through Trainers.lookup, before the
  -- team is built, so the names follow a change made on the same map.
  local okT, Trainers = pcall(require, "src.world.gen2.Trainers")
  if okT and type(Trainers) == "table" and type(Trainers.lookup) == "function"
    and not Trainers.gleamingRocketsNames then
    local lookup = Trainers.lookup
    Trainers.lookup = function(...)
      pcall(nameExecutives)
      return lookup(...)
    end
    Trainers.gleamingRocketsNames = true
  end

  -- The four portraits, made from the player's own pictures the first time
  -- a battle draws them, and the four map sprites from Crystal's Rocket
  -- sprites the first time a map shows one.
  local okAssets, Assets = pcall(require, "src.render.Assets")
  if okAssets and type(Assets) == "table" and Assets.compose then
    for _, person in ipairs(Executives.ORDER) do
      Assets.compose(Sprites.image(person), function()
        local data = game and game.data
        local base = data and data.gen2Sprites and data.gen2Sprites[Sprites.BASE[Executives.PEOPLE[person].pic]]
        if not (base and base.image) then return love.image.newImageData(16, 16 * Sprites.FRAMES) end
        return Sprites.bake(Assets.imageData(base.image), love.image.newImageData)
      end)
    end
    for _, person in ipairs(Executives.ORDER) do
      Assets.compose(Executives.picPath(person), function()
        local data = game and game.data
        local pic = Executives.PEOPLE[person].pic
        local hud = data and data.gen2MenuGfx and data.gen2MenuGfx.battleHud
        local path = hud and hud.trainerPics and hud.trainerPics[pic]
        local pal = data and data.gen2Palettes and data.gen2Palettes.trainers
        local skin = pal and pal[pic] and pal[pic][1] or { 208, 120, 64 }
        if not path then return love.image.newImageData(56, 56) end
        return Executives.portrait(person, Assets.imageData(path), skin, love.image.newImageData)
      end)
    end
  end

  -- Each executive battle's portrait: the class's picture is the
  -- executive's for this battle (Crystal's with CRYSTAL).  The team is
  -- built before the battle screen opens, so this runs first.
  mod.hooks:wrap("trainer.party", function(nextFn, classId, memberId, party)
    local cs = classes()
    local class = cs and cs[classId]
    if class and (classId == "EXECUTIVEM" or classId == "EXECUTIVEF") then
      pcall(nameExecutives)
      Executives.dress(class, named() and Executives.of(Executives.row(class, memberId)) or nil)
    end
    return nextFn(classId, memberId, party)
  end, Story.PRIORITY - 1)

  -- The scripted scenes' lines on Gleaming UI's speaker tab.
  mod.hooks:wrap("script.command", function(nextFn, ctx, op, args, cmd)
    local person = op == "writetext" and type(cmd) == "table" and Executives.SPEAKERS[cmd.text]
    if not (person and named()) then return nextFn(ctx, op, args, cmd) end
    local ui = mod.find and mod.find("gleaming_ui")
    local Speaker = ui and ui.exports and ui.exports.Speaker
    if not (Speaker and Speaker.as and Speaker.tabOn and Speaker.tabOn()) then return nextFn(ctx, op, args, cmd) end
    return Speaker.as(Executives.label(person), nextFn, ctx, op, args, cmd)
  end)

  -- ------------------------------------------------ debug and AGENDA (PR 5)

  -- The heist's executive by name now (EXECUTIVES on NAMES), or nil.
  function heistPerson()
    local heist = today()
    if not (heist and named()) then return nil end
    local save = game and game.save
    return Squad.member(heist.period, save and save.player and save.player.id or 0, Rotation.SQUAD).person
  end

  -- The debug menu's tab (src/Debug.lua), only when gleaming_debug, a
  -- development tool, is installed; the AGENDA's row, map mark, news,
  -- GUIDE entry and call (src/Agenda.lua) when gleaming_agenda is.  Asked
  -- when the game is ready, when every mod has run; both replace their
  -- entries by id, so a second game.ready adds nothing twice.
  function addPages()
    local debug = mod.find and mod.find("gleaming_debug")
    if debug and debug.exports and debug.exports.addPage then
      local function save() return game and game.save end
      require(src .. "Debug").register(debug.exports, {
        on = on,
        started = function() return eventSet(Places.START_EVENT) end,
        today = today,
        places = Places.LIST,
        force = function(placeId) return mod.exports.force(placeId) end,
        prize = function()
          local heist = today()
          local s = save()
          return heist and Squad.prize(heist.period, s and s.player and s.player.id or 0) or nil
        end,
        member = function(slot)
          local heist = today()
          local s = save()
          if not heist then return nil end
          sync()
          local m = Squad.member(heist.period, s and s.player and s.player.id or 0, slot)
          local number = Install.member and Install.member(m.class, slot)
          return number and { class = m.class, member = number } or nil
        end,
        gleamingTeams = gleamingTeams,
        named = named,
        person = heistPerson,
      })
    end
    local agenda = mod.find and mod.find("gleaming_agenda")
    if agenda and agenda.exports then
      require(src .. "Agenda").register(agenda.exports, { today = today, person = heistPerson })
    end
  end

  local exports = mod.exports or {}
  mod.exports = exports
  exports.Story = Story
  exports.Executives = Executives
  exports.Sprites = Sprites
  -- EXECUTIVES as it counts now (true: NAMES).
  exports.named = named
  -- ROCKET TEAMS as it counts now (true: GLEAMING).
  exports.gleamingTeams = gleamingTeams
  exports.Day = Day
  exports.Places = Places
  exports.Rotation = Rotation
  -- ROCKET HEISTS as it counts now.
  exports.on = on
  exports.today = today
  exports.beat = beat
  exports.Install = Install
  exports.Squad = Squad
  -- The squads' state now (Install.state), after syncing the flags.
  exports.sync = sync
  -- For the drivers and the debug menu: the period's heist at place
  -- `placeId` from now on (a new record), then synced.
  exports.force = function(placeId)
    local heist = today()
    if not (heist and Places.BY_ID[placeId] and mod.save) then return false end
    mod.save:set("heist", { period = heist.period, place = placeId,
      beaten = { false, false, false, false }, done = false })
    sync()
    return true
  end
end
