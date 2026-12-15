-- Mr. Efficient: Gleaming Crystal's EV man (cart/runtime/GoldenrodPeople.lua),
-- in Goldenrod's Pokemon Center beside the Hyper Trainer (Gleaming IVs), as
-- in Gleaming Crystal (its PokeCom Center there; Crystal has the plain
-- center).  For ¥500 he opens the EV editor (src/Effort.lua): steps of 4,
-- SELECT to 0, 252 a stat and 510 in all.  The money is taken only when a
-- change is confirmed.  With CASUAL (Gleaming Comforts) the price is
-- CASUAL's, and with Gleaming Unlocks he waits for the STAT SCOPE, as in
-- Gleaming Crystal: before it the EVs cannot be read.
--
-- He is there only with CASUAL on and Whitney's PLAINBADGE, as in Gleaming
-- Crystal he is there only with CASUAL (gpicart, 2026-12-15); the phone call
-- that says so is Gleaming IVs' (it names him too), or src/Call.lua's when
-- Gleaming IVs is not installed.  Painted red (PAL_NPC_PINK) to stand out.
--
-- The talk is `Efficient.talk(env)`, with every engine call in `env` so it
-- runs in tests (tests/efficient_test.lua):
--   env.say(text)            a text box
--   env.yesNo(text)          a question with YES / NO: true on YES
--   env.scope()              false when the STAT SCOPE is still missing
--   env.price(n)             what ¥n costs (CASUAL)
--   env.money(), env.pay(n)  the player's money
--   env.pickMon()            the party menu: the Pokemon, or nil on B
--   env.get(mon)             its six EVs
--   env.edit(mon, evs)       the editor: new EVs, or nil (B, or no change)
--   env.set(mon, evs)        writes them (the stats follow)
--   env.name(mon)            its nickname or species name
local Efficient = {}

Efficient.PRICE = 500
Efficient.MAP = "GOLDENROD_POKECENTER_1F"
-- Against the right wall, above the Hyper Trainer (9, 4), facing left,
-- talked to from (8, 3); the PC (9, 1) is still used from (9, 2).  The
-- same blocks in Gold, Silver and Crystal.
Efficient.NPC = { x = 9, y = 3, movement = 8 } -- SPRITEMOVEDATA_STANDING_LEFT
Efficient.SPRITES = { "SPRITE_GENTLEMAN", "SPRITE_POKEFAN_M" }
-- The Gentleman's own colour is blue: pink (red on him) tells him apart.
Efficient.PALETTE = 12 -- PAL_NPC_PINK

-- Whitney's badge (save.player.badges keys it by name or position).
Efficient.BADGE = { "PLAIN", "PLAINBADGE", 3 }

-- Whether he stands in the center: CASUAL on and the PLAINBADGE.
function Efficient.open(save, casual)
  if not casual then return false end
  local badges = type(save) == "table" and type(save.player) == "table" and save.player.badges
  if type(badges) ~= "table" then return false end
  for _, k in ipairs(Efficient.BADGE) do
    if badges[k] == true then return true end
  end
  return false
end

-- 18 glyphs a line.  {PRICE} is the price, {NAME} the Pokemon's.  The
-- lines are Gleaming Crystal's.
Efficient.TEXT = {
  hello = "I'm MR.EFFICIENT.\fFor ¥{PRICE} I can\nset a POKéMON's\veffort just the\vway you like it.\fShall I?",
  scope = "I'm MR.EFFICIENT.\fYou can't read\nEVs yet, so this\vwould be wasted."
    .. "\fCome back with a\nSTAT SCOPE. The\vGYM LEADER here\vhas one, I hear!",
  poor = "You don't have\nenough money.",
  which = "Which POKéMON?",
  egg = "An EGG hasn't put\nin any effort yet.",
  confirm = "Those EVs cost\n¥{PRICE}. Shall I\vset them?",
  done = "Done! {NAME}\nis all set.",
  none = "Nothing changed,\nso no charge.",
  bye = "Efficiency is\neverything!",
}

local function thousands(n)
  local s = tostring(math.floor(tonumber(n) or 0))
  return (s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end
Efficient.thousands = thousands

function Efficient.line(key, fill)
  local text = Efficient.TEXT[key]
  for k, v in pairs(fill or {}) do text = text:gsub("{" .. k .. "}", (tostring(v):gsub("%%", "%%%%"))) end
  return text
end

-- The talk.  Answers what happened, for tests and drivers: "scope", "no"
-- (NO or B), "poor", "egg", "same" (nothing changed or not confirmed) or
-- "set" with the money taken.
function Efficient.talk(env)
  if env.scope and not env.scope() then env.say(Efficient.TEXT.scope) return "scope" end
  local price = env.price and env.price(Efficient.PRICE) or Efficient.PRICE
  local fill = { PRICE = thousands(price) }
  if not env.yesNo(Efficient.line("hello", fill)) then env.say(Efficient.TEXT.bye) return "no" end
  if env.money() < price then env.say(Efficient.TEXT.poor) return "poor" end
  env.say(Efficient.TEXT.which)
  local mon = env.pickMon()
  if not mon then env.say(Efficient.TEXT.bye) return "no" end
  if mon.isEgg then env.say(Efficient.TEXT.egg) return "egg" end
  local evs = env.edit(mon, env.get(mon))
  if not evs then env.say(Efficient.TEXT.none) return "same" end
  if not env.yesNo(Efficient.line("confirm", fill)) then env.say(Efficient.TEXT.none) return "same" end
  if env.money() < price then env.say(Efficient.TEXT.poor) return "poor" end
  env.set(mon, evs)
  env.pay(price)
  env.say(Efficient.line("done", { NAME = env.name(mon) }))
  return "set"
end

return Efficient
