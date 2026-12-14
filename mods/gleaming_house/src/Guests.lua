-- The visitors and the guest book in the game (docs/dev/house-plan.md,
-- pull request 10).  The rules and the words are src/Visitors.lua's, the
-- book's screen src/GuestBook.lua's.
--
--   Guests.install(mod, deps)
--
-- deps: Patch, Room, on() (the option HOUSE), owned(), game().
--
-- Save data (mod.save): `visitor` (the day's draw: { day, tid, key, gifted,
-- done, won, first }), `lastVisitor` ({ day, key }, so tomorrow's is not the
-- same) and `guests` (the guest book).
--
-- In the room: the day's visitor stands above the table's right half while
-- they wait (an object of the room's, put in before the map is built).
-- Their script asks the mod: TALK (the lines, the gift, the question; 1 when
-- a battle follows, with the trainer loaded), RESULT (the battle counted),
-- AFTER (the parting line, Battle Points, the first win's prize) and STAYS
-- (1 when they leave without a battle).  The battle can be lost
-- (BATTLETYPE_CANLOSE); the party is healed after it.  A `trainer.party`
-- hook raises the team's levels to the player's highest.
local base = (...):gsub("Guests$", "")
local Visitors = require(base .. "Visitors")
local Day = require(base .. "Day")
local GuestBook = require(base .. "GuestBook")

local Guests = {}

Guests.SCRIPT = "gleaming_house:visitor"
Guests.TALK = "gleaming_house:visitor_talk"
Guests.RESULT = "gleaming_house:visitor_result"
Guests.AFTER = "gleaming_house:visitor_after"
Guests.STAYS = "gleaming_house:visitor_stays"
Guests.TEXT_WIN = "gleaming_house:visitor_win"
Guests.TEXT_LOSS = "gleaming_house:visitor_loss"
Guests.TAG = "visitor"
Guests.STANDING_DOWN = 6
Guests.VAR_BATTLETYPE, Guests.BATTLETYPE_CANLOSE = 0x03, 1
Guests.MAX_STACK = 99

-- The script the visitor runs: the talk, then a battle or not.
function Guests.script(heal)
  local healRow = heal and { op = "special", id = heal } or nil
  local rows = {
    { op = "faceplayer" },
    { op = "opentext" },
    { op = "modcommand", verb = Guests.TALK, args = {} },
    { op = "iffalse", script = {
      { op = "closetext" },
      { op = "modcommand", verb = Guests.STAYS, args = {} },
      { op = "iftrue", script = { { op = "disappear", object = 254 }, { op = "end" } } },
      { op = "end" },
    } },
    { op = "closetext" },
    { op = "winlosstext", winText = Guests.TEXT_WIN, lossText = Guests.TEXT_LOSS },
    { op = "loadvar", args = { Guests.VAR_BATTLETYPE, Guests.BATTLETYPE_CANLOSE } },
    { op = "startbattle" },
    { op = "modcommand", verb = Guests.RESULT, args = {} },
    -- `reloadmap`, not `reloadmapafterbattle`: that one ends the script on
    -- a loss.
    { op = "reloadmap" },
  }
  if healRow then rows[#rows + 1] = healRow end
  for _, r in ipairs({
    { op = "opentext" },
    { op = "modcommand", verb = Guests.AFTER, args = {} },
    { op = "closetext" },
    { op = "disappear", object = 254 },
    { op = "end" },
  }) do rows[#rows + 1] = r end
  return rows
end

-- The visitor's object, or nil.  `look` (Gleaming Rivals' Cap and Laser):
-- palette, who (the rivals mod paints Laser purple by it).
function Guests.object(sprite, look)
  look = look or {}
  return {
    type = 0, sprite = sprite, movement = Guests.STANDING_DOWN, x = Visitors.CELL.x, y = Visitors.CELL.y,
    radius = { x = 0, y = 0 }, hours = { -1, -1 }, palette = look.palette or 0, sight = 0, eventFlag = 0xFFFF,
    scriptKey = Guests.SCRIPT, gleamingHouse = Guests.TAG, gleamingRivalsWho = look.who,
  }
end

-- The room's objects with the visitor put in (or taken out: `object` nil).
function Guests.place(def, object)
  if type(def) ~= "table" then return end
  def.objects = def.objects or {}
  for i = #def.objects, 1, -1 do
    local o = def.objects[i]
    if type(o) == "table" and o.gleamingHouse == Guests.TAG then table.remove(def.objects, i) end
  end
  if not object then return end
  local n = 0
  for _, o in ipairs(def.objects) do n = math.max(n, o.index or 0) end
  object.index = n + 1
  table.insert(def.objects, object)
end

-- An item given: into the bag, else the PC (save.pcItems, by name).
-- Answers "bag", "pc" or nil.
function Guests.giveItem(vm, save, item, count)
  if not (item and item.index) then return nil end
  if vm and vm.giveItemFn and vm.giveItemFn(item.index, count) ~= false then return "bag" end
  if type(save) ~= "table" then return nil end
  save.pcItems = save.pcItems or {}
  local id = item.id or item.name
  save.pcItems[id] = math.min(Guests.MAX_STACK, (save.pcItems[id] or 0) + count)
  return "pc"
end

function Guests.install(mod, deps)
  local Patch, Room = deps.Patch, deps.Room
  local function game() return deps.game() end
  local function find(id)
    local found = mod.find and mod.find(id)
    return (found and found.exports) or nil
  end
  local function has(id) return find(id) ~= nil end
  local function today() return Day.day(find("gleaming_clock")) end
  local function trainerId()
    local save = game() and game().save
    local player = type(save) == "table" and save.player
    return type(player) == "table" and tonumber(player.id) or 0
  end
  local function playerName()
    local save = game() and game().save
    return (save and save.player and save.player.name) or "YOU"
  end
  local function eventIds()
    local data = game() and game().data
    local ok, FlagIds = pcall(require, "src.core.gen2.FlagIds")
    if not ok then return {} end
    local okIds, ids = pcall(FlagIds.events, data and data.gen2Constants)
    return okIds and ids or {}
  end
  local function eventOn(id)
    local events = game() and game().world and game().world.events
    return id ~= nil and events ~= nil and events:get(id) == true
  end
  local function event(name) return eventOn(eventIds()[name]) end
  local function badge(name)
    local world = game() and game().world
    local ok, EngineFlags = pcall(require, "src.core.gen2.EngineFlags")
    if not (ok and world and world.engineFlag) then return false end
    local okId, id = pcall(EngineFlags.id, "ENGINE_" .. name .. "BADGE")
    return okId and id ~= nil and world:engineFlag(id) == true
  end
  local JOHTO = { "ZEPHYR", "HIVE", "PLAIN", "FOG", "STORM", "MINERAL", "GLACIER", "RISING" }
  local KANTO = { "BOULDER", "CASCADE", "THUNDER", "RAINBOW", "SOUL", "MARSH", "VOLCANO", "EARTH" }
  local function badges()
    local n = 0
    for _, list in ipairs({ JOHTO, KANTO }) do
      for _, b in ipairs(list) do if badge(b) then n = n + 1 end end
    end
    return n
  end
  local function hof()
    local save = game() and game().save
    local ok, HallOfFame = pcall(require, "src.core.gen2.HallOfFame")
    return ok and save ~= nil and HallOfFame.hasEntered and HallOfFame.hasEntered(save) and true or false
  end
  -- The Pokedex's caught count (save.pokedex.caught, by species).
  local function caught()
    local save = game() and game().save
    local dex = save and save.pokedex
    local c = 0
    for _, v in pairs(type(dex) == "table" and type(dex.caught) == "table" and dex.caught or {}) do
      if v then c = c + 1 end
    end
    return c
  end
  local function gender()
    local save = game() and game().save
    return save and save.player and save.player.gender
  end
  local function rivals() return find("gleaming_rivals") end
  local function krisWho()
    local r = rivals()
    return r and r.Kris and r.Kris.who and r.Kris.who(gender()) or { name = "KRIS", sprite = "SPRITE_KRIS" }
  end
  -- Cap or Laser as the rivals mod tells them, or nil.
  local function rivalGuest(key)
    local p = Visitors.person(key)
    local r = rivals()
    if not (p and p.kind == "rival" and r and type(r.houseGuest) == "function") then return nil end
    local ok, g = pcall(r.houseGuest, key)
    return ok and type(g) == "table" and g or nil
  end
  local function modeOf(key) return Visitors.mode(key, rivalGuest(key)) end
  local function nameOf(key)
    if key == "kris" then return krisWho().name end
    local p = Visitors.person(key)
    return p and p.name
  end
  local function spriteOf(key)
    if key == "kris" then return krisWho().sprite end
    local g = rivalGuest(key)
    if g and g.sprite then return g.sprite end
    local p = Visitors.person(key)
    return p and p.sprite
  end

  -- ---------------------------------------------------------- the day
  local function book()
    local b = mod.save and mod.save:get("guests")
    return type(b) == "table" and b or {}
  end
  local function setBook(b) if mod.save then mod.save:set("guests", b) end end
  local function poolEnv()
    return {
      owned = deps.owned(), event = event, badge = badge, has = has,
      krisNumber = function()
        local r = rivals()
        return r ~= nil and r.hasNumber ~= nil and r.hasNumber() == true
      end,
      rival = rivalGuest,
    }
  end
  -- The day's draw, made once a day (and again for another trainer).
  local function visit()
    if not (mod.save and game() and game().save and game().world) then return nil end
    if not (deps.on() and deps.owned()) then return nil end
    local day, tid = today(), trainerId()
    local v = mod.save:get("visitor")
    if type(v) == "table" and v.day == day and v.tid == tid then return v end
    local last = mod.save:get("lastVisitor")
    local yesterday = type(last) == "table" and last.day == day - 1 and last.key or nil
    local b = book()
    local key = Visitors.draw(day, tid, Visitors.pool(poolEnv()), yesterday,
      function(k) return Visitors.visited(b, k) end)
    v = { day = day, tid = tid, key = key or false }
    mod.save:set("visitor", v)
    if key then mod.save:set("lastVisitor", { day = day, key = key }) end
    return v
  end
  local function setVisit(v) if mod.save then mod.save:set("visitor", v) end end
  -- Gleaming Rivals' Cap and Laser have the room today (their
  -- invitation): nobody else waits.
  local function roomTaken()
    local r = rivals()
    if not (r and type(r.roomTaken) == "function") then return false end
    local ok, taken = pcall(r.roomTaken)
    return ok and taken == true
  end
  -- Who waits now: the visit, or nil.
  local function waiting()
    if roomTaken() then return nil end
    local v = visit()
    if v and v.key and not v.done then return v end
    return nil
  end
  Guests.waiting, Guests.visit = waiting, visit

  -- ---------------------------------------------------------- the room
  local function special(name)
    local world = game() and game().world
    if world and world.specialIdNamed then
      local ok, id = pcall(world.specialIdNamed, world, name)
      if ok then return id end
    end
    return nil
  end
  local function prepare(mapId)
    if mapId ~= Room.ID then return end
    local data = game() and game().data
    local def = data and data.gen2Maps and data.gen2Maps[Room.ID]
    if not def then return end
    local v = waiting()
    local sprite = v and spriteOf(v.key)
    if not (sprite and data.gen2Sprites and data.gen2Sprites[sprite]) then
      Guests.place(def, nil)
      return
    end
    local lines = Visitors.LINES[v.key] or {}
    data.gen2Text = data.gen2Text or {}
    local fill = { PLAYER = playerName() }
    data.gen2Text[Guests.TEXT_WIN] = Visitors.fill(lines.win or "…", fill)
    data.gen2Text[Guests.TEXT_LOSS] = Visitors.fill(lines.loss or "…", fill)
    data.gen2Scripts = data.gen2Scripts or {}
    data.gen2Scripts[Guests.SCRIPT] = Guests.script(special("HealParty"))
    Guests.place(def, Guests.object(sprite, rivalGuest(v.key)))
  end
  Guests.prepare = prepare

  local okW, World = pcall(require, "src.world.gen2.World")
  if okW and type(World) == "table" then
    Patch.wrap(World, "setMap", "gleaming_house.guests", function(original, self, mapId, ...)
      if game() and self == game().world then
        local ok, err = pcall(prepare, mapId)
        if not ok and mod.log then mod.log:warn("visitors: %s", tostring(err)) end
      end
      return original(self, mapId, ...)
    end)
  end
  -- With Gleaming Agenda: a row on YOU while somebody waits, and a GUIDE
  -- entry.
  local agendaAdded = false
  local function agenda()
    local a = find("gleaming_agenda")
    if agendaAdded or not (a and a.API == 1 and type(a.add) == "function") then return end
    agendaAdded = true
    a.add({ id = "gleaming_house.visitor", kind = "row", page = "you", rows = function()
      local ok, v = pcall(waiting)
      if not (ok and v) then return nil end
      local name = Visitors.mixed(nameOf(v.key))
      local mode = modeOf(v.key)
      local fight = mode == "fight" or (mode == "friend" and v.gifted)
      return { icon = fight and "swords" or "present", title = "Visitor",
        detail = name .. (fight and " wants a battle" or " at home"), map = Room.TOWN }
    end })
    local pages = {}
    for i, page in ipairs(Visitors.GUIDE) do pages[i] = page end
    if has("gleaming_rivals") then pages[#pages + 1] = Visitors.GUIDE_RIVALS end
    a.add({ id = "gleaming_house.guide", kind = "guide", title = "Visitors", pages = pages })
  end
  mod.events:on("game.ready", function()
    pcall(agenda)
    local world = game() and game().world
    if world and world.map and world.map.id == Room.ID and world.rebuildPeople then
      pcall(prepare, Room.ID)
      pcall(world.rebuildPeople, world)
    end
  end)

  -- ---------------------------------------------------------- the talk
  local function S() return require("src.script.gen2.Specials").shared end
  local function say(vm, text)
    vm:showRaw(Visitors.fill(text, { PLAYER = playerName() }))
  end
  local function yesNo(vm, text)
    S().showRawHeld(vm, Visitors.fill(text, { PLAYER = playerName() }))
    return coroutine.yield({ kind = "yesorno" }) and true or false
  end
  local function give(vm, name, count)
    local data = game() and game().data
    local item = data and data.items and data.items[name]
    if not item then return end
    local save = game().save
    local where = Guests.giveItem(vm, save, item, count)
    if not where then return end
    local label = (vm.getItemNameFn and vm.getItemNameFn(item.index)) or item.name or name
    local text = count > 1 and ("{PLAYER} received\n" .. count .. " " .. label .. "!")
      or ("{PLAYER} received\n" .. label .. "!")
    say(vm, text)
    if where == "pc" then say(vm, Visitors.TEXT.toPc) end
  end

  -- A gift's row: Gleaming Exp's candies into its jar (the jar first if the
  -- bag has none; its lines say what came) when the row has some and the
  -- mod is installed, else the item.
  local function giveRow(vm, row)
    local exp = row.candy and find("gleaming_exp")
    if exp and exp.giveCandy then
      local _, got = exp.giveCandy(row.candy, row.candies or 1, game().save)
      for _, line in ipairs(got or {}) do say(vm, line) end
      return
    end
    give(vm, row[1], row[2])
  end

  -- Kris's last team (gleaming_rivals).
  local function krisTrainer()
    local r = rivals()
    if not (r and r.member and r.Meetings) then return nil end
    local n = Visitors.krisTeam(function(m) return eventOn(r.Meetings.doneFlag(m)) end)
    local m = r.member(n)
    return m and m.class and { class = m.class, member = m.member, classId = m.classId }
  end
  -- A leader's member: their gym's team before Red, gleaming_rematch's
  -- second (or HARD) team after.
  local function leaderMember(p, class)
    local rm = find("gleaming_rematch")
    if not (rm and rm.redBeaten and rm.redBeaten() and rm.Leaders) then return 1 end
    local id = p.class .. ((rm.hard and rm.hard()) and rm.Leaders.HARD_SUFFIX or rm.Leaders.MEMBER_SUFFIX)
    for i, t in ipairs(class.trainers or {}) do if t.id == id then return i end end
    return 1
  end
  -- The battle's trainer for `key`: { class index, member } or nil.
  local function trainerFor(key, data)
    local p = Visitors.person(key)
    local classes = data.trainers and data.trainers.classes
    if not (p and classes) then return nil end
    if key == "kris" then return krisTrainer() end
    if p.kind == "rival" then
      local g = rivalGuest(key)
      return g and g.trainer
    end
    local class = classes[p.class]
    if not class then return nil end
    if p.leader then return { class = class.index, member = leaderMember(p, class), classId = p.class } end
    local ids = eventIds()
    local starter = eventOn(ids.EVENT_GOT_TOTODILE_FROM_ELM) and "TOTODILE"
      or eventOn(ids.EVENT_GOT_CHIKORITA_FROM_ELM) and "CHIKORITA" or "CYNDAQUIL"
    return { class = class.index, member = Visitors.silverMember(starter), classId = p.class }
  end
  local pendingRaise
  local function partyTop()
    local top = 0
    for _, mon in ipairs(game() and game().save and game().save.party or {}) do
      if type(mon) == "table" and not mon.isEgg then top = math.max(top, tonumber(mon.level) or 0) end
    end
    return top
  end

  mod.commands:register(Guests.TALK, function(ctx)
    local vm = ctx and ctx.vm
    if not vm then return nil end
    vm.scriptVar = 0
    local v = waiting()
    local data = game() and game().data
    if not (v and data) then return nil end
    local key = v.key
    local mode = modeOf(key)
    local lines = Visitors.LINES[key] or {}
    if mode ~= "fight" and not v.gifted then
      local n = key == "oak" and caught() or badges()
      local hello = Visitors.hello(key, v.day, v.tid)
      if hello then say(vm, Visitors.fill(hello, { N = n })) end
      if lines.gift then say(vm, lines.gift) end
      for _, row in ipairs(Visitors.gift(key, v.day, v.tid, { badges = badges(), hof = hof(), caught = caught() })) do
        giveRow(vm, row)
      end
      v.gifted = true
      local b = book()
      Visitors.count(b, key, "gift")
      setBook(b)
      if mode == "gift" then
        v.done = true
        setVisit(v)
        return nil
      end
      setVisit(v)
    end
    -- Cap and Laser after their ending: their own new line.
    local guest = rivalGuest(key)
    local ask = (guest and guest.ask) or (mode == "fight" and lines.rematch) or lines.ask
    if not ask then return nil end
    if not yesNo(vm, ask) then
      say(vm, lines.later)
      return nil
    end
    local t = trainerFor(key, data)
    if not (t and vm.lookupTrainer) then return nil end
    vm.trainer = vm:lookupTrainer(t.class, t.member)
    if not vm.trainer then return nil end
    pendingRaise = { classId = t.classId, top = partyTop() }
    v.done = true
    setVisit(v)
    vm.scriptVar = 1
    return nil
  end)

  mod.commands:register(Guests.STAYS, function(ctx)
    local vm = ctx and ctx.vm
    local v = mod.save and mod.save:get("visitor")
    if vm then vm.scriptVar = (type(v) == "table" and v.done) and 1 or 0 end
    return nil
  end)

  -- startbattle left 0 for a win, 1 for a loss.
  mod.commands:register(Guests.RESULT, function(ctx)
    local vm = ctx and ctx.vm
    local v = mod.save and mod.save:get("visitor")
    if not (vm and type(v) == "table" and v.key) then return nil end
    local won = (vm.scriptVar or 0) == 0
    local b = book()
    v.won = won
    v.first = Visitors.count(b, v.key, won and "won" or "lost", v.gifted == true)
    setBook(b)
    setVisit(v)
    return nil
  end)

  -- The first win's prize: a decoration not owned yet (the bedroom's PC
  -- holds them), else a Rare Candy.
  local function prize(vm, key)
    local events = game() and game().world and game().world.events
    local okD, Decorations = pcall(require, "src.core.gen2.Decorations")
    local unowned = {}
    if okD and events then
      -- DECOFLAG 0 to 42: every bed, carpet, plant, poster, console, doll
      -- and big doll; not the two trophies (43, 44).
      for flag = 0, 42 do
        local id = Decorations.idForFlag(flag)
        if id and not Decorations.owns(events, id) then
          unowned[#unowned + 1] = id
        end
      end
    end
    if #unowned > 0 then
      local id = Day.pick(unowned, 0, trainerId(), Visitors.SALT, "prize", key)
      if Decorations.give(events, id) then
        say(vm, Visitors.fill(Visitors.TEXT.prizeDeco, { WHAT = Decorations.name(id) }))
        return
      end
    end
    give(vm, "RARE_CANDY", 1)
  end

  mod.commands:register(Guests.AFTER, function(ctx)
    local vm = ctx and ctx.vm
    local v = mod.save and mod.save:get("visitor")
    if not (vm and type(v) == "table" and v.key) then return nil end
    local lines = Visitors.LINES[v.key] or {}
    if lines.after then say(vm, lines.after) end
    if v.won then
      local fr = find("gleaming_frontier")
      local given = fr and fr.give and fr.give(Visitors.BP) or 0
      if given > 0 then say(vm, Visitors.fill(Visitors.TEXT.bp, { N = given })) end
      if v.first then prize(vm, v.key) end
    end
    return nil
  end)

  -- The team up to the player's highest level, before Gleaming Rivals'
  -- names (5) and Gleaming Difficulty (10), after Gleaming Scaling (0).
  local okMon, Mon = pcall(require, "src.battle.gen2.Mon")
  mod.hooks:wrap("trainer.party", function(nextFn, classId, memberId, party)
    party = nextFn(classId, memberId, party)
    local pend = pendingRaise
    if not (pend and okMon and type(party) == "table") then return party end
    pendingRaise = nil
    local data = game() and game().data
    if not data then return party end
    local levels = {}
    for i, mon in ipairs(party) do levels[i] = tonumber(mon.level) or 1 end
    local out, delta = Visitors.scaled(levels, pend.top)
    if delta == 0 then return party end
    local sc = find("gleaming_scaling")
    local evolve = sc and sc.Scaling and sc.Scaling.evolve and function(pokemon, species, to)
      return sc.Scaling.evolve(pokemon, species, to, { classId = classId })
    end
    for i, mon in ipairs(party) do
      local species = mon.item == "EVERSTONE" and mon.species
        or Visitors.grown(data.pokemon, mon.species, out[i], evolve)
      local def = data.pokemon[species]
      if def then
        mon.species, mon.level = species, out[i]
        mon.experience = Mon.experienceForLevel(Mon.growthFor(data, def.growthRate), out[i])
        mon.hp = nil
        Mon.refreshStats(mon, data)
      end
    end
    return party
  end, 1)

  -- ---------------------------------------------------------- the book
  local function rows() return Visitors.rows(book(), nameOf) end
  mod.commands:register(Room.GUEST_BOOK, function(ctx)
    local vm = ctx and ctx.vm
    local g = game()
    local kit = find("gleaming_ui")
    if not vm then return nil end
    if not (g and g.stack and kit and kit.Draw) then
      local n = #rows()
      say(vm, n == 0 and "The GUEST BOOK.\nNobody signed it\vyet."
        or ("The GUEST BOOK.\n" .. n .. (n == 1 and " guest" or " guests") .. " signed\vit."))
      return nil
    end
    S().block(vm, function(done)
      g.stack:push(GuestBook.new(g, { kit = kit, rows = rows,
        total = function() return Visitors.everyone(has) end, onClose = function() done(0) end }))
    end)
    return nil
  end)

  return {
    visit = visit, waiting = waiting, book = book, rows = rows, prepare = prepare, nameOf = nameOf,
    pool = function() return Visitors.pool(poolEnv()) end,
    -- A visit counted for `key` (Gleaming Rivals' invitation).
    countVisit = function(key)
      local b = book()
      Visitors.count(b, key, "gift")
      setBook(b)
    end,
    setVisitor = function(key)
      local v = { day = today(), tid = trainerId(), key = key or false }
      setVisit(v)
      return v
    end,
  }
end

return Guests
