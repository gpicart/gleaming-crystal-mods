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
- **KO not taken**: free choices with a knock-out in hand (an attack that knocks out at the lowest roll, not Self-Destruct or Explosion, not Dream Eater on a target that is awake, not Future Sight) where the AI used another move.
- **Moves that did nothing**: "But it failed!", "It didn't affect" or an immunity ("It doesn't affect"). A miss is not counted, also when Crystal prints it as "But it failed!" (Disable, Foresight, Spite and Attract do).
- **Crystal's 1/4 miss**: Crystal makes a trainer's sleep, poison, paralysis and stat-down moves fail a quarter of the time by itself (`aiRandomFail` in the engine, from the status and stat-down commands). That is the game's rule, not the AI's choice, so it is counted on its own line and not as a move that did nothing.

The runs are deterministic: the same seed gives the same TSV.

## Crystal's AI, seeds 1, 2 and 3

Re-measured in PR 2, when the simulator stopped counting a miss printed as "But it failed!" as a move that did nothing, and Dream Eater on an awake target and Future Sight as knock-outs in hand. The other lines did not change.

| Measure | 1 | 2 | 3 |
| --- | --- | --- | --- |
| Battles (bosses) | 542 (49) | 542 (49) | 542 (49) |
| Free choices | 4754 | 4742 | 4668 |
| Non-damaging moves on a free choice | 25.2% | 24.9% | 25.0% |
| Attack-vs-status coin flips | 37.2% | 37.4% | 37.1% |
| KO not taken, every trainer | 22.8% | 24.3% | 25.4% |
| KO not taken, 1-2 badges | 23.1% | 28.6% | 30.2% |
| KO not taken, 3-4 badges | 29.7% | 29.9% | 29.4% |
| KO not taken, 5-7 badges | 23.6% | 24.8% | 25.0% |
| Moves that did nothing | 64 | 63 | 58 |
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

