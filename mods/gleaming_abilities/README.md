# Gleaming Abilities

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

The later games' abilities for the original Pokemon Crystal: each of the 251 Pokemon gets the abilities the later games gave it, hidden ones included, and they work in battle.

> **In progress.** The table, each Pokemon's ability, the summary's ABILITY page, the battle's line, the first rules (Intimidate and the four pinch abilities) and the third wave (entering, contact and the turn's end). The other rules come in waves; an ability whose rule is not coded yet is shown and does nothing. The plan is [docs/dev/abilities-plan.md](../../docs/dev/abilities-plan.md) (13 pull requests).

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
- **Drizzle, Drought, Sand Stream**: rain, harsh sunlight or a sandstorm for five turns on entering (both leads, the faster first, so the slower one's weather stands); nothing when that weather is already up.
- **Trace**: copies the foe's ability for the battle (not Trace, Imposter or Neutralizing Gas) and uses it at once (a traced Intimidate lowers the foe's Attack).
- **Download**: Attack up one if the foe's Defense is lower than its Sp. Def, else Sp. Atk up one.
- **Frisk**, **Anticipation**, **Forewarn**: on entering, the foe's held item; a shudder when the foe knows a super-effective or one-hit KO move; the foe's strongest move (one-hit KO counts 150, Counter and Mirror Coat 120, a move of varying power 80).
- **Natural Cure**: its status heals when it switches out and when the battle ends. **Regenerator**: a third of its HP back when it switches out. Both silent.
- **Static, Poison Point, Flame Body**: a contact move on it paralyzes, poisons or burns the attacker 30% of the time (not an Electric, Poison or Steel, or Fire type). **Effect Spore**: 30% for poison, paralysis or sleep (Grass types and Overcoat are immune). **Cute Charm**: 30% to make an attacker of the other gender fall in love. **Aftermath**: knocked out by a contact move, the attacker loses a quarter of its HP (Damp stops it). **Poison Touch**: its own contact moves poison 30% of the time.
- **Weak Armor**: a physical hit lowers its Defense one and raises its Speed two. **Justified**: a Dark move raises its Attack. **Rattled**: a Bug, Ghost or Dark move, or Intimidate, raises its Speed.
- **Speed Boost**: Speed up one at every turn's end, not on the turn it came in.
- **Rain Dish**: a sixteenth of its HP back in the rain. **Dry Skin**: an eighth back in the rain and an eighth lost in the sun; Water moves heal it a quarter instead of hurting, Fire moves hit it a quarter harder. **Solar Power**: Sp. Atk half again in the sun, an eighth of its HP lost each turn there. **Ice Body**: a sixteenth back in hail (Crystal has none; it works with a mod that brings it).
- **Shed Skin**: 30% at each turn's end to heal its status. **Hydration**: its status heals at the turn's end in the rain.
- **Sand Veil, Sand Rush, Sand Force, Overcoat**: the sandstorm does not hurt them (their other effects come in other waves).

## Which ability a Pokemon has

A Pokemon keeps a **slot**, not a name: the first or second ordinary ability, or the hidden one. The ability is read from its species, so an evolving Pokemon keeps its slot and takes its new species' ability, as in the later games (a Bulbasaur with Chlorophyll becomes a Venusaur with Chlorophyll).

- **A Pokemon without a slot** (one caught before the mod, a trade, a trainer's) gets the first or the second from its DVs: always the same answer for the same Pokemon, half of them each way. A species with one ordinary ability has it in both.
- **Your Pokemon get their slot written** the first time the mod sees them: when you load or save, when you catch one, receive one in a trade, or the Day-Care makes an Egg. A hatchling takes the Egg's slot.
- **The slot is kept** in the save, in the boxes, at the Day-Care (which rebuilds the Pokemon when you take it back) and through evolution and hatching.
- **Hidden abilities**: a wild Pokemon, a gift and an Egg roll their slot when they are made: the hidden one one time in twenty (when the species has one), else the first or second evenly. An Egg whose mother has her hidden ability gets it six times in ten (beside a Ditto, the other parent passes it). An item to get one comes later in the plan.

## Removing the mod

The slot is one field on the Pokemon that nothing else reads. The save is Crystal's.

## For other mods

`mod.find("gleaming_abilities").exports`: `on()`, `of(mon)` (the ability's id and slot), `list(species)` (the three slots), `name(id)`, `text(id)`, `works(id)` (whether its rule is coded yet), `setSlot(mon, slot)`, `active(battle, mon)` (its ability in this battle, nil with ABILITIES OFF), `onShown(fn)` (fn(battle, mon, id) as an ability's line is queued, for a HUD that draws it its own way), `flags(move)` and `hasFlag(move, mark)` (a move's marks), `addFlags(moveId, marks)` (marks for a mod's own moves).

The marks are contact, sound, punch, bite, pulse, powder and ball, as the later games give them, for Crystal's 251 moves and Gleaming Moveset's 94. A mod that adds other moves gives them their marks with `addFlags`.
