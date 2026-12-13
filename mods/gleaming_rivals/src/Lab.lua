-- Kris in Elm's lab (docs/dev/rivals-plan.md, pull request 3).
--
-- On Crystal's own lab scripts, found by what they do rather than by
-- address:
--   * Elm's introduction ends on `setscene 1` (choose a Pokemon): Kris walks
--     in, Elm greets them, Kris lets the player pick first.
--   * The ball scripts end in the one that gives Elm's number and ends on
--     `setscene 5`: before it, Kris takes the ball weak against the player's
--     and goes to wait by the door.
--   * The aide's Potion at the door (the coord events of scene 5): after it,
--     Kris asks for a battle (Lv 5, can lose: Elm heals), then thanks the
--     player, gives the number and a Potion, and leaves.
--
--   Lab.find(data)          what the lab offers, or nil (another lab: no scene)
--   Lab.apply(data, who, opts)
--                           Kris's object, scripts, movements and texts;
--                           opts = { music = id, place = "door"|"table"|"wait" }
--   Lab.place(state)        where the object stands for a save's state
--
-- Pure but for the game's data tables `apply` writes.
local KrisTeams = require(tostring((...) or ""):gsub("Lab$", "KrisTeams"))

local Lab = {}

Lab.MAP = "ELMS_LAB"
Lab.TAG = "gleaming_rivals:lab"
Lab.KEY = "gleaming_rivals:lab"
-- The mod's event flags: past Crystal's 2048, Gleaming Moveset's (4096 on)
-- and Gleaming Rockets' (4200 on).
Lab.FLAG_HIDDEN = 4600 -- the lab object's own flag: set = not in the lab
Lab.FLAG_MET = 4601    -- Kris walked in
Lab.FLAG_DONE = 4602   -- the battle is over and Kris left
-- The mod commands the scripts ask.
Lab.PICK = "gleaming_rivals:lab_pick"
Lab.BATTLE = "gleaming_rivals:lab_battle"
-- Crystal's numbers: items, sounds, the battle type.
Lab.POTION = 18
Lab.SFX_REGISTER = 147
Lab.SFX_GOT_MON = 2
Lab.VAR_BATTLETYPE, Lab.BATTLETYPE_CANLOSE = 3, 1
Lab.EVENT_GOT_A_POKEMON = 26
-- Crystal's objects: the player, Elm.
Lab.PLAYER, Lab.ELM = 0, 2

-- The balls by their place on the table, left to right.
Lab.BALLS = {
  { species = "CYNDAQUIL", x = 6 },
  { species = "TOTODILE", x = 7 },
  { species = "CHIKORITA", x = 8 },
}

-- Where Kris stands: walking in (then up to TABLE), at the table while the
-- player picks, and by the door waiting for the battle.
Lab.DOOR = { x = 5, y = 10 }
Lab.TABLE = { x = 5, y = 5, movement = 7 } -- facing up, to Elm
Lab.WAIT = { x = 6, y = 9, movement = 8 }  -- facing left, to the corridor

