# Gleaming Exp

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

How fast your team grows in the original Pokemon Crystal: Gleaming Crystal's experience options for the original game.

The plan was [docs/dev/options-plan.md](../../docs/dev/options-plan.md) (gleaming_exp, 3 pull requests, all in).

## What it changes

- **EXP RATE** 100% (the default), 75%, 50% or 25%: every Pokemon is paid that share of what Crystal would pay it for a defeated Pokemon, rounded down and never less than 1. The share is taken last, after everything Crystal counts: a traded Pokemon's boost, a trainer battle, the Lucky Egg, the Exp. Share's split. The "gained N EXP. Points!" line shows the new number.
- At 100% nothing changes: Crystal's amounts.
- **EXP SHARE** HELD (the default), PARTY or REDUCED:
  - HELD is Crystal's own: only a Pokemon holding the Exp. Share item earns experience without fighting, and the experience is split as Crystal splits it.
  - PARTY pays every Pokemon of your party that is not fainted (and not an Egg). Those that fought get their whole amount, with no split between them; the rest get half, with a single line for all of them: "The rest of your team gained EXP. Points!". The Exp. Share item does nothing: a holder is paid like the rest.
  - REDUCED is PARTY with a quarter for the rest.
  - EXP RATE applies after the half or the quarter.
  - With PARTY or REDUCED the rest earn their stat experience too, whole. With Gleaming EVs installed, they earn the defeated Pokemon's EVs, whole, as the ones that fought.
- **LEVEL CAP** OFF (the default) or ON. With ON, a Pokemon at the cap earns no experience: no "gained" line, and the battle says "<MON> is at the level cap!" once. Experience that would carry a Pokemon past the cap stops at the cap's first point. A Rare Candy is refused at the cap with the same line, and kept. It still earns its stat experience (with Gleaming EVs, its EVs).
  - The cap is the level of the strongest Pokemon of the next leader you have to beat, as Crystal writes the team: the Johto leaders in the gyms' order (Falkner 9, Bugsy 16, Whitney 20, Morty 25, Chuck 30, Jasmine 35, Pryce 31, Clair 40), then Lance (50) with the eight badges, then after the Hall of Fame the weakest Kanto leader you have not beaten (Janine 39 first), then Red (81) with the sixteen. Once you beat Red there is no cap.
  - With a game loaded, the row shows the cap now: "ON  LV 20".
  - With Gleaming Scaling the leaders still rise to two levels above your team; the cap stays at Crystal's levels, so it keeps working as a cap. Gleaming Difficulty changes no levels.
  - The Day-Care is not capped.
- The options are read on every payment, so a change counts from the next Pokemon you defeat, with no restart. They are on the mod's own page, under START > MODS.
- With EXP SHARE HELD, stat experience (and Gleaming EVs' EVs) stays as it was.

## For other mods

    local exp = mod.find("gleaming_exp")
    if exp then
      local percent = exp.exports.rate()  -- 100, 75, 50 or 25
      local share = exp.exports.share()   -- "held", "party" or "reduced"
      local cap = exp.exports.cap()       -- a level, or nil (OFF, or no cap left)
    end

The mod wraps `exp.gain` at the default priority and scales whatever the hooks further in hand back. It also wraps `battle.exp_award`: with HELD it passes the award on untouched; with PARTY or REDUCED it pays the party itself, one Pokemon at a time through the engine's own experience pass, and does not call the hooks further in. With LEVEL CAP ON and a Pokemon at the cap, it pays HELD itself too, one Pokemon at a time through the same pass, so the capped one is paid silently.

The Rare Candy is refused by wrapping the engine's `ItemEffects.recordFor` for `RARE_CANDY` (permission `engine_internals`: no hook reaches an item used on a Pokemon). Red's defeat, which Crystal writes nowhere, is kept in the mod's save data.

## In the debug menu

With Gleaming Debug installed (a development tool, never in a Release), the Mods page has an Exp tab: the three options, **Cap now** (the cap and whose team sets it, "20  Whitney"), **Red beaten** (A flips the mod's record) and **Fight for EXP** (a wild Rattata of a level you pick, each Pokemon of the party with what it would be paid now, and Fight; the party keeps what it earns).

## Installing

From gen1recomp's mod manager, or download `gleaming_exp-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip it into gen1recomp's `mods/` folder. It needs your own Pokemon Crystal ROM, imported by gen1recomp.

## Compatibility

- Pokemon Crystal only, gen1recomp v0.4.7 or newer.
- Works alone, and beside every other mod of this repository. Gleaming Scaling's raised trainers pay what their new level pays, then EXP RATE takes its share.
- Another mod that changes experience through `exp.gain` works too: the rate applies to the amount it gives.
- Another mod that pays the award itself through `battle.exp_award` (another party Exp. Share) works with EXP SHARE HELD; with PARTY or REDUCED this mod's award wins. Use one or the other.
- Gleaming EVs: see EXP SHARE above.
- Another level cap mod (a Nuzlocke mod with caps): use one cap or the other, not both.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).
