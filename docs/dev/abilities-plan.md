# gleaming_abilities: plan

Abilities for the ORIGINAL Pokemon Crystal on gen1recomp, as their own mod:
every one of the 251 Pokemon gets the abilities the later games gave it, and
they work in battle.

Status: plan. Nothing coded yet.

## What was checked

- **Gen 2 on gen1recomp has no abilities at all** (the `pokemon` registry's
  `abilities` field is Gen 3's). The mod brings the table, the rules, the
  storage and the screens.
- **Gleaming Crystal has them**, about 150 rules in 2,500 lines of its own
  code (`cart/runtime/battle/Abilities.lua`, `Abilities2.lua`,
  `FieldAbilities.lua`). The rules are this project's and are carried over,
  rewritten where they follow that game's own variations. Which Pokemon has
  which ability is NOT carried over: there it is read from another game's
  data.
- **The later games' own table**, for the 251 species: 132 different
  abilities, 92 in the two ordinary slots and 40 that only appear as hidden
  ones. 241 species have a hidden ability, 164 have two ordinary ones.
- **Battle hooks the engine has**: `battle.started`,
  `battle.battler_switched`, `battle.damage`, `battle.damage_dealt`,
  `battle.accuracy`, `battle.crit`, `battle.turn_order`,
  `battle.status_inflicted`, `battle.turn_ended`, `battle.field_residual`,
  `battle.fainted`, `battle.move_used`. It has none for stat stages, for a
  move that an ability stops before it hits, or for contact.
- **Crystal's moves carry no contact, sound, punch or bite marks.** They are
  written by hand, and `gleaming_moveset`'s 94 moves need them too.
- **A Pokemon's extra fields survive the save's checks**, which only clamp
  the fields they know. The whole trip (party, boxes, Day-Care, evolution,
  hatching) is confirmed in pull request 1.
- **The mod index** has no abilities mod for Crystal. One large overhaul for
  Gen 1 and Gen 2 carries abilities inside it; nothing of it is read or
  copied.

## Decisions taken in the brainstorm

- **Its own mod**, `mods/gleaming_abilities/`, id `gleaming_abilities`, no
  dependencies. It works on Crystal alone and beside every other mod here.
- **The later games' table, whole**: the 132 abilities, hidden ones
  included, typed by hand (`src/Species.lua`), a fact of the games like a
  base stat. Where the games changed a Pokemon's ability over the years, the
  newest one counts.
- **Every ability works as in the newest games in a single battle.** An
  ability that only matters in double battles (Plus, Friend Guard, Healer,
  Telepathy) is shown and does nothing, as it does there. Weather from an
  ability lasts five turns.
- **In waves.** Each wave is a pull request that leaves the mod playable. An
  ability whose rule is not coded yet is shown with its name and does
  nothing; the README lists which ones work.
- **An ABILITIES option**, ON or OFF. OFF is Crystal's battle exactly.
- **Not softened for Crystal.** Huge Power, Shadow Tag, the weather setters
  and Speed Boost are as strong as in their games. A player who wants the
  trainers to keep up installs `gleaming_difficulty`.

## How a Pokemon keeps its ability

The Pokemon keeps a SLOT, not a name: `mon.abilitySlot` is 1, 2 or 3 (3 is
the hidden one). The name is read from the species' row, so an evolution
keeps the slot and takes the new species' ability, as in the games.

- **A wild Pokemon, a gift and an Egg** roll the slot when they are made: 1
  or 2 evenly, and the hidden one with a small chance (the number is set in
  pull request 6 and shown first).
- **A Pokemon without a slot** (caught before the mod, traded, a link
  opponent, a Battle Tower Pokemon) reads slot 1 or 2 from its DVs, always
  the same answer for the same Pokemon. It is written on the Pokemon the
  first time the player owns it.
- **A species with one ordinary ability** has it in both slots.
- **A trainer's Pokemon** takes slot 1 or 2 from the trainer and the
  Pokemon's place in the team, so it is the same in every rematch. A mod can
  name the slot (below).
- **Removing the mod** leaves a field nothing reads. The save is Crystal's.

## Engine seams

Public hooks first. Where there is none, `Patch.wrap` (permission
`engine_internals`), one file per family with its reason, as in
`gleaming_moveset`:

| Seam | For |
| --- | --- |
| `battle.started`, `battle.battler_switched`, `battle.fainted` | Abilities on entering (Intimidate, the weather setters, Trace, Download, Frisk), and on leaving (Natural Cure, Regenerator). |
| `battle.damage`, `battle.crit`, `battle.accuracy` | Damage dealt and taken (Huge Power, Thick Fat, Technician, Guts, the pinch abilities), criticals (Super Luck, Sniper, Battle Armor), accuracy (Compound Eyes, Hustle, Sand Veil, No Guard). |
| `battle.turn_order` | Speed in weather, Quick Feet, Prankster. |
| `battle.status_inflicted`, `battle.turn_ended`, `battle.field_residual` | Status immunities and cures, Speed Boost, Rain Dish, Dry Skin, Shed Skin, Moody. |
| `Battle.useMove`, `Battle.moveDef` (wrap) | A move an ability stops or drinks (Levitate, Volt Absorb, Flash Fire, Soundproof), Magic Bounce, what happens after a hit. |
| `Battle.dealDamage`, `Effects.hitCount` (wrap) | Sturdy, Multiscale, Magic Guard, Rock Head, Skill Link, contact (Static, Flame Body, Rough Skin's family). |
| `Battle.changeStage`, `Battle.changeStageAgainstMist` (wrap) | Clear Body, Hyper Cutter, Keen Eye, Contrary, Defiant, Competitive. |
| `Battle.applyStatus`, `Battle.applyConfusion`, `Battle.effectChanceFailed` (wrap) | Immunity, Limber, Insomnia, Own Tempo, Synchronize, Shield Dust, Serene Grace, Sheer Force. |
| Running and switching (wrap, found in pull request 5) | Shadow Tag, Arena Trap, Magnet Pull, Run Away. |

`gleaming_moveset` wraps some of the same functions for its own moves. The
order is fixed with the manifest's priority and tested with both installed.

## What the player sees

- **In battle**, a line when an ability does something: `GYARADOS's
  Intimidate!`, then the effect's own text. Abilities that only change a
  number say nothing, as in the games.
- **On the summary**, the ability's name and one line saying what it does.
- **Names in mixed case** with Crystal's font.

A mock-up of both goes to the owner before pull request 2 is coded.
`gleaming_battle` and `gleaming_party` draw the same in their own look
through the exports; without them the mod draws on Crystal's screens.

## For the other mods

`mod.find("gleaming_abilities").exports`:

| Call | What it does |
| --- | --- |
| `on()` | Whether ABILITIES is ON. |
| `of(mon)` | The Pokemon's ability id and slot. |
| `active(battle, mon)` | Its ability in this battle, after Trace, Mold Breaker and Neutralizing Gas. |
| `list(species)` | The species' three slots. |
| `name(id)`, `text(id)` | The name in mixed case and the summary's line. |
| `works(id)` | Whether the rule is coded. |
| `setSlot(mon, slot)` | Writes the slot. `gleaming_difficulty` and `gleaming_debug` use it. |
| `flags(move)`, `hasFlag(move, mark)`, `addFlags(moveId, marks)` | Contact, sound, punch, bite, pulse, powder, ball. `gleaming_moveset`'s moves are in the mod's own table; another mod's moves get theirs with `addFlags`. |
| `onShown(fn)` | Called when an ability's line is shown, for a HUD that draws it its own way. |

Who uses them, each as an optional dependency in its own mod:

- **`gleaming_moveset`**: nothing to code: the marks of its 94 moves are in
  this mod's table (pull request 3).
- **`gleaming_ai`**: IMPROVED and SHARP read the abilities both ways (a move
  the player's ability stops, its own Intimidate on a switch, weather, a
  trapped Pokemon).
- **`gleaming_scaling`**: a Pokemon it evolves keeps its slot (nothing to
  code if the slot rule above holds; a test says so).
- **`gleaming_party`** and **`gleaming_battle`**: the summary row and the
  battle's announcement in the Gleaming look.
- **`gleaming_debug`**: a row to change a Pokemon's slot, and an Abilities
  tab (a battle against a chosen ability).
- **`gleaming_difficulty`**: the closing step below.

## Trainers without any other mod

- A trainer's Pokemon have abilities by the slot rule above.
- The mod adds one small layer to Crystal's own trainer AI so that a trainer
  does not pick a move the player's ability stops once it has seen the
  ability work (the first time, it can still walk into it, as a person
  would).

## Pull requests

1. **Skeleton, table, storage.** Manifest, README, the option,
   `src/Species.lua` (251 rows), `src/Abilities.lua` (132 ids, names,
   lines), the slot rule and its conversion, the exports `on`, `of`, `list`,
   `name`, `text`, `works`, `setSlot`. Tests: every species has a row, every
   id in a row exists, the slot survives a save, a box, the Day-Care,
   evolving and hatching; a DV Pokemon answers the same twice. The index
   listing.
2. **What the player sees.** Mock-up first. The battle's line, the summary's
   row, `onShown`. The first rules, to have something to show: Intimidate,
   the pinch abilities (Overgrow, Blaze, Torrent, Swarm).
3. **Move marks.** Contact, sound, punch, bite, pulse, powder and ball for
   Crystal's 251 moves and `gleaming_moveset`'s 94 (in this mod's own
   table: they only come up with that mod installed), `flags`, `hasFlag`
   and `addFlags`. No rule yet; a table test.
4. **Wave 1: numbers.** Damage dealt and taken, criticals, accuracy, speed
   and priority (about 45 abilities).
5. **Wave 2: stops and status.** Moves stopped or absorbed, status
   immunities and cures, stat stages, trapping and running (about 40).
6. **Wave 3: entering, contact and the turn's end.** Weather setters, Trace,
   Download, contact abilities, the residual ones, Natural Cure and
   Regenerator (about 30). The hidden ability's chance.
7. **Wave 4: the hard ones.** Magic Bounce, Magic Guard, Mold Breaker,
   Neutralizing Gas, Imposter, Unaware, Contrary, Sheer Force, Skill Link,
   Moody, Harvest, Pickpocket and what is left.
8. **Changing an ability.** Two new items, one that swaps the two ordinary
   slots and one that gives the hidden one. Names, prices and places shown
   before coding.
9. **Trainers and Crystal's AI.** The trainer slot rule made final, the
   small AI layer, the AI simulator's report with the mod installed.
10. **The other mods, part 1.** `gleaming_party`
    and `gleaming_battle`'s drawing (pictures first), `gleaming_debug`'s
    rows.
11. **The other mods, part 2.** `gleaming_ai` reads abilities in IMPROVED
    and SHARP, measured with its simulator before and after.
12. **Outside battle** (the owner decides when the rest is done): Pickup,
    Static and Magnet Pull drawing their types, Flame Body and Magma Armor
    on Eggs, Synchronize, the abilities that lower wild encounters.
13. **Closing: `gleaming_difficulty` and the trainers.** Asked for by the
    owner as the last step. Every written boss Pokemon of HARD and ULTRA
    gets its ability's slot (a table shown before coding), the boss audit
    checks that each slot is legal for the species, ordinary trainers' rule
    reviewed with the mod's sets and with `gleaming_scaling`'s evolutions,
    the simulator's numbers before and after. Then README and CHANGELOG
    reviewed, test zip.

Pull requests 2 and 3 are independent after 1. The four waves (4 to 7) are
independent after 2 and 3 and can be coded in parallel, each in its own
files. 8 and 9 need only 1. 10 and 11 need the waves.

## Pull request 12: outside battle

The owner asked for it after the closing (2026-12-09). Everything here
follows the newest games, works with ABILITIES ON only, and reads the
**lead**: the first Pokemon of the party, fainted or not, never an Egg (as
in the later games). One pull request, `src/Field.lua`, no new screen.

| Ability | What it does | Seam |
| --- | --- | --- |
| Pickup | After every battle, each Pokemon of the party with Pickup and no held item has 1 in 10 to be holding an item: a table of Crystal's items by its level, typed by hand (Potion and Poke Ball low, up to Rare Candy, PP Up and Nugget late; never a Master Ball or a key item). Silent, as in the games: the player finds it on the Pokemon. | `battle.ended` |
| Honey Gather | Nothing: Crystal has no Honey (as Gluttony with Berries it lacks). Counted as done, like Gluttony and the double-battle abilities. | none |
| Stench, Quick Feet, Infiltrator | Wild encounters half as often. | wrap `World.musicEncounterRate` (the rate halved) |
| Illuminate, Arena Trap, No Guard | Wild encounters twice as often. | wrap `World.musicEncounterRate` |
| Intimidate, Keen Eye | A wild Pokemon five or more levels below the lead is turned away half the time. | `encounter.roll` |
| Hustle, Pressure, Vital Spirit | Half the time the wild Pokemon comes at the slot's top level (Crystal's slots are one level each: the highest level of the table instead). | `encounter.roll`, inside Gleaming Scaling's link |
| Static, Lightning Rod / Magnet Pull / Flash Fire / Harvest | Half the time the encounter is re-rolled among the table's Electric / Steel / Fire / Grass species, when it has any. | `encounter.roll` |
| Cute Charm | Two times in three the wild Pokemon is of the lead's other gender (species with both). | wrap `Mon.new` for a wild Pokemon (DVs of the other gender, so its stats match) |
| Compound Eyes, Super Luck | A wild Pokemon's held item is more likely (Crystal's 23% and 2% become 60% and 20%, as the later games raise 50% and 5%). | wrap `Mon.wildItem` |
| Suction Cups, Sticky Hold | A fishing rod bites more often. | wrap `World:rollFishing` (a miss is tried once more; the bite is rolled before the hook) |
| Flame Body, Magma Armor | Anywhere in the party: Eggs hatch in half the steps. | wrap `Breeding.doEggStep` (ticked twice; the Day-Care's own steps untouched) |
| Synchronize | Nothing: Crystal has no natures. Counted as done. | none |

Tests: a unit suite per seam with fixed rolls, and a game driver walking
grass with a Stench lead and with an Illuminate lead (counted encounters),
an Egg with Magma Armor, and Pickup after a battle. README and CHANGELOG.

## Tests

Each wave has a unit suite on the real battle (`Battle.new`), one check per
ability at least, and a game driver that plays a few abilities of the wave on
the real game. A test with `gleaming_moveset` and `gleaming_split` installed
beside this mod runs from pull request 4 on, for the shared wraps.

## Rules

The repository's own (CONTRIBUTING.md): English, public hooks first and
`Patch.wrap` only where no hook exists, no ROM data (the table and the marks
are typed by hand), no screenshots in the tree, one squashed commit per pull
request, CHANGELOG and README in every pull request the player can notice.
