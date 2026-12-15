-- The Hyper Trainer (docs/dev/casual-cup-shiny-plan.md, section 3, pull
-- request 1): Gleaming Crystal's Mr. Hyper's brother, in Goldenrod's
-- Pokemon Center as in Gleaming Crystal (its PokeCom Center there; Crystal
-- has the plain center).  He takes a BOTTLE CAP for one IV of the
-- player's pick, or a GOLD CAP for all six, and sets them to 31.  Any
-- level: no rule makes the player grind for it.  Nothing is taken when
-- nothing would change.  He sells the caps too, as Gleaming Crystal's
-- brother does: BUY / TRAIN / QUIT.
--
-- He is there only with CASUAL on (Gleaming Comforts) and Whitney's
-- PLAINBADGE, as Gleaming Crystal's brother is there only with CASUAL
-- (gpicart, 2026-12-15); Kris (or Elm) calls once to say so (src/Call.lua).
-- A Cool Trainer painted green (PAL_NPC_GREEN) to stand out.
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
--   env.casual()               CASUAL on (nil or false without the row)
--   env.shop()                 his cap mart (BUY / SELL / QUIT)
local Caps = require((...):gsub("HyperTrainer$", "Caps"))

local HyperTrainer = {}

HyperTrainer.MAP = "GOLDENROD_POKECENTER_1F"
-- Gleaming Crystal puts him and Mr. Efficient (Gleaming EVs) side by side
-- against the PokeCom Center's right wall, facing left.  Crystal's center
-- is 10 x 8 cells: the same wall, under Mr. Efficient (9, 3), off the PC
-- (9, 1, used from 9, 2), talked to from (8, 4).
HyperTrainer.NPC = { x = 9, y = 4, movement = 8 } -- SPRITEMOVEDATA_STANDING_LEFT
-- His place in each game (docs/dev/gold-silver-plan.md): Goldenrod's center
-- has the same blocks in Gold, Silver and Crystal (Gold's Fisher at 8, 6 is
-- clear of him), so all three are Crystal's.  A game not listed gets
-- Crystal's.
HyperTrainer.PLACES = {
  crystal = { map = HyperTrainer.MAP, npc = HyperTrainer.NPC },
  gold = { map = HyperTrainer.MAP, npc = HyperTrainer.NPC },
  silver = { map = HyperTrainer.MAP, npc = HyperTrainer.NPC },
}

-- His place in the game `version` ("gold", "silver", "crystal").
function HyperTrainer.placeFor(version)
  return HyperTrainer.PLACES[version] or HyperTrainer.PLACES.crystal
end
-- Gleaming Crystal's brother is a Pokefan, but a Pokefan takes almost no
-- colour (bald, skin-toned): a Cool Trainer in green stands out.
HyperTrainer.SPRITES = { "SPRITE_COOLTRAINER_M", "SPRITE_BLACK_BELT" }
HyperTrainer.PALETTE = 10 -- PAL_NPC_GREEN

-- Whitney's badge (save.player.badges keys it by name or position).
HyperTrainer.BADGE = { "PLAIN", "PLAINBADGE", 3 }

-- Whether he stands in the center: CASUAL on and the PLAINBADGE.
function HyperTrainer.open(save, casual)
  if not casual then return false end
  local badges = type(save) == "table" and type(save.player) == "table" and save.player.badges
  if type(badges) ~= "table" then return false end
  for _, k in ipairs(HyperTrainer.BADGE) do
    if badges[k] == true then return true end
  end
  return false
end

-- What his mart sells with CASUAL: Gleaming Crystal's ¥100 BOTTLE CAP, and
-- the GOLD CAP at six of them.  The items themselves have no price, so
-- selling one back pays nothing.
HyperTrainer.PRICES = { BOTTLE_CAP = 100, GOLD_CAP = 600 }
HyperTrainer.MENU = { "BUY", "TRAIN", "QUIT" }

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
  -- With CASUAL: Gleaming Crystal's brother's lines.
  sells = "I sell CAPS right\nhere, too!",
  ask = "So, what'll it be?",
  more = "Anything else?",
  hyped = "Come back anytime!\nThe HYPER brothers\vwill always be\vhyped up to see\vyou!",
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

-- One training: a cap, a Pokemon, a stat.  Answers what happened: "none"
-- (no cap), "no" (B), "egg", "maxed", or "one:<stat>" / "all" with the cap
-- taken.
function HyperTrainer.train(env)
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

-- The talk.  Answers what happened, for tests and drivers: train's answer;
-- with CASUAL the last thing done ("bought" after the mart, "quit").
function HyperTrainer.talk(env)
  if not (env.casual and env.casual()) then
    env.say(HyperTrainer.TEXT.hello)
    return HyperTrainer.train(env)
  end
  env.say(HyperTrainer.TEXT.hello .. "\f" .. HyperTrainer.TEXT.sells)
  local text, last = HyperTrainer.TEXT.ask, "quit"
  for _ = 1, 50 do
    local row = env.ask(text, HyperTrainer.MENU)
    text = HyperTrainer.TEXT.more
    if row == 1 then
      env.shop()
      last = "bought"
    elseif row == 2 then
      last = HyperTrainer.train(env)
    else
      break
    end
  end
  env.say(HyperTrainer.TEXT.hyped)
  return last
end

return HyperTrainer
