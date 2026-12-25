# Gleaming IVs

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Modern individual values (IVs) for the original Pokemon Gold, Silver and Crystal: six IVs from 0 to 31 in place of the four DVs from 0 to 15, with HP and Special Defense getting their own.

Gold and Silver keep their Pokemon in the same DVs as Crystal and read them with the same rules, so where this page says "Crystal's" (DVs, formula, Hidden Power, shiny pattern) it means Gold's and Silver's too. Gold and Silver have no Battle Tower, so the lines about it are Crystal's only.

Part of the [Modern Battle Mechanics Pack](../gleaming_pack_modern/README.md).

## What changes, said plainly

- **Strength barely moves.** An IV adds what twice the DV added: a DV of 15 is worth 30 points at level 100, an IV of 31 is worth 31.
- **HP has its own IV.** Crystal builds the HP DV from the low bits of the other four.
- **Special Attack and Special Defense have one each.** Crystal's one Special DV fed both.
- **Your Pokemon are converted** the first time the game is loaded or saved with the mod: each IV is the DV x 2 + 1 (15 becomes 31, 0 becomes 1), HP from Crystal's HP DV and the Special DV to both special stats. No stat goes down; most go up a point. Shininess, gender and Unown's letter stay what they were, and are kept from then on.
- **New Pokemon roll six IVs**: wild Pokemon, gifts and Eggs. Pokemon whose DVs the game gives (trainers, the Battle Tower, scripted battles) keep Crystal's DVs.
- **A shiny can have any IVs**, and any IVs can be shiny. Shininess is its own roll, Crystal's 1 in 8192, kept on the Pokemon. With Gleaming Shiny, its SHINY ODDS still adds its own roll on top.
- **Gender follows the species' ratio and nothing else**, rolled once and kept: a female is no longer a Pokemon with a low Attack, and evolving keeps it.
- **Unown's letter is kept.** A wild Unown's letter is one of the letters you have unlocked, as in Crystal, and it no longer depends on its IVs.
- **Eggs inherit three IVs.** A Day-Care Egg takes three different IVs from its parents, each from either parent at random, and rolls the other three. A Ditto passes its IVs like any parent. Crystal's rule (Defense and part of Special from the parent of the other gender) is gone.
- **A shiny parent gives a shiny Egg 1 time in 64**, either parent. In Crystal this was a side effect of the shiny's DVs; here it is a rule of its own. Any other Egg is shiny 1 time in 8192.
- **No more "too alike" pairs.** In Crystal two Pokemon with the same Defense DV and nearly the same Special DV never gave an Egg, though the Day-Care Man said they got along. They breed now.
- **Hidden Power** takes its type from the six IVs with the modern rule and always has 60 power. The type is the lowest bit of each IV (HP 1, Attack 2, Defense 4, Speed 8, Sp. Atk 16, Sp. Def 32) times 15 / 63, among Crystal's sixteen types in Crystal's order: six 31s give Dark, Attack and Defense 30 give Ice. It counts in battle, in the trainers' AI and wherever a mod shows the type (Gleaming Party's Stats page, Gleaming Comforts' EFFECTIVENESS). A Pokemon that transforms takes its target's Hidden Power, as in Crystal.
- **Enemy trainers, the Battle Tower and link opponents are not touched**: their DVs are read with Crystal's formula and Crystal's Hidden Power, as before.

## The stats screen

On Crystal's blue page (ID and OT), press SELECT and the five stats on the right give way to the six IVs under the title `IVs`, one a row: HP, ATK, DEF, SPATK, SPDEF, SPEED; under OT, `H.POWER` and Hidden Power's type by the modern rule (six 31s give DARK). SELECT again brings the stats back. With [Gleaming EVs](../gleaming_evs/README.md) installed, SELECT goes round three views: the stats, the six EVs, the six IVs. The view stays while you walk your party with up and down, until you close the screen. Eggs show none. SELECT on the green page still opens the move detail.

With [Gleaming Party](../gleaming_party/README.md)'s summary, the Stats page's DV column becomes IV: the six IVs from 0 to 31, a 31 in gold, and its Hidden Power pill shows the modern type.

