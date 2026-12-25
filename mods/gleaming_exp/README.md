# Gleaming Exp

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

How fast your team grows in the original Pokemon Gold, Silver and Crystal: Gleaming Crystal's experience options and its Exp. Candies for the original game.

Part of the [Quality of Life Pack](../gleaming_pack_comforts/README.md).

## What it changes

- **EXP RATE** 100% (the default), 75%, 50% or 25%: every Pokemon is paid that share of what Crystal would pay it for a defeated Pokemon, rounded down and never less than 1. The share is taken last, after everything Crystal counts: a traded Pokemon's boost, a trainer battle, the Lucky Egg, the Exp. Share's split. The "gained N EXP. Points!" line shows the new number.
- At 100% nothing changes: Crystal's amounts.
- **EXP SHARE** HELD (the default), PARTY or REDUCED:
  - HELD is Crystal's own: only a Pokemon holding the Exp. Share item earns experience without fighting, and the experience is split as Crystal splits it.
  - PARTY pays every Pokemon of your party that is not fainted (and not an Egg). Those that fought get their whole amount, with no split between them; the rest get half, with a single line for all of them: "The rest of your team gained EXP. Points!". The Exp. Share item does nothing: a holder is paid like the rest.
  - REDUCED is PARTY with a quarter for the rest.
  - EXP RATE applies after the half or the quarter.
  - With PARTY or REDUCED the rest earn their stat experience too, whole. With Gleaming EVs installed, they earn the defeated Pokemon's EVs, whole, as the ones that fought.
- **LEVEL CAP** OFF (the default) or ON. With ON, a Pokemon at the cap earns no experience: no "gained" line, and the battle says "<MON> is at the level cap!" once. Experience that would carry a Pokemon past the cap stops at the cap's first point. A Rare Candy is refused at the cap with the same line, and kept. It still earns its stat experience (with Gleaming EVs, its EVs). With Gleaming Runs, a HARDCORE save holds LEVEL CAP ON while its Nuzlocke runs: the row shows ON locked, "Hardcore holds it on.", and your own choice comes back for any other save.
  - The cap is the level of the strongest Pokemon of the next leader you have to beat, as Crystal writes the team: the Johto leaders in the gyms' order (Falkner 9, Bugsy 16, Whitney 20, Morty 25, Chuck 30, Jasmine 35, Pryce 31, Clair 40), then Lance (50) with the eight badges, then after the Hall of Fame the weakest Kanto leader you have not beaten (Janine 39 first), then Red (81) with the sixteen. Once you beat Red there is no cap.
  - With a game loaded, the row shows the cap now: "ON  LV 20".
  - With Gleaming Scaling the leaders still rise to two levels above your team; the cap stays at Crystal's levels, so it keeps working as a cap. Gleaming Difficulty changes no levels.
  - The Day-Care is not capped.
