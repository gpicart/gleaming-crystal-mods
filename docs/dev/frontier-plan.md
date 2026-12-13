# Plan: Gleaming Frontier

Gleaming Crystal's Trial Isle (a tower played as a roguelike) and its annex
(the Battle Hall and the Battle Arcade), for the original Pokemon Crystal, and
with them **Battle Points (BP)**: a second currency won in battle facilities
and daily events, spent in a BP shop on what Crystal is short of.

[events-plan.md](events-plan.md) left these out ("new work, not a port"):
Gleaming's versions stand on Polished Crystal's tilesets, its Battle Tower
pool, its Battle Points and its Frontier's people. This plan is that new work.

## What was checked

- Gleaming's code is about 4,900 lines (`Rogue.lua` and `rogue/`, `Annex.lua`
  and `annex/`, `BPMart.lua`, `TowerChallenge.lua`). The rules (`rogue/Rules`,
  `annex/Hall`, `annex/Arcade`) carry over almost as they are; the maps, the
  people, the pools and the points are written again.
- Crystal has the Battle Tower's three inside maps (lobby, hallway, battle
  room), so the tower's and the annex's insides can be copies of them, as in
  Gleaming. It has no Lucky Island, no Seagallop ferry, no Battle Factory.
- No mod of this repository adds a map yet. gen1recomp has
  `mod.content.maps:register` for it; pull request 3 starts by proving it on
  Crystal (a registered map, a warp in and out, a save made inside).
- Crystal's Battle Tower pool is 210 sets of 87 species, in ten level groups
  of 21, with Snorlax, Lapras, Houndoom and Blissey seven times each. It is
  too thin to draw "one Pokemon of the type you picked" from, so the Hall and
  the Arcade get sets of their own.
- Crystal has no natures and no PP MAX, so Polished's MINT LEAF and PP MAX
  are not in the shop.
- The training items of the mods today: the vitamins, ZINC and FRESH MOCHI
  (gleaming_evs), ABILITY CAP and ABILITYPATCH (gleaming_abilities).
- gleaming_daily pays ¥1000 where Gleaming pays 3 BP (`Missions.MONEY`), and
  its market sells held items for money.

## What the player sees

1. **Battle Points.** A count on the trainer card and in the BP shop. Won in
   the facilities below, in Crystal's own Battle Tower and, with the other
   Gleaming mods installed, in the day's events.
2. **The BP shop.** A clerk in the Battle Tower's lobby and one on the isle.
   She sells what money cannot easily buy in Crystal (the table below).
3. **Trial Isle.** A sailor in Olivine's port sails to a small island with a
   tower. Ten floors, three doors a floor, each named before you go in: a
   trainer, a wild Pokemon, a nurse, an item, or ??? (the BP clerk, a hard
   trainer, a strong wild Pokemon, a trainee nurse, nothing). A boss on
   floors 5 and 10. Levels follow your party, BP is paid room by room (double
   without the bag), a lost run ends without blacking out, and a run can be
   saved in a hallway. Floor 10 won gives one of three rare Pokemon at
   level 10.
4. **The Battle Hall.** One Pokemon, ten battles; before each you pick a type
   and face one Pokemon of it. Each type has a rank from 1 to 10 that raises
   the foe and the points.
5. **The Battle Arcade.** Three Pokemon, seven battles; before each a
   roulette of sixteen panels changes that battle (HP, status, levels,
   weather, a boost, berries, points, a swap of teams, nothing).

The Hall and the Arcade copy your Pokemon at level 50, give no money or
experience, and can be saved between battles.

## Decisions (recommended; the owner confirms on the plan)

1. **One mod, `gleaming_frontier`.** The isle, the tower, the Hall, the
   Arcade, the BP count and the shop. They share the island, the sailor, the
   level-50 copy and the points, so two mods would only add a dependency.
2. **BP belongs to this mod**, kept in its own save data and exported
   (`give`, `take`, `count`). Another mod pays BP when gleaming_frontier is
   installed and what it pays today when it is not. Nothing is converted:
   money already paid stays money.
