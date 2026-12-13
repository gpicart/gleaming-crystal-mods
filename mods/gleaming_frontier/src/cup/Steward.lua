-- The weekly cup's steward (docs/dev/casual-cup-shiny-plan.md, part 1): a
-- gentleman in the Indigo Plateau's Pokemon Center, from the Hall of Fame
-- on, right of the mart's counter.  Talk to him: the week's rule, then
-- ENTER, RESULTS or CANCEL.
--
-- ENTER picks three Pokemon from the party, one at a time on the party
-- screen, and checks them against the week's rule (src/cup/Cup.lua).  Until
-- the cup's battles (pull request 2) a good three is told so and the week's
-- entry is not spent; RENTAL's Pokemon come with the battles too.
--
--   Steward.scene(env)   the talk, on the game's side through `env`:
--     say(text), menu(text, labels) -> index or 0, pick() -> party slot or
--     nil, party, pokemon (the species table), name(mon), egg(mon), store
--     (the mod's save), day, rivalName (nil without Gleaming Rivals).
--     Answers what happened: "done", "results", "later", "refused",
--     "checked", "rental".
--   Steward.object(sprite, script)  the map object, for the Center's list.
local Cup = require((...):gsub("Steward$", "Cup"))

local Steward = {}

Steward.MAP = "INDIGO_PLATEAU_POKECENTER_1F"
-- Crystal's Center: the mart's counter runs x 10-15 on row 8; the way to
-- Will's room climbs x 16-17, where the rival waits at (16, 9).  (14, 10)
-- is free floor in front of the counter's right end, out of both ways.
Steward.X, Steward.Y = 14, 10
Steward.MOVEMENT = 6 -- SPRITEMOVEDATA_STANDING_DOWN
Steward.SPRITES = { "SPRITE_GENTLEMAN", "SPRITE_GRAMPS" }
Steward.SCRIPT = "gleaming_frontier:cup"
Steward.VERB = "gleaming_frontier:cup_talk"
Steward.TAG = "cup"

function Steward.object(index, sprite)
  return {
    index = index, type = 0, sprite = sprite, movement = Steward.MOVEMENT,
    x = Steward.X, y = Steward.Y, radius = { x = 0, y = 0 }, hours = { -1, -1 },
    palette = 0, sight = 0, eventFlag = 0xFFFF, scriptKey = Steward.SCRIPT,
    gleamingFrontier = Steward.TAG,
  }
end

function Steward.script()
  return {
    { op = "faceplayer" },
    { op = "opentext" },
    { op = "modcommand", verb = Steward.VERB, args = {} },
    { op = "closetext" },
    { op = "end" },
  }
end

-- Puts the steward in the Center's object list when `open`, takes him out
-- when not.  `def`: the map's definition.  Answers whether the list changed.
function Steward.place(def, sprite, open)
  if type(def) ~= "table" then return false end
  def.objects = def.objects or {}
  local at
  for i, o in ipairs(def.objects) do
    if type(o) == "table" and o.gleamingFrontier == Steward.TAG then at = i end
  end
  if open and not at and sprite then
    local n = 0
    for _, other in ipairs(def.objects) do n = math.max(n, other.index or 0) end
    table.insert(def.objects, Steward.object(n + 1, sprite))
    return true
  elseif not open and at then
    table.remove(def.objects, at)
    return true
  end
  return false
end

local function results(env)
  local r = Cup.record(env.store)
  env.say(Cup.resultText(Cup.resultLines(r, env.rivalName)))
  return "results"
end

-- Three from the party, one at a time; nil if B is pressed.
local function pickThree(env)
  local slots, taken = {}, {}
  local asks = { Cup.TEXT.enter, Cup.TEXT.second, Cup.TEXT.third }
  local tries = 0
  while #slots < Cup.SIZE do
    env.say(asks[#slots + 1])
    local slot = env.pick()
    if not slot then return nil end
    if taken[slot] then
      env.say(Cup.TEXT.same)
      tries = tries + 1
      if tries > 20 then return nil end
    else
      taken[slot] = true
      slots[#slots + 1] = slot
    end
  end
  return slots
end

function Steward.scene(env)
  local r = Cup.record(env.store)
  if Cup.entered(r, env.day) then
    env.say(Cup.TEXT.done)
    if env.menu(Cup.TEXT.menu, Cup.MENU_DONE) == 1 then return results(env) end
    return "done"
  end
  local rule = Cup.rule(env.day)
  env.say(Cup.TEXT.greeting:format(Cup.NAMES[rule]))
  env.say(Cup.TEXT[rule])
  local choice = env.menu(Cup.TEXT.menu, Cup.MENU)
  if choice == 2 then return results(env) end
  if choice ~= 1 then
    env.say(Cup.TEXT.later)
    return "later"
  end
  if rule == "RENTAL" then
    env.say(Cup.TEXT.rentalSoon)
    return "rental"
  end
  local slots = pickThree(env)
  if not slots then
    env.say(Cup.TEXT.later)
    return "later"
  end
  local mons = {}
  for i, s in ipairs(slots) do mons[i] = env.party[s] end
  local ok, reason = Cup.check(rule, mons, env.pokemon, env.name, env.egg)
  if not ok then
    env.say(reason)
    return "refused"
  end
  env.say(Cup.TEXT.ok)
  env.say(Cup.TEXT.soon)
  return "checked", slots
end

return Steward