## Bottle Caps and the Hyper Trainer

- **Two new items**, in the ITEM pocket: **BOTTLE CAP** (one IV to 31) and **GOLD CAP** (all six to 31). They are not used from the bag and a mart pays nothing for them; the Hyper Trainer sells them.
- **The Hyper Trainer** stands in Goldenrod's Pokemon Center, against the right wall, as Gleaming Crystal's Mr. Hyper's brother does, a Cool Trainer in green (with [Gleaming EVs](../gleaming_evs/README.md), Mr. Efficient stands above him). He is there **only with CASUAL on** ([Gleaming Comforts](../gleaming_comforts/README.md)) **and Whitney's PLAINBADGE**, as Gleaming Crystal's brother is there only with CASUAL. The first time both hold, Kris calls to say so (Prof. Elm without Gleaming Rivals or Kris's number), once in a save. Talk to him with a cap: with both kinds he asks which one, then the Pokemon, and with a BOTTLE CAP the stat, each shown with its IV. He sets it to 31 and keeps the cap; a GOLD CAP does all six. Any level: there is no level rule. A stat already at 31 costs nothing, and B at any question keeps the cap. Without a cap he only says what he does.
- **He sells the caps too**, as in Gleaming Crystal: BUY / TRAIN / QUIT. BUY opens his mart: BOTTLE CAP ¥100 (Gleaming Crystal's price), GOLD CAP ¥600. Without CASUAL he is not there and a cap waits in the bag until you turn it on; [Gleaming House](../gleaming_house/README.md)'s own trainer does HYPER TRAIN for free, with no cap, after the Hall of Fame.
- **The Hyper Trainer is in the same place in Gold, Silver and Crystal**: Goldenrod's Pokemon Center has the same blocks in the three games.
- **Goldenrod Game Corner sells BOTTLE CAPs for coins** when Gleaming Frontier is not installed, which is always the case in Gold and Silver: the TM prize counter has a fifth row, BOTTLE CAP for 2500 coins, before CANCEL. It works like the TMs: YES with enough coins gives one cap and takes the coins. With Gleaming Frontier installed (Crystal) the counter keeps its own three TMs.
- **Where else GOLD CAPs come from** (Crystal only): each weekly cup won with [Gleaming Frontier](../gleaming_frontier/README.md), and Cap and Laser's ending with [Gleaming Rivals](../gleaming_rivals/README.md).

## Trading

- **With a game without the mod**, your Pokemon travels as Crystal's DVs worth about the same stats (each DV is half the IV, the Special DV half the two special IVs together), so the other game reads it as a normal Pokemon. A shiny leaves with one of Crystal's shiny DV patterns and arrives shiny; a Pokemon that is not shiny never arrives shiny. Its gender and Unown's letter come along too where Crystal's DVs can show them: a shiny Unown can only be a few letters, and a shiny female of a mostly male species does not exist in Crystal, so those keep the shiny and lose the rest.
- **Its IVs travel beside the DVs.** If it comes back to a game with the mod with the DVs it left with, it gets its six IVs, its shiny, gender and letter back. If its DVs changed on the way, it is converted from the DVs it brings (each IV is the DV x 2 + 1), and a Pokemon can only come back shiny if its DVs are Crystal's shiny pattern.
- **A Pokemon from a game without the mod**, or from an NPC's trade, is converted when it arrives, like your own were: each IV is the DV x 2 + 1, and its shiny and gender are the ones Crystal's DVs give it, kept from then on.
- **Link battles** read every Pokemon's DVs with Crystal's formula and Crystal's Hidden Power on both sides, yours included, so both games work out the same stats whether the other has the mod or not. Your Pokemon at home is not changed.

## Removing the mod

The IVs are kept inside the Pokemon's DVs: Crystal's four DVs hold the top part of the Attack, Defense, Speed and Special Attack IVs, and the rest sits beside them where Crystal does not look. Without the mod a Pokemon reads those four as its DVs, so it loses at most a point or two in a stat, and HP and Special Defense go back to Crystal's rule. Its gender, Unown's letter and Hidden Power go back to what those DVs say, and a shiny whose DVs are not Crystal's shiny pattern shows as shiny only where the game reads the Pokemon's own shiny flag.

## For other mods

`mod.find("gleaming_ivs").exports`:

| Call | What it does |
| --- | --- |
| `MAX` | 31. |
| `ORDER` | The six stats: `hp`, `attack`, `defense`, `speed`, `specialAttack`, `specialDefense`. |
| `get(mon)` | The six IVs of a Pokemon, as a new table (converted first if it was on DVs). |
| `set(mon, ivs)` | Writes six IVs, each cut to 0-31 (a missing one is 0), and works the stats out again. |
| `perfect()` | Six IVs of 31. |
| `isIvs(dvs)` | Whether a `dvs` table is on IVs. |
| `isShiny(mon)`, `setShiny(mon, yes)` | The shiny mark, apart from the IVs. |
| `hiddenPower(mon)` | Hidden Power's type and power, as the battle works them out (`"DARK", 60` for six 31s; Crystal's rule for a Pokemon on DVs). |
| `hyperTrain(mon, stat)` | Sets one IV (`stat`, one of `ORDER`) or all six (`stat` nil) to 31 and works the stats out again; asks for no cap and takes none. Answers the new IVs, or nil when nothing changed (already 31, an Egg). |
| `BOTTLE_CAP`, `GOLD_CAP` | The two items' ids. |
| `gender(mon)`, `setGender(mon, gender)` | The kept gender (`"male"`, `"female"`, `"unknown"`), within what the species allows; `setGender` answers what it wrote. |