3. **The shop** (prices follow Gleaming's economy, 16 to 48 BP):

   | Row | BP | Shown when |
   |---|---|---|
   | RARE CANDY | 16 | always |
   | PP UP | 24 | always |
   | MACHO BRACE (new: twice the stat experience or EVs, half the Speed) | 16 | always |
   | POWER WEIGHT, BRACER, BELT, LENS, BAND, ANKLET (new: +8 EVs of their stat a Pokemon defeated) | 24 | gleaming_evs |
   | Fire, Water, Thunder, Leaf, Sun and Moon Stone | 16 | always |
   | KINGS ROCK, METAL COAT, DRAGON SCALE, UP-GRADE | 24 | always |
   | Crystal's one-copy TMs (the list in pull request 1) | 32 | always |
   | ABILITY CAP | 32 | gleaming_abilities |
   | Rows another mod adds through `addRow` | its own | that mod |

   gleaming_daily's market stays in money as it is.
4. **Battle items are not in this plan.** Choice items, Life Orb, Focus Sash,
   Assault Vest and the rest of Polished's BP lists are a new battle effect
   each, and the AI has to know them. They are a mod of their own later
   (working name `gleaming_items`), which adds its rows to this shop.
5. **The isle.** A new outside map drawn with Crystal's own tiles: a small
   island, a pier, the tower in the north, the annex south of it. A picture
   goes to the owner before any of it is coded. The sailor stands in
   Olivine's port and sails from the fourth badge on.
6. **The bosses** are people Crystal has. Floor 5: one of the sixteen gym
   leaders. Floor 10: Will, Koga, Bruno, Karen, Lance, Red or Silver, and
   Kris with gleaming_rivals installed. Each has a line when met and one when
   beaten, their own class (picture, song) and a hand-made team with a NORMAL
   and a HARD list, with ability slots for gleaming_abilities.
7. **The trainers of the rooms** are Crystal's Battle Tower classes with
   teams built from this mod's sets at the party's level.
8. **The Hall's and the Arcade's sets** are written for this mod: every fully
   evolved Pokemon of Crystal (and the strong ones that do not evolve), one
   to three sets each, legal for Crystal's moves or for Gleaming Moveset's
   when it is installed. Seventeen types, eighteen with Gleaming Moveset's
   Fairy. A tool checks every set's legality, as `boss_audit` does.
9. **No Frontier Brains in 1.0.0.** Argenta, Dahlia, Palmer and Thorton have
   no picture or class in Crystal. The streak marks of the Hall and the
   Arcade are kept so they can join later.
10. **Crystal's Battle Tower** keeps its vitamins and also pays BP: 2 a win
    and 6 more for the seventh, 20 a run.
11. **The floor-10 prize**: three of Dratini, Larvitar, Eevee, Porygon,
    Lapras, Snorlax, Aerodactyl, Omanyte, Kabuto, Togepi, Tyrogue and the six
    starters, at level 10. While the Pokedex lacks a starter the third is one
    of them. With gleaming_abilities it has its hidden ability.
12. **Other mods' options apply as in Gleaming.** The facilities keep their
    own teams and levels: LEVEL SCALING, LEVEL CAP and the randomizers do not
    touch them; DIFFICULTY picks the bosses' HARD lists; TRAINER AI applies.
13. **3D battlefields** are not in this plan (they are Gleaming Crystal's
    cart's, built on the voxel mod).

## What the other mods pay with this one installed

| Mod | Today | With gleaming_frontier |
|---|---|---|
| gleaming_daily, a mission | an item and ¥1000 | the item and 3 BP |
| gleaming_daily, the wanderer | money and a small prize | the same and 3 BP |
| gleaming_daily, the challenger | money and a small prize | the same and 3 BP, +1 per five defenses, up to 10 |
| gleaming_rematch, a leader's daily rematch | money | the same and 2 BP |
| gleaming_records | | counters for the tower's best floor and the Hall's and Arcade's streaks |
| gleaming_card | | the BP count on the first page |
| gleaming_agenda | | rows for a saved run and what is open on the isle |

## Pull requests

1. **BP and the shop.** `mods/gleaming_frontier/`: manifest, the BP count and
   its exports, the BP mart (the clerk's flow paid in points), the clerk in
   the Battle Tower's lobby, Crystal's own rows, the Tower's pay. A picture
   of the shop first. Unit tests and a driver.
2. **The training items.** MACHO BRACE and the six Power items as new items,
   their effect on stat experience and, through gleaming_evs' exports, on
   EVs. Can start with 1.
3. **The isle.** The proof that a mod can register a map, then the outside
   map, the sailor in Olivine's port and back, the tower's lobby with its
   nurse and sign. The island's picture first. Can start with 1.
4. **The run.** The hallway and its three doors, the rooms (trainer, wild
   Pokemon, nurse, item), levels by the party, BP by room, losing, saving and
   resuming, the people walking in and out. After 3.
5. **Bosses, ??? rooms, the prize.** The boss table with its lines and teams
   (NORMAL and HARD), the ??? rooms, the three Pokemon of floor 10, the
   records on the sign. The table of teams and lines goes to the owner
   first. After 4.
6. **The annex and the Battle Hall.** The annex's maps, the level-50 copy,
   the sets and their legality tool, the Hall's ranks, its sign. After 3, in
   parallel with 4 and 5.
7. **The Battle Arcade.** The roulette (a picture first), its sixteen
   panels, the boards by streak. After 6.
8. **The other mods.** The table above: gleaming_daily, gleaming_rematch,
   gleaming_records, gleaming_card, gleaming_agenda. After 1.
9. **Closing.** The Gleaming Debug tab (give BP, jump to a floor, pick a
   room or a boss, set a rank or a streak), README, CHANGELOG, the listing,
   1.0.0.

## Questions for the owner

- The sailor in Olivine from the fourth badge, or in Vermilion after the
  League as in Gleaming.
- Silver as a floor-10 boss.
- Whether the Brains should come later with drawn pictures, or never.
