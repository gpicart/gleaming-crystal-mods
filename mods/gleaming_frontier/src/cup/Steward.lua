-- The weekly cup's steward (docs/dev/casual-cup-shiny-plan.md, part 1): a
-- gentleman in the Indigo Plateau's Pokemon Center, from the Hall of Fame
-- on, right of the mart's counter.  Talk to him: the week's rule, then
-- ENTER, RESULTS or CANCEL.
--
-- ENTER picks three Pokemon from the party (RENTAL: from six he lends), one
-- at a time on the party screen, and checks them against the week's rule
-- (src/cup/Cup.lua).  A good three spends the week's entry and battles three
-- trainers in a row; the prize is paid at the end.
--
--   Steward.scene(env)   the talk, on the game's side through `env`:
--     say(text), menu(text, labels) -> index or 0, pick(list) -> slot of
--     `list` (the party, or the rentals) or nil, party, pokemon (the
--     species table), name(mon), egg(mon), store (the mod's save), day,
--     rule (the week's), rivalNames ({ kris, cap, laser } names, nil
--     without Gleaming Rivals), rentals() -> six Pokemon, fight(n, rule,
--     mons, shared, final) -> "win" or "lose", rivalIn (true: the rival
--     waits in the final), rivalKey (who), rivalBefore (their line),
--     fought() (the final was fought), give(bp), goldCap() -> its name or
--     nil.
--     Answers what happened: "done", "results", "later", "refused",
--     "won" or "lost" (and the battles won).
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
  env.say(Cup.resultText(Cup.resultLines(r, env.rivalNames)))
  return "results"
end

-- Three from the party, one at a time; nil if B is pressed.
local function pickThree(env, list)
  local slots, taken = {}, {}
  local asks = { list and Cup.TEXT.rentalPick or Cup.TEXT.enter, Cup.TEXT.second, Cup.TEXT.third }
  local tries = 0
  while #slots < Cup.SIZE do
    env.say(asks[#slots + 1])
    local slot = env.pick(list)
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
  local rule = env.rule or Cup.rule(env.day)
  env.say(Cup.TEXT.greeting:format(Cup.NAMES[rule]))
  env.say(Cup.TEXT[rule])
  local choice = env.menu(Cup.TEXT.menu, Cup.MENU)
  if choice == 2 then return results(env) end
  if choice ~= 1 then
    env.say(Cup.TEXT.later)
    return "later"
  end
  local list = rule == "RENTAL" and env.rentals() or nil
  local slots = pickThree(env, list)
  if not slots then
    env.say(Cup.TEXT.later)
    return "later"
  end
  local from = list or env.party
  local mons = {}
  for i, s in ipairs(slots) do mons[i] = from[s] end
  local ok, reason, shared = Cup.check(rule, mons, env.pokemon, env.name, env.egg)
  if not ok then
    env.say(reason)
    return "refused"
  end
  return Steward.cup(env, rule, mons, shared)
end

-- The entry spent, the three battles and the prize.
function Steward.cup(env, rule, mons, shared)
  Cup.enter(env.store, env.day)
  if rule == "NO_ITEMS" then
    for _, mon in ipairs(mons) do
      local item = mon.item
      if item ~= nil and item ~= 0 and item ~= "NO_ITEM" then
        env.say(Cup.TEXT.stripped)
        break
      end
    end
  end
  env.say(Cup.TEXT.ready)
  local wins, rival = 0, false
  for n = 1, Cup.FIGHTS do
    local final = n == Cup.FIGHTS and env.rivalIn == true
    env.say(Cup.TEXT.next:format(n))
    if final and env.rivalBefore then env.say(env.rivalBefore) end
    local outcome = env.fight(n, rule, mons, shared, final)
    if final then
      rival = env.rivalKey or true
      if env.fought then env.fought() end
    end
    if outcome ~= "win" then break end
    wins = wins + 1
  end
  local bp = Cup.points(wins)
  local won = wins >= Cup.FIGHTS
  local cap
  if won then
    Cup.won(env.store, rule, rival)
    env.say(Cup.TEXT.won:format(Cup.NAMES[rule]))
    cap = env.goldCap and env.goldCap() or nil
    if not cap then bp = bp + Cup.BP_NO_CAP end
  else
    env.say(Cup.TEXT.lost)
  end
  if bp > 0 then
    env.give(bp)
    env.say(Cup.TEXT.bp:format(bp))
  end
  if cap then env.say(Cup.TEXT.item:format(cap)) end
  return won and "won" or "lost", wins
end

return Steward
