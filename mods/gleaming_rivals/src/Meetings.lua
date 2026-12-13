-- Kris's meetings on the way (docs/dev/rivals-plan.md, pull requests 4 and
-- 5): Kris catches up with the player at a place the story makes them
-- pass, cheers them on, battles (a normal trainer battle: a loss is a loss,
-- as with Silver after the first), gives a present and leaves.
--
-- One meeting at a time: meeting n is due once its condition holds, until
-- it is done or the next meeting's condition holds (then it is missed).
--
--   Meetings.LIST           the meetings, by number (2 on)
--   Meetings.due(n, holds, done)
--                           holds(n) = condition n holds, done(n) = met
--   Meetings.path(m, px, py)
--                           Kris's start cell, moves, and both facings
--   Meetings.apply(data, who, opts)
--                           objects, scripts, movements, texts
--
-- Pure but for the game's data tables `apply` writes.
local KrisTeams = require(tostring((...) or ""):gsub("Meetings$", "KrisTeams"))
local Lab = require(tostring((...) or ""):gsub("Meetings$", "Lab"))

local Meetings = {}

Meetings.KEY = "gleaming_rivals:meet"
Meetings.TAG = "gleaming_rivals:meet"
-- Event flags: 4610 + n hides meeting n's object, 4620 + n is done.
function Meetings.hiddenFlag(n) return 4610 + n end
function Meetings.doneFlag(n) return 4620 + n end
-- The mod command that loads meeting n's team.
function Meetings.battleVerb(n) return Meetings.KEY .. ":battle:" .. n end

-- Crystal's item numbers.
local ITEM = {
  SUPER_POTION = 17, GREAT_BALL = 4, REVIVE = 39, HYPER_POTION = 16,
  FULL_RESTORE = 14, ULTRA_BALL = 2, MAX_REVIVE = 40,
}
Meetings.ITEM = ITEM