-- macros/scripts/movement.asm: turn_head 0x00 + dir, step 0x0c + dir,
-- step_end 0x47; DOWN 0, UP 1, LEFT 2, RIGHT 3.
local DIR = { down = 0, up = 1, left = 2, right = 3 }
Lab.DIR = DIR
local function moves(list)
  local out = {}
  for _, m in ipairs(list) do
    local kind, dir, n = m[1], DIR[m[2]], m[3] or 1
    for _ = 1, n do out[#out + 1] = (kind == "turn" and 0x00 or 0x0c) + dir end
  end
  out[#out + 1] = 0x47
  return out
end
Lab.moves = moves

-- Crystal's text: \n the second line, \v scrolls on, \f a new box.
-- %NAME% is Kris's name, @MON@ the starter Kris takes, @NICK@ its nickname.
Lab.TEXT = {
  elm = "ELM: %NAME%! Right\non time!\fI promised you a\nPOKéMON too,\vdidn't I?\f"
    .. "You can have one\nof the others!",
  hello = "%NAME%: Thanks,\nPROF.ELM!\fYou're {PLAYER},\nright? I'm %NAME%!\f"
    .. "Go on, you pick\nfirst! I'll take\vone after you!",
  take = "%NAME%: Then I'll\ntake @MON@!",
  got = "%NAME% received\n@MON@!",
  nick = "%NAME%: Hi there!\nYour name is\v@NICK@!\fLet's be great\nfriends!",
  wait = "%NAME%: I'll wait\nby the door,\v{PLAYER}!",
  talkPick = "%NAME%: Go on,\n{PLAYER}! You\vpick first!",
  talkDoor = "%NAME%: See you by\nthe door!",
  challenge = "%NAME%: {PLAYER}!\nWait up!\fWhat do you say\nwe try a battle?\f"
    .. "Our very first\none! Here I come!",
  win = "Wow, you're\nreally good!",
  loss = "Yay! I won!",
  heal = "ELM: Your POKéMON\nare tired. Let me\vheal them!",
  thanks = "%NAME%: That was\nso much fun!\fThanks, {PLAYER}!\nLet's keep in\vtouch!",
  registered = "{PLAYER} registered\n%NAME%'s number.",
  potion = "%NAME%: And take\nthis, too!",
  bye = "%NAME%: Good luck\non your errand!\fI'll be cheering\nfor you! Bye!",
}

local function k(name) return Lab.KEY .. ":" .. name end
Lab.k = k

-- Every script key a map reaches: its scenes, callbacks, objects, coord and
-- sign events, and what those jump to.
local function reachable(def, scripts)
  local seen, queue = {}, {}
  local function push(key)
    if type(key) == "string" and not seen[key] and scripts[key] then
      seen[key] = true
      queue[#queue + 1] = key
    end
  end
  for _, field in ipairs({ "sceneScripts", "callbacks", "objects", "coordEvents", "bgEvents" }) do
    for _, e in pairs(def[field] or {}) do
      if type(e) == "table" then push(e.scriptKey or e.script) end
    end
  end
  local i = 1
  while queue[i] do
    for _, op in ipairs(scripts[queue[i]]) do
      if type(op) == "table" then push(op.script) end
    end
    i = i + 1
  end
  return seen
end

local function has(rows, want)
  for i, op in ipairs(rows) do
    local hit = type(op) == "table"
    for key, value in pairs(want) do
      if not hit then break end
      hit = op[key] == value
    end
    if hit then return i end
  end
  return nil
end
Lab.has = has

local function findScripts(found, def, scripts)
  for key in pairs(reachable(def, scripts)) do
    local rows = scripts[key]
    if has(rows, { op = "setscene", scene = 1 }) and has(rows, { op = "closetext" }) then
      found.intro = key
    elseif has(rows, { op = "addcellnum" }) and has(rows, { op = "setscene", scene = 5 }) then
      found.pick = key
    end
  end
  for _, c in pairs(def.coordEvents or {}) do
    if type(c) == "table" and c.sceneId == 5 and c.y == 8 and scripts[c.scriptKey] then
      found.aide[c.x] = c.scriptKey
    end
  end
end

local function findBalls(found, def)
  for i, o in ipairs(def.objects or {}) do
    for b, ball in ipairs(Lab.BALLS) do
      if o.sprite == "SPRITE_POKE_BALL" and o.x == ball.x and o.y == 3 then
        found.balls[b] = i + 1
      end
    end
  end
end

-- What the lab offers: { def, intro = key, pick = key, aide = { [x] = key },
-- balls = { [i] = object number } }; nil when any part is missing.
function Lab.find(data)
  local maps = data and data.gen2Maps
  maps = maps and (maps.maps or maps)
  local def = maps and maps[Lab.MAP]
  local scripts = data and data.gen2Scripts
  if type(def) ~= "table" or type(scripts) ~= "table" then return nil end
  local found = { def = def, aide = {}, balls = {} }
  findScripts(found, def, scripts)
  findBalls(found, def)
  local complete = found.intro and found.pick and found.aide[4] and found.aide[5]
    and found.balls[1] and found.balls[2] and found.balls[3]
  return complete and found or nil
end

-- Where the object stands for a save: { met, got, done } booleans.
function Lab.place(state)
  state = state or {}
  if state.met and not state.got and not state.done then return Lab.TABLE end
  return Lab.WAIT
end

-- Put `call` in `rows` once, before the op at `at` (index of the op to go
-- before, or nil for the last `end`).
local function insertOnce(rows, call, at)
  if has(rows, { op = "scall", script = call }) then return end
  if not at then
    for i = #rows, 1, -1 do
      if rows[i].op == "end" then at = i break end
    end
  end
  if at then table.insert(rows, at, { op = "scall", script = call }) end
end

local function nickname(species)
  return KrisTeams.NICKNAMES[species] or species
end

-- The scripts, given Kris's object number, the balls' and the music.
function Lab.scripts(kris, balls, music)
  local s, mv = {}, {}
  local function say(name, last)
    return { op = "writetext", text = k(name) }, { op = last or "promptbutton" }
  end
  local function walk(name, list) mv[k(name)] = moves(list) return k(name) end
  local function rows(list)
    local out = {}
    for _, item in ipairs(list) do
      if item.op then out[#out + 1] = item else for _, op in ipairs(item) do out[#out + 1] = op end end
    end
    return out
  end
  local playMusic = music and { op = "playmusic", id = music } or { op = "waitsfx" }

  -- The walk in, after Elm's "choose".
  s[k("enter")] = rows({
    { op = "setevent", event = Lab.FLAG_MET },
    { op = "moveobject", object = kris, args = { kris, Lab.DOOR.x, Lab.DOOR.y } },
    { op = "appear", object = kris, args = { kris } },
    playMusic,
    { op = "applymovement", object = kris, movement = walk("in", { { "step", "up", Lab.DOOR.y - Lab.TABLE.y } }) },
    { op = "turnobject", object = Lab.PLAYER, facing = DIR.down },
    { op = "showemote", emote = 0, object = Lab.ELM, frames = 15 },
    { op = "turnobject", object = Lab.ELM, facing = DIR.down },
    { op = "opentext" },
    { say("elm") },
    { say("hello", "waitbutton") },
    { op = "closetext" },
    { op = "playmapmusic" },
    { op = "turnobject", object = Lab.PLAYER, facing = DIR.right },
    { op = "end" },
  })

  -- Kris takes the ball weak against the player's.
  local pick = { { op = "modcommand", verb = Lab.PICK } }
  for b, ball in ipairs(Lab.BALLS) do
    local key = k("take:" .. ball.species)
    local across = ball.x - Lab.TABLE.x
    pick[#pick + 1] = { op = "ifequal", value = b, script = key }
    s[key] = rows({
      { op = "turnobject", object = Lab.PLAYER, facing = DIR.down },
      { op = "opentext" },
      { say("take:" .. ball.species, "waitbutton") },
      { op = "closetext" },
      { op = "applymovement", object = kris,
        movement = walk("to:" .. ball.species, { { "step", "right", across }, { "step", "up" } }) },
      { op = "disappear", object = balls[b], args = { balls[b] } },
      { op = "opentext" },
      { op = "writetext", text = k("got:" .. ball.species) },
      { op = "playsound", id = Lab.SFX_GOT_MON },
      { op = "waitsfx" },
      { op = "promptbutton" },
      { say("nick:" .. ball.species) },
      { say("wait", "waitbutton") },
      { op = "closetext" },
      { op = "applymovement", object = kris, movement = walk("from:" .. ball.species, {
        { "step", "down" }, { "step", "left", across }, { "step", "down", Lab.WAIT.y - Lab.TABLE.y },
        { "step", "right", Lab.WAIT.x - Lab.TABLE.x }, { "turn", "left" } }) },
      { op = "turnobject", object = Lab.PLAYER, facing = DIR.up },
      { op = "end" },
    })
  end
  pick[#pick + 1] = { op = "end" }
  s[k("pick")] = pick

  -- The battle at the door, the number, the Potion, goodbye; the player at
  -- x = 4 or x = 5 of row 8, Kris coming from WAIT.
  local after = rows({
    playMusic,
    { op = "opentext" },
    { say("thanks", "waitbutton") },
    { op = "addcellnum", phone = nil },
  })
  s[k("heal")] = rows({
    { op = "opentext" },
    { say("heal", "waitbutton") },
    { op = "special", id = nil },
    { op = "closetext" },
    { op = "end" },
  })
  for _, x in ipairs({ 4, 5 }) do
    local up = { { "step", "up" } }
    if x == 4 then up[2] = { "step", "left" } end
    up[#up + 1] = { "turn", "left" }
    local leave = { { "step", "down", 2 } }
    s[k("battle:" .. x)] = rows({
      { op = "applymovement", object = kris, movement = walk("up:" .. x, up) },
      { op = "turnobject", object = Lab.PLAYER, facing = DIR.right },
      playMusic,
      { op = "opentext" },
      { say("challenge", "waitbutton") },
      { op = "closetext" },
      { op = "winlosstext", winText = k("win"), lossText = k("loss") },
      { op = "modcommand", verb = Lab.BATTLE },
      { op = "loadvar", args = { Lab.VAR_BATTLETYPE, Lab.BATTLETYPE_CANLOSE } },
      { op = "startbattle" },
      { op = "dontrestartmapmusic" },
      { op = "reloadmap" },
      { op = "iffalse", script = k("after:" .. x) },
      { op = "scall", script = k("heal") },
      { op = "sjump", script = k("after:" .. x) },
    })
    s[k("after:" .. x)] = rows({
      after,
      { say("registered") },
      { op = "playsound", id = Lab.SFX_REGISTER },
      { op = "waitsfx" },
      { op = "promptbutton" },
      { say("potion") },
      { op = "verbosegiveitem", item = Lab.POTION, quantity = 1 },
      { say("bye", "waitbutton") },
      { op = "closetext" },
      { op = "applymovement", object = kris, movement = walk("out:" .. x, leave) },
      { op = "disappear", object = kris, args = { kris } },
      { op = "setevent", event = Lab.FLAG_DONE },
      { op = "playmapmusic" },
      { op = "end" },
    })
  end

  -- Talking to Kris before the battle.
  s[k("talk")] = {
    { op = "faceplayer" },
    { op = "opentext" },
    { op = "checkevent", event = Lab.EVENT_GOT_A_POKEMON },
    { op = "iftrue", script = k("talk:door") },
    { op = "writetext", text = k("talkPick") },
    { op = "waitbutton" },
    { op = "closetext" },
    { op = "end" },
  }
  s[k("talk:door")] = {
    { op = "writetext", text = k("talkDoor") },
    { op = "waitbutton" },
    { op = "closetext" },
    { op = "end" },
  }
  return s, mv
end

-- The texts with Kris's name, each starter's and its nickname.
function Lab.texts(name)
  local out = {}
  local function put(key, body)
    out[k(key)] = (body:gsub("%%NAME%%", name))
  end
  for key, body in pairs(Lab.TEXT) do
    if key ~= "take" and key ~= "got" and key ~= "nick" then put(key, body) end
  end
  for _, ball in ipairs(Lab.BALLS) do
    for _, key in ipairs({ "take", "got", "nick" }) do
      local body = Lab.TEXT[key]:gsub("@MON@", ball.species):gsub("@NICK@", nickname(ball.species))
      put(key .. ":" .. ball.species, body)
    end
  end
  return out
end

-- Kris's object, scripts, movements, texts, and the calls in Crystal's
-- scripts.  opts: music (a playmusic id), phone (the contact's index),
-- heal (HealParty's special id), state ({ met, got, done }).  Answers the
-- object number, or nil when this is not Crystal's lab.
function Lab.apply(data, who, opts)
  opts = opts or {}
  local found = Lab.find(data)
  if not found then return nil end
  local def = found.def
  local object, at
  for i, o in ipairs(def.objects) do
    if o.gleamingRivals == Lab.TAG then object, at = o, i end
  end
  if not object then
    local n = 0
    for _, o in ipairs(def.objects) do n = math.max(n, o.index or 0) end
    object = {
      type = 0, radius = { x = 0, y = 0 }, hours = { -1, -1 }, palette = 0, sight = 0,
      eventFlag = Lab.FLAG_HIDDEN, scriptKey = k("talk"), index = n + 1, gleamingRivals = Lab.TAG,
    }
    table.insert(def.objects, object)
    at = #def.objects
  end
  local spot = Lab.place(opts.state)
  object.sprite = who.sprite
  object.x, object.y, object.movement = spot.x, spot.y, spot.movement
  local kris = at + 1

  local scripts = data.gen2Scripts
  local s, mv = Lab.scripts(kris, found.balls, opts.music)
  for _, rows in pairs(s) do
    for _, op in ipairs(rows) do
      if op.op == "addcellnum" then op.phone = opts.phone end
      if op.op == "special" then op.id = opts.heal end
    end
  end
  for key, rows in pairs(s) do scripts[key] = rows end
  scripts.movements = scripts.movements or {}
  for key, bytes in pairs(mv) do scripts.movements[key] = bytes end
  data.gen2Text = data.gen2Text or {}
  for key, body in pairs(Lab.texts(who.name)) do data.gen2Text[key] = body end

  insertOnce(scripts[found.intro], k("enter"))
  insertOnce(scripts[found.pick], k("pick"), has(scripts[found.pick], { op = "setscene", scene = 5 }))
  insertOnce(scripts[found.aide[4]], k("battle:4"))
  insertOnce(scripts[found.aide[5]], k("battle:5"))
  return kris
end

-- Which ball Kris takes (1..3 in Lab.BALLS) for the player's starter.
function Lab.ballFor(krisStarter)
  for b, ball in ipairs(Lab.BALLS) do
    if ball.species == krisStarter then return b end
  end
  return 0
end

return Lab
