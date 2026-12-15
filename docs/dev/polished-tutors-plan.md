# Plan: Polished Crystal's tutor moves in Crystal

The owner's ask (2026-12-15): "agregá los tutores de Polished y agregáselos
al Tutor Master", without Skill Swap. Gleaming Crystal teaches Polished
Crystal 3.2.3's 31 tutor moves plus its own five; the mods teach only the
five. This plan brings the rest to the original Crystal: people in the
world who teach them, and the house's Tutor Master teaching all of them,
each opened by a leader's badge as in Gleaming.

| What | Goes into | Pull requests |
| --- | --- | --- |
| Who learns the 18 new tutor moves | `gleaming_moveset` | 1 |
| 18 tutors in the world | `gleaming_moveset` | 1 (pictures first) |
| The Tutor Master teaches all 35, by leader | `gleaming_moveset` export + `gleaming_house` | 1 |

## What was checked

- Polished 3.2.3's 31 tutor moves and the leader that opens each in the
  Tutor Master: gleaming-crystal `cart/runtime/TutorMaster.lua` (`MOVES`).
  Gleaming's five (Signal Beam Bugsy, Dual Chop and Draco Meteor Clair,
  Vacuum Wave Chuck, Lava Plume Blaine): `cart/runtime/teachables/New.lua`.
- **12 of the 31 are already Crystal TMs** (Headbutt, Defense Curl, Rollout,
  Sleep Talk, Icy Wind, Swagger, Dream Eater, Zap Cannon, Fire/Ice/
  Thunder Punch, Endure). Who learns them is the TM's list
  (`Machines.WHO`, or Crystal's own with MOVESETS CRYSTAL). They get no
  tutor in the world (the TM is there), only a Tutor Master row.
- **Skill Swap is left out** (the owner, 2026-12-15). It is not a move of
  any mod (`gleaming_moveset` `Moves.lua` lacks it).
- **The other 18 are moves the mods already have** but nothing teaches
  outside level-up or eggs: Pay Day, Hyper Voice, Baton Pass, Charm,
  Earth Power, Knock Off, Trick, Seed Bomb, Agility, Seismic Toss,
  Iron Head, Aqua Tail, Counter, Trick Room, Zen Headbutt, Double-Edge,
  Sucker Punch, Body Slam.
- Who learns each in Gleaming: Polished's `tmhm` line of each species
  (`data/pokemon/base_stats/<species>.asm` at v3.2.3) plus Gleaming's gains
  (`cart/runtime/teachables/Tutors.lua`, gains only, never a loss).
- The engine's tutor check reads the species' `tutorMoves`
  (`MoveTutor.canLearn`); `gleaming_moveset` already writes them for its
  five tutors (`Machines.TUTORS`).
- Gleaming's world tutors are free (`FreeTutors.lua`); the mod's five are
  free too.

## 1. Who learns them (`gleaming_moveset`)

- `Machines.TUTORS` grows from 5 to 23 moves. Each new list: Polished's
  `tmhm` learners kept to Crystal's 251 species, plus Gleaming's gains,
  species in Crystal's order, written whole as the other lists are.
  Drafted with a throwaway script over the 251 `base_stats` files; the
  draft is checked by a test (every name is a Crystal species, no list is
  empty).
- Like the five, they stay with MOVESETS CRYSTAL (Crystal never taught
  these moves, so there is no Crystal list to go back to).
- Export `tutors()`: every tutor move of the mods, 35 rows (Polished's 31
  minus Skill Swap, the 12 TMs among them, plus Gleaming's five), each
  `{ move, leader, tm = true when it is a Crystal TM }`.

## 2. Tutors in the world (`gleaming_moveset`, `Places.TUTORS`)

One person per move, free, any number of times, in the move tutors'
purple sprite, as the five. Polished's places where Crystal has them; a
Crystal place in the same story step where it does not. Every spot is a
picture to the owner before it is coded (checked reachable on the map).

| Move | Leader | Polished's place | Crystal's place (proposal) |
| --- | --- | --- | --- |
| Pay Day | Whitney | Goldenrod Game Corner | Goldenrod Game Corner |
| Hyper Voice | Whitney | Goldenrod Harbor | Radio Tower 1F (no harbor) |
| Baton Pass | Whitney | Goldenrod Museum | a Goldenrod house (no museum) |
| Charm | Whitney | National Park gate | Route 35's National Park gate |
| Earth Power | Morty | Cherrygrove Bay | Cherrygrove's shore, by Surf |
| Knock Off | Jasmine | Route 40 | Route 40 |
| Trick | Jasmine | Battle Tower | Battle Tower 1F |
| Seed Bomb | Chuck | Yellow Forest | Cianwood City (no forest) |
| Agility | Pryce | Mahogany's shop | Mahogany's shop |
| Seismic Toss | Brock | Pewter Museum | a Pewter house (no museum in Gen 2) |
| Iron Head | Misty | Route 4 | Route 4 |
| Aqua Tail | Misty | Route 4 | Route 4 |
| Counter | Erika | Celadon Dept. Store | Celadon Dept. Store |
| Trick Room | Erika | Routes 16/17 gate | Route 16's gate |
| Zen Headbutt | Sabrina | Mr. Psychic's house | Mr. Psychic's house |
| Double-Edge | Janine | Safari Zone | the Safari Zone warden's home |
| Sucker Punch | Janine | Scary Cave | Route 15 (no cave) |
| Body Slam | Hall of Fame | Warm Beach | Route 1 (no Orange Islands) |

A world tutor asks only that you reach him, as now.

## 3. The Tutor Master (`gleaming_house`)

- His TUTOR MOVE list = `gleaming_moveset`'s `tutors()`: the 35 moves
  (30 of Polished's and Gleaming's five).
- A move is open once its **leader's badge** is held (Gleaming's rule,
  Kanto leaders and the Hall of Fame included), not by a count of Johto
  badges as pull request #380 does it now. That moves Signal Beam to
  Bugsy (the world tutor stays at Lake of Rage) and Lava Plume to Blaine.
- The lines stay Gleaming's (#380). With MOVESETS CRYSTAL the 12 TM rows
  follow Crystal's TM lists.
- README, GUIDE (Gleaming Agenda) and the moveset's README list the new
  tutors.

## Open question

- The places with no Crystal twin (Harbor, Museum, Cherrygrove Bay, Yellow
  Forest, Pewter Museum, Scary Cave, Warm Beach): the proposals above, or
  others you prefer. Pictures come with pull request 2 either way.
