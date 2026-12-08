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
- **KO not taken**: free choices with a knock-out in hand (an attack that knocks out at the lowest roll, not Self-Destruct or Explosion, not Dream Eater on a target that is awake, not Future Sight, not a move that charges first such as Dig) where the AI used another move. Since PR 3 a class with no AI flags (it picks at random) and a move the mod chose on its own count as free choices too.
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

## PR 3: finish first and the clauses

IMPROVED (and SHARP), every trainer class, also the ones that pick at random (`mods/gleaming_ai/src/Clauses.lua`, `Switches.lua`, `Record.lua`, `Hits.lua`):

- A knock-out in hand is taken: the damage at the lowest roll, read with the battle's own formula (stages, badges, burn, held items, weather, screens), no critical. Among several, one with no recoil, recharge or rampage, one with priority when the trainer is the slower, then the surest.
- No switch and no item with a knock-out in hand, unless a move the player has shown knocks the trainer's Pokemon out before it moves.
- Set aside for now: a sleep move while another of the player's Pokemon sleeps from the trainer, or on one it put to sleep before; a status move that failed twice in a row; Toxic, Poison and Leech Seed when the trainer knocks out in two hits anyway or falls to two of the player's; Self-Destruct and Explosion unless cornered (a third of the HP or less, the player's shown move knocks it out first, or nothing else works), not when the user is the last and the player has more, not when it does less than half; Destiny Bond unless faster and about to fall; Recover and the like above three quarters; Rest unless at a third, or at three quarters with poison, burn or the player's threat taking the rest in two hits; a status or stat-down move at a quarter of the HP or less while an attack does damage; evasion past +2 while an attack does damage. When that would leave nothing, the list stays as PR 2 left it.
- Crystal's own switch, same rolls, with guards: +2 or more in raised stages stays in; a Pokemon switched in stays a turn; the one switched out does not come back for three turns; two voluntary switches per Pokemon of the player's. Perish Song at one and the player's shown knock-out lift them.

The simulator changed with this PR (above): random-pick classes and the mod's own picks are free choices now, and Dig, Fly and the other charge moves are not knock-outs. So all three columns below are measured again with the same simulator.

| Measure, CRYSTAL / PR 2 / PR 3 | 1 | 2 | 3 |
| --- | --- | --- | --- |
| Free choices | 4860 / 4632 / 4693 | 4828 / 4789 / 4829 | 4747 / 4756 / 4658 |
| KO not taken, every trainer | 24.3% / 26.2% / 2.5% | 24.6% / 24.0% / 3.2% | 26.1% / 25.5% / 3.2% |
| KO not taken, 1-2 badges | 26.3% / 33.5% / 0.5% | 28.3% / 24.5% / 2.5% | 31.1% / 36.0% / 0.0% |
| KO not taken, 3-4 badges | 30.3% / 24.6% / 3.6% | 29.5% / 30.9% / 2.8% | 30.0% / 21.9% / 2.7% |
| KO not taken, 5-7 badges | 24.9% / 27.2% / 4.3% | 26.1% / 26.6% / 4.5% | 25.7% / 27.3% / 6.6% |
| Non-damaging moves on a free choice | 25.9% / 24.1% / 19.7% | 25.2% / 24.9% / 20.3% | 25.4% / 23.8% / 19.7% |
| Attack-vs-status coin flips | 38.6% / 36.4% / 29.6% | 38.5% / 36.2% / 29.3% | 38.2% / 36.4% / 29.1% |
| Self-Destruct / Explosion | 71 / 71 / 40 | 64 / 68 / 38 | 69 / 67 / 45 |
| of them above half HP | 58 / 59 / 4 | 49 / 56 / 4 | 60 / 51 / 3 |
| Self-healing moves above 75% HP | 47 / 10 / 0 | 44 / 22 / 0 | 40 / 26 / 0 |
| Status moves at a quarter HP or less | 233 / 196 / 70 | 218 / 232 / 91 | 220 / 217 / 69 |
| Same status move three turns running | 60 / 40 / 31 | 54 / 42 / 27 | 52 / 38 / 25 |
| Heal items (with a KO in hand) | 12 (4) / 9 (1) / 11 (1) | 10 (2) / 9 (2) / 10 (1) | 12 (2) / 11 (1) / 10 (1) |
| Switches (with a KO in hand) | 18 (4) / 24 (5) / 21 (2) | 18 (3) / 21 (2) / 21 (1) | 19 (1) / 28 (8) / 24 (3) |
| Switch loops | 0 | 0 | 0 |
| AI wins | 11 / 11 / 19 | 9 / 10 / 15 | 11 / 13 / 12 |

- The knock-outs still "not taken" are the simulator and the mod reading damage differently: the mod counts the player's badge boosts, both hits of Double Kick, Dragon Rage's fixed 40 and the priority of Quick Attack, and picks the knock-out with no drawback (Dragon Rage over Thrash, Double Kick over Jump Kick). Bosses take every one but two over the three seeds (365 in hand).
- The heals and switches left with a knock-out in hand are the exception: the player's shown move knocks the trainer's Pokemon out first (Rival's Magneton against a Typhlosion's Flame Wheel).
- The Self-Destructs and Explosions above half HP are the same exception: Koga's Forretress against a Typhlosion, a Graveler against a Poliwhirl's Water Gun.
- The status moves still used at a quarter HP are those of Pokemon with no attack that does damage, and healing, Protect and Endure, which this rule leaves alone.
- Set-up moves used three turns running (Harden, Defense Curl, Tail Whip) are left: weighing set-up is SHARP's, PR 4.
- The sleep clause, the switch guards and Rest's threat reading barely show here because the stock player never switches or sets up; PR 5's player measures them.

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
- Evasion boosts stop at +2 while an attack does damage (the plan said encouraged up to +2 and dismissed from +4; built as a cut at +2, since a nudge only reaches the classes Crystal scores); a Pokemon with +2 in its raised stages is not switched out for nothing (#782).
- No switch loops: a Pokemon switched in stays a turn, one switched out does not come back for three, at most two voluntary switches per player Pokemon (#787, #831).

**PR 4, SHARP** (Gleaming's Hard and Ultra AI, AiSharp and AiValue):

- No coin flips where one branch plays better: status and set-up moves are weighed by what they are worth in the damage race (a stat-down or a defensive boost only when it changes how many hits a knock-out takes).
- Sleep and paralysis valued by the matchup, not by a fixed chance; Swagger only with a reason.
- Losing the race to a set-up: from +1 the AI hits hardest, uses Roar, Haze or a stat-down, or switches to a Pokemon that knocks out the boosted one in two hits and survives (#901). Sucker Punch is not used again after the player baited it with a status move.
- Switching with a reason: the incoming Pokemon must take the player's shown moves well and keep more than half its HP.

The README says that the AI is better and what it takes into account, never these tactics.
