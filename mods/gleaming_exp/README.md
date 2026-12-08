# Gleaming Exp

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

How fast your team grows in the original Pokemon Crystal: Gleaming Crystal's experience options for the original game.

**In progress.** The plan is [docs/dev/options-plan.md](../../docs/dev/options-plan.md) (gleaming_exp, 3 pull requests). EXP RATE and EXP SHARE are in; LEVEL CAP comes next.

## What it changes

- **EXP RATE** 100% (the default), 75%, 50% or 25%: every Pokemon is paid that share of what Crystal would pay it for a defeated Pokemon, rounded down and never less than 1. The share is taken last, after everything Crystal counts: a traded Pokemon's boost, a trainer battle, the Lucky Egg, the Exp. Share's split. The "gained N EXP. Points!" line shows the new number.
- At 100% nothing changes: Crystal's amounts.
- **EXP SHARE** HELD (the default), PARTY or REDUCED:
  - HELD is Crystal's own: only a Pokemon holding the Exp. Share item earns experience without fighting, and the experience is split as Crystal splits it.
  - PARTY pays every Pokemon of your party that is not fainted (and not an Egg). Those that fought get their whole amount, with no split between them; the rest get half, with a single line for all of them: "The rest of your team gained EXP. Points!". The Exp. Share item does nothing: a holder is paid like the rest.
  - REDUCED is PARTY with a quarter for the rest.
  - EXP RATE applies after the half or the quarter.
  - With PARTY or REDUCED the rest earn their stat experience too, whole. With Gleaming EVs installed, they earn the defeated Pokemon's EVs, whole, as the ones that fought.
- The options are read on every payment, so a change counts from the next Pokemon you defeat, with no restart. They are on the mod's own page, under START > MODS.
- With EXP SHARE HELD, stat experience (and Gleaming EVs' EVs) stays as it was.

## For other mods

    local exp = mod.find("gleaming_exp")
    if exp then
      local percent = exp.exports.rate()  -- 100, 75, 50 or 25
      local share = exp.exports.share()   -- "held", "party" or "reduced"
    end

The mod wraps `exp.gain` at the default priority and scales whatever the hooks further in hand back. It also wraps `battle.exp_award`: with HELD it passes the award on untouched; with PARTY or REDUCED it pays the party itself, one Pokemon at a time through the engine's own experience pass, and does not call the hooks further in.

## Installing

From gen1recomp's mod manager, or download `gleaming_exp-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip it into gen1recomp's `mods/` folder. It needs your own Pokemon Crystal ROM, imported by gen1recomp.

## Compatibility

- Pokemon Crystal only, gen1recomp v0.4.7 or newer.
- Works alone, and beside every other mod of this repository. Gleaming Scaling's raised trainers pay what their new level pays, then EXP RATE takes its share.
- Another mod that changes experience through `exp.gain` works too: the rate applies to the amount it gives.
- Another mod that pays the award itself through `battle.exp_award` (another party Exp. Share) works with EXP SHARE HELD; with PARTY or REDUCED this mod's award wins. Use one or the other.
- Gleaming EVs: see EXP SHARE above.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).
