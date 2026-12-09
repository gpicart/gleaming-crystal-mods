# Gleaming Abilities

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

The later games' abilities for the original Pokemon Crystal: each of the 251 Pokemon gets the abilities the later games gave it, hidden ones included, and they work in battle.

> **In progress.** This first version brings the table and each Pokemon's ability, but no ability does anything in battle yet, and nothing shows them on screen. The rules come in waves; the battle's line and the summary's row come next. The plan is [docs/dev/abilities-plan.md](../../docs/dev/abilities-plan.md) (13 pull requests).

## What there is now

- **The later games' table, whole.** 132 abilities for Crystal's 251 species: 92 in the two ordinary slots and 40 that only appear as hidden ones. 241 species have a hidden ability; 164 have two ordinary ones. Where the games changed a Pokemon's ability over the years, the newest one counts (Gengar's Cursed Body, Weezing's Neutralizing Gas).
- **Names in mixed case** ("Speed Boost", "Compound Eyes"), and a short line saying what each one does, for the summary.
- **The ABILITIES option**, ON by default, on the mod's page under START > MODS (and on the Rules page of OPTIONS with Gleaming Menus). OFF will be Crystal's battle exactly.

## Which ability a Pokemon has

A Pokemon keeps a **slot**, not a name: the first or second ordinary ability, or the hidden one. The ability is read from its species, so an evolving Pokemon keeps its slot and takes its new species' ability, as in the later games (a Bulbasaur with Chlorophyll becomes a Venusaur with Chlorophyll).

- **A Pokemon without a slot** (one caught before the mod, a trade, a trainer's) gets the first or the second from its DVs: always the same answer for the same Pokemon, half of them each way. A species with one ordinary ability has it in both.
- **Your Pokemon get their slot written** the first time the mod sees them: when you load or save, when you catch one, receive one in a trade, or the Day-Care makes an Egg. A hatchling takes the Egg's slot.
- **The slot is kept** in the save, in the boxes, at the Day-Care (which rebuilds the Pokemon when you take it back) and through evolution and hatching.
- **Hidden abilities** cannot be had yet: a small chance on wild Pokemon and an item to get one come later in the plan.

## Removing the mod

The slot is one field on the Pokemon that nothing else reads. The save is Crystal's.

## For other mods

`mod.find("gleaming_abilities").exports`: `on()`, `of(mon)` (the ability's id and slot), `list(species)` (the three slots), `name(id)`, `text(id)`, `works(id)` (whether its rule is coded yet), `setSlot(mon, slot)`, `flags(move)` and `hasFlag(move, mark)` (a move's marks), `addFlags(moveId, marks)` (marks for a mod's own moves).

The marks are contact, sound, punch, bite, pulse, powder and ball, as the later games give them, for Crystal's 251 moves and Gleaming Moveset's 94. A mod that adds other moves gives them their marks with `addFlags`.
