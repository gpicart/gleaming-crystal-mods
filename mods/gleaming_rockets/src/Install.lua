-- The squads on Crystal's maps.
--
-- Install.apply puts on the game's data, once, everything a squad needs in
-- every place that has posts (src/Posts.lua):
--   * on the map, one trainer object per post (Crystal's OBJECTTYPE_TRAINER,
--     seeing `sight` cells the way it faces), and beside the executive's a
--     person who only says "Deal with my grunts first." while a grunt is
--     still standing;
--   * four trainers of the mod in each of Crystal's GRUNTM, GRUNTF,
--     EXECUTIVEM and EXECUTIVEF classes, one per slot, whose rows are
--     written before each map loads (src/Teams.lua);
--   * the lines and the scripts: the greeting, the battle's lines, and
--     after the battle the parting line, the executive's prize, and the
--     Rocket leaving (Install.LEAVE, which takes the object off the map:
--     a trainer who saw the player is not LAST_TALKED in the engine, so
--     `disappear LAST_TALKED` would hide whoever the player spoke to last).
--
-- Install.sync, before a map loads (and when a squad member falls on the
-- map), sets the event flags that show or hide each object, the trainers'
-- beaten flags, each object's class and sprite for the period, the rows,
-- and the song of the place's maps (Team Rocket's while the squad is
-- there).
--
-- The mod's event flags start at FIRST_EVENT, past Crystal's 2048 and past
-- Gleaming Moveset's (4096 on): they live in Crystal's own event table.
local Posts = require(((...) or ""):gsub("Install$", "Posts"))
local Places = require(((...) or ""):gsub("Install$", "Places"))
local Lines = require(((...) or ""):gsub("Install$", "Lines"))
local Squad = require(((...) or ""):gsub("Install$", "Squad"))
local Teams = require(((...) or ""):gsub("Install$", "Teams"))
local Rotation = require(((...) or ""):gsub("Install$", "Rotation"))
local People = require(((...) or ""):gsub("Install$", "People"))
local Executives = require(((...) or ""):gsub("Install$", "Executives"))
local Sprites = require(((...) or ""):gsub("Install$", "Sprites"))

local Install = {}

Install.FIRST_EVENT = 4200
Install.KEY = "gleaming_rockets:"
Install.LEAVE = "gleaming_rockets:leave"
Install.PRIZE = "gleaming_rockets:prize"
-- Whether the executive also gives back coins (the Game Corner's), and how
-- many.
Install.COINS = "gleaming_rockets:coins"
Install.COIN_PRIZE = 3000
Install.SONG = "Music_RocketTheme"
Install.CLASSES = { "GRUNTM", "GRUNTF", "EXECUTIVEM", "EXECUTIVEF" }
Install.TAG = "gleamingRockets"

local function placeIndex(placeId)
  for i, p in ipairs(Places.LIST) do if p.id == placeId then return i end end
end

-- The flags of place `placeId`, slot `slot`: the object's hide flag (set:
-- hidden) and the trainer's beaten flag; the waiting executive's hide flag.
function Install.hideFlag(placeId, slot)
  return Install.FIRST_EVENT + (placeIndex(placeId) - 1) * 4 + (slot - 1)
end
function Install.beatenFlag(placeId, slot)
  return Install.FIRST_EVENT + 32 + (placeIndex(placeId) - 1) * 4 + (slot - 1)
end
function Install.waitFlag(placeId)
  return Install.FIRST_EVENT + 64 + (placeIndex(placeId) - 1)
end

local function key(...) return Install.KEY .. table.concat({ ... }, ":") end
Install.key = key