- **Bosses almost always take the knock-out** (10 of 339 missed, all of them Morty's Gengar using Dream Eater on an awake target, a miss). Ordinary trainers miss it 28% of the time (518 of 1847), half of those for a status move: most ordinary classes do not run Crystal's AGGRESSIVE layer, so an attack that knocks out ties with Tail Whip and a roll decides. Fishers, Hikers, Campers, Picnickers and Swimmers miss the most.
- **Moves that fail**: Foresight (22), Teleport (21, it never works against a trainer), Spite (20), Psych Up with nothing to copy (10), Disable with no move to disable (9), Focus Energy already in place (7), Snore while awake (7).
- **Dream Eater on an awake target**: 36 times, a sure miss (Morty's Gengar most of them).
- **Moves into an immunity**: Magnitude, Dig and Earthquake into a Flying type (56), Thunder Wave into a Ground type (6), Night Shade, Shadow Ball and Lick into a Normal type (7).
- **Self-Destruct and Explosion above half HP**: 167 of 204, from Bikers, Hikers and Rocket Grunts to Janine, Koga and the Rocket executives.
- **Rest at full HP**: Swimmers (70), Boarders (20), Skiers (13).
- **Status moves at a quarter HP or less**: Tail Whip, Growl, Leer, Screech, Sand-Attack when an attack would do more.
- **Heals and switches are rare and seldom wrong**: about a dozen of each per run, a few with a knock-out in hand; no switch loops, no stalled battle.

The TSVs of these runs are not kept in the repository (they are game data); run the report again to get them.

## PR 2: moves that cannot work

IMPROVED (and SHARP) sets aside every move that fails for sure in the battle as it stands, by the same state the engine reads when the move runs (`mods/gleaming_ai/src/Works.lua`); Crystal's AI, or the class's random pick, chooses among the rest. A move that only might fail (a miss, Crystal's quarter fail, Protect twice in a row) is left alone. When nothing the Pokemon out knows can work, the trainer switches to a bench Pokemon with an attack that works, whatever the class's switch style, and never sends back one this rule took out.

| Measure, CRYSTAL -> IMPROVED | 1 | 2 | 3 |
| --- | --- | --- | --- |
| Moves that did nothing | 64 -> 4 | 63 -> 2 | 58 -> 2 |
| of them into an immunity | 20 -> 0 | 29 -> 0 | 20 -> 0 |
| Status move on a target that already has one | 9 -> 0 | 3 -> 0 | 5 -> 0 |
| Self-healing moves above 75% HP | 47 -> 10 | 44 -> 22 | 40 -> 26 |
| Attack-vs-status coin flips | 37.2% -> 35.1% | 37.4% -> 35.2% | 37.1% -> 35.1% |
| Same status move three turns running | 60 -> 40 | 54 -> 42 | 52 -> 38 |
| Switches because nothing worked | 5 | 5 | 5 |
| Switches, all | 18 -> 24 | 18 -> 21 | 19 -> 28 |
| Switch loops | 0 | 0 | 0 |
| KO not taken, every trainer | 22.8% -> 25.1% | 24.3% -> 23.5% | 25.4% -> 25.1% |

- What is left are Protect and Endure failing on their own roll (2 to 4 a run).
- The moves set aside most, per run: a status move on a target that already has a status (about 450), a second screen, Mist, Focus Energy or Sandstorm (about 160), an immunity (about 170), a heal at full HP (about 120), Foresight with nothing to reveal (about 110), Splash and the like (about 80), Teleport (about 25).
- Knock-outs are not this PR's: the numbers move by a point or two either way because the battles go differently once the first move changes. PR 3 takes them on.
- The other switches are Crystal's own, in battles that now go differently.

## What PRs 2 to 4 fix

gpicart's pick (2026-12-08): every defect above, and the lessons of Gleaming Crystal's own AI work written again on Crystal's AI. Each rule is checked against this baseline. A rule that the stock player cannot provoke (it never switches, heals or sets up) is measured in PR 5 with the human player.

**PR 2, moves that cannot work** (IMPROVED and SHARP):

- An attack the target is immune to is dismissed (Magnitude, Dig and Earthquake into Flying, Thunder Wave into Ground, Ghost moves into Normal).
- A move that fails in this state is dismissed: Teleport against a trainer, Disable and Spite with no last move, Psych Up with nothing to copy, Foresight already in place or useless, Focus Energy a second time, Snore and Sleep Talk awake, a status on a target that already has one, a screen or Safeguard already up, Belly Drum at half HP or less.
- Counter and Mirror Coat read the move the player used last turn.
- When every move of the active Pokemon is dismissed, it switches to a bench Pokemon with an attack that can work, whatever the class's switch style (Gleaming #753).

**PR 3, finish first and the clauses** (IMPROVED and SHARP):

- A sure knock-out is taken, by every trainer, not only by the classes that run AGGRESSIVE.
- No potion and no switch with a knock-out in hand (Gleaming's AiFinishFirst, #820).
- A sleep clause: one sleeping Pokemon of the player's at a time, and a sleep move once per target (#824, #826).
- No hammering a move that failed twice in a row (#824).
- Toxic and Leech Seed only when the battle lasts long enough to pay.
- Self-Destruct and Explosion only when cornered: a third of HP or less, knocked out first anyway, or nothing else works, and worth it (Gleaming's AiSacrifice, #782). Destiny Bond only when moving first and about to fall.
- Self-healing moves not above three quarters of HP; Rest only when it saves the Pokemon.
- No status or stat-down move at a quarter of HP or less when an attack does more.
- Evasion boosts encouraged up to +2 and dismissed from +4; a Pokemon with +2 in a stat is not switched out for nothing (#782).
- No switch loops: a Pokemon switched in stays a turn, one switched out does not come back for three, at most two voluntary switches per player Pokemon (#787, #831).

**PR 4, SHARP** (Gleaming's Hard and Ultra AI, AiSharp and AiValue):

- No coin flips where one branch plays better: status and set-up moves are weighed by what they are worth in the damage race (a stat-down or a defensive boost only when it changes how many hits a knock-out takes).
- Sleep and paralysis valued by the matchup, not by a fixed chance; Swagger only with a reason.
- Losing the race to a set-up: from +1 the AI hits hardest, uses Roar, Haze or a stat-down, or switches to a Pokemon that knocks out the boosted one in two hits and survives (#901). Sucker Punch is not used again after the player baited it with a status move.
- Switching with a reason: the incoming Pokemon must take the player's shown moves well and keep more than half its HP.

The README says that the AI is better and what it takes into account, never these tactics.
