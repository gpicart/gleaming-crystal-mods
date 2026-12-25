# Gleaming Card

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Gleaming Crystal's trainer card for the original Pokemon Gold, Silver and Crystal. It needs [Gleaming UI](../gleaming_ui/README.md), whose pieces it draws with. [Gleaming Records](../gleaming_records/README.md) is optional: with it the card gets more to show.

Part of the [Modern UI Pack](../gleaming_pack_look/README.md).

## What it changes

- **TRAINER CARD** GLEAMING (the default) or CRYSTAL, on the mod's own page under START > MODS. It is read each time the card opens.
- With GLEAMING, START's trainer card is a licence:
  - your picture, your name in the game's font, the ID, Money (`¥48,350`), the Pokémon caught and the play time, its colon blinking as in Crystal; with Gleaming Frontier installed, a **Battle Points** line under Money; with Gleaming Runs and RANDOMIZER on, a **Seed** line last (`04242`);
  - four rank stars on its band: the Hall of Fame entered, the sixteen badges, the Pokédex (every Pokémon but Mew and Celebi, which Crystal only gives through events) and COMPLETION at 100% (only with Gleaming Records). A star not earned is pale;
  - the band takes the rank's colour: blue with no star, then bronze, silver and gold, and a rainbow with all four;
  - under it, a row of buttons, each with its number: **Badges** (the badges won, out of Johto's eight, or sixteen once you have a Kanto badge). with Gleaming Records also **Records** (the marks met, "5/15") and **Stats** (COMPLETION's share, "62%"). Without Gleaming Records only Badges is drawn, in its place.
- Left and right pick a button, A opens it, B closes the card.
- **Badges** opens the Badges card: a row for Johto and, once you have a Kanto badge, a row for Kanto, with how many of each you have (gold when all eight). The arrows move a cursor over the badges, and the footer shows who gives the one under it: the leader's face and name, the gym, the badge and the gym's type (Blue's has none). A badge not won yet is an empty ring, and its footer says "???" and the town. B goes back to the licence.
  - Johto's badges are Crystal's own drawings, each in its own colours (Crystal draws all eight in pink and grey); the faces are Crystal's own small faces.
  - Kanto's badges are drawn for this mod, as Crystal has no art for them: a rock, a drop, a sun, a flower, a heart, a gold ring, a flame and a leaf. The faces are the heads of the leaders' battle pictures, in their colours.
- **Records** (with Gleaming Records) lists its marks, Champion, 16 Badges, Red, the Pokédex and the rest, and the marks other mods add, in two columns of nine: a green check on the ones met, a grey dot on the others. More than eighteen go on pages, up and down turn them.
- **Stats** (with Gleaming Records) shows its counters on the left, each with its next prize's tier when it has one ("87/100"), and COMPLETION's parts on the right, each with its count and a bar, gold with a star once full. More than eight rows on a side scroll with up and down.
- With CRYSTAL, Crystal's own card is back (and Gleaming Records' RECORDS pages on it).
- If the card ever fails to draw, Crystal's card takes its place until the game is closed, and the log says why.

## In the debug menu

With Gleaming Debug installed (a development tool, never in a Release), the Mods page has a **Card** card: the option, then four rows. **Rank** shows the licence with 0 to 4 stars (A goes round, back to the save's own; the save is not touched). **All badges** puts the sixteen badges into the save. **Sample cards** fills Records and Stats with sample rows (twenty marks, ten counters, nine parts, so both scroll), with or without Gleaming Records. **Open card** opens the card as START does.

## Gold and Silver

The mod runs on Pokemon Gold and Silver as on Crystal: the licence with Gold and Silver's own player picture and the sixteen badges. TRAINER CARD's second choice reads ORIGINAL there. Where this page says Crystal, read the game you play. Gleaming Records and Gleaming Frontier are for Crystal only, so on Gold and Silver the card has no Records page, COMPLETION star or BP.

## Installing

From gen1recomp's mod manager, or download `gleaming_card-<version>.zip` and `gleaming_ui-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip them into gen1recomp's `mods/` folder. It needs your own Pokemon Gold, Silver or Crystal ROM, imported by gen1recomp.

## Compatibility

- Pokemon Gold, Silver and Crystal, gen1recomp v0.4.7 or newer.
- The card is the screen START opens (`Gen2TrainerCard`), registered again by this mod: the engine's `TrainerCard` with its own input and drawing, so the save, your picture and its colours are the engine's. With CRYSTAL the engine's screen opens untouched, with whatever other mods add to it.
- Another mod that registers its own `Gen2TrainerCard` and this one cannot both have the card: the one loaded last wins.
- With Gleaming Records it reads that mod's exports `marks()`, `rows()`, `tier(key)` and `completion()` each time the card draws; marks, rows and COMPLETION rows other mods add there show on the card too.
- It reads the save and never writes it.

## For other mods

`exports.on()` says whether TRAINER CARD is GLEAMING now. `exports.Card.view(save, opts)` is the licence's model and `exports.CardView.layout(kit, view)` its draw list.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).

## Plan

For developers, how it was designed: [docs/dev/card-plan.md](../../docs/dev/card-plan.md).
