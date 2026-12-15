# Plan: the rest of Gleaming Crystal's trainer AI in gleaming_ai

The owner asked whether `gleaming_ai` has Gleaming Crystal's switch rule: a
trainer sends in another Pokemon when it is about to be knocked out or
plays at a clear disadvantage. It has part of it. A layer-by-layer review of
the cart's AI against the mod also found a few smaller rules that never
came over. This plan brings all of them over (the owner's pick: everything,
the small rules too).

Status: proposed. Merging this pull request is gpicart's OK to start coding.

PR 3 (heals in danger, the poison follow-up): coded, see its pull request.

| What | Level | Pull request |
| --- | --- | --- |
| Three switch rules | SHARP | 1 |
| An AI for the day's alpha and the one-off legendaries | IMPROVED / SHARP | 2 |
| Heals only in danger, the poison follow-up | IMPROVED / SHARP | 3 |
| The small rules, closing | SHARP | 4 |

## What was checked

Gleaming Crystal main f360d1c (`cart/runtime/battle/`: `Ai.lua`,
`AiSharp.lua`, `AiValue.lua`, `AiClause.lua`, `AiFinishFirst.lua`,
`AiResidual.lua`, `AiSacrifice.lua`, `WildAi.lua`) against
gleaming-crystal-mods main 73fc441 (`mods/gleaming_ai/src/`) and
gen1recomp's Crystal AI (`src/battle/gen2/Ai.lua`).

Already in the mod, so not in this plan: the switch when nothing works
(`Works.stuckSwitch`), the switch when losing the race to a set-up
(`Sharp.raceSwitch`, also covers the cart's "+4 and no answer" switch),
the reasoned target of Crystal's switch (`Sharp.reasonedTarget`), finish
first, the switch guards (+2 boosts stay, stay one turn, no switching back
for three turns, two voluntary switches per player Pokemon), the
replacement after a faint, the sleep clause and "once is enough", the
status move that failed twice, Explosion only when cornered, Destiny Bond,
the evasion cap, Toxic and Leech Seed with a reason, the stat race,
Swagger, Rest, Belly Drum, Sucker Punch after it failed, the low HP rule,
and the SHARP heal rule (`docs/dev/boss-bags-plan.md`).

The double faint fix of the cart is an engine rule, not the AI's, and is
left out.

### How the mod switches today

`Switches.decide` (hook `battle.enemy_switch_or_item`): finish first, then
on SHARP `Sharp.raceSwitch`, then Crystal's own switch: `Ai.switchScore`
($10 when a bench Pokemon resists the player's type, $20 when it also hits
it super effectively) rolled by `Ai.shouldSwitch` against the class's
style. In Crystal's `data/trainers/attributes.asm` 63 classes are
SWITCH_SOMETIMES (20%, 50%, 80%) and 4 are SWITCH_OFTEN, so the switch for
a bad matchup is a coin on every level, SHARP too. SHARP then checks the
target (`Sharp.reasonedTarget`).

### What the cart does on HARD and the mod does not

- `AiSharp.wantsSwitch`, the threat: a faster player's shown move knocks the
  Pokemon out at the highest roll, it has no priority move that knocks out
  first, and it is above a third of its HP: a bench Pokemon that keeps more
  than half its HP against the shown moves and takes the last one better
  (or matches up better) comes in.
- `AiSharp.touches`: "no attack touches" is every attack at a quarter or
  less, not only an immunity. A bench Pokemon with an attack that touches
  and that keeps more than half its HP comes in.
- The roll sites `SWITCH_1..3`: on HARD the matchup switch is no coin. A
  mild loss ($10) never switches, $20 and $30 always do.
- `WildAi.lua`: the daily alpha (every difficulty) and the one-off
  legendaries and statics (HARD and ULTRA) get a trainer's AI and never
  pick Explosion, Self-Destruct, Memento, Roar, Whirlwind or Teleport while
  another move is usable. In the mod every wild Pokemon picks at random
  (`Battle:vanillaEnemyMove`, no trainer: flags 0), so the alpha of
  `gleaming_daily` wastes its DVs and its item.
- `AiFinishFirst.inDanger`: a healing item needs danger: half HP or less
  and the player's best damage (shown moves and assumed STAB, highest roll)
  takes what is left in two hits or fewer. `outlasts`: with a shown
  knock-out coming, only a heal whose HP outlasts it. The mod uses
  Crystal's half HP and, on SHARP, the "not wasted from full HP" check.
- `AiResidual` follow-up on HARD: the player badly poisoned, poisoned or
  seeded: a heal under two thirds of the HP, Protect when it did not
  protect last turn, Substitute above half HP with none up.
- `AiValue`: Spikes on the first turn when the player has three Pokemon or
  more and the user takes two hits or more, not when the player has two or
  fewer; at a third of the HP or less with the next hit knocking the user
  out, a status move that does not stop that hit is left, and one that
  stops it (sleep or paralysis from a faster user, Protect, Detect, Endure,
  Substitute, a heal from a faster user) is taken.
- `AiClause`: Sucker Punch after the player's status move is held back on
  HARD before it ever failed too (the mod only holds it after it failed).

## 1. The switch rules (SHARP)

In `src/Switches.lua` and `src/Sharp.lua`, under the guards of
`Switches.held` (boosted, stay, budget) and the barred list, after the race
switch and before Crystal's roll:

- **The threat**: `Clauses.context`'s `fallsFirst` (a shown knock-out of the
  player's lands first: priority, or the player is faster or tied), finish
  first did not keep it in, its HP is above a third, and a bench Pokemon
  passes `Sharp.reasonedTarget`'s test (more than half its HP against the
  threat, takes it better than the one out). The one hurt least comes in.
  `fallsFirst` today only lifts the guards; now it is a reason too.