local function row(y, x1, x2)
  local out = {}
  for x = x1, x2 do out[#out + 1] = { x = x, y = y } end
  return out
end

-- Each meeting: the map, the cells that start it, where Kris comes from
-- (gate(px) = the start column, y = the start row) and the row Kris walks
-- to (`lane`, or lane(py) from the player's row), the condition, the
-- present and the lines.
--
-- Kris walks from the start straight to the lane row, then along it to the
-- player.  When the lane is the player's own row, Kris stops beside them;
-- otherwise under or over them.
Meetings.LIST = {
  [2] = {
    map = "ROUTE_32", triggers = row(75, 7, 13), cond = "zephyr",
    gate = function(px) return px >= 11 and 11 or 10 end, y = 80, lane = 75,
    present = { item = ITEM.SUPER_POTION, name = "SUPER POTION", quantity = 2 },
    seen = "%NAME%: Hey,\n{PLAYER}! Wait up!\fI just came back\nfrom UNION CAVE.\vIt's so dark!\f"
      .. "AZALEA TOWN is on\nthe other side!\fLet's battle\nfirst!",
    win = "Wow! You're so\nstrong!",
    after = "%NAME%: You're so\nstrong! Here, take\vthese!",
    bye = "%NAME%: See you in\nAZALEA, {PLAYER}!",
  },
  [3] = {
    map = "ROUTE_34", triggers = row(34, 10, 19), cond = "hive",
    gate = function(px) return px >= 14 and 14 or 13 end, y = 37, lane = 35,
    present = { item = ITEM.GREAT_BALL, name = "GREAT BALL", quantity = 3 },
    seen = "%NAME%: {PLAYER}!\nYou got through\vILEX FOREST too!\f"
      .. "GOLDENROD's right\nup ahead. It's\vhuge!\fShow me how\nstrong you got!",
    win = "You got even\nstronger!",
    after = "%NAME%: Wow! Take\nthese! You'll\vcatch lots!",
    bye = "%NAME%: Have fun in\nGOLDENROD!",
  },
  [4] = {
    map = "ECRUTEAK_CITY", triggers = { { x = 5, y = 7 } }, cond = "beasts",
    gate = function() return 5 end, y = 5, lane = 6,
    present = { item = ITEM.REVIVE, name = "REVIVE", quantity = 2 },
    seen = "%NAME%: {PLAYER}! I\nsaw them run!\fThree legendary\nPOKéMON! Did you\vsee them too?\f"
      .. "MORTY's GYM is\nopen now. Let's\vwarm up first!",
    win = "You're amazing,\n{PLAYER}!",
    after = "%NAME%: You're\namazing! Take\vthese, just in\vcase!",
    bye = "%NAME%: Good luck\nwith MORTY!",
  },
  [5] = {
    map = "ROUTE_43", triggers = row(49, 8, 10), cond = "lake",
    gate = function(px) return px <= 9 and 9 or 10 end, y = 51, lane = 50,
    present = { item = ITEM.HYPER_POTION, name = "HYPER POTION", quantity = 2 },
    seen = "%NAME%: {PLAYER}! A\nred GYARADOS at\vthe lake?\fEveryone's talking\nabout you!\f"
      .. "Something's fishy\nin MAHOGANY. Be\vcareful, OK?",
    win = "You're the best!",
    after = "%NAME%: You're the\nbest! Take these\vfor MAHOGANY!",
    bye = "%NAME%: I'll be\ncheering for you!",
  },
  [6] = {
    -- Out of Tohjo Falls' west door behind the player, at the shore they
    -- surf west from (Route 26 is Cap's: docs/dev/cap-laser-plan.md).
    map = "ROUTE_27", triggers = { { x = 24, y = 6 }, { x = 24, y = 7 }, { x = 24, y = 8 }, { x = 24, y = 9 } },
    cond = "rising",
    gate = function() return 26 end, y = 5, lane = function(py) return py end,
    present = { item = ITEM.FULL_RESTORE, name = "FULL RESTORE", quantity = 2 },
    seen = "%NAME%: {PLAYER}!\nEight badges!\fI came through\nTOHJO FALLS too!\f"
      .. "The LEAGUE's not\nfar now. I know\vyou can do it!\fOne last warm-up\nbefore you go?",
    win = "You're ready for\nthe LEAGUE!",
    after = "%NAME%: Take these\nfor the LEAGUE!",
    bye = "%NAME%: Go become\nCHAMPION,\v{PLAYER}!",
  },
  [7] = {
    map = "ROUTE_25", triggers = { { x = 47, y = 6 }, { x = 47, y = 7 } }, cond = "champion",
    gate = function() return 47 end, y = 5, lane = 6,
    present = { item = ITEM.ULTRA_BALL, name = "ULTRA BALL", quantity = 5 },
    seen = "%NAME%: {PLAYER}!\nYou're the\vCHAMPION now!\fI came to KANTO\ntoo! I just met\vBILL!\f"
      .. "He showed me so\nmany POKéMON!\fLet's see how\nstrong a CHAMPION\vis!",
    win = "A real CHAMPION!",
    after = "%NAME%: Here! For\nall the POKéMON\vin KANTO!",
    bye = "%NAME%: KANTO's\nleaders are\vwaiting for you!",
  },
  [8] = {
    map = "SILVER_CAVE_OUTSIDE", cond = "silver",
    triggers = { { x = 16, y = 13 }, { x = 18, y = 13 }, { x = 19, y = 13 } },
    gate = function() return 18 end, y = 11, lane = 12,
    present = { item = ITEM.MAX_REVIVE, name = "MAX REVIVE", quantity = 2 },
    seen = "%NAME%: {PLAYER}!\nSixteen badges!\fThey say someone\nwaits at the top\vof MT.SILVER.\f"
      .. "I've been\ntraining here too.\fOne more battle?\nFor old times'\vsake!",
    win = "Still the best,\n{PLAYER}!",
    after = "%NAME%: Take\nthese. You'll\vneed them up\vthere!",
    bye = "%NAME%: Whoever's\nup there, you'll\vwin! I know it!",
  },
}
Meetings.ORDER = { 2, 3, 4, 5, 6, 7, 8 }
-- The way the story walks onto each meeting's cells (the debug tab and the
-- driver step on the first one that way).
Meetings.WALK = { [2] = "down", [3] = "up", [4] = "down", [5] = "down", [6] = "left", [7] = "right", [8] = "up" }

-- Due: its condition holds, not done, and the next one's does not hold yet.
function Meetings.due(n, holds, done)
  if not Meetings.LIST[n] or done(n) or not holds(n) then return false end
  local nextOne = n + 1
  if holds(nextOne) then return false end
  return true
end

-- The meeting due on `map`, or nil.
function Meetings.dueOn(map, holds, done)
  for _, n in ipairs(Meetings.ORDER) do
    if Meetings.LIST[n].map == map and Meetings.due(n, holds, done) then return n end
  end
  return nil
end

function Meetings.isTrigger(n, x, y)
  for _, t in ipairs(Meetings.LIST[n].triggers) do
    if t.x == x and t.y == y then return true end
  end
  return false
end

local OPPOSITE = { up = "down", down = "up", left = "right", right = "left" }
Meetings.OPPOSITE = OPPOSITE

-- { start = {x, y}, moves = {{kind, dir, n}...}, kris = dir, player = dir }
function Meetings.path(m, px, py)
  local gx, sy = m.gate(px), m.y
  local lane = type(m.lane) == "function" and m.lane(py) or m.lane
  local moves = {}
  local vdir = lane < sy and "up" or "down"
  local vsteps = math.abs(lane - sy)
  local kris
  if lane == py then
    if gx == px then
      vsteps = vsteps - 1 -- stop under or over the player
      kris = vdir
    else
      kris = px < gx and "left" or "right"
    end
  else
    kris = py < lane and "up" or "down"
  end
  if vsteps > 0 then moves[#moves + 1] = { "step", vdir, vsteps } end
  local hsteps = math.abs(px - gx)
  if lane == py and gx ~= px then hsteps = hsteps - 1 end
  if hsteps > 0 then moves[#moves + 1] = { "step", px < gx and "left" or "right", hsteps } end
  moves[#moves + 1] = { "turn", kris }
  return { start = { x = gx, y = sy }, moves = moves, kris = kris, player = OPPOSITE[kris] }
end

-- The way back: the steps reversed.
function Meetings.back(moves)
  local out = {}
  for i = #moves, 1, -1 do
    local mv = moves[i]
    if mv[1] == "step" then out[#out + 1] = { "step", OPPOSITE[mv[2]], mv[3] } end
  end
  return out
end

local function k(n, name) return ("%s:%d:%s"):format(Meetings.KEY, n, name) end
Meetings.k = k

-- Meeting n's scripts for Kris's object number; one per trigger cell.
function Meetings.scripts(n, kris, music)
  local m = Meetings.LIST[n]
  local s, mv = {}, {}
  local playMusic = music and { op = "playmusic", id = music } or { op = "waitsfx" }
  for _, t in ipairs(m.triggers) do
    local p = Meetings.path(m, t.x, t.y)
    local cell = t.x .. "_" .. t.y
    mv[k(n, "in:" .. cell)] = Lab.moves(p.moves)
    mv[k(n, "out:" .. cell)] = Lab.moves(Meetings.back(p.moves))
    s[k(n, cell)] = {
      { op = "showemote", emote = 0, object = Lab.PLAYER, frames = 15 },
      { op = "moveobject", object = kris, args = { kris, p.start.x, p.start.y } },
      { op = "appear", object = kris, args = { kris } },
      playMusic,
      { op = "applymovement", object = kris, movement = k(n, "in:" .. cell) },
      { op = "turnobject", object = Lab.PLAYER, facing = Lab.DIR[p.player] },
      { op = "opentext" },
      { op = "writetext", text = k(n, "seen") },
      { op = "waitbutton" },
      { op = "closetext" },
      { op = "winlosstext", winText = k(n, "win"), lossText = k(n, "loss") },
      { op = "modcommand", verb = Meetings.battleVerb(n) },
      { op = "startbattle" },
      { op = "reloadmapafterbattle" },
      playMusic,
      { op = "opentext" },
      { op = "writetext", text = k(n, "after") },
      { op = "promptbutton" },
      { op = "verbosegiveitem", item = m.present.item, quantity = m.present.quantity },
      { op = "writetext", text = k(n, "bye") },
      { op = "waitbutton" },
      { op = "closetext" },
      { op = "applymovement", object = kris, movement = k(n, "out:" .. cell) },
      { op = "disappear", object = kris, args = { kris } },
      { op = "setevent", event = Meetings.doneFlag(n) },
      { op = "playmapmusic" },
      { op = "end" },
    }
  end
  return s, mv
end

Meetings.LOSS = "I won! But you\nwere great too!"

function Meetings.texts(n, name)
  local m = Meetings.LIST[n]
  local out = {}
  local function put(key, body) out[k(n, key)] = (body:gsub("%%NAME%%", name)) end
  put("seen", m.seen)
  put("win", m.win)
  put("loss", Meetings.LOSS)
  put("after", m.after)
  put("bye", m.bye)
  return out
end

-- Every meeting's object (hidden: only a meeting's script shows it),
-- scripts and texts.  opts: music.  Answers { [n] = object number }.
function Meetings.apply(data, who, opts)
  opts = opts or {}
  local maps = data and data.gen2Maps
  maps = maps and (maps.maps or maps)
  if not maps then return {} end
  local numbers = {}
  data.gen2Scripts = data.gen2Scripts or {}
  data.gen2Scripts.movements = data.gen2Scripts.movements or {}
  data.gen2Text = data.gen2Text or {}
  for _, n in ipairs(Meetings.ORDER) do
    local m = Meetings.LIST[n]
    local def = maps[m.map]
    if type(def) == "table" then
      def.objects = def.objects or {}
      local object, at
      for i, o in ipairs(def.objects) do
        if o.gleamingRivals == Meetings.TAG .. ":" .. n then object, at = o, i end
      end
      if not object then
        local top = 0
        for _, o in ipairs(def.objects) do top = math.max(top, o.index or 0) end
        local first = m.triggers[1]
        object = {
          type = 0, radius = { x = 0, y = 0 }, hours = { -1, -1 }, palette = 0, sight = 0,
          movement = 6, x = m.gate(first.x), y = m.y, eventFlag = Meetings.hiddenFlag(n),
          index = top + 1, gleamingRivals = Meetings.TAG .. ":" .. n,
        }
        table.insert(def.objects, object)
        at = #def.objects
      end
      object.sprite = who.sprite
      numbers[n] = at + 1
      local s, mv = Meetings.scripts(n, at + 1, opts.music)
      for key, rows in pairs(s) do data.gen2Scripts[key] = rows end
      for key, bytes in pairs(mv) do data.gen2Scripts.movements[key] = bytes end
      for key, body in pairs(Meetings.texts(n, who.name)) do data.gen2Text[key] = body end
    end
  end
  return numbers
end

-- The script for the player standing at (x, y) on a due meeting n.
function Meetings.scriptAt(n, x, y)
  if not Meetings.isTrigger(n, x, y) then return nil end
  return k(n, x .. "_" .. y)
end

-- The team of meeting n is Kris's (KrisTeams); here only the check that
-- every meeting has one.
function Meetings.hasTeam(n) return KrisTeams.TEAM[n] ~= nil end

return Meetings
