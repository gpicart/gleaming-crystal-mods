-- The basement's TM man, Tutor Master and trainer (docs/dev/house-plan.md,
-- decision 3; pull request 9): what each offers.  Pure; tested without
-- LOVE (tests/basement2_test.lua).  The talks are src/Counters.lua's.
--
--   * TUTOR MASTER (only with gleaming_moveset): the moves of that mod's
--     five tutors, free, each once its tutor's town has been visited (the
--     tutors' own rule: reaching the town is the only condition), and an
--     EGG MOVE row: that mod's egg-move tutor, free;
--   * the TRAINER: his rows follow the mods installed: EFFORT (the EV
--     editor, ¥500 a use) with gleaming_evs, HYPER TRAIN (IVs to 31, one
--     stat or all six, free: the owner's pick, 2026-12-13; Crystal has no
--     Bottle Caps) with gleaming_ivs; MINT TEA (a nature, ¥500 a cup, the
--     Flower Shop lady's rules and talk, in his words) with
--     gleaming_natures; NICKNAME always.
local Trainer = {}

Trainer.EFFORT_PRICE = 500
-- The Tutor Master's last row, gleaming_moveset's egg-move tutor.
Trainer.EGG_ROW = "EGG MOVE"

Trainer.TEXT = {
  tmsHello = "TMs, fresh off the\nshelf! More show\vup with every\nbadge you earn.",
  tutorHello = "I'm the TUTOR\nMASTER. I know\vevery move the\ntutors teach.\f"
    .. "Once you've met a\ntutor's town, I\vteach its move\nfor free!",
  tutorWhich = "Which move?",
  tutorNone = "Visit the towns\nwhere tutors live,\vthen come back!",
  tutorNot = "That POKéMON\ncan't learn it.",
  tutorBye = "Keep on learning!",
  trainerHello = "Hey! Your POKéMON\nlook like they\vcould use a\nworkout.\fWhat'll it be?",
  trainerMore = "Anything else? I\ngot all day!",
  trainerBye = "Keep it up! Come\nback after your\vnext battle!",
  effort = "For ¥{PRICE} I can\nset a POKéMON's\veffort just the\nway you like it.\fShall I?",
  effortWhich = "Which POKéMON?",
  effortEgg = "An EGG has no\neffort to set!",
  effortSame = "Nothing changed.\nNo charge!",
  effortDone = "There! {NAME}'s\neffort is set.",
  poor = "You don't have\nenough money.",
  hyperHello = "HYPER TRAIN makes\na POKéMON's\vpotential the best\nit can be.",
  hyperHow = "One stat, or all\nsix at once?",
  hyperWhich = "Which POKéMON?",
  hyperStat = "Which stat?",
  hyperEgg = "An EGG can't\ntrain yet!",
  hyperMaxed = "{NAME} is\nalready at its\vbest there!",
  hyperDone = "{NAME} got\nstronger from\vHYPER TRAINING!",
  nickWhich = "Which POKéMON\nneeds a name?",
  nickEgg = "An EGG doesn't\nhave a name yet!",
  nickTraded = "{STRBUF} came\nfrom another\vtrainer. Its name\nstays as it is.",
  nickWhat = "What should\n{STRBUF} be\vcalled?",
  nickDone = "From now on, it's\n{STRBUF}!",
  nickSame = "{STRBUF} keeps\nits name.",
}

-- MINT TEA's lines in his words, in place of the Flower Shop lady's
-- (gleaming_natures' Tea.TEXT keys; the menus' questions stay hers).
Trainer.TEA_LINES = {
  hello = "MINT TEA brings\nout a new nature\vin a POKéMON.\nWorks every time!\f"
    .. "A cup's ¥{PRICE}.\nWant one?",
  poor = "You don't have\nenough money.",
  which = "Which POKéMON\ngets the tea?",
  egg = "An EGG can't\ndrink tea!",
  same = "{NAME} already\nhas that nature!\vNo charge!",
  serve = "Down the hatch!",
  changed = "{NAME} is\n{NATURE} now!",
  bye = "Suit yourself!",
}

Trainer.HYPER_ROWS = { "ONE STAT", "ALL SIX" }
Trainer.STATS = { "hp", "attack", "defense", "specialAttack", "specialDefense", "speed" }
Trainer.STAT_NAMES = {
  hp = "HP", attack = "ATTACK", defense = "DEFENSE",
  specialAttack = "SPCL.ATK", specialDefense = "SPCL.DEF", speed = "SPEED",
}

-- "¥5,000"'s digits.
function Trainer.thousands(n)
  local s = tostring(math.floor(n))
  return (s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end

-- A line with {PRICE}, {ONE}, {ALL} and {NAME} filled in.
function Trainer.line(key, fill)
  local text = Trainer.TEXT[key] or key
  for k, v in pairs(fill or {}) do text = text:gsub("{" .. k .. "}", (tostring(v):gsub("%%", "%%%%"))) end
  return text
end

-- The trainer's rows for the mods installed (`has(id)`).  EFFORT's screen
-- is drawn by gleaming_ui.
function Trainer.rows(has)
  local out = {}
  if has("gleaming_evs") and has("gleaming_ui") then out[#out + 1] = "EFFORT" end
  if has("gleaming_ivs") then out[#out + 1] = "HYPER TRAIN" end
  if has("gleaming_natures") then out[#out + 1] = "MINT TEA" end
  out[#out + 1] = "NICKNAME"
  return out
end

-- The Tutor Master's moves: { { move, town } } of `tutors` (gleaming_
-- moveset's Places.TUTORS: { move, map }) whose town is visited
-- (`visited(spawn)`), once each, in the tutors' order.
function Trainer.spawnOf(map)
  local town = tostring(map or ""):match("^([%u]+)_")
  return town and ("SPAWN_" .. town) or nil
end
function Trainer.tutorMoves(tutors, visited)
  local out, seen = {}, {}
  for _, t in ipairs(tutors or {}) do
    if type(t) == "table" and t.move and not seen[t.move] then
      local spawn = Trainer.spawnOf(t.map)
      if spawn and visited(spawn) then
        seen[t.move] = true
        out[#out + 1] = { move = t.move, town = t.map }
      end
    end
  end
  return out
end

-- A traded Pokemon keeps its name (the Name Rater's rule: OT name and ID
-- both have to match; a mon with neither is yours).
function Trainer.traded(mon, player)
  if type(mon) ~= "table" or type(player) ~= "table" then return false end
  if mon.ot ~= nil and mon.ot ~= player.name then return true end
  if mon.otId ~= nil and mon.otId ~= player.id then return true end
  return false
end

-- HYPER TRAIN on `ivs` (six keys): `stat` a key (one stat) or nil (all
-- six), to `max`.  Answers the new IVs, or nil when nothing would change.
function Trainer.hyper(ivs, stat, max)
  local out, changed = {}, false
  for _, k in ipairs(Trainer.STATS) do
    local v = tonumber(ivs and ivs[k]) or 0
    if (stat == nil or stat == k) and v < max then
      v, changed = max, true
    end
    out[k] = v
  end
  return changed and out or nil
end

return Trainer
