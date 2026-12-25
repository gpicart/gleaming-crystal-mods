# Gleaming EVs

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Modern effort values (EVs) for the original Pokemon Gold, Silver and Crystal: 252 a stat and 510 in all, in place of Crystal's stat experience, with Special Attack and Special Defense trained apart.

> **On its own, this mod makes your team weaker than in Crystal.** Crystal lets every Pokemon max all its stats with stat experience, and every battle trains all of them at once. Here a Pokemon maxes two stats at most (510 EVs in all), and a battle gives only 1 to 3 EVs, so training takes far longer. Crystal's trainers do not change to make up for it. The mod is made to go with a harder game ([Gleaming Difficulty](../gleaming_difficulty/README.md) needs it, so that your team and the bosses follow the same 510 rule); install it alone only if you want the later games' rules and accept the weaker team.

Part of the [Modern Battle Mechanics Pack](../gleaming_pack_modern/README.md).

## What changes, said plainly

- **The ceiling of one stat does not move.** 252 EVs add 63 points to a stat at level 100, exactly what maxed stat experience adds in Crystal.
- **There is a total.** Crystal lets a Pokemon max all its stats; here it maxes two, with 6 left over. A Pokemon trained everywhere is weaker than Crystal's; one trained on purpose is as strong as ever in its two stats, and weaker in the other four.
- **Training is slower.** Crystal's stat experience gives a defeated Pokemon's whole base stats to every stat; here it gives the later games' 1 to 3 EVs in one or two stats. Without vitamins, a Pokemon needs some 250 battles to reach 510.
- **Special Attack and Special Defense are trained apart.** Crystal's one Special DV still feeds both.
- **DVs are not touched**: shininess, gender, Hidden Power and Unown's letter stay Crystal's.

## Gaining EVs

- **A defeated Pokemon gives 1 to 3 EVs** in the stats its species is known for, the later games' own yields (Geodude 1 Defense, Pikachu 2 Speed, Snorlax 2 HP, Tyranitar 3 Attack), not its whole base stats as Crystal's stat experience did.
- **Every Pokemon that took part gets the whole yield**, and so does every Pokemon holding an Exp. Share: nothing is divided or halved. A Pokemon that took part and holds an Exp. Share is paid once.
- **Pokerus doubles it.**
- **252 a stat, 510 in all**: once a Pokemon is there, battles give it nothing more.
- **Stats grow when the battle ends**, not only on a level-up, so a level 100 Pokemon keeps training. Its current HP rise by what its maximum rose.
- Link battles and the Battle Tower give no EVs, as they give no experience in Crystal.

## Vitamins and Zinc

- Each vitamin gives **10 EVs** to its stat, up to **252** in that stat and **510** in all; the last one gives what is left (6 at 246). There is no ceiling of 100 as in the later games: Crystal has no training items, so battles would have to do the rest alone.
- One that would add nothing is refused ("It won't have any effect.") and stays in the pack.
- HP UP, PROTEIN, IRON and CARBOS train what they did. **CALCIUM** trains Special Attack only, and **ZINC**, a new item, trains Special Defense.
- ZINC costs ¥9800 like the others and is sold right after CALCIUM wherever Crystal sells it: Goldenrod Dept. Store 4F and Celadon Dept. Store 5F.
- As in Crystal, the stats are worked out again at once and the Pokemon's current HP does not go up.

## Clearing EVs: FRESH MOCHI

- Every battle gives EVs, wanted or not, and Crystal has no berries that take them away. **FRESH MOCHI** (the later games' Fresh-Start Mochi, in Crystal's twelve letters) puts all six EVs of one Pokemon back to 0.
- ¥5000, sold right after ZINC at Goldenrod Dept. Store 4F and Celadon Dept. Store 5F.
- The stats are worked out again at once; the current HP only drops if it is over the new maximum.
- A Pokemon with no EVs refuses it ("It won't have any effect.") and it stays in the pack. Not on an Egg.

## Mr. Efficient

- **Gleaming Crystal's EV man** stands in Goldenrod's Pokemon Center, against the right wall, a Gentleman in red, above the Hyper Trainer of [Gleaming IVs](../gleaming_ivs/README.md). He is there **only with CASUAL on and Whitney's PLAINBADGE**, as in Gleaming Crystal he is there only with CASUAL. The first time both hold, Kris (or Prof. Elm) calls to say so; with Gleaming IVs, its call about the Hyper Trainer names him.
- For **¥500** at CASUAL's price ([Gleaming Comforts](../gleaming_comforts/README.md)): ¥200 he opens an EV editor on a Pokemon of your party: up and down pick the stat, left and right take or add 4 EVs, SELECT sets it to 0, never past 252 a stat nor 510 in all. The stat each spread gives shows beside it, in green with the gain.
- He asks again before setting them, and the money is taken only then: B in the editor, no change, or NO costs nothing. Not on an Egg.
- With [Gleaming Unlocks](../gleaming_unlocks/README.md) he waits for the STAT SCOPE, as in Gleaming Crystal: before it you cannot read EVs.
- The editor is drawn with [Gleaming UI](../gleaming_ui/README.md): without it he is not there.