-- The texts and the scripts, as { texts = { key = text }, scripts = {
-- key = rows } }.  `items` answers an item's index.
function Install.content(items)
  local texts, scripts = {}, {}
  local function text(k, body) texts[k] = body return k end
  text(key("gruntWin"), Lines.GRUNT_WIN)
  text(key("gruntLoss"), Lines.GRUNT_LOSS)
  text(key("execWin"), Lines.EXEC_WIN)
  text(key("execLoss"), Lines.EXEC_LOSS)
  for placeId, lines in pairs(Lines.PLACES) do
    for slot, line in ipairs(lines.greetings) do text(key(placeId, "greet", slot), line) end
    text(key(placeId, "greet", Rotation.SQUAD), lines.exec)
  end
  -- After a grunt's battle: the parting line, then the Rocket leaves.
  for slot, line in ipairs(Lines.GRUNT_LEAVES) do
    scripts[key("after", slot)] = {
      { op = "opentext" },
      { op = "writetext", text = text(key("leaves", slot), line) },
      { op = "waitbutton" },
      { op = "closetext" },
      { op = "modcommand", verb = Install.LEAVE, args = { slot } },
      { op = "end" },
    }
  end
  -- After the executive's: the prize (Install.PRIZE answers which one),
  -- the parting line, then the squad is gone.
  local leaveRows = {
    { op = "writetext", text = text(key("leaves", Rotation.SQUAD), Lines.EXEC_LEAVES) },
    { op = "waitbutton" },
    { op = "closetext" },
    { op = "modcommand", verb = Install.LEAVE, args = { Rotation.SQUAD } },
    { op = "end" },
  }
  local exec = {
    { op = "opentext" },
    { op = "writetext", text = text(key("prize"), Lines.EXEC_PRIZE) },
    { op = "promptbutton" },
    { op = "modcommand", verb = Install.PRIZE, args = {} },
  }
  -- In the Game Corner (Install.COINS answers 1), the coins they took too.
  local coins = {
    { op = "writetext", text = text(key("coins"), Lines.EXEC_COINS) },
    { op = "promptbutton" },
    { op = "givecoins", args = { Install.COIN_PRIZE % 0x100, math.floor(Install.COIN_PRIZE / 0x100) } },
  }
  for _, row in ipairs(leaveRows) do coins[#coins + 1] = row end
  scripts[key("coins")] = coins
  for i, prize in ipairs(Squad.allPrizes()) do
    local give = { { op = "verbosegiveitem", item = items(prize[1]), quantity = prize[2] },
      { op = "modcommand", verb = Install.COINS, args = {} },
      { op = "ifequal", value = 1, script = key("coins") } }
    for _, row in ipairs(leaveRows) do give[#give + 1] = row end
    scripts[key("give", i)] = give
    exec[#exec + 1] = { op = "ifequal", value = i, script = key("give", i) }
  end
  for _, row in ipairs(leaveRows) do exec[#exec + 1] = row end
  scripts[key("after", Rotation.SQUAD)] = exec
  scripts[key("wait")] = {
    { op = "faceplayer" },
    { op = "opentext" },
    { op = "writetext", text = text(key("wait"), Lines.EXEC_WAIT) },
    { op = "waitbutton" },
    { op = "closetext" },
    { op = "end" },
  }
  -- The people of a taken place: one line each (src/People.lua).
  for placeId, rows in pairs(People.BY_PLACE) do
    for _, which in ipairs({ "people", "thanks" }) do
      for i, row in ipairs(rows[which] or {}) do
        local k = key(placeId, which, i)
        scripts[k] = {
          { op = "faceplayer" },
          { op = "opentext" },
          { op = "writetext", text = text(k, row.text) },
          { op = "waitbutton" },
          { op = "closetext" },
          { op = "end" },
        }
      end
    end
  end
  return { texts = texts, scripts = scripts }
end

local function nextIndex(def)
  local n = 0
  for _, o in pairs(def.objects or {}) do
    if type(o) == "table" and (o.index or 0) > n then n = o.index end
  end
  return n + 1
end

-- The objects of every place with posts, as { map, object, tag } rows.
-- `member(class, slot)` answers the mod's member number in that class.
function Install.objects(member, classIndex)
  local out = {}
  for _, place in ipairs(Places.LIST) do
    local spec = Posts.of(place.id)
    if spec then
      for slot, post in ipairs(spec.posts) do
        local executive = slot == Rotation.SQUAD
        local class = executive and "EXECUTIVEM" or "GRUNTM"
        out[#out + 1] = { map = post.map, tag = place.id .. ":" .. slot, object = {
          type = 2, sprite = "SPRITE_ROCKET", movement = Posts.MOVEMENT[post.facing],
          x = post.x, y = post.y, radius = { x = 0, y = 0 }, hours = { -1, -1 },
          palette = 0, sight = post.sight, eventFlag = Install.hideFlag(place.id, slot),
          scriptKey = key("after", slot),
          trainer = {
            class = classIndex(class), member = member(class, slot),
            event = Install.beatenFlag(place.id, slot),
            seenText = key(place.id, "greet", slot),
            winText = executive and key("execWin") or key("gruntWin"),
            lossText = executive and key("execLoss") or key("gruntLoss"),
            scriptKey = key("after", slot),
          },
        } }
        if executive then
          out[#out + 1] = { map = post.map, tag = place.id .. ":wait", object = {
            type = 0, sprite = "SPRITE_ROCKET", movement = Posts.MOVEMENT[post.facing],
            x = post.x, y = post.y, radius = { x = 0, y = 0 }, hours = { -1, -1 },
            palette = 0, sight = 0, eventFlag = Install.waitFlag(place.id), scriptKey = key("wait"),
          } }
        end
      end
    end
  end
  return out
end

-- The mod's members in Crystal's Rocket classes: `classes` is
-- data.trainers.classes.  Returns member(class, slot) -> number.
function Install.members(classes)
  local numbers = {}
  for _, class in ipairs(Install.CLASSES) do
    local entry = classes and classes[class]
    if type(entry) == "table" and type(entry.trainers) == "table" then
      numbers[class] = {}
      local name = entry.trainers[1] and entry.trainers[1].name or "GRUNT"
      for slot = 1, Rotation.SQUAD do
        local id = "GLEAMING_ROCKETS_" .. class .. "_" .. slot
        local found
        for n, row in ipairs(entry.trainers) do if row.id == id then found = n end end
        if not found then
          entry.trainers[#entry.trainers + 1] = { id = id, name = name, trainerType = "TRAINERTYPE_ITEM_MOVES",
            party = { { species = "RATTATA", level = 5, moves = { "TACKLE" } } } }
          found = #entry.trainers
        end
        numbers[class][slot] = found
      end
    end
  end
  return function(class, slot) return numbers[class] and numbers[class][slot] end
end

-- Puts the squads on the game's data (once: each object carries its tag).
function Install.apply(data)
  local maps = data and data.gen2Maps
  local classes = data and data.trainers and data.trainers.classes
  if type(maps) ~= "table" or type(classes) ~= "table" or type(data.items) ~= "table" then return false end
  local member = Install.members(classes)
  local function classIndex(class) return classes[class] and classes[class].index end
  local content = Install.content(function(id) return data.items[id] and data.items[id].index end)
  data.gen2Text = data.gen2Text or {}
  data.gen2Scripts = data.gen2Scripts or {}
  for k, v in pairs(content.texts) do data.gen2Text[k] = v end
  for k, v in pairs(content.scripts) do data.gen2Scripts[k] = v end
  for _, row in ipairs(Install.objects(member, classIndex)) do
    local def = maps[row.map]
    if type(def) == "table" then
      def.objects = def.objects or {}
      local present = false
      for _, o in pairs(def.objects) do
        if type(o) == "table" and o[Install.TAG] == row.tag then present = true break end
      end
      if not present then
        row.object.index = nextIndex(def)
        row.object[Install.TAG] = row.tag
        table.insert(def.objects, row.object)
      end
    end
  end
  Install.member = member
  return true
end

-- The object of place `placeId`'s slot (or "wait") on its map's def.
function Install.object(maps, placeId, slot)
  local spec = Posts.of(placeId)
  local post = spec and spec.posts[slot == "wait" and Rotation.SQUAD or slot]
  local def = post and maps and maps[post.map]
  for i, o in pairs(def and def.objects or {}) do
    if type(o) == "table" and o[Install.TAG] == placeId .. ":" .. slot then return o, i, post.map end
  end
end

-- What each object should be now, for `heist` (Rotation.today's, or nil):
-- { [placeId] = { show = { [slot] = bool }, beaten = { [slot] = bool },
-- wait = bool, active = bool } } for every place with posts.
function Install.state(heist)
  local out = {}
  for _, place in ipairs(Places.LIST) do
    if Posts.of(place.id) then
      local s = { show = {}, beaten = {}, wait = false, active = false }
      local here = heist and heist.place and heist.place.id == place.id and not heist.done
      local beaten = here and heist.record and heist.record.beaten or {}
      local grunts = 0
      for slot = 1, Rotation.SQUAD - 1 do if beaten[slot] == true then grunts = grunts + 1 end end
      for slot = 1, Rotation.SQUAD do
        s.beaten[slot] = here and beaten[slot] == true or false
        s.show[slot] = here and not s.beaten[slot] or false
      end
      if here and grunts < Rotation.SQUAD - 1 then
        s.show[Rotation.SQUAD] = false
        s.wait = true
      end
      s.active = here and true or false
      out[place.id] = s
    end
  end
  return out
end

-- The squad of an active place dressed for the period: each slot's sprite,
-- class, member and rows.
local function dress(maps, classes, placeId, heist, env)
  for slot = 1, Rotation.SQUAD do
    local m = Squad.member(heist.period, env.trainerId, slot)
    local obj = Install.object(maps, placeId, slot)
    local entry = classes[m.class]
    -- The executive in their own colour on NAMES (src/Sprites.lua).
    local sprite = (m.executive and env.named and env.sprites) and Sprites.name(m.person) or m.sprite
    if obj then
      obj.sprite = sprite
      obj.trainer.class = entry and entry.index or obj.trainer.class
      obj.trainer.member = env.member and env.member(m.class, slot) or obj.trainer.member
      local row = entry and entry.trainers[obj.trainer.member]
      if row then
        local signature = m.executive and env.named and Executives.SIGNATURE[m.person] or nil
        row.party = Teams.rows(Rotation.hash, m.seed, m.executive, env.top or 5, env.badges or 0, signature)
        if m.executive then row.name = Executives.heistName(m.person, env.named) end
      end
    end
    if m.executive then
      local wait = Install.object(maps, placeId, "wait")
      if wait then wait.sprite = sprite end
    end
  end
end

-- The person standing at (x, y) on map `mapId` (one of Crystal's own
-- objects, not the mod's), every one there (two can share a cell).
local function peopleAt(maps, mapId, x, y)
  local out = {}
  local def = maps[mapId]
  for _, o in pairs(def and def.objects or {}) do
    if type(o) == "table" and not o[Install.TAG] and o.x == x and o.y == y then out[#out + 1] = o end
  end
  return out
end

-- The people of place `placeId` say `which` ("people" while the squad
-- holds it, "thanks" once it is driven out, nil: their own scripts).  The
-- own scripts are kept in `kept`, by object.
function Install.people(maps, placeId, which, kept)
  local rows = People.of(placeId)
  if not rows then return end
  local lines = {}
  for i, row in ipairs(which and rows[which] or {}) do
    lines[row.map .. ":" .. row.x .. ":" .. row.y] = key(placeId, which, i)
  end
  for _, list in ipairs({ rows.people or {}, rows.thanks or {} }) do
    for _, row in ipairs(list) do
      for _, o in ipairs(peopleAt(maps, row.map, row.x, row.y)) do
        if kept[o] == nil then kept[o] = o.scriptKey or false end
        o.scriptKey = lines[row.map .. ":" .. row.x .. ":" .. row.y] or kept[o] or nil
      end
    end
  end
end

-- What the people of `placeId` say for `heist` (its Install.state row
-- `s`): "people" while the squad holds it, "thanks" once it was driven
-- out this period, else nil.
function Install.saying(heist, placeId, s)
  if s.active then return "people" end
  if heist and heist.done and heist.place and heist.place.id == placeId then return "thanks" end
  return nil
end

-- Sets the flags, classes, sprites, rows and songs for `heist`.  `env` = {
--   data, events (the live Events), member (Install.member),
--   top (the party's highest level), badges, trainerId,
--   named (EXECUTIVES on NAMES: the executive's row carries the name),
--   sprites (the executives' own sprites are in the game: src/Sprites.lua),
--   songs (a table the original songs are kept in, by map),
--   scripts (a table the people's own scripts are kept in) }.
function Install.sync(heist, env)
  local data, events = env.data, env.events
  local maps = data and data.gen2Maps
  if not (maps and events) then return nil end
  local classes = data.trainers and data.trainers.classes or {}
  local music = data.gen2Constants and data.gen2Constants.musicOrder
  local rocketSong
  for i, name in ipairs(music or {}) do if name == Install.SONG then rocketSong = i - 1 end end
  local state = Install.state(heist)
  env.scripts = env.scripts or {}
  for placeId, s in pairs(state) do
    for slot = 1, Rotation.SQUAD do
      events:set(Install.hideFlag(placeId, slot), not s.show[slot])
      events:set(Install.beatenFlag(placeId, slot), s.beaten[slot])
    end
    events:set(Install.waitFlag(placeId), not s.wait)
    if s.active then dress(maps, classes, placeId, heist, env) end
    Install.people(maps, placeId, Install.saying(heist, placeId, s), env.scripts)
    -- Team Rocket's song on the place's maps while the squad is there.
    for _, mapId in ipairs(Places.BY_ID[placeId].maps) do
      local def = maps[mapId]
      if type(def) == "table" then
        if env.songs[mapId] == nil then env.songs[mapId] = def.music end
        def.music = (s.active and rocketSong) or env.songs[mapId]
      end
    end
  end
  return state
end

return Install