Each call converts a Pokemon still on Crystal's DVs first, and takes the game's data as a last argument when called before the game is ready. A shiny female with six 31s: `set(mon, perfect())`, `setShiny(mon, true)`, `setGender(mon, "female")`.

## With the other Gleaming mods

- **Gleaming Shiny**: SHINY ODDS makes a Pokemon shiny with this mod's mark, so it keeps its IVs, its gender and its Unown letter, and any Unown can be shiny.
- **Gleaming DexNav**: the chain raises IVs to 31 (any of the six) in place of DVs to 15, its shiny tries keep the Pokemon's IVs, and Unown takes part too.
- **Gleaming Daily**: the ALPHA has six IVs of 31, and can be shiny or female like any wild Pokemon.
- **Gleaming EVs**: both count, each with its own part of the formula; SELECT on the stats screen goes stats, EVs, IVs.
- **Gleaming Party**: the Stats page's DV column shows the IVs and Hidden Power's modern type.

## In the debug menu

With Gleaming Debug installed (a development tool, never in a Release), the Mods page has an IVs card: **Party IVs** lists each Pokemon with its six IVs and opens its page: the six IVs (0 to 31), Hidden Power's type, Shiny, Gender, All 31 and All 0. In the party editor, "DVs" becomes "IVs" and opens the same page, "Shiny" turns this mod's mark on and off (the IVs stay) and a "Gender" row follows it.

## Installing

From gen1recomp's mod manager, or download `gleaming_ivs-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip it into gen1recomp's `mods/` folder. It needs your own Pokemon Gold, Silver or Crystal ROM, imported by gen1recomp.

## Compatibility

- Pokemon Gold, Silver and Crystal, gen1recomp v0.4.7 or newer.
- Works alone, and beside the other Gleaming mods.
- A mod that gives a Pokemon new DVs of Crystal's: the next save converts it (each IV is the DV x 2 + 1). A mod that changes one of Crystal's four DVs in a Pokemon already on IVs changes the top part of that IV; use the exports above instead.
- With [Gleaming Unlocks](../gleaming_unlocks/README.md) installed, SELECT on the stats screen waits for its STAT SCOPE, and Hidden Power's type reads ??? until its TYPE PRISM.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).

## Plan

For developers, how it was designed: [docs/dev/ivs-plan.md](../../docs/dev/ivs-plan.md), [docs/dev/gold-silver-plan.md](../../docs/dev/gold-silver-plan.md).