## The stats screen

The blue page (ID and OT) shows the total under OT: `EVs 310/510`. Press SELECT on the blue page and the five stats on the right give way to the six EVs under the title `EVs`, one a row: HP, ATK, DEF, SPATK, SPDEF, SPEED. SELECT again brings the stats back (with [Gleaming IVs](../gleaming_ivs/README.md) installed, it goes on to the six IVs first). The view stays while you walk your party with up and down, until you close the screen. Eggs show none. SELECT on the green page still opens the move detail, as before.

## A game already started

The mod converts your Pokemon (party, boxes, the Day-Care) when you load a save, and whatever joins later when you save:

- each stat's EVs are the square root of its stat experience, rounded up, up to 252: the number Crystal's formula already used, so the stats do not move;
- the Special stat experience goes to both Special Attack and Special Defense;
- if the six pass 510 they are cut down in proportion to exactly 510, and the stats are worked out again (a Pokemon trained everywhere gets a little weaker).

Removing the mod later: Crystal reads the EVs as very little stat experience. Nothing breaks, the Pokemon are only untrained.

## Link battles and trades

Crystal's link sends five stat experience words, with one Special. A Pokemon that leaves for a link battle or a trade is sent as Crystal's stat experience worth the same stats, with its stronger special stat for the shared Special: the other side sees it as strong as it is, except that its weaker special stat arrives as strong as the stronger one. A traded Pokemon that arrives is converted like any other, so its two special stats both come in at the stronger one (cut to 510 if needed). Enemy trainers', the Battle Tower's and link opponents' Pokemon keep Crystal's stats.

## For other mods

    local evs = mod.find("gleaming_evs")
    if evs then
      local e = evs.exports
      e.MAX, e.TOTAL                        -- 252, 510
      local spread = e.get(mon)             -- { hp, attack, defense, speed, specialAttack, specialDefense }, a copy
      e.set(mon, spread, { "attack", "speed" })  -- made legal, stats worked out again
      local legal = e.legal(spread, { "specialAttack", "speed" })  -- cut to 252 a stat and 510 in all
      local y = e.yield("GEODUDE")          -- what a species gives: { defense = 1, the rest 0 }
    end

`legal` keeps the stats listed in its second argument before the rest, then HP, Attack, Defense, Speed, Special Attack, Special Defense. `get` converts a Pokemon still on Crystal's stat experience first. A Pokemon's EVs are its `statExp` table with those six keys and no `special`: a table with `special` is Crystal's stat experience and keeps Crystal's formula, so a mod can give an enemy EVs by setting the six keys.

The mod wraps six engine functions (permission `engine_internals`): `Mon.stats` (the formula), `Mon.gainStatExp` and `Battle:awardExperience` (what a defeated Pokemon gives, once per defeated Pokemon), `Protocol.packMon2` (what leaves for a link battle or a trade), and the stats screen's `SummaryMenu.bluePlacements` and `SummaryMenu.update` (the total and SELECT). A mod that pays experience through the `battle.exp_award` hook pays EVs the same way. The six vitamins' uses and FRESH MOCHI's are written over Crystal's in the engine's `item_effects` table when the game is ready. The link wrap makes the engine log one `undeclared network require: src.link.Protocol` line when the mod loads; the mod uses no network.

## In the debug menu

With Gleaming Debug installed (a development tool, never in a Release), the Mods page has an EVs card: **Party EVs** opens each Pokemon's six EVs (set one, max a spread of two stats, clear them) and **Fight a yield** lists, a tab a stat, the species that give it and fights one at level 2, the party keeping what it earned. The party editor's "Stat exp" row becomes "EVs" and opens the same page.

## Gold and Silver

The mod runs on Pokemon Gold and Silver as on Crystal: the same EVs, yields, vitamins, ZINC and FRESH MOCHI (sold after CALCIUM at Goldenrod Dept. Store 4F and Celadon Dept. Store 5F, which sell it in Gold and Silver too) and the same stats screen. Where this page says Crystal, read the game you play. Gleaming Difficulty, Gleaming Party and Gleaming Unlocks run there too and work beside it as on Crystal; Gleaming Debug is for Crystal only.

## Installing

From gen1recomp's mod manager, or download `gleaming_evs-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip it into gen1recomp's `mods/` folder. It needs your own Pokemon Gold, Silver or Crystal ROM, imported by gen1recomp.

## Compatibility

- Pokemon Gold, Silver and Crystal, gen1recomp v0.4.7 or newer.
- Works alone, and beside the other Gleaming mods.
- A mod that writes Crystal's stat experience into your Pokemon: the next save converts it.
- With [Gleaming Unlocks](../gleaming_unlocks/README.md) installed, SELECT on the stats screen waits for its STAT SCOPE.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).

## Plan

For developers, how it was designed: [docs/dev/evs-plan.md](../../docs/dev/evs-plan.md).
