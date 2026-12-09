# Gleaming Abilities

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

The later games' abilities for the original Pokemon Crystal: each of the 251 Pokemon gets the abilities the later games gave it, hidden ones included, and they work in battle.

> **In progress.** The table, each Pokemon's ability, the summary's ABILITY page, the battle's line and the first rules (Intimidate and the four pinch abilities). The other rules come in waves; an ability whose rule is not coded yet is shown and does nothing. The plan is [docs/dev/abilities-plan.md](../../docs/dev/abilities-plan.md) (13 pull requests).

## What there is now

- **The later games' table, whole.** 132 abilities for Crystal's 251 species: 92 in the two ordinary slots and 40 that only appear as hidden ones. 241 species have a hidden ability; 164 have two ordinary ones. Where the games changed a Pokemon's ability over the years, the newest one counts (Gengar's Cursed Body, Weezing's Neutralizing Gas).
- **Names in mixed case** ("Speed Boost", "Compound Eyes"), and a short line saying what each one does, for the summary.
- **The ABILITIES option**, ON by default, on the mod's page under START > MODS (and on the Rules page of OPTIONS with Gleaming Menus). OFF is Crystal's battle exactly.

## On screen

- **The summary's ABILITY page.** Crystal's summary gets a fourth page, orange, after the blue one, with its own square beside the other three: the ability's name, a line saying what it does, HIDDEN when it is the hidden one, and "Not in effect yet." while its rule is still to come. Left and right go round the four pages; A turns the page on the first three and closes on the fourth, as on Crystal's last page. With Gleaming Party's GLEAMING summary the page is not added: its Stats page shows the ability under the stats instead, in Gleaming Crystal's look. ABILITIES OFF gives Crystal's three pages back.
- **The battle's line.** When an ability does something, the text box says so first ("GYARADOS's Intimidate!", "Enemy SNUBBULL's Intimidate!"), then its effect in Crystal's own words. An ability that only changes a number says nothing, as in the later games.

## Which rules work

- **Intimidate**: on entering battle (both leads, the faster first, after the send-outs) and on every switch-in, the foe's Attack drops one stage through Crystal's own rules (Mist stops it, a Substitute too). Inner Focus, Own Tempo, Oblivious and Scrappy keep their Attack, as in the newest games.
- **Overgrow, Blaze, Torrent, Swarm**: at a third of its HP or less, its Grass, Fire, Water or Bug moves are half again as strong.

## Which ability a Pokemon has

A Pokemon keeps a **slot**, not a name: the first or second ordinary ability, or the hidden one. The ability is read from its species, so an evolving Pokemon keeps its slot and takes its new species' ability, as in the later games (a Bulbasaur with Chlorophyll becomes a Venusaur with Chlorophyll).

- **A Pokemon without a slot** (one caught before the mod, a trade, a trainer's) gets the first or the second from its DVs: always the same answer for the same Pokemon, half of them each way. A species with one ordinary ability has it in both.
- **Your Pokemon get their slot written** the first time the mod sees them: when you load or save, when you catch one, receive one in a trade, or the Day-Care makes an Egg. A hatchling takes the Egg's slot.
- **The slot is kept** in the save, in the boxes, at the Day-Care (which rebuilds the Pokemon when you take it back) and through evolution and hatching.
- **Hidden abilities** cannot be had yet: a small chance on wild Pokemon and an item to get one come later in the plan.

## Removing the mod

The slot is one field on the Pokemon that nothing else reads. The save is Crystal's.

## For other mods

`mod.find("gleaming_abilities").exports`: `on()`, `of(mon)` (the ability's id and slot), `list(species)` (the three slots), `name(id)`, `text(id)`, `works(id)` (whether its rule is coded yet), `setSlot(mon, slot)`, `active(battle, mon)` (its ability in this battle, nil with ABILITIES OFF), `onShown(fn)` (fn(battle, mon, id) as an ability's line is queued, for a HUD that draws it its own way), `flags(move)` and `hasFlag(move, mark)` (a move's marks), `addFlags(moveId, marks)` (marks for a mod's own moves).

The marks are contact, sound, punch, bite, pulse, powder and ball, as the later games give them, for Crystal's 251 moves and Gleaming Moveset's 94. A mod that adds other moves gives them their marks with `addFlags`.
