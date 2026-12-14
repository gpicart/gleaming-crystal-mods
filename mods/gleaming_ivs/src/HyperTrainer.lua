-- The Hyper Trainer (docs/dev/casual-cup-shiny-plan.md, section 3, pull
-- request 1): a Black Belt in Celadon Mansion 2F's meeting room, which no
-- one uses in Crystal.  He takes a BOTTLE CAP for one IV of the player's
-- pick, or a GOLD CAP for all six, and sets them to 31.  Any level: no
-- rule makes the player grind for it.  Nothing is taken when nothing
-- would change.
--
-- The talk is `HyperTrainer.talk(env)`, with every engine call in `env`
-- so it runs in tests (tests/hyper_trainer_test.lua):
--   env.say(text)              a text box
--   env.ask(text, labels)      a menu under a question: the row, 0 on B
--   env.count(item)            how many of an item the bag holds
--   env.take(item)             takes one from the bag
--   env.pickMon()              the party menu: the Pokemon, or nil on B
--   env.get(mon), env.set(mon, ivs)   the six IVs
--   env.name(mon)              its nickname or species name
local Caps = require((...):gsub("HyperTrainer$", "Caps"))

local HyperTrainer = {}

HyperTrainer.MAP = "CELADON_MANSION_2F"
-- The meeting room: floor x 1-4, y 4-7; the doorway at (5, 7).  He stands
-- at (4, 5) facing down, talked to from (4, 6).
HyperTrainer.NPC = { x = 4, y = 5, movement = 6 } -- SPRITEMOVEDATA_STANDING_DOWN
-- His place in each game (docs/dev/gold-silver-plan.md): Celadon Mansion 2F
-- is the same map in Gold, Silver and Crystal (same blocks, same people),
-- so all three are Crystal's.  A game not listed gets Crystal's.
HyperTrainer.PLACES = {
  crystal = { map = HyperTrainer.MAP, npc = HyperTrainer.NPC },
  gold = { map = HyperTrainer.MAP, npc = HyperTrainer.NPC },
  silver = { map = HyperTrainer.MAP, npc = HyperTrainer.NPC },
}

-- His place in the game `version` ("gold", "silver", "crystal").
function HyperTrainer.placeFor(version)
  return HyperTrainer.PLACES[version] or HyperTrainer.PLACES.crystal
end
HyperTrainer.SPRITES = { "SPRITE_BLACK_BELT", "SPRITE_COOLTRAINER_M" }

-- 18 glyphs a line.  {NAME} is the Pokemon's, {ITEM} the cap's.
HyperTrainer.TEXT = {
  hello = "I'm the HYPER\nTRAINER!\fBring me a BOTTLE\nCAP and I'll max\vout one stat of a\nPOKéMON.\f"
    .. "A GOLD CAP and I\nmax all six!",
  none = "Come back when\nyou have a CAP!",
  which = "Which CAP?",
  mon = "Which POKéMON?",
  egg = "An EGG can't\ntrain yet!",
  stat = "Which stat?",
  maxed = "{NAME} is\nalready at its\vbest there!",
  done = "You handed over\na {ITEM}.\f{NAME} got\nstronger from\vHYPER TRAINING!",
  bye = "Come back with\nmore CAPS!",
}

local function line(key, fill)
  local text = HyperTrainer.TEXT[key]
  for k, v in pairs(fill or {}) do text = text:gsub("{" .. k .. "}", (tostring(v):gsub("%%", "%%%%"))) end
  return text
end
HyperTrainer.line = line

-- The caps the player can hand over, in the menu's order.
function HyperTrainer.held(env)
  local out = {}
  for _, entry in ipairs(Caps.LIST) do
    if (tonumber(env.count(entry.id)) or 0) > 0 then out[#out + 1] = entry end
  end
  return out
end

-- The talk.  Answers what happened, for tests and drivers: "none" (no cap),
-- "no" (B), "egg", "maxed", or "one:<stat>" / "all" with the cap taken.
function HyperTrainer.talk(env)
  env.say(HyperTrainer.TEXT.hello)
  local held = HyperTrainer.held(env)
  if #held == 0 then env.say(HyperTrainer.TEXT.none) return "none" end
  local cap = held[1]
  if #held > 1 then
    local labels = {}
    for i, entry in ipairs(held) do labels[i] = entry.name end
    cap = held[env.ask(HyperTrainer.TEXT.which, labels)]
    if not cap then env.say(HyperTrainer.TEXT.bye) return "no" end
  end
  env.say(HyperTrainer.TEXT.mon)
  local mon = env.pickMon()
  if not mon then env.say(HyperTrainer.TEXT.bye) return "no" end
  if mon.isEgg then env.say(HyperTrainer.TEXT.egg) return "egg" end
  local now = env.get(mon) or {}
  local stat
  if cap.id == Caps.BOTTLE then
    stat = Caps.STATS[env.ask(HyperTrainer.TEXT.stat, Caps.statRows(now))]
    if not stat then env.say(HyperTrainer.TEXT.bye) return "no" end
  end
  local new = Caps.train(now, stat, env.max or 31)
  if not new then env.say(line("maxed", { NAME = env.name(mon) })) return "maxed" end
  env.take(cap.id)
  env.set(mon, new)
  env.say(line("done", { ITEM = cap.name, NAME = env.name(mon) }))
  return stat and ("one:" .. stat) or "all"
end

return HyperTrainer
