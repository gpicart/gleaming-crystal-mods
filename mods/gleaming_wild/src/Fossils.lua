-- The fossils (docs/dev/wild-plan.md, PR 5): a scientist in the Ruins of
-- Alph's research center revives KABUTO, OMANYTE and AERODACTYL, each one
-- the reward for its own stone panel puzzle in the ruins (owner's pick: an
-- incentive to solve them).  Crystal has no fossil and no trade, so this is
-- where the three lines come from.
--
--   * Each puzzle Crystal marks solved (EVENT_SOLVED_<NAME>_PUZZLE) owes
--     its fossil: KABUTO's puzzle the DOME FOSSIL, OMANYTE's the HELIX
--     FOSSIL, AERODACTYL's the OLD AMBER.  HO-OH's puzzle has none.
--   * One per talk, in that order, at the level of the badges won
--     (LEVELS, the house pen's visitors' levels).
--   * The gift goes through Crystal's own `givepoke` routine
--     (World:givePoke: OT, caught data, Pokedex, the gift hooks other mods
--     use, the nickname question).  With a full party it goes to the
--     current box, as a catch does; with the box full too he keeps it.
--   * What he has given lives in this mod's save data (`fossil_<SPECIES>`),
--     not in an event flag (flags past 2047 do not survive a reload).
--   * The first time the player stands outside the ruins, KRIS calls
--     (gleaming_rivals, once her number is in the Pokegear; else PROF.ELM)
--     with the rumour.
--
-- His script is Crystal's commands around two of the mod's verbs:
--
--   faceplayer / opentext
--   modcommand STATE         wScriptVar HINT, DONE, NO_ROOM or OWED + i
--                            (the fossil's species name in {STRBUF})
--   ifequal HINT / DONE / NO_ROOM / OWED + i  -> its lines
--   fossil i: writetext found_i / promptbutton / writetext revived /
--             playsound / waitsfx / promptbutton / modcommand GIVE i /
--             writetext care / waitbutton / closetext / end
local MODULE = ...
local Fossils = {}

Fossils.MAP = "RUINS_OF_ALPH_RESEARCH_CENTER"
Fossils.OUTSIDE = "RUINS_OF_ALPH_OUTSIDE"
-- In front of the machines on the north wall, facing down (owner's pick B;
-- A was beside the bookshelves, (6, 6) facing left).
Fossils.X, Fossils.Y = 1, 2
Fossils.FACING = 6 -- SPRITEMOVEDATA_STANDING_DOWN
Fossils.SPRITE = "SPRITE_SCIENTIST"
Fossils.TAG = "fossils"

Fossils.KEY = "gleaming_wild:fossils"
Fossils.STATE = "gleaming_wild.fossils_state"
Fossils.GIVE = "gleaming_wild.fossils_give"
Fossils.CALL_KEY = "gleaming_wild:fossils:call"
Fossils.TOLD = "fossils_told"

-- The level by badges won (gleaming_house Pen.LEVEL_BY_BADGES).
Fossils.LEVELS = { [0] = 5, 8, 12, 16, 20, 24, 27, 30, 33, 36, 39, 42, 45, 48, 51, 54, 57 }
Fossils.PARTY_SIZE = 6
Fossils.SFX_GOT_MON = 2 -- SFX_CAUGHT_MON
Fossils.ELM = 4 -- PHONE_ELM

-- wScriptVar answers.
Fossils.HINT, Fossils.DONE, Fossils.NO_ROOM, Fossils.OWED = 0, 1, 2, 10

Fossils.LIST = {
  { species = "KABUTO", label = "DOME FOSSIL", puzzle = "EVENT_SOLVED_KABUTO_PUZZLE" },
  { species = "OMANYTE", label = "HELIX FOSSIL", puzzle = "EVENT_SOLVED_OMANYTE_PUZZLE" },
  { species = "AERODACTYL", label = "OLD AMBER", puzzle = "EVENT_SOLVED_AERODACTYL_PUZZLE" },
}

Fossils.TEXT = {
  hint = "Behind each stone\npanel puzzle in\vthe RUINS, we've\vfound a fossil.\f"
    .. "Solve one and\ncome see me. Our\vmachine can bring\vit back to life!",
  found = "You solved the\n%s puzzle!\f"
    .. "We found this\n%s in\vthat chamber.\f"
    .. "Let me put it in\nthe machine…",
  revived = "{PLAYER} received\n{STRBUF}!",
  noRoom = "You solved a\npuzzle, but your\vparty and BOX are\vboth full!\f"
    .. "Make some room\nand come back.",
  sent = "%s was\nsent to BILL's PC.",
  care = "Take good care\nof it!",
  done = "All three fossils\nare in good\vhands now.\f"
    .. "The RUINS still\nhide so much…",
}

-- The calls, by who rings.
Fossils.CALL = {
  kris = "{PLAYER}! Are you\nat the RUINS OF\vALPH?\f"
    .. "I heard that if\nyou solve one of\vthe stone puzzles,\f"
    .. "a scientist in the\nresearch center\vhas a fossil for\vyou!\f"
    .. "Good luck!",
  elm = "Hello, {PLAYER}?\nIt's PROF.ELM!\f"
    .. "My friends at the\nRUINS OF ALPH say\veach stone puzzle\vhides a fossil.\f"
    .. "Solve one and\nthey'll revive it\vfor you!",
}

local function key(name) return Fossils.KEY .. ":" .. name end
Fossils.key = key

-- ------------------------------------------------------------ pure

-- The badges won, Johto's and Kanto's (the save keys them by name or by
-- position: every true counts).
function Fossils.badges(save)
  local player = type(save) == "table" and type(save.player) == "table" and save.player or {}
  local n = 0
  for _, set in ipairs({ player.badges, player.kantoBadges }) do
    if type(set) == "table" then
      for _, v in pairs(set) do if v == true then n = n + 1 end end
    end
  end
  return n
end

function Fossils.level(save)
  local n = math.max(0, math.min(16, Fossils.badges(save)))
  return Fossils.LEVELS[n]
end

function Fossils.saveKey(species) return "fossil_" .. tostring(species) end

-- `store`: anything with get(key) / set(key, value) (the mod's save).
function Fossils.given(store, species)
  return store ~= nil and store:get(Fossils.saveKey(species)) == true
end

-- The first fossil owed: its puzzle solved (`solved(eventName)`), not
-- given yet.  Answers the index in LIST and the row.
function Fossils.owed(store, solved)
  for i, row in ipairs(Fossils.LIST) do
    if solved(row.puzzle) and not Fossils.given(store, row.species) then return i, row end
  end
  return nil
end

function Fossils.allGiven(store)
  for _, row in ipairs(Fossils.LIST) do
    if not Fossils.given(store, row.species) then return false end
  end
  return true
end

-- Where the gift goes: "party", "box" (party full, the current box has
-- room) or nil (both full).
function Fossils.room(save, Boxes)
  local party = type(save) == "table" and save.party or {}
  if #party < Fossils.PARTY_SIZE then return "party" end
  local index = math.max(1, math.min(Boxes.NUM_BOXES, math.floor(tonumber(save.currentBox) or 1)))
  if Boxes.isFull(save, index) then return nil end
  return "box", index
end

-- His answer to a talk (see the script above) and the fossil owed.
function Fossils.state(store, solved, hasRoom)
  if Fossils.allGiven(store) then return Fossils.DONE end
  local i, row = Fossils.owed(store, solved)
  if not i then return Fossils.HINT end
  if not hasRoom then return Fossils.NO_ROOM end
  return Fossils.OWED + i, row
end

-- The rumour's caller: "kris" with her number, else "elm" with his, else
-- nil.  Once, outside the ruins, before any fossil is given.
function Fossils.caller(mapId, told, store, has)
  if told or mapId ~= Fossils.OUTSIDE then return nil end
  for _, row in ipairs(Fossils.LIST) do
    if Fossils.given(store, row.species) then return nil end
  end
  if has.kris and has.kris() then return "kris" end
  if has.elm and has.elm() then return "elm" end
  return nil
end

-- "AERODACTYL" -> the puzzle's name as the line says it.
function Fossils.puzzleName(row) return row.species end

-- ------------------------------------------------------------ the game's data

function Fossils.content()
  local texts, scripts = {}, {}
  local function k(name) return Fossils.key(name) end
  for _, name in ipairs({ "hint", "revived", "noRoom", "care", "done" }) do
    texts[k(name)] = Fossils.TEXT[name]
  end
  local function say(name)
    return { { op = "writetext", text = k(name) }, { op = "waitbutton" },
      { op = "closetext" }, { op = "end" } }
  end
  scripts[k("hint")] = say("hint")
  scripts[k("done")] = say("done")
  scripts[k("noRoom")] = say("noRoom")
  local main = {
    { op = "faceplayer" },
    { op = "opentext" },
    { op = "modcommand", verb = Fossils.STATE, args = {} },
    { op = "ifequal", value = Fossils.DONE, script = k("done") },
    { op = "ifequal", value = Fossils.NO_ROOM, script = k("noRoom") },
  }
  for i, row in ipairs(Fossils.LIST) do
    local name = "fossil" .. i
    texts[k("found" .. i)] = Fossils.TEXT.found:format(Fossils.puzzleName(row), row.label)
    main[#main + 1] = { op = "ifequal", value = Fossils.OWED + i, script = k(name) }
    scripts[k(name)] = {
      { op = "writetext", text = k("found" .. i) },
      { op = "promptbutton" },
      { op = "writetext", text = k("revived") },
      { op = "playsound", id = Fossils.SFX_GOT_MON },
      { op = "waitsfx" },
      { op = "promptbutton" },
      { op = "modcommand", verb = Fossils.GIVE, args = { i } },
      { op = "writetext", text = k("care") },
      { op = "waitbutton" },
      { op = "closetext" },
      { op = "end" },
    }
  end
  main[#main + 1] = { op = "sjump", script = k("hint") }
  scripts[Fossils.KEY] = main
  return { texts = texts, scripts = scripts }
end

-- Puts him in the research center and his script and lines in the game's
-- pools; a second run adds nothing.  Answers whether he is there.
function Fossils.install(data)
  local maps = data and data.gen2Maps
  local def = type(maps) == "table" and maps[Fossils.MAP]
  if type(def) ~= "table" then return false end
  local sprites = data.gen2Sprites
  if type(sprites) == "table" and sprites[Fossils.SPRITE] == nil then return false end
  local content = Fossils.content()
  data.gen2Text = data.gen2Text or {}
  data.gen2Scripts = data.gen2Scripts or {}
  for k, v in pairs(content.texts) do data.gen2Text[k] = v end
  for k, v in pairs(content.scripts) do data.gen2Scripts[k] = v end
  data.gen2Scripts[Fossils.CALL_KEY] = { { op = "writetext", text = Fossils.CALL_KEY }, { op = "end" } }
  def.objects = def.objects or {}
  local n = 0
  for _, o in ipairs(def.objects) do
    if o.gleamingWild == Fossils.TAG then return true end
    if (o.index or 0) > n then n = o.index end
  end
  table.insert(def.objects, {
    type = 0, sprite = Fossils.SPRITE, movement = Fossils.FACING,
    x = Fossils.X, y = Fossils.Y, radius = { x = 0, y = 0 }, hours = { -1, -1 },
    palette = 0, sight = 0, eventFlag = 0xFFFF, scriptKey = Fossils.KEY,
    index = n + 1, gleamingWild = Fossils.TAG,
  })
  return true
end

-- ------------------------------------------------------------ the game

-- Gives `species` at `level` through World:givePoke; with a full party the
-- engine's routine runs on a party of five and the new Pokemon goes to the
-- head of the current box.  Answers the Pokemon, where it went and whether
-- a mod already named it.
function Fossils.give(world, save, data, species, level, Boxes)
  local where, boxIndex = Fossils.room(save, Boxes)
  if not where then return nil end
  local def = data and data.pokemon and data.pokemon[species]
  if not (def and def.index and world and world.givePoke) then return nil end
  if where == "party" then
    local mon, named = world:givePoke(def.index, level, 0)
    return mon, mon and "party" or nil, named
  end
  local party = save.party
  local five = {}
  for k = 1, Fossils.PARTY_SIZE - 1 do five[k] = party[k] end
  save.party = five
  local ok, mon, named = pcall(world.givePoke, world, def.index, level, 0)
  save.party = party
  if not ok then error(mon, 0) end
  if not mon then return nil end
  Boxes.enterBox(mon, data)
  table.insert(Boxes.box(save, boxIndex), 1, mon)
  return mon, "box", named
end

function Fossils.monName(data, mon)
  if type(mon) ~= "table" then return "" end
  if type(mon.nickname) == "string" and mon.nickname ~= "" then return mon.nickname end
  local def = data and data.pokemon and data.pokemon[mon.species]
  return (def and def.name) or tostring(mon.species or "")
end

-- Puts him on the map when the game is ready, registers his verbs and the
-- rumour's call.  `game()` answers the running game.
function Fossils.attach(mod, game)
  mod.events:on("game.ready", function(payload)
    local g = (payload and payload.game) or game()
    if g and g.data then Fossils.install(g.data) end
  end)

  local function solved(name)
    local g = game()
    local ok, FlagIds = pcall(require, "src.core.gen2.FlagIds")
    if not (ok and g and g.world and g.world.events) then return false end
    local okIds, ids = pcall(FlagIds.events, g.data and g.data.gen2Constants)
    local id = okIds and ids and ids[name]
    return id ~= nil and g.world.events:get(id) == true
  end

  mod.commands:register(Fossils.STATE, function(ctx)
    local vm, g = ctx and ctx.vm, game()
    if not (vm and g) then return nil end
    local room = Fossils.room(g.save, require("src.core.gen2.Boxes")) ~= nil
    local answer, row = Fossils.state(mod.save, solved, room)
    if row then
      local def = g.data.pokemon and g.data.pokemon[row.species]
      vm:setStringBuffer((def and def.name) or row.species)
    end
    vm.scriptVar = answer
    return nil
  end)

  mod.commands:register(Fossils.GIVE, function(ctx, index)
    local vm, g = ctx and ctx.vm, game()
    local row = Fossils.LIST[tonumber(index) or 0]
    if not (vm and g and row) or Fossils.given(mod.save, row.species) then return nil end
    local Boxes = require("src.core.gen2.Boxes")
    local mon, where, named = Fossils.give(g.world, g.save, g.data, row.species, Fossils.level(g.save), Boxes)
    if not mon then return nil end
    mod.save:set(Fossils.saveKey(row.species), true)
    if not named then require("src.script.gen2.Specials").askNickname(vm, mon) end
    if where == "box" then vm:showRaw(Fossils.TEXT.sent:format(Fossils.monName(g.data, mon))) end
    return nil
  end)

  -- The rumour: on a step outside the ruins, once.
  local function call()
    local g = game()
    local world = g and g.world
    if not (world and world.map and world.vm and g.save and g.data) then return end
    if world:busy() or world:scriptRunning() or world.queuedScript then return end
    if g.stack and g.overworld and g.stack:top() ~= g.overworld then return end
    local Phone = require("src.core.gen2.Phone")
    local rivals = mod.find and mod.find("gleaming_rivals")
    local rx = rivals and rivals.exports or {}
    local who = Fossils.caller(world.map.id or (world.map.def and world.map.def.id), mod.save:get(Fossils.TOLD) == true,
      mod.save, {
        kris = function() return type(rx.hasNumber) == "function" and rx.hasNumber(g.save) == true end,
        elm = function() return Phone.hasContact(g.save, Fossils.ELM) end,
      })
    if not who then return end
    local contact = who == "kris" and rx.Kris and rx.Kris.PHONE_INDEX or Fossils.ELM
    mod.save:set(Fossils.TOLD, true)
    g.data.gen2Text[Fossils.CALL_KEY] = Fossils.CALL[who]
    world:receivePhoneCall({ contact = contact, scriptKey = Fossils.CALL_KEY })
  end
  -- 64 steps after any call (another mod's, Crystal's): src/CallGap.lua.
  local CallGap = require((MODULE or "src.Fossils"):gsub("Fossils$", "") .. "CallGap")
  CallGap.install()
  local callGap = CallGap.new()
  mod.events:on("world.stepped", function()
    local g = game()
    if not callGap.ready(g and g.world) then return end
    local ok, err = pcall(call)
    if not ok then print("[gleaming_wild] the fossil call failed: " .. tostring(err)) end
  end)
  return { solved = solved, call = call }
end

return Fossils