- The options are read on every payment, so a change counts from the next Pokemon you defeat, with no restart. They are on the mod's own page, under START > MODS.
- With EXP SHARE HELD, stat experience (and Gleaming EVs' EVs) stays as it was.
- **Exp. Candies**, as in Gleaming Crystal: five sizes, XS (100 Exp. Points), S (800), M (3,000), L (10,000) and XL (30,000), kept in the **CANDY JAR**, a key item, up to 99 of each. They are not in the bag. Use the jar from the bag's KEY ITEMS: pick a Pokemon, then the candy ("Which candy for CYNDAQUIL? (Lv12)", with how many of each you have), then how many (up and down one, left and right ten; the text box shows the level it reaches), then YES. The Pokemon grows as with a Rare Candy, one or many levels at once: the moves of every level it passed are offered, then it evolves if its level says so. With Gleaming Moveset, the line's moves are offered too.
  - The jar offers no more candies than the Pokemon can use before Lv 100. With LEVEL CAP ON, before the cap: the last candy stops at the cap's first point, and a Pokemon at the cap is refused with "<MON> is at the level cap!". An Egg or a Pokemon at Lv 100: "It won't have any effect.". Candies not used stay in the jar.
  - With Gleaming UI installed and its FRAME on GLEAMING (the default), the jar has Gleaming's own screen instead of Crystal's boxes: a "Candy Jar" bar with the Pokemon's name, level and icon, one card per size (its icon, an ice-blue crystal drawn for the mod; "+800 Exp."; how many), and a footer with the level, the experience bar, the points to the next level and what the candy does ("×5 Candy S: reaches Lv19"). Up and down pick the size, A asks how many (the count in a pill on the card, the same keys), A again asks YES/NO, B steps back. With FRAME CRYSTAL, or without Gleaming UI, the jar keeps Crystal's boxes.
  - **The candy man**, a Super Nerd dressed in ice blue (his own sprite, made from Crystal's) in Goldenrod's Underground, every day, behind the first counter from the north, where Crystal's sellers stand: talk to him across the counter. The first talk gives the CANDY JAR with one EXP.CANDY S. After that he sells the five sizes at one yen an Exp. Point (XS ¥100, S ¥800, M ¥3,000, L ¥10,000, XL ¥30,000) through Crystal's own mart, the candies going straight into the jar; the quantity stops at what the jar holds (99) and what your money pays, and a size at 99 says "Your JAR can't hold any more of those!". With Gleaming Menus' cards the counter is called "Candies" and each size shows its own drawing.
  - **More candies from the other mods**, when they are installed: Cap and Laser's visits to your house (Gleaming House with Gleaming Rivals) bring three EXP.CANDY S where they would bring a Rare Candy (under 6 badges), then two EXP.CANDY M; Gleaming Daily's missions add two candy prizes once the CANDY JAR is in your bag (an S under 4 badges, an M under 8, then an M or an L); Gleaming Records pays COMPLETION's prize when its Badges row reaches 8 of 16, three EXP.CANDY L, once a save (a save already past 8 badges gets it at its next quiet moment). A gift that finds no jar in the bag brings the jar too.

## For other mods

    local exp = mod.find("gleaming_exp")
    if exp then
      local percent = exp.exports.rate()  -- 100, 75, 50 or 25
      local share = exp.exports.share()   -- "held", "party" or "reduced"
      local cap = exp.exports.cap()       -- a level, or nil (OFF, or no cap left)
      -- Hold LEVEL CAP on while fn() answers a note for the locked row
      -- (Gleaming Runs' HARDCORE); holdCap(nil) lets it go.
      exp.exports.holdCap(function() return "Hardcore holds it on." end)
      local note = exp.exports.capHeld()  -- the holder's note, or nil
      -- The Exp. Candies: give some (the jar comes first when the bag has
      -- none); `lines` are the text box's lines ("KRIS received CANDY JAR.").
      local put, lines = exp.exports.giveCandy("EXP_CANDY_S", 3)
      local n = exp.exports.count("EXP_CANDY_S")
      local has = exp.exports.hasJar(save)
      local sizes = exp.exports.candies()  -- { id, short, name, points, price } x5
    end

The candies are counts in the mod's save data, not items: give them through `giveCandy`, never `Bag.add`. A size never goes past 99; `giveCandy` answers how many went in.

The mod wraps `exp.gain` at the default priority and scales whatever the hooks further in hand back. It also wraps `battle.exp_award`: with HELD it passes the award on untouched; with PARTY or REDUCED it pays the party itself, one Pokemon at a time through the engine's own experience pass, and does not call the hooks further in. With LEVEL CAP ON and a Pokemon at the cap, it pays HELD itself too, one Pokemon at a time through the same pass, so the capped one is paid silently.

The Rare Candy is refused by wrapping the engine's `ItemEffects.recordFor` for `RARE_CANDY` (permission `engine_internals`: no hook reaches an item used on a Pokemon). Red's defeat, which Crystal writes nowhere, is kept in the mod's save data.

The CANDY JAR is used through the `item.use` hook: the jar opens its own boxes and the engine's dispatch never sees it. The candies' points go in through the engine's `Mon.gainExperience` (the level, the stats, and Gleaming Moveset's line moves, which wrap it); the moves and the evolution after are the Rare Candy's own (`Game2:afterRareCandy`).

## In the debug menu

With Gleaming Debug installed (a development tool, never in a Release), the Mods page has an Exp card: the three options, **Cap now** (the cap and whose team sets it, "20  Whitney"), **Red beaten** (A flips the mod's record) **Fight for EXP** (a wild Rattata of a level you pick, each Pokemon of the party with what it would be paid now, and Fight; the party keeps what it earns), **Candy Jar** (the counts; A gives the jar and 5 of each) and **Empty the jar**.

## Gold and Silver

The mod runs on Pokemon Gold and Silver as on Crystal: EXP RATE, EXP SHARE, LEVEL CAP (the next leader's strongest Pokemon, read from the game's own trainer data) and the Candy Jar, with the candy man in Goldenrod's Underground. Where this page says Crystal, read the game you play. Gleaming Records and Gleaming Daily are for Crystal only, so the candies they give are not there; the candy man sells all five sizes.

## Installing

From gen1recomp's mod manager, or download `gleaming_exp-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip it into gen1recomp's `mods/` folder. It needs your own Pokemon Gold, Silver or Crystal ROM, imported by gen1recomp.

## Compatibility

- Pokemon Gold, Silver and Crystal, gen1recomp v0.4.7 or newer.
- Works alone, and beside every other mod of this repository. Gleaming Scaling's raised trainers pay what their new level pays, then EXP RATE takes its share.
- Another mod that changes experience through `exp.gain` works too: the rate applies to the amount it gives.
- Another mod that pays the award itself through `battle.exp_award` (another party Exp. Share) works with EXP SHARE HELD; with PARTY or REDUCED this mod's award wins. Use one or the other.
- Gleaming EVs: see EXP SHARE above.
- Another level cap mod (a Nuzlocke mod with caps): use one cap or the other, not both.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).

Not covered by it: the five Exp. Candy icons (`src/JarScreen.lua`) are traced from the official ones, which are the property of Nintendo, Creatures Inc. and GAME FREAK inc.

## Plan

For developers, how it was designed: [docs/dev/options-plan.md](../../docs/dev/options-plan.md), [docs/dev/candy-plan.md](../../docs/dev/candy-plan.md).
