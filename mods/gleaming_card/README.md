# Gleaming Card

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Gleaming Crystal's trainer card for the original Pokemon Crystal. It needs [Gleaming UI](../gleaming_ui/README.md), whose pieces it draws with. [Gleaming Records](../gleaming_records/README.md) is optional: with it the card gets more to show.

The plan is [docs/dev/card-plan.md](../../docs/dev/card-plan.md) (gleaming_card, 4 pull requests; this is the first).

## What it changes

- **TRAINER CARD** GLEAMING (the default) or CRYSTAL, on the mod's own page under START > MODS. It is read each time the card opens.
- With GLEAMING, START's trainer card is a licence:
  - your picture, your name in the game's font, the ID, Money (`¥48,350`), the Pokémon caught and the play time, its colon blinking as in Crystal;
  - four rank stars on its band: the Hall of Fame entered, the sixteen badges, the Pokédex (every Pokémon but Mew and Celebi, which Crystal only gives through events) and COMPLETION at 100% (only with Gleaming Records, once it counts COMPLETION). A star not earned is pale;
  - the band takes the rank's colour: blue with no star, then bronze, silver and gold, and a rainbow with all four;
  - under it, a row of buttons, each with its number: **Badges** (the badges won, out of Johto's eight, or sixteen once you have a Kanto badge). Records and Stats join it with Gleaming Records; a button with nothing to open is not drawn, and the others keep their place.
- Left and right pick a button, A opens it, B closes the card.
- For now A on Badges shows Crystal's own badge page (right and left turn to Kanto's once you have a Kanto badge); B goes back to the licence. The Badges card of its own comes next.
- With CRYSTAL, Crystal's own card is back.
- If the card ever fails to draw, Crystal's card takes its place until the game is closed, and the log says why.

## Installing

From gen1recomp's mod manager, or download `gleaming_card-<version>.zip` and `gleaming_ui-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip them into gen1recomp's `mods/` folder. It needs your own Pokemon Crystal ROM, imported by gen1recomp.

## Compatibility

- Pokemon Crystal only, gen1recomp v0.4.7 or newer.
- The card is the screen START opens (`Gen2TrainerCard`), registered again by this mod: the engine's `TrainerCard` with its own input and drawing, so the save, your picture and its colours are the engine's. With CRYSTAL the engine's screen opens untouched, with whatever other mods add to it.
- Another mod that registers its own `Gen2TrainerCard` and this one cannot both have the card: the one loaded last wins.
- It reads the save and never writes it.

## For other mods

`exports.on()` says whether TRAINER CARD is GLEAMING now. `exports.Card.view(save, opts)` is the licence's model and `exports.CardView.layout(kit, view)` its draw list.
