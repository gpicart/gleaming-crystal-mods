-- The house's Day-Care (docs/dev/house-plan.md, decision 3; pull request
-- 9): DAY CARE, bought at Nora's from three badges, opens a second
-- basement (src/DayCareMap.lua) with a Day-Care of its own, apart from
-- Route 34's.  Gleaming Crystal's HouseDayCare, in Crystal:
--
--   * two places and an egg of their own, kept in the mod's save under
--     DayCare.KEY with the shape of the engine's save.dayCare.  Route 34's
--     pair is untouched: a player with both has four Pokemon growing and
--     two pairs breeding;
--   * the engine's own Day-Care (Breeding and its Gen2DayCareMenu screen),
--     not a copy: they are handed a stand-in save whose `dayCare` is the
--     house's table and whose every other field reads and writes the real
--     save (the party, the money, the player).  Nothing is swapped in the
--     real save;
--   * the steps: a wrap of Breeding.step gives the house's pair the
--     engine's growth and egg roll right after Route 34's, on the same step
--     (none on a step that hatches an egg, as the engine's own);
--   * the lady: with an egg waiting she offers it (the engine's "outside"
--     talk); else she greets, asks which of the two places, and that
--     place's own talk follows (leave, take back);
--   * the two left with her walk about her floor; talked to, their cry,
--     "staying at the Day-Care" and how the two get along;
--   * with Gleaming Agenda, YOU rows: each Pokemon's levels grown, the egg.
--
-- Fees, the levels gained, the odds and everything about the egg are the
-- ROM's.
--
-- The rules that need no game are tested without LOVE
-- (tests/daycare_test.lua); the rest is the driver's
-- (tests/drivers/daycare.lua).
local base = (...):gsub("DayCare$", "")
local DayCareMap = require(base .. "DayCareMap")
local ListBox = require(base .. "ListBox")

local DayCare = {}

DayCare.KEY = "daycare"
DayCare.UPGRADE = "daycare"
DayCare.SIDES = { "man", "lady" }
DayCare.LADY_TALK = "gleaming_house:daycare_talk"
DayCare.MON_TALK = "gleaming_house:daycare_mon"

DayCare.TEXT = {
  hello = "Hello, dear! I run\nthe DAY-CARE here\vin your house.\fI can raise two\nPOKéMON for you\vwhile you're away.",
  which = "Which place?",
  -- In place of the ROM's "I'm the DAY-CARE MAN/LADY" intros: she just
  -- said who she is.
  intro = "Shall I raise a\nPOKéMON for you,\vdear?",
  empty = "EMPTY",
  cancel = "CANCEL",
  bye = "Come again!",
  staying = "{NAME} is\nstaying at the\vDAY-CARE.",
  agendaMon = "{NAME} +{N}",
  agendaEgg = "An EGG!",
}

-- How the two get along, in plain words, by Breeding.compatibility's value
-- (0 no egg, 20 low, 50 mid, 70 high), in place of the ROM's yard lines.
DayCare.BOND = {
  { atLeast = 70, text = "The two get along\nvery well!" },
  { atLeast = 50, text = "The two get along\nfine." },
  { atLeast = 1, text = "The two don't get\nalong very well." },
  { atLeast = 0, text = "The two ignore\neach other.\fThey won't have\nan EGG together." },
}

-- ------------------------------------------------------------ the state

local function get(store, key)
  if type(store) ~= "table" then return nil end
  if type(store.get) == "function" then return store:get(key) end
  return store[key]
end
local function set(store, key, value)
  if type(store) ~= "table" then return end
  if type(store.set) == "function" then return store:set(key, value) end
  store[key] = value
end

-- The house's table, the engine's shape (Breeding.dayCare fills it in);
-- the same table every time, kept in `store`.
function DayCare.table(store)
  local dc = get(store, DayCare.KEY)
  if type(dc) ~= "table" then
    dc = {}
    set(store, DayCare.KEY, dc)
  end
  return dc
end

-- A save for the engine's Day-Care: `dayCare` is the house's table;
-- everything else is the real save's, read and written through.
function DayCare.stand(save, store)
  if type(save) ~= "table" then return nil end
  return setmetatable({ dayCare = DayCare.table(store), gleamingHouseDayCare = true }, {
    __index = save,
    __newindex = save,
  })
end

-- The Pokemon left at home: { { side, mon, place } }, the man's place first.
function DayCare.mons(store)
  local out = {}
  local dc = get(store, DayCare.KEY)
  if type(dc) ~= "table" then return out end
  for i, side in ipairs(DayCare.SIDES) do
    local slot = type(dc[side]) == "table" and dc[side]
    if slot and type(slot.mon) == "table" and slot.mon.species then
      out[#out + 1] = { side = side, mon = slot.mon, place = i }
    end
  end
  return out
end

function DayCare.hasEgg(store)
  local dc = get(store, DayCare.KEY)
  return type(dc) == "table" and dc.hasEgg == true or false
end

-- The ROM's Day-Care intros the engine's screen prints, swapped for hers.
DayCare.INTRO_LABELS = { "_DayCareManIntroText", "_DayCareManIntroEggText",
  "_DayCareLadyIntroText", "_DayCareLadyIntroEggText" }
DayCare.INTRO_KEY = "gleaming_house:daycare:intro"

-- text.lua for the engine's Day-Care screen: the world's, read through,
-- with the four intro labels pointing at DayCare.TEXT.intro.  Nothing in
-- the world's table changes, so Route 34's couple keep their lines.
function DayCare.text(baseText)
  if type(baseText) ~= "table" then return baseText end
  local labels = {}
  for _, label in ipairs(DayCare.INTRO_LABELS) do labels[label] = DayCare.INTRO_KEY end
  setmetatable(labels, { __index = baseText.labels })
  return setmetatable({ labels = labels, [DayCare.INTRO_KEY] = DayCare.TEXT.intro }, { __index = baseText })
end

-- The menu's labels: each place's Pokemon or EMPTY, then CANCEL.
function DayCare.labels(store, name)
  local dc = get(store, DayCare.KEY)
  dc = type(dc) == "table" and dc or {}
  local out = {}
  for _, side in ipairs(DayCare.SIDES) do
    local slot = type(dc[side]) == "table" and dc[side]
    local mon = slot and slot.mon
    out[#out + 1] = (type(mon) == "table" and mon.species) and name(mon):upper() or DayCare.TEXT.empty
  end
  out[#out + 1] = DayCare.TEXT.cancel
  return out
end

-- The line for a compatibility value (Breeding.compatibility's).
function DayCare.bondLine(value)
  value = tonumber(value)
  if not value then return nil end
  for _, row in ipairs(DayCare.BOND) do
    if value >= row.atLeast then return row.text end
  end
  return nil
end

-- The AGENDA's rows: { { name, grown } } per Pokemon and the egg.
function DayCare.agenda(store, name, grown)
  local out = {}
  for _, entry in ipairs(DayCare.mons(store)) do
    out[#out + 1] = (DayCare.TEXT.agendaMon:gsub("{NAME}", name(entry.mon)):gsub("{N}", tostring(grown(entry))))
  end
  if DayCare.hasEgg(store) then out[#out + 1] = DayCare.TEXT.agendaEgg end
  return out
end

-- ------------------------------------------------------------ the talks

-- The lady.  `env`: store, menu(text, labels) -> index, open(side) (the
-- engine's talk for that place, or "outside" for the egg), name(mon),
-- say(text).  Answers "egg", "man", "lady" or "cancel".
function DayCare.scene(env)
  if DayCare.hasEgg(env.store) then
    env.open("outside")
    return "egg"
  end
  env.say(DayCare.TEXT.hello)
  local side = DayCare.SIDES[env.menu(DayCare.TEXT.which, DayCare.labels(env.store, env.name)) or 0]
  if not side then
    env.say(DayCare.TEXT.bye)
    return "cancel"
  end
  env.open(side)
  return side
end

-- The Pokemon in place `i`: its cry, where it stays and, with the other
-- place taken, how the two get along.  `env`: store, name, say, cry(mon),
-- bond(mon, other) -> value.  Answers "staying" or "gone".
function DayCare.monScene(env, i)
  local dc = get(env.store, DayCare.KEY)
  local side = DayCare.SIDES[i]
  local slot = side and type(dc) == "table" and type(dc[side]) == "table" and dc[side]
  local mon = slot and type(slot.mon) == "table" and slot.mon
  if not (mon and mon.species) then return "gone" end
  if env.cry then env.cry(mon) end
  env.say((DayCare.TEXT.staying:gsub("{NAME}", env.name(mon))))
  local other = dc[DayCare.SIDES[3 - i]]
  other = type(other) == "table" and type(other.mon) == "table" and other.mon.species and other.mon
  local line = other and env.bond and DayCare.bondLine(env.bond(mon, other))
  if line then env.say(line) end
  return "staying"
end

-- ------------------------------------------------------------ the game

-- deps: Patch, game(), has(key) (the upgrade bought), owned(), find(id).
function DayCare.install(mod, deps)
  local self = { state = {} }
  local function game() return deps.game() end
  local store = mod.save
  local function S() return require("src.script.gen2.Specials").shared end
  local function bought() return deps.owned() and deps.has(DayCare.UPGRADE) end

  -- The scripts: the lady, the two Pokemon.
  local function talk(verb, args, face)
    local rows = {}
    if face then rows[#rows + 1] = { op = "faceplayer" } end
    rows[#rows + 1] = { op = "opentext" }
    rows[#rows + 1] = { op = "modcommand", verb = verb, args = args or {} }
    rows[#rows + 1] = { op = "closetext" }
    rows[#rows + 1] = { op = "end" }
    return rows
  end
  function self.scripts()
    local out = { [DayCareMap.SCRIPT_LADY] = talk(DayCare.LADY_TALK, {}, true) }
    for i = 1, #DayCare.SIDES do out[DayCareMap.monScript(i)] = talk(DayCare.MON_TALK, { i }, true) end
    return out
  end

  -- The two left there as sprites for the map (World:breedmonSpriteDef).
  function self.monSprites(world)
    local out = {}
    for _, entry in ipairs(DayCare.mons(store)) do
      local sprite = world and world.breedmonSpriteDef and world:breedmonSpriteDef(entry.mon.species)
      if sprite then out[entry.place] = sprite end
    end
    return out
  end

  function self.apply(data, o)
    local g = game()
    return DayCareMap.apply(data, { basement = o and o.basement, basementWarp = o and o.basementWarp,
      mons = self.monSprites(g and g.world), scripts = self.scripts() })
  end

  -- The steps: the house's pair after Route 34's, on a step that hatched
  -- nothing.
  local okB, Breeding = pcall(require, "src.core.gen2.Breeding")
  if okB and type(Breeding) == "table" and deps.Patch then
    deps.Patch.wrap(Breeding, "step", "gleaming_house.daycare", function(original, data, save, rng, ...)
      local r = original(data, save, rng, ...)
      if r == nil and type(save) == "table" and not rawget(save, "gleamingHouseDayCare") and bought() then
        local g = game()
        if g and save == g.save then
          local ok, err = pcall(Breeding.dayCareStep, data, DayCare.stand(save, store), rng)
          if not ok then self.state.stepError = tostring(err) end
        end
      end
      return r
    end)
  end

  local function name(mon)
    local g = game()
    local def = g and g.data and g.data.pokemon and g.data.pokemon[mon.species]
    return mon.nickname or (def and def.name) or tostring(mon.species)
  end

  local function open(vm, side)
    local g = game()
    local world = g and g.world
    if not (world and g.save) then return end
    local stand = DayCare.stand(g.save, store)
    S().block(vm, function(done)
      local finished = false
      local function finish(scriptVar)
        if finished then return end
        finished = true
        if g.stack then g.stack:pop() end
        done(scriptVar or 0)
      end
      local ok = world:pushScreen("Gen2DayCareMenu", {
        save = stand, side = side, text = DayCare.text(world.text), onClose = finish,
      })
      if not ok then
        finished = true
        done(0)
      end
    end)
    -- Who walks on her floor may have changed.
    if world.map and world.map.id == DayCareMap.ID and deps.refresh then pcall(deps.refresh) end
  end

  if mod.commands then
    mod.commands:register(DayCare.LADY_TALK, function(ctx)
      local vm = ctx and ctx.vm
      local g = game()
      if not (vm and g and g.save) then return nil end
      self.state.lady = DayCare.scene({
        store = store, name = name,
        say = function(text) vm:showRaw(text) end,
        menu = function(text, labels) return ListBox.ask(g, S(), vm, text, labels) end,
        open = function(side) open(vm, side) end,
      })
      return nil
    end)
    mod.commands:register(DayCare.MON_TALK, function(ctx, i)
      local vm = ctx and ctx.vm
      local g = game()
      if not (vm and g) then return nil end
      self.state.mon = DayCare.monScene({
        store = store, name = name,
        say = function(text) vm:showRaw(text) end,
        cry = function(mon)
          local def = g.data and g.data.pokemon and g.data.pokemon[mon.species]
          if def and def.index and g.world and g.world.playCry then pcall(g.world.playCry, g.world, def.index) end
        end,
        bond = function(mon, other)
          local ok, v = pcall(Breeding.compatibility, g.data, mon, other, { dayCare = true })
          return ok and v or nil
        end,
      }, tonumber(i) or 1)
      return nil
    end)
  end

  -- The debug tab's (pull request 12): `n` steps for the house's pair
  -- alone, and what is there.
  function self.steps(n)
    local g = game()
    if not (okB and g and g.save and bought()) then return 0 end
    local stand = DayCare.stand(g.save, store)
    for _ = 1, n do Breeding.dayCareStep(g.data, stand) end
    return n
  end
  function self.summary()
    local names = {}
    for _, entry in ipairs(DayCare.mons(store)) do names[#names + 1] = name(entry.mon) end
    return { names = names, egg = DayCare.hasEgg(store) }
  end

  -- ---------------------------------------------------------- the AGENDA
  local agendaAdded = false
  function self.agenda()
    local a = deps.find and deps.find("gleaming_agenda")
    if agendaAdded or not (a and a.API == 1 and type(a.add) == "function") then return end
    agendaAdded = true
    a.add({ id = "gleaming_house.daycare", kind = "row", page = "you", rows = function()
      if not bought() then return nil end
      local g = game()
      local data = g and g.data
      local lines = DayCare.agenda(store, name, function(entry)
        local ok, _, _, grown = pcall(Breeding.levelGrowth, data, { mon = entry.mon })
        return ok and tonumber(grown) or 0
      end)
      if #lines == 0 then return nil end
      local rows = {}
      for _, line in ipairs(lines) do
        rows[#rows + 1] = { icon = "egg", title = "Home Day-Care", detail = line, map = "CHERRYGROVE_CITY" }
      end
      return rows
    end })
  end
  if mod.events then
    mod.events:on("game.ready", function() pcall(self.agenda) end)
  end

  return self
end

return DayCare
