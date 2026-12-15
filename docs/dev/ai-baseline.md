# Crystal's trainer AI, measured

The baseline for `gleaming_ai` ([plan](ai-scaling-difficulty-plan.md), PR 1): what Crystal's own trainer AI does, as gen1recomp v0.4.7 plays it, before the mod changes anything. PRs 2 to 4 report their numbers against this one.

## How it is measured

    CRYSTAL_ROM=<your Crystal 1.1 ROM> tools/ai_report.sh --seed 1 --out before.tsv
    tools/ai_report.sh --ai improved --out after.tsv --base before.tsv

`tools/ai_audit.lua` runs inside the real game (`tools/driver.sh`), with only `gleaming_ai` installed, so the moves, the teams and the AI are Crystal's. Each of the 542 trainer battles of the game is fought once:

- **The trainer**: its team as the game builds it (through the `trainer.party` hook), its class's AI and items.
- **The player**: six Pokemon at the trainer's top level (Cyndaquil, Pidgey, Geodude, Mareep, Bellsprout and Poliwag, evolved by tier), with the moves Crystal gives them at that level and no stat experience. It always uses its strongest move and never switches or heals. Badges follow the trainer's level.
- **One row per enemy decision**: what it did, the score each of its moves got, the knock-outs it had at the lowest roll, what its move did.

