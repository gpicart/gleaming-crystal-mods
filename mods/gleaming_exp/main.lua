-- Gleaming Exp: how fast the team grows in Pokemon Crystal
-- (docs/dev/options-plan.md).
--
-- This file only puts the pieces in place:
--   * the options (the mod's own page under START > MODS, as every mod of
--     this repository has it): EXP RATE 100% / 75% / 50% / 25%, read on
--     every payment, so a change counts from the next Pokemon defeated;
--   * the `exp.gain` hook: the amount Crystal pays each Pokemon goes
--     through src/Rate.lua after Crystal (and any mod further in) worked it
--     out.  The line "<MON> gained N EXP. Points!" prints the new amount,
--     since Crystal prints what the hook hands back.  With EXP SHARE PARTY
--     or REDUCED the Pokemon that did not fight get their half or quarter
--     here first (src/Share.lua), then EXP RATE takes its share;
--   * EXP SHARE HELD / PARTY / REDUCED, read on every defeated Pokemon:
--     the `battle.exp_award` hook.  HELD leaves Crystal's award alone; PARTY
--     and REDUCED pay every live Pokemon of the party (src/Share.lua).
-- LEVEL CAP comes in the next pull request.
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Rate = require(src .. "Rate")
  local Share = require(src .. "Share")

  mod.options:define({
    { key = "expRate", type = "choice", label = "EXP RATE", default = Rate.DEFAULT,
      choices = Rate.choices() },
    { key = "expShare", type = "choice", label = "EXP SHARE", default = Share.DEFAULT,
      choices = Share.choices() },
  })
  for label, line in pairs(Share.TEXT) do mod.content.rom_text:register(label, line) end

  local function rate() return Rate.normalize(mod.options:get("expRate")) end
  local function share() return Share.normalize(mod.options:get("expShare")) end

  -- The Pokemon being paid as "the rest" right now, and their fraction.
  local bench = setmetatable({}, { __mode = "k" })

  mod.hooks:wrap("exp.gain", function(nextFn, ctx)
    local amount = nextFn(ctx)
    local fraction = ctx and ctx.mon and bench[ctx.mon]
    if fraction then amount = Share.cut(amount, fraction) end
    return Rate.apply(amount, rate())
  end)

  mod.hooks:wrap("battle.exp_award", function(nextFn, ctx)
    local mode = share()
    if mode == "held" or type(ctx) ~= "table" or not ctx.battle
        or not ctx.battle.giveExperiencePass then
      return nextFn(ctx)
    end
    return Share.award(ctx, mode, bench)
  end)

  local exports = mod.exports or {}
  mod.exports = exports
  exports.Rate = Rate
  -- EXP RATE as it counts now, a percent (100, 75, 50 or 25).
  exports.rate = rate
  exports.Share = Share
  -- EXP SHARE as it counts now: "held", "party" or "reduced".
  exports.share = share
end
