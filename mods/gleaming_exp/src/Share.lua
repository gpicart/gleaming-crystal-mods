-- EXP SHARE for Pokemon Crystal (docs/dev/options-plan.md, gleaming_exp
-- PR 2).
--
--   HELD     Crystal's own: the Exp. Share item, nothing else changes.
--   PARTY    every live Pokemon of the party is paid.  Those that fought get
--            their whole amount, with no split between them; the rest get
--            half, with one line for all of them ("The rest of your team
--            gained EXP. Points!").  The Exp. Share item does nothing.
--   REDUCED  PARTY, with a quarter for the rest.
--
-- The award is the `battle.exp_award` hook.  With PARTY or REDUCED the mod
-- pays it itself, one Pokemon at a time, through the engine's own
-- experience pass (Battle:giveExperiencePass): it pays the stat experience,
-- the experience, the levels, the moves and their prompts, exactly as
-- Crystal's two passes do.  Each pass is called with one participant (no
-- split) and with Crystal's Exp. Share tax off (the item does nothing), so
-- the amount is Crystal's for a lone fighter.  The rest's half or quarter
-- is taken in `exp.gain` (Share.cut), before EXP RATE.
local Share = {}

Share.VALUES = { "held", "party", "reduced" }
Share.LABELS = { held = "HELD", party = "PARTY", reduced = "REDUCED" }
Share.DEFAULT = "held"
-- What the rest (the Pokemon that did not fight) get of a lone fighter's
-- amount.
Share.REST = { party = 1 / 2, reduced = 1 / 4 }
Share.MAX_LEVEL = 100

Share.REST_LABEL = "GleamingExpRestText"
Share.TEXT = {
  [Share.REST_LABEL] = "The rest of your\nteam gained\vEXP. Points!{PROMPT}",
}

local valid = {}
for _, v in ipairs(Share.VALUES) do valid[v] = true end

function Share.normalize(value)
  if type(value) == "string" then value = value:lower() end
  if valid[value] then return value end
  return Share.DEFAULT
end

function Share.choices()
  local out = {}
  for i, v in ipairs(Share.VALUES) do out[i] = { Share.LABELS[v], v } end
  return out
end

-- The rest's amount: `fraction` of what a lone fighter is paid, floored,
-- never below 1 when something was earned.
function Share.cut(amount, fraction)
  amount = tonumber(amount)
  if not amount or amount <= 0 or not fraction or fraction >= 1 then return amount end
  return math.max(1, math.floor(amount * fraction))
end

local function alive(mon)
  return mon ~= nil and (mon.hp or 0) > 0 and not mon.isEgg
end

-- Who is paid, in the order they are paid: the fighters (party order, as
-- Crystal's first pass), then the rest (party order).  `recipients` are
-- the party indices that fought.  Returns fighters, rest: lists of indices.
function Share.plan(party, recipients)
  local fought, fighters, rest = {}, {}, {}
  for _, index in ipairs(recipients or {}) do fought[index] = true end
  for index, mon in ipairs(party or {}) do
    if alive(mon) then
      if fought[index] then fighters[#fighters + 1] = index else rest[#rest + 1] = index end
    end
  end
  return fighters, rest
end

-- The award with PARTY or REDUCED.  `ctx` is battle.exp_award's,
-- `bench` the table exp.gain reads the rest's fraction from (keyed by the
-- Pokemon being paid).
function Share.award(ctx, mode, bench)
  local battle = ctx.battle
  local loser = ctx.loser or battle.enemy
  local party = battle.party or {}
  local def = battle:speciesDef(loser)
  local fighters, rest = Share.plan(party, ctx.recipients)
  local function pay(index, silent)
    battle:giveExperiencePass(loser, def, { index }, 1, false, silent)
  end
  for _, index in ipairs(fighters) do pay(index, false) end
  local fraction = Share.REST[mode]
  local said = false
  for _, index in ipairs(rest) do
    local mon = party[index]
    if not said and (mon.level or 1) < Share.MAX_LEVEL then
      said = true
      battle:emit({ kind = "message", text = battle:romText(Share.REST_LABEL) })
    end
    bench[mon] = fraction
    local ok, err = pcall(pay, index, true)
    bench[mon] = nil
    if not ok then error(err, 0) end
  end
end

return Share