The player is a punching bag on purpose: six Pokemon against teams of one to six. "AI wins" is low for that reason and is not the measure; the measure is what the AI chooses. A player that sets up came in PR 4 (`--policy setup`); one that switches, heals, puts to sleep and sets up in PR 5 (`--policy human`).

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
- Set aside for now: a sleep move while another of the player's Pokemon sleeps from the trainer, or on one it put to sleep before; a status move that failed twice in a row; Toxic, Poison and Leech Seed when the trainer knocks out in two hits anyway or falls to two of the player's; Self-Destruct and Explosion unless cornered (a third of the HP or less, the player's shown move knocks it out first, or nothing else works), not when the user is the last and the player has more, not when it does less than half; Destiny Bond unless faster and about to fall; Recover and the like above three quarters; Rest unless at a third, or at three quarters with poison, burn or the player's threat taking the rest in two hits; a status or stat-down move at a quarter of the HP or less while an attack does damage; evasion past +2 while an attack does damage; a stat-down move (Flash, Kinesis, Sand-Attack, Growl...) once the player's stat is at -2 or lower while an attack does damage. When that would leave nothing, the list stays as PR 2 left it.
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

## PR 4: SHARP

SHARP only (`mods/gleaming_ai/src/Value.lua`, `Sharp.lua`, and SHARP's half of `Switches.lua`), on top of IMPROVED:

- **The damage race.** For each decision the AI counts the hits its Pokemon needs to knock the player's out (its best attack at the lowest roll) and the hits the player's needs the other way (the player's shown moves at the highest roll, plus one assumed move of each of the player's types it has not shown an attack of, 40 to 90 power by level, while fewer than four moves are shown).
- **No coin flips where one branch plays better.** A status or stat move costs the turn an attack would have used, so it is taken when it moves the race by two hits or more (a boost of its own or a drop of the player's up to two stages; a defensive boost or Growl when the player's threat is of that kind), and set aside otherwise. Sleep when two hits do not knock out; paralysis when the player is faster or the race is long; Toxic, Leech Seed, confusion and Attract on a long race; Swagger only on a Pokemon that has shown special attacks alone; a screen when it holds two more hits; Recover when the HP it gives back holds two more hits than the trainer has (one that only trades with the player's hit stalls); Protect and Endure not twice in a row; Focus Energy and Spite never while an attack works; Disable on the player's strongest shown attack while it wins the race; Lock-On and Mind Reader only with a one-hit knock-out move. Otherwise the attack worth the most this turn (damage at the lowest roll, no more than the HP left, times its chance to hit; Hyper Beam, recoil, rampage and Self-Destruct cut). What is left to Crystal's scoring is moves of equal worth and moves this does not judge (Protect, Substitute, Spikes, weather, Mean Look...).
- **Losing the race to a set-up** (Gleaming #901). The player at +2 in Attack, Sp. Atk or Speed (+1 right after a set-up move) and the trainer's best attack taking less than half its HP: the first answer the Pokemon carries, when it moves first or lives through the boosted hit: sleep, Toxic, Leech Seed, paralysis on raised Speed; Encore right after the set-up move; Haze; Roar and Whirlwind only from behind (they fail moving first in Crystal); a stat-down on the raised stat; Perish Song with a bench. With none, above a third of its HP, it switches to a bench Pokemon that knocks the boosted one out in two hits or carries an answer, and lives through the hits it takes coming in (PR 3's guards still hold).
- **Switching with a reason.** Crystal's switch goes ahead only to a Pokemon that keeps more than half its HP against the player's threat and takes it better than the one out; when Crystal's pick does not, the one that does, the least hurt first; with none, the trainer stays.
- **Sucker Punch** (Gleaming Moveset's) is not used again against a Pokemon that made it fail, while another attack does damage.

Deviations from the plan: the replacement after a faint is still Crystal's (the first able Pokemon in the party: gen1recomp has no hook for it; PR 5 wraps the engine's method); Agility and the other Speed boosts are never worth the turn by this count (moving first is worth a hit, not two).

The simulator got a second player, `--policy setup` (`AUDIT_POLICY`): a fixed team that raises its Attack, Sp. Atk or Speed while above half HP and under +6, then attacks (Scizor and Marowak with Swords Dance, Venusaur with Growth, Dragonite with Agility). The report counts the enemy's decisions against a boosted player and how many answered it (a switch, a sleep, paralysis, Toxic, Leech Seed, Haze, Roar, Encore, Perish Song or a stat-down of the raised stat). A status move "in the set" now counts every free choice whose Pokemon knows it (SHARP's own picks record no scores of the other moves).

Stock player, CRYSTAL / IMPROVED / SHARP:

| Measure | 1 | 2 | 3 |
| --- | --- | --- | --- |
| Attack-vs-status coin flips | 38.6% / 29.6% / 2.4% | 38.5% / 29.3% / 2.3% | 38.2% / 29.1% / 2.2% |
| Non-damaging moves on a free choice | 25.9% / 19.7% / 16.7% | 25.2% / 20.3% / 16.6% | 25.4% / 19.7% / 16.1% |
| KO not taken | 24.3% / 2.5% / 1.8% | 24.6% / 3.2% / 2.7% | 26.1% / 3.2% / 2.6% |
| Moves that did nothing | 64 / 2 / 0 | 63 / 3 / 0 | 58 / 2 / 1 |
| Same status move three turns running | 60 / 31 / 12 | 54 / 27 / 14 | 52 / 25 / 13 |
| Status moves at a quarter HP or less | 233 / 70 / 26 | 218 / 91 / 26 | 220 / 69 / 26 |
| Sleep used, healthy target | 18.4% / 18.9% / 63.8% | 19.6% / 18.2% / 61.5% | 18.0% / 22.9% / 59.9% |
| Paralysis used, healthy target | 40.2% / 32.1% / 55.7% | 32.3% / 37.6% / 57.0% | 32.8% / 26.1% / 59.6% |
| Self-Destruct / Explosion (above half HP) | 71 (58) / 40 (4) / 42 (4) | 64 (49) / 38 (4) / 39 (3) | 69 (60) / 45 (3) / 40 (3) |
| Switches (the turn after a switch) | 18 (0) / 21 (0) / 20 (0) | 18 (0) / 21 (0) / 18 (0) | 19 (0) / 24 (0) / 24 (0) |
| Stalled battles (80 turns) | 0 / 0 / 0 | 0 / 0 / 1 | 0 / 0 / 1 |
| AI wins | 11 / 19 / 25 | 9 / 15 / 21 | 11 / 12 / 30 |
| Player knock-outs per battle | 1.39 / 1.5 / 1.86 | 1.4 / 1.54 / 1.77 | 1.4 / 1.46 / 1.91 |

Set-up player, CRYSTAL / IMPROVED / SHARP:

| Measure | 1 | 2 | 3 |
| --- | --- | --- | --- |
| Decisions facing a boosted player | 3208 / 3367 / 3390 | 3284 / 3336 / 3353 | 3258 / 3441 / 3375 |
| of them answered | 247 / 252 / 357 | 264 / 273 / 416 | 254 / 285 / 379 |
| of them facing +6 | 1446 / 1401 / 1294 | 1391 / 1431 / 1315 | 1427 / 1480 / 1316 |
| Switches | 8 / 16 / 45 | 6 / 20 / 40 | 12 / 23 / 40 |
| Attack-vs-status coin flips | 26.0% / 25.9% / 2.9% | 27.7% / 24.5% / 3.2% | 26.7% / 25.4% / 4.1% |
| Same status move three turns running | 124 / 76 / 45 | 117 / 83 / 51 | 118 / 95 / 53 |
| AI wins | 16 / 17 / 37 | 22 / 25 / 27 | 20 / 24 / 38 |
| Player knock-outs per battle | 0.32 / 0.4 / 0.58 | 0.39 / 0.42 / 0.51 | 0.36 / 0.43 / 0.54 |

- The coin flips left are moves SHARP does not judge (Protect, Substitute, Lock-On with no one-hit move...) tied with an attack in Crystal's scoring.
- Sleep and paralysis go up on purpose: on a long race they are worth the turn.
- The status moves three turns running that are left are mostly misses (Crystal's quarter fail and accuracy) followed by the same move, and the Pokemon with nothing else (Metapod, Kakuna).
- Against the set-up player the answers go up by about half and the battles that reach +6 down by a tenth. Most of Crystal's trainers carry no answer at all: their Pokemon has nothing but attacks, and a bench Pokemon that would win the race seldom survives coming in against +2 and more. SHARP hits hardest then.
- The Self-Destructs and Explosions above half HP against the set-up player are PR 3's "cornered" rule: a boosted Pokemon knocks the trainer's out before it moves.
- The two stalled battles are the stock player's: a Flaaffy or Weepinbell using Growl or a powder every turn, against a Steelix or an Onix whose attacks ran out of PP after Growl took its Attack to -6. SHARP's longer battles reach the 80 turns.
- With Gleaming Split and Gleaming Moveset installed (seed 1, set-up player): coin flips 21.5% -> 4.1%, answers 163 -> 298, battles at +6 1337 -> 1162, AI wins 35 -> 47. Sucker Punch failed into a set-up move five times: four were its first use against that Pokemon, and the fifth was an Ariados whose only other attack, Poison Jab, cannot touch Scizor, so it stayed (the rule is in `tests/sharp_test.lua`).

## PR 5: the human player and closing

**The replacement after a faint** (IMPROVED and SHARP, `mods/gleaming_ai/src/Replace.lua`). gen1recomp sends the party's first able Pokemon and has no hook for the choice, so `Battle:forcedReplacement` is wrapped (`src/Patch.lua`, permission `engine_internals`, as the other mods of this repository do) and, on the enemy's side, handed another index:

- IMPROVED: the bench Pokemon whose working attacks hit the player's Pokemon hardest by type, then the one that takes its types best (the pick PR 2 makes when nothing works); the party's order on a tie.
- SHARP: by the damage race. Against a player at +2 or more, a Pokemon that takes the race over (PR 4's rule); otherwise one that wins it (knocks the player's out in fewer hits than it takes, or as many moving first), the quickest knock-out first; with none, the one the player's threat hurts least.
- CRYSTAL, wild battles, the Battle Tower and link battles keep the engine's pick, and so does the replacement when both Pokemon fainted together (the trainer would be choosing after seeing the player's).

**Gleaming Split's categories** are read through its `exports` (`src/Category.lua`) in the three rules that ask a move's kind: Counter and Mirror Coat against the player's last move, Swagger (only against a special attacker), Reflect and Light Screen. The damage itself already followed the split: `src/Hits.lua` goes through the `battle.damage` hook. Gleaming Moveset needed nothing new: its moves' damage goes through the same hook, their effects are Crystal's (Will-O-Wisp is `EFFECT_BURN`, the fangs and recoil moves are Crystal's hits) or are left to Crystal's scoring (Trick Room, Toxic Spikes, Hail, Trick), and Sucker Punch has had its own rule since PR 4.

**Debug rows** (`src/Debug.lua`, `src/Log.lua`): with Gleaming Debug installed, an AI card on its Mods page: Last battle (every decision of the last trainer battle, the turn, the Pokemon, what it did and the rules that decided it, read from the layers' counters before and after each call), What it did (the counters since the game started, a tab per layer) and Fight a boss. The same log is `exports.log()`. Driver: `mods/gleaming_ai/tests/drivers/debug.lua`.

**The human player**, `--policy human` (`AUDIT_POLICY`): the stock species with moves a player picks (a sleep or paralysis move, a set-up move and coverage on each team, `HUMAN_TEAMS` in `tools/ai_audit.lua`), reading only what a player sees. Each turn: a potion at a third of HP or less (two per battle, by tier); a switch when its Pokemon sleeps or is weak to a type of the trainer's and a bench Pokemon above half HP takes both types at neutral or better (twice per trainer Pokemon at most, never two turns running); a sleep or paralysis move once per trainer Pokemon; a set-up move to +2 above two thirds of HP; else its strongest attack. After a faint it sends the Pokemon that hits hardest. The potion is applied before the trainer chooses, as the game's bag does. New report lines: the player's switches and potions, sleep moves while a benched Pokemon of the player's sleeps (the sleep clause) and into one that slept before, a replacement's first turn (how many fell on it), Sucker Punch used, failed and used again on the Pokemon that made it fail.

Human player, CRYSTAL / IMPROVED / SHARP, PR 4 -> PR 5 (the mod of PR 4 measured with this simulator):

| Measure | 1 | 2 | 3 |
| --- | --- | --- | --- |
| Replacements that fell on their first turn (of ~715) | 117 / 97 -> 76 / 100 -> 73 | 119 / 103 -> 100 / 95 -> 79 | 114 / 106 -> 86 / 100 -> 82 |
| Trainer switches | 22 / 37 -> 16 / 33 -> 18 | 39 / 38 -> 14 / 31 -> 19 | 25 / 33 -> 13 / 21 -> 16 |
| KO not taken | 24.5% / 5.2% -> 1.8% / 3.3% -> 4.7% | 28.9% / 3.6% -> 7.3% / 4.2% -> 4.4% | 29.7% / 7.8% -> 5.1% / 4.5% -> 2.3% |
| Attack-vs-status coin flips | 38.5% / 33.4% -> 34.0% / 2.7% -> 3.2% | 38.7% / 32.8% -> 33.2% / 2.7% -> 2.9% | 38.5% / 32.4% -> 33.0% / 2.9% |
| Self-Destruct / Explosion above half HP | 74 / 15 -> 12 / 22 -> 6 | 75 / 17 -> 8 / 27 -> 10 | 70 / 18 -> 6 / 22 -> 9 |
| Sleep while a benched player Pokemon sleeps | 13 / 1 / 1 | 12 / 5 -> 0 / 1 -> 4 | 12 / 3 -> 2 / 0 -> 1 |
| Sleep into a Pokemon that slept before | 3 / 0 / 0 -> 1 | 0 / 5 -> 0 / 1 -> 7 | 3 / 5 -> 2 / 0 -> 2 |
| Decisions facing a boosted player | 300 / 321 -> 338 / 350 -> 439 | 319 / 323 -> 371 / 403 -> 398 | 275 / 310 -> 319 / 366 -> 435 |
| of them answered | 9 / 15 -> 11 / 16 -> 27 | 12 / 9 -> 10 / 20 -> 23 | 6 / 10 -> 13 / 16 -> 28 |
| Switch loops (the turn after a switch, 3+ against one Pokemon) | 0 | 0 | 0 |
| Stalled battles | 0 | 0 | 0 |
| AI wins | 3 / 2 / 5 | 4 / 5 -> 4 / 7 -> 6 | 2 / 3 / 7 -> 3 |
| Player knock-outs per battle | 0.42 / 0.38 -> 0.41 / 0.53 -> 0.6 | 0.39 / 0.44 -> 0.42 / 0.56 -> 0.58 | 0.36 / 0.38 -> 0.39 / 0.53 -> 0.5 |

Stock player, same order:

| Measure | 1 | 2 | 3 |
| --- | --- | --- | --- |
| Replacements that fell on their first turn | 96 / 70 -> 60 / 71 -> 55 | 95 / 63 -> 57 / 74 -> 63 | 107 / 70 -> 60 / 67 -> 64 |
| Trainer switches | 18 / 21 -> 11 / 20 -> 12 | 18 / 21 -> 10 / 18 -> 10 | 19 / 24 -> 12 / 24 -> 20 |
| KO not taken | 24.3% / 2.5% -> 2.4% / 1.8% -> 2.4% | 24.6% / 3.2% -> 4.3% / 2.7% -> 2.2% | 26.1% / 3.2% -> 3.7% / 2.6% -> 2.1% |
| AI wins | 11 / 19 -> 23 / 25 -> 32 | 9 / 15 -> 21 / 21 -> 27 | 11 / 12 -> 22 / 30 -> 32 |
| Player knock-outs per battle | 1.39 / 1.5 -> 1.59 / 1.86 -> 1.9 | 1.4 / 1.54 -> 1.55 / 1.77 -> 1.87 | 1.4 / 1.46 -> 1.6 / 1.91 -> 1.86 |

- The replacement is the change that shows: fewer trainer Pokemon fall before they act, and fewer switches are needed afterwards (a Pokemon that suits the battle is already out). Against the stock player the AI wins about a third more battles.
- The human player is strong on purpose (it plays its matchups, heals and sleeps): the AI rarely wins against it, and what is measured is what the AI chooses.
- The sleep clause holds: every sleep move against a benched sleeper or into a Pokemon that slept before, on all three seeds, is Psychic Greg's lone Drowzee, whose only working move is Hypnosis (Dream Eater on an awake target and Disable with nothing to disable are set aside, and it has no bench). The clauses give way when nothing else works, by design.
- The switch guards hold against a player that switches: no switch the turn after a switch, never three against one Pokemon.
- KO not taken moves with the small count (a few hundred knock-outs in hand); the misses left are the simulator's damage reading against the mod's (Dragon Rage and Sonic Boom read as their power, Double Kick as one hit, Hyper Beam's recharge cut).
- With Gleaming Split and Gleaming Moveset (seed 1, human player): Sucker Punch used / failed / used again on the Pokemon that made it fail: CRYSTAL 42 / 8 / 10, IMPROVED 27 / 5 / 5, SHARP 6 / 1 / 0. The PR 4 rule, measured in a battle at last.

## Abilities (Gleaming Abilities pull request 11)

With Gleaming Abilities installed, IMPROVED and SHARP read abilities
(`mods/gleaming_ai/src/Ability.lua`): a move the player's ability stops or
absorbs is dismissed in `src/Works.lua` (IMPROVED once the ability's line
was shown in the battle, SHARP always; the trainer's own abilities always),
the player's threat reads zero into the trainer's own absorbing ability and
Sturdy at full HP is no one-hit knock-out (`src/Hits.lua`), a bench Pokemon
with Intimidate reads the player's Attack a stage lower (`src/Value.lua`,
and a tie-break in `Works.bestBench`), the damage reads the weather after
Cloud Nine, a weather move under a known Cloud Nine is dismissed, the
player's Shadow Tag, Arena Trap and Magnet Pull count as trapped, and Mean
Look is not used while the trainer's own trapping ability holds.
Gleaming Abilities' own layer on Crystal's AI (its pull request 9) works
only at CRYSTAL.

Measured with `tools/ai_report.sh --mods "gleaming_ai gleaming_abilities"
--player abilities`, a team whose abilities stop moves (Volt Absorb,
Levitate, Flash Fire, Water Absorb, Insomnia, Soundproof by tier), before
(gleaming_ai at main) and after, seeds 1, 2 and 3:

| | seed 1 | seed 2 | seed 3 |
| --- | --- | --- | --- |
| IMPROVED, moves the player's ability stopped | 333 -> 107 | 355 -> 100 | 320 -> 99 |
| of them after the ability was shown | 226 -> 6 | 242 -> 4 | 221 -> 3 |
| SHARP, moves the player's ability stopped | 390 -> 29 | 416 -> 14 | 404 -> 27 |
| of them after the ability was shown | 295 -> 26 | 313 -> 11 | 305 -> 24 |
| IMPROVED, player KOs per battle | 0.87 -> 0.95 | 0.91 -> 0.92 | 0.90 -> 0.92 |
| SHARP, player KOs per battle | 1.09 -> 1.13 | 1.07 -> 1.18 | 1.04 -> 1.20 |
| IMPROVED, KO not taken % | 5.9 -> 2.5 | 6.7 -> 2.6 | 2.7 -> 3.1 |
| SHARP, KO not taken % | 2.6 -> 2.7 | 2.8 -> 4.0 | 5.4 -> 2.3 |
| CRYSTAL (pull request 9's layer), stopped / after shown | 110 / 8 | 112 / 5 | 116 / 7 |

What is left after the ability was shown is a trainer's Pokemon with
nothing else that works and no bench to switch to (a lone Poliwag with
Bubble against Water Absorb, a Drowzee whose Hypnosis meets Insomnia):
then Crystal's own list stands, as for any Pokemon with nothing that works.
The audit counts a move stopped only when it was used (not on a recharge
turn) and no longer counts a move the player's ability stops as a
knock-out in hand. With the stock team and Gleaming Abilities installed
(seed 1) the stopped moves go 22 -> 9 on IMPROVED (14 -> 0 after shown) and
26 -> 0 on SHARP. Without Gleaming Abilities the TSV is byte for byte the
one before (seed 1, IMPROVED and SHARP, stock team).

Intimidate decides only between bench Pokemon that hit and take alike, so
the trainers' replacements with Intimidate barely move (about 12 per run
either way); its effect is in the unit tests (`tests/ability_test.lua`).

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

## The gaps plan (docs/dev/ai-gaps-plan.md), measured

gpicart's pick (2026-12-15): port what Gleaming Crystal's HARD AI did and the mods did not. Simulator, SHARP, HARD, human policy, mods gleaming_ai + gleaming_evs + gleaming_difficulty, seeds 1 to 3, before and after each PR.

- PR 1 switches (#346): voluntary switches 32 -> 97, 87, 102 (about 70 per seed from "KO coming", "no attack touches" at most 1); "switched in and fell before acting" 0; no switch loops; player knock-outs per battle flat. AI wins 66 -> 57, 59 -> 56, 63 -> 53, within the noise of a change in random draws (the matchup rule alone, one more switch, moved wins by 5 to 7).
- PR 2 wild AI (#348): the trainer simulator does not play wild battles; its TSVs are byte-identical. Driver: a real Lugia from its script plays as a static on SHARP; an alpha Golem used Explosion or Self-Destruct 0 times in 32 turns against 4 of 5 for a plain one.
- PR 3 heals in danger (#347): HARD heal items 34/41/43 -> 34/41/36, heals with a KO in hand 2/10/15 -> 2/11/7; NORMAL (IMPROVED) 8/8/12 -> 6/7/8. Poison follow-ups fire 0 to 1 times per seed: Crystal's sets rarely pair Toxic with Protect, a healing move or Substitute (Laser's Umbreon and two HARD league Pokemon do).
- PR 4 small rules: "low HP: attack instead" 251/227/224, "low HP: stops the hit" 24/25/18 per seed; status moves at a quarter of HP or less 16/14/14 -> 20/24/12 (the stoppers). Spikes and Sucker Punch rules do not fire: no Crystal trainer in the run carries them. AI wins 57 -> 59, 56 -> 56, 53 -> 55; bosses 30 -> 29, 29 -> 26, 30 -> 32; player knock-outs per battle 1.47/1.51/1.47 -> 1.50/1.44/1.52. All within noise.

The AI plays smarter on SHARP, but the simulator cannot show it as measurably harder: win counts move within noise.