- **No attack touches**: every damaging move the Pokemon may use
  (`Works.split`'s list) hits the player's Pokemon at a quarter or less
  (type matchup with the abilities `src/Ability.lua` already reads), and a
  bench Pokemon with an attack better than a quarter keeps more than half
  its HP: it comes in. An immunity stays the stuck switch's (`src/Moves.lua`,
  IMPROVED too).
- **No coin for the matchup**: on SHARP Crystal's score answers without
  the roll: $10 stays, $20 and $30 switch (still through
  `Sharp.reasonedTarget`). IMPROVED and CRYSTAL keep the roll.
- Counted in `Switches.stats` (`threat`, `notouch`, `matchup`), named in
  the AI tab's "What it did" and printed by the simulator.
- Measure: `tools/ai_report.sh --ai sharp --policy human --difficulty hard`,
  seeds 1 to 3, before and after: switches by reason, switch loops (must
  stay 0), Pokemon knocked out on the turn they came in, boss wins.

## 2. Wild Pokemon that think (IMPROVED and SHARP)

- **Which**: the day's alpha of `gleaming_daily` on IMPROVED and SHARP;
  on SHARP also the one-off battles a script starts with `loadwildmon`:
  Ho-Oh, Lugia, Suicune, the red Gyarados, Sudowoodo, Snorlax, and
  `gleaming_celebi`'s Celebi. Roamers, grass, water, trees, rocks, the
  Rocket base's trap Pokemon and Electrodes, and CRYSTAL never.
- `gleaming_daily` exports which wild Pokemon is the alpha (it already
  marks it when `Mon.new` builds it); `gleaming_ai` reads it with
  `mod.find`, no hard dependency. The one-off battles: the engine's
  `tempWildMon` from `loadwildmon` (or the battle type FORCEITEM,
  FORCESHINY, SUICUNE, CELEBI, TREE) and the species list; the PR checks
  which seam the pinned engine gives.
- **How**: the `battle.enemy_action` hook gives such a battle a boss's AI
  word (Crystal's Basic, Setup, Smart, Aggressive, Cautious, Status, Risky)
  and the level's layers run as for a trainer (Works, Clauses, on SHARP
  Sharp). No switch and no bag (the hooks stop at `b.wild`).
- **Never** Explosion, Self-Destruct, Memento-like moves, Roar, Whirlwind
  or Teleport while another move is usable (they take the catch away or end
  the battle). A Pokemon with only those still acts.
- Unit tests; a driver that fights the alpha and Lugia with the debug menu
  and logs the moves picked.

## 3. Heals in danger and the poison follow-up

- **In danger** (IMPROVED and SHARP, in `Switches.item`): a potion only at
  half HP or less and when the player's threat (`Hits.threat`, shown moves
  plus the assumed STAB SHARP reads; IMPROVED reads the shown moves only)
  takes what is left in two hits or fewer. With a shown knock-out coming
  first, only a heal that outlasts it (replaces SHARP's "from full HP"
  check, which is the same rule for a Max Potion or Full Restore). A Full
  Restore's status cure and a Full Heal keep Crystal's rule.
- **The poison follow-up** (SHARP, `src/Value.lua` verdicts): with the
  player's Pokemon badly poisoned, poisoned or seeded, a healing move under
  two thirds of the HP, Protect or Detect when it did not protect last
  turn, and Substitute above half HP with none up are "yes".
- Measure: heals used, heals skipped, Protect under poison, boss wins
  (simulator, seeds 1 to 3, HARD with `gleaming_difficulty`'s bags).

## 4. The small rules and closing (SHARP)

- **Spikes**: "yes" on the user's first turn when the player has three
  Pokemon or more and the user takes two hits or more; "no" when the player
  has two or fewer.
- **Low HP**: at a third of the HP or less with the player's next hit
  knocking the user out, a status move that stops that hit is "yes" (sleep
  or paralysis from a faster user, Protect, Detect, Endure, Substitute, a
  heal from a faster user); the others are left (the mod's "low" rule
  already drops them at a quarter).
- **Sucker Punch**: held back after the player's status move (the last move
  the player used was a status move) while another attack does damage,
  before it ever failed too.
- Closing: `gleaming_ai` README (what SHARP and IMPROVED consider, never
  the tactics), CHANGELOG lines per PR, this plan's Status line, the
  simulator numbers in `docs/dev/ai-baseline.md`.

## Order

PR 1 first (the owner's question). PRs 2 and 3 can be coded in parallel
with it; PR 4 last.

## Left out

- The cart's double faint fix (engine, not AI).
- Crystal's own random rolls inside its scoring for moves SHARP does not
  judge, and ties between equal moves (they still roll, as in the cart).
- Switching for wild Pokemon.
