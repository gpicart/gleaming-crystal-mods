# gleaming_ai, gleaming_scaling, gleaming_difficulty: plan

Three standalone mods for the ORIGINAL Pokemon Crystal on gen1recomp, taken
from Gleaming Crystal: a trainer AI that plays better, level scaling, and
the Hard and Ultra difficulties. A fourth mod, `gleaming_evs` (modern EVs),
is needed by the difficulty mod and gets its own brainstorm and plan.

Status: proposed. Merging this pull request is gpicart's OK to start coding.

## What was checked

Gleaming Crystal at `bdac178`, gen1recomp v0.4.7.

| Piece in Gleaming | Size | Whose | What it means here |
| --- | --- | --- | --- |
| `battle/Ai.lua` | 2000 lines | Polished Crystal's AI, rewritten | Not brought. The engine already runs Crystal's own AI (`src/battle/gen2/Ai.lua`). |
| `AiClause`, `AiFinishFirst`, `AiResidual`, `AiSacrifice` | 1030 lines | ours, every difficulty | Written again over Crystal's AI. |
| `AiSharp`, `AiValue` | 1200 lines | ours, Hard and Ultra | Written again over Crystal's AI. |
| `battle/Scaling.lua` | 1020 lines | ours | Ported; the simplest of the three. |
| `battle/challenge/` | 5300 lines | ours, on Polished's data | Rules are ported; the 163 boss teams are not: they use Polished's species, abilities, natures and items. Crystal's teams are written new. |

Our AI modules are hooked to Polished's AI (its roll sites), to abilities
and to Gleaming's damage. None of that exists in Crystal, so this is not a
copy: each rule is written again on Crystal's layers. And Crystal's AI does
not have Polished's defects, it has its own, so the first step is to measure
it, not to repeat Gleaming's fixes blind.

The engine has what is needed: the hooks `trainer.party`,
`battle.enemy_action`, `battle.enemy_switch_or_item`, `encounter.table`,
`encounter.roll`, `encounter.species`; the `ai_classes` registry;
`mod.options:define`; `mod.find(id).exports`.

Gen 2 has stat experience with no total cap: every stat at its maximum is
legal for the player. Without EVs a "well trained" boss is simply everything
at the top and there are no spreads to design. That is why Hard and Ultra
wait for `gleaming_evs`.

## Decisions taken in the brainstorm

- **Three mods, not one.** Scaling and the AI are useful alone and reach
  more players that way. Hard without the better AI was measured in
  Gleaming: good teams played badly.
- **Boss sets use moves that are legal in Crystal.** Extra rows switch on
  when `gleaming_moveset` is installed. Moveset is never required.
- **`gleaming_evs` comes first for the difficulty mod and is required by
  it.** The AI and scaling mods do not need it.
- **The option is chosen in Options**, like MOVESETS, and can change in the
  middle of a game: nothing is stored, every number is worked out when a
  team is built.

## The mods

| Id | Depends on | Optional | Options |
| --- | --- | --- | --- |
| `gleaming_ai` | nothing | split, moveset, debug | `TRAINER AI`: CRYSTAL / IMPROVED (default) / SHARP |
| `gleaming_scaling` | nothing | debug | `LEVEL SCALING`: OFF / BOSSES / ALL; `WILD SCALING`: OFF / ON; `SCALE FROM`: PARTY / PARTY+BOX |
| `gleaming_difficulty` | `gleaming_ai`, `gleaming_evs` | scaling, split, moveset, debug | `DIFFICULTY`: NORMAL (default) / HARD / ULTRA |

All three: folder `mods/<id>/`, games `["crystal"]`, `game_version`
`>=0.4.7`, license, README and test rules as the mods already here. Option
rows are the engine's standard rows; no new screen is drawn, so no mock is
needed. Any new screen that turns up gets its picture first.

Each README says what the mod changes for the player. The AI's README says
that the AI is better and what it takes into account, never the tactics.

## gleaming_ai

`IMPROVED` fixes plain mistakes and is on for every trainer. `SHARP` is the
Hard and Ultra AI of Gleaming; a player can pick it alone, and the
difficulty mod asks for it through `exports` on Hard and Ultra. Wild
Pokemon, the Battle Tower and link battles keep Crystal's AI.

