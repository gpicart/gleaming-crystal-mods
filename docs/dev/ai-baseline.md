# Crystal's trainer AI, measured

The baseline for `gleaming_ai` ([plan](ai-scaling-difficulty-plan.md), PR 1): what Crystal's own trainer AI does, as gen1recomp v0.4.7 plays it, before the mod changes anything. PRs 2 to 4 report their numbers against this one.

## How it is measured

    CRYSTAL_ROM=<your Crystal 1.1 ROM> tools/ai_report.sh --seed 1 --out before.tsv
    tools/ai_report.sh --ai improved --out after.tsv --base before.tsv

`tools/ai_audit.lua` runs inside the real game (`tools/driver.sh`), with only `gleaming_ai` installed, so the moves, the teams and the AI are Crystal's. Each of the 542 trainer battles of the game is fought once:

- **The trainer**: its team as the game builds it (through the `trainer.party` hook), its class's AI and items.
- **The player**: six Pokemon at the trainer's top level (Cyndaquil, Pidgey, Geodude, Mareep, Bellsprout and Poliwag, evolved by tier), with the moves Crystal gives them at that level and no stat experience. It always uses its strongest move and never switches or heals. Badges follow the trainer's level.
- **One row per enemy decision**: what it did, the score each of its moves got, the knock-outs it had at the lowest roll, what its move did.

The player is a punching bag on purpose: six Pokemon against teams of one to six. "AI wins" is low for that reason and is not the measure; the measure is what the AI chooses. A player that switches, heals and sets up comes in PR 5.

The report's lines:

- **Free choices**: turns where the AI chose among two or more moves with PP. A charging, locked or only move is not a choice.
- **Attack-vs-status coin flips**: free choices where an attack and a status move tied for the best score, so a roll picked.
- **KO not taken**: free choices with a knock-out in hand (an attack that knocks out at the lowest roll, not Self-Destruct or Explosion) where the AI used another move.
- **Moves that did nothing**: "But it failed!", "It didn't affect" or an immunity ("It doesn't affect"). A miss is not counted.
- **Crystal's 1/4 miss**: Crystal makes a trainer's sleep, poison, paralysis and stat-down moves fail a quarter of the time by itself (`aiRandomFail` in the engine, from the status and stat-down commands). That is the game's rule, not the AI's choice, so it is counted on its own line and not as a move that did nothing.

The runs are deterministic: the same seed gives the same TSV.

## Crystal's AI, seeds 1, 2 and 3

| Measure | 1 | 2 | 3 |
| --- | --- | --- | --- |
| Battles (bosses) | 542 (49) | 542 (49) | 542 (49) |
| Free choices | 4754 | 4742 | 4668 |
| Non-damaging moves on a free choice | 25.2% | 24.9% | 25.0% |
| Attack-vs-status coin flips | 37.2% | 37.4% | 37.1% |
| KO not taken, every trainer | 22.3% | 23.6% | 24.5% |
| KO not taken, 1-2 badges | 23.1% | 28.6% | 30.2% |
| KO not taken, 3-4 badges | 28.6% | 27.5% | 25.9% |
| KO not taken, 5-7 badges | 23.0% | 24.8% | 24.8% |
| Moves that did nothing | 70 | 75 | 62 |
| of them into an immunity | 20 | 29 | 20 |
| Crystal's 1/4 miss | 136 | 112 | 132 |
| Self-Destruct / Explosion | 71 | 64 | 69 |
| of them above half HP | 58 | 49 | 60 |
| Self-healing moves above 75% HP | 47 | 44 | 40 |
| Status moves at a quarter HP or less | 219 | 208 | 213 |
| Same status move three turns running | 60 | 54 | 52 |
| Sleep moves used, healthy target | 15.7% | 20.1% | 18.4% |
| Paralysis used, healthy target | 40.3% | 32.5% | 32.3% |
| Status move on a target that already has one | 9 | 3 | 5 |
| Heal items (with a KO in hand) | 12 (4) | 10 (2) | 12 (2) |
| Switches (with a KO in hand) | 18 (4) | 18 (3) | 19 (1) |
| Switch loops | 0 | 0 | 0 |
| Stalled battles (80 turns) | 0 | 0 | 0 |

Over the three seeds together:

- **Bosses always take the knock-out** (0 of 341 missed). Ordinary trainers miss it 27% of the time (500 of 1848), half of those for a status move: most ordinary classes do not run Crystal's AGGRESSIVE layer, so an attack that knocks out ties with Tail Whip and a roll decides. Fishers, Hikers, Campers, Picnickers and Swimmers miss the most.
- **Moves that fail**: Disable with no move to disable (31), Foresight (22), Teleport (21, it never works against a trainer), Spite (20), Psych Up with nothing to copy (10), Focus Energy already in place (7), Snore while awake (7).
- **Moves into an immunity**: Magnitude, Dig and Earthquake into a Flying type (56), Thunder Wave into a Ground type (6), Night Shade, Shadow Ball and Lick into a Normal type (7).
- **Self-Destruct and Explosion above half HP**: 167 of 204, from Bikers, Hikers and Rocket Grunts to Janine, Koga and the Rocket executives.
- **Rest at full HP**: Swimmers (70), Boarders (20), Skiers (13).
- **Status moves at a quarter HP or less**: Tail Whip, Growl, Leer, Screech, Sand-Attack when an attack would do more.
- **Heals and switches are rare and seldom wrong**: about a dozen of each per run, a few with a knock-out in hand; no switch loops, no stalled battle.

The TSVs of these runs are not kept in the repository (they are game data); run the report again to get them.
