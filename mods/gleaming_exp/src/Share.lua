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
-- Pokemon being paid).  `capped(mon)` (LEVEL CAP, optional) answers
-- whether a Pokemon is at the cap: it is paid silently (its stat
-- experience, no experience and no "gained" line), and the rest's line is
-- said only when one of the rest can still grow.
function Share.award(ctx, mode, bench, capped)
  local battle = ctx.battle
  local loser = ctx.loser or battle.enemy
  local party = battle.party or {}
  local def = battle:speciesDef(loser)
  local fighters, rest = Share.plan(party, ctx.recipients)
  local function pay(index, silent)
    battle:giveExperiencePass(loser, def, { index }, 1, false, silent)
  end
  for _, index in ipairs(fighters) do pay(index, capped ~= nil and capped(party[index])) end
  local fraction = Share.REST[mode]
  local said = false
  for _, index in ipairs(rest) do
    local mon = party[index]
    if not said and (mon.level or 1) < Share.MAX_LEVEL and not (capped and capped(mon)) then
      said = true
      battle:emit({ kind = "message", text = battle:romText(Share.REST_LABEL) })
    end
    bench[mon] = fraction
    local ok, err = pcall(pay, index, true)
    bench[mon] = nil
    if not ok then error(err, 0) end
  end
end

-- Crystal's own award (EXP SHARE HELD) paid one Pokemon at a time, so a
-- Pokemon at the level cap is paid silently: the same two passes as
-- Battle:awardExperience (the fighters split the pool, then every holder
-- splits it again, the pool halved when anyone holds the item), each
-- Pokemon with its pass's own divisor, as the engine's pass pays each
-- index anyway.
function Share.held(ctx, capped)
  local battle = ctx.battle
  local loser = ctx.loser or battle.enemy
  local party = battle.party or {}
  local def = battle:speciesDef(loser)
  local fighters, holders = ctx.recipients or {}, ctx.holders or {}
  local halved = ctx.halved and true or false
  for _, index in ipairs(fighters) do
    battle:giveExperiencePass(loser, def, { index }, #fighters, halved, capped(party[index]))
  end
  if halved then
    for _, index in ipairs(holders) do
      battle:giveExperiencePass(loser, def, { index }, #holders, true, capped(party[index]))
    end
  end
end

-- The live Pokemon an award pays: with HELD the fighters and the holders,
-- with PARTY or REDUCED every live Pokemon.  A list of Pokemon.
function Share.paid(ctx, mode)
  local party = ctx.battle and ctx.battle.party or {}
  local out, seen = {}, {}
  local function add(mon)
    if alive(mon) and not seen[mon] then seen[mon] = true out[#out + 1] = mon end
  end
  if mode == "held" then
    for _, index in ipairs(ctx.recipients or {}) do add(party[index]) end
    if ctx.halved then
      for _, index in ipairs(ctx.holders or {}) do add(party[index]) end
    end
  else
    for _, mon in ipairs(party) do add(mon) end
  end
  return out
end

return Share