1. **Skeleton and the simulator.** Manifest, option, empty layers. The
   simulator (`tools/ai_report.sh`, from Gleaming's): every trainer of the
   game against a stock team at its level, one row per decision, a report of
   moves that failed, knock-outs not taken, heals and switches with a
   knock-out in hand, status moves used, battles that stall. It runs on a
   Crystal ROM in the cloud. **No change to the game.** Its report on
   Crystal's AI goes to gpicart, who picks what PRs 2 to 4 fix.
2. **Moves that cannot work.** No move that fails, no attack into an
   immunity, no second copy of what is already in place. Exact list from the
   report.
3. **Finish first, and the clauses.** No potion or switch with a knock-out
   in hand; a sleep clause; no hammering a move that keeps failing; residual
   damage (Toxic, Leech Seed) only when it pays; no Explosion at full HP.
4. **SHARP.** No coin flips where one branch plays better; status and
   set-up moves chosen by what they are worth in the damage race; switching
   with a reason and never in a loop.
5. **The human player and closing.** The simulator's player that switches,
   heals and sets up (Gleaming's `--policy human`), to measure what a stock
   player cannot. The split's categories and Moveset's new moves read
   through their `exports` when installed. Debug rows. README, CHANGELOG.
   As coded: `--policy human` (its own team per tier, potions, switches out
   of sleep and bad matchups, sleep and paralysis, set-up to +2); the
   replacement after a faint wraps the engine's `forcedReplacement`
   (IMPROVED by type, SHARP by the race); the split's categories through
   its `exports` in the three rules that ask a move's kind (Counter and
   Mirror Coat, Swagger, the screens); Moveset's moves needed nothing new
   (their damage goes through the `battle.damage` hook, their effects are
   Crystal's or left to Crystal's scoring). Debug: the AI tab (Last battle,
   What it did, Fight a boss). Measured in `ai-baseline.md`, "PR 5".

Each PR from 2 on reports its before and after from the simulator.

## gleaming_scaling

Gleaming's rules as they are: the reference is the mean of the player's
three highest levels; a boss's team goes up to reference + 2, an ordinary
trainer's to reference - 5, a wild table to reference - 10; every Pokemon
of a team by the same amount, at most 100, never down.

1. **Skeleton and LEVEL SCALING.** Options, the reference, bosses and all
   trainers through `trainer.party`. The boss list is read from the game's
   trainer classes (leaders, Elite Four, Champion, Red, the rival, Rocket
   executives). The first rival battle and the catching tutorial never
   scale. No evolution yet.
2. **Evolving on the way.** A raised Pokemon evolves when the raise crosses
   its level; stone, trade and happiness rows at fixed levels; one fixed
   target for a species with several; never with an Everstone. A raised row
   takes the new level's moves, keeping the moves the trainer was given.
3. **WILD SCALING and SCALE FROM.** Grass, caves, water, rods, Headbutt
   trees, Rock Smash rocks, the Bug-Catching Contest, scripted wild
   battles. Roamers and gifts are left alone.
4. **Trainers' bags and closing.** A raised team's potions go up with it.
   Debug rows (the reference, a test battle against any trainer). A driver
   through the game. README, CHANGELOG.
   As coded: in Crystal only 20 boss classes carry items, so the bags are
   the bosses'; a potion goes up to its team's step (Super 20, Hyper 40,
   Max 55, Full Restore 60), never down, only when the team was raised;
   empty bags stay empty (the difficulty mod's). A raised Berry is a Gold
   Berry from 30. Debug: the Scaling tab (reference, Preview a team with
   its bag and Fight, Wild here).

## gleaming_evs

A mod of its own: modern EVs (510 in total, 252 a stat) in place of stat
experience. It touches the stat formula, saves, vitamins and the summary
screen, and it needs a hand-typed table of what each of the 251 species
gives. Brainstorm, plan and thread of its own; it is listed here because the
difficulty mod cannot start without it.

## gleaming_difficulty

- **Normal** is Crystal.
- **Hard**: bosses with trained Pokemon (a share of the full spread that
  grows with the player's badges), their own teams, held items; ordinary
  trainers with items and fuller teams; the SHARP AI.
- **Ultra**: full spreads from the first gym, bosses always with six, and
  with `gleaming_scaling` installed bosses always at reference + 2 and
  ordinary teams of three at least.

Rules for every team, each one a test:

- **Legal.** Every move is one that species can have at that level in
  Crystal (level-up, TM and HM, egg, tutor), read from the game's own
  records. With Moveset installed, its lists.
- **EVs**: 510 in total, 252 a stat, never more.
- **Each boss keeps its iconic Pokemon** (Red's team changes moves, not
  species). The icons are a list in the mod.
- **Moves fit the stage** of the early gyms: power up to 60 until Bugsy,
  65 for Whitney, 80 for Morty, free after.
- **No luck items** (King's Rock, BrightPowder, Quick Claw, Focus Band).

Teams are a design, so **every wave's table goes to gpicart to review
before it is coded**, with its win rates from the simulator.

1. **Skeleton and the spreads.** Option, the boss list, the Hard and Ultra
   spread rule, SHARP asked from `gleaming_ai`, `tools/boss_report.sh`
   (every boss team as built, legality and EV checks).
   As coded: the boss list is gleaming_scaling's; the rival's first battle,
   the Battle Tower and link battles stay Crystal's. HARD's share by badges
   (gpicart): a third for Falkner and Bugsy, two thirds for Whitney, all
   of it from Morty; ULTRA all of it. The full spread is 252 in the side the
   Pokemon attacks with (its damaging moves' categories, gleaming_split's
   when installed), 252 in Speed (base 80 or more) or HP, 6 in the third;
   a slow wall with little attack, HP and its better defence. Defense,
   Speed and Special DVs go up with the share to 15; Attack stays 9 (gender
   and no shiny). `src/Legal.lua` reads level-up (whole line), TM/HM, tutor
   and egg lists; Crystal's own teams carry 13 moves it flags, all but two
   Gen 1 TMs from the Time Capsule (Rock Slide, Explosion, Mimic, Reflect,
   Body Slam, Bide), so the report lists them and fails only on EVs.
   `tools/ai_report.sh --difficulty` plays them: bosses that beat the
   stock team 6/49 on NORMAL (IMPROVED), 23/49 on HARD, 24/49 on ULTRA.
2. **Ordinary trainers.** Held items by class, a third Pokemon for short
   teams, unevolved Pokemon evolved by level, better moves from the legal
   list.
   As coded (`src/Trainers.lua`): every trainer that is not a boss, from
   one badge on (Sprout Tower and Routes 29 to 31 stay Crystal's).
   Evolving by level with gleaming_scaling's rules (`src/Evolve.lua`, a
   copy kept in step). Company as in Gleaming (`src/Company.lua`): HARD a
   hashed third of the one- and two-Pokemon teams get one more, ULTRA all
   of them up to three; from the map's wild table, Team Rocket's species
   for grunts and scientists, else a wild species of the team's main type;
   at the team's lowest level, first in the party; never the Kimono Girls.
   Sets (`src/Sets.lua`) only for rows Crystal fills from the level-up
   list (a row given moves keeps them): the line's level-up moves and, from
   two badges, ONE TM attack (no TM status moves, no HMs); new moves under
   the stage cap, 90 from four badges, free from eight; best attack, best
   of another type, a third type when worth half, one status move from a
   fixed list (sleep, paralysis, confusion, Toxic, Leech Seed, set-up,
   recovery, screens), then its old moves with Spite, Disable and the
   stat-drops last; no luck moves (evasion, accuracy drops, OHKO). Items
   (`src/Items.lua`) on bare slots: a Berry or its best attack's booster
   (a hash: a third Berries), Gold Berry, Leftovers on a wall (once a
   team) and the species items from four badges, MiracleBerry from six,
   Mint Berry with Rest; never Quick Claw, King's Rock, BrightPowder,
   Focus Band, Scope Lens or Lucky Punch. `tools/boss_report.sh
   --ordinary` builds the 493 ordinary teams: no move outside Crystal's
   rules that Crystal's own rows do not already have.
3. **Boss teams, wave 1**: the eight Johto leaders and the rival.
   As coded: `src/teams/johto.lua`, 26 teams (the rival's six battles
   after Cherrygrove, once per starter) and 113 Pokemon, reviewed by
   gpicart. Crystal's levels and team sizes; new species only Bugsy's
   Butterfree and Beedrill and Jasmine's Magneton and Skarmory. The early
   bosses' badges and power cap are `Teams.STAGES`; `boss_report.sh` fails
   on a written move over the cap. No move SHARP does not weigh (Protect,
   Mean Look, Mind Reader). HARD, five seeds: these bosses beat the stock
   player 107/130 (72 with Crystal's teams), the human player 83/130 (27);
   the rival from the Goldenrod Underground on wins nearly every time.
4. **Boss teams, wave 2**: the Elite Four, the Champion, the Rocket
   executives, the Kanto leaders and Red.
   As coded: `src/Teams.lua` (shared with wave 1) and
   `src/teams/league.lua`, 20 teams and 86 Pokemon, reviewed by gpicart
   (Bruno's Onix became Steelix; Crystal's species and levels otherwise).
   A written row's spread is the one the share scales; `boss_report.sh`
   fails on a move no rule gives in a written row. HARD, SHARP, three
   seeds: these bosses beat the stock player 43/60 (32 with Crystal's
   teams), the human player 33/60 (21).
5. **Ultra.** The Pokemon added to reach six, the ties to
   `gleaming_scaling`.
   As coded: `src/teams/ultra.lua`, reviewed by gpicart, 65 Pokemon for
   the 27 boss teams short of six (the rival's by prefix); `Teams.fill`
   puts them before the team's last Pokemon at its lowest level (after
   any raise), on ULTRA only. Same rules as the written teams, checked by
   `boss_report.sh` and `tests/teams_ultra_test.lua`. `gleaming_scaling`
   takes `exports.request(ask)` (as `gleaming_ai` does): ULTRA asks for
   BOSSES, so bosses are always at reference + 2; ordinary teams of three
   were PR 2's. ULTRA, SHARP, three seeds, 147 boss battles: the bosses
   beat the stock player 135 times (109 before), the human player 112
   (87); Falkner and Brock still lose to the human player.
6. **Moveset rows and closing.** The extra rows for Moveset's moves. Debug
   rows. A driver through one boss on each difficulty. README, CHANGELOG.
   As coded: with Moveset's lists, 74 Pokemon of the written teams (the
   rival's three counted) had a move no rule gave them, and the split made
   Gen 2's by-type sets wrong, so `src/teams/moveset.lua` (reviewed by
   gpicart) gives every boss team Moveset's moves, keyed like Ultra's
   extras and then by species; `Teams.movesFor` picks them when
   `gleaming_moveset` is installed with MOVESETS GLEAMING. Same rules,
   checked by `boss_report.sh` with Moveset in `--mods` and
   `tests/teams_moveset_test.lua`; one exception to a stage cap, chosen by
   gpicart: Whitney's Miltank has Play Rough (`Teams.CAP_EXCEPTIONS`).
   SHARP, the human player, three seeds, Moveset installed: HARD's bosses
   win 90 of 147 either way, ULTRA's 128 (112 with Crystal's moves). The
   debug menu's Difficulty tab (Boss spread, Boss moves, Preview a boss
   with Fight) and `tests/drivers/difficulty.lua` (Whitney on each
   DIFFICULTY, MOVESETS both ways, the tab by the pad).

## Order

1. `gleaming_ai` PR 1 and `gleaming_scaling` PR 1 start at once, in
   parallel. Neither depends on anything.
2. `gleaming_evs`: its brainstorm starts at once too, in its own thread.
3. `gleaming_difficulty` starts when `gleaming_ai` PR 4 and `gleaming_evs`
   are merged. Its PRs 2 to 4 run in parallel after its PR 1.

## Tests

- Unit tests on LuaJIT per mod, on the engine's real hook chain, no ROM.
- The simulator's numbers before and after, in each AI and team PR.
- Drivers on a Crystal ROM (in the cloud when they fit, as the debug mod's;
  else on gpicart's PC).
- A mod's tests never use another mod's folder: what a mod reads from
  another through `exports` is tested with a small fake.

## Out of this plan

- A release. The repository's Release stays on hold as agreed.
- Gleaming's rematch teams, special characters and its own rivals: Crystal
  does not have them.
- Shops that change with the difficulty.
