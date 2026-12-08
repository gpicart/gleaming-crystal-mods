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
--     since Crystal prints what the hook hands back.
-- EXP SHARE (PARTY, REDUCED) and LEVEL CAP come in the next pull requests.
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Rate = require(src .. "Rate")

  mod.options:define({
    { key = "expRate", type = "choice", label = "EXP RATE", default = Rate.DEFAULT,
      choices = Rate.choices() },
  })

  local function rate() return Rate.normalize(mod.options:get("expRate")) end

  mod.hooks:wrap("exp.gain", function(nextFn, ctx)
    return Rate.apply(nextFn(ctx), rate())
  end)

  local exports = mod.exports or {}
  mod.exports = exports
  exports.Rate = Rate
  -- EXP RATE as it counts now, a percent (100, 75, 50 or 25).
  exports.rate = rate
end
