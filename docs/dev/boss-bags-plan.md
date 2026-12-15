# Plan: bosses that heal from the bag on HARD and ULTRA

On HARD and ULTRA every gym leader, Elite Four member, Champion, rival and
Rocket executive carries healing items and uses them in battle, as in
Gleaming Crystal. NORMAL stays Crystal's.

| What | Goes into | Pull requests |
| --- | --- | --- |
| The bosses' bags | `gleaming_difficulty` (+ a hook for `gleaming_rivals`) | 1 |
| When SHARP heals, closing | `gleaming_ai` | 1 |

## What was checked

- The owner's report (HARD, SHARP): Falkner and Kris never used an item.
  Not a bug: they have none.
- Crystal's class bags (`data/trainers/attributes.asm`, read by gen1recomp
  into `data.trainers.classes[CLASS].items`, two slots): Falkner, Bugsy,
  Whitney, Morty, the rival (RIVAL1, RIVAL2) and both Rocket executives
  carry nothing. Pryce, Jasmine, Brock, Lt. Surge, Erika and Sabrina carry a
  Hyper Potion; Chuck and Misty a Full Heal; Clair a Full Heal and a Hyper
  Potion; Will and Bruno a Max Potion; Karen a Full Heal and a Max Potion;
  Blaine a Max Potion and a Full Heal; Koga and Lance a Full Heal and a Full
  Restore; Red and Blue two Full Restores; Janine a Dire Hit. Ordinary
  classes carry nothing.
- gen1recomp v0.4.7: `Trainers.lookup` copies the class bag into the
  battle's own `trainer.items`; `Ai.chooseItem` picks one only for the
  trainer's highest-level Pokemon (Crystal's `AI_TryItem.IsHighestLevel`),
  a heal at half HP or less, a Full Heal on a status, the X items on the
  Pokemon's first turn; `Battle:enemyUseItem` uses one copy up. Crystal's
  20 and 50 percent rolls and the class's item flags are not copied.
- `gleaming_ai` keeps that path (`src/Switches.lua`, `Switches.item`),
  after its own switch guards; finish first skips the item. The AI
  simulator's HARD runs (`tools/ai_report.sh`) show Pryce, Jasmine, Clair,
  Koga, Lance, Blue and others using their items.
- `gleaming_difficulty` gives no bag items. `gleaming_scaling` lifts a
  raised team's potions on `battle.started` (`Scaling.liftBag`: Super
  Potion from 20, Hyper from 40, Max from 55, Full Restore from 60, never
  down) and leaves an empty bag empty.
- `gleaming_rivals`: Kris's classes get `items = {}`; Cap and Laser get a
  bag per battle from `CapLaserTeams` (Potion up to Full Restore, one item).
  All of them join `Difficulty.BOSS_CLASSES`; their first battles are
  untouched (`Difficulty.UNTOUCHED_PREFIXES`).
- Gleaming Crystal gave Polished Crystal's class bags (Falkner, Bugsy and
  the rival a Super Potion, Whitney and Morty a Hyper Potion, later leaders
  a Max Potion), doubled a boss's single item on HARD (`AiSharp.fillBag`)
  and lifted potions by the team's top level (`TrainerBag.lua`).

## The rules (HARD and ULTRA)

- **Who**: every class in `Difficulty.BOSS_CLASSES` (leaders, Elite Four,
  Lance, Red, Blue, the rival, Kris, the Rocket executives), not the
  untouched first battles. Ordinary trainers keep Crystal's empty bag (the
  owner's pick).
- **Only healing items are added** (the owner's pick): no X items, no Dire
  Hit or Guard Spec. Crystal's own Full Heals and Janine's Dire Hit stay.
- **The potion follows the team's top level**, after scaling and the
  difficulty's own teams: Super Potion up to level 19, Hyper Potion 20 to
  39, Max Potion 40 to 54, Full Restore from 55. Crystal's own potions are
  lifted to that step, never lowered.
- **How many heals**: on HARD, 1 up to 4 badges and 2 from 5 badges
  (Johto and Kanto together); on ULTRA, one more than HARD. A Full Heal
  does not count as a heal. A class that already carries more heals than
  that keeps them (Red and Blue's two Full Restores on HARD, three on
  ULTRA).
- **Cap and Laser** keep their own bag per battle; ULTRA adds one more of
  its heal. `gleaming_rivals` tells the difficulty mod which classes bring
  their own bag (a list the difficulty mod exports, as with
  `BOSS_CLASSES`).
- The bag lives in the battle's own `trainer.items`: Crystal's class
  records are never changed, so NORMAL and the next battle see Crystal's.

## When SHARP heals (`gleaming_ai`, SHARP only)

- **Who may heal**: the trainer's highest-level Pokemon, as in Crystal, and
  also its **last Pokemon standing**.
- **When**: at half HP or less, as in Crystal, but **not when it is
  wasted**: when a move the player has shown (the shown moves SHARP already
  reads, `src/Hits.lua` damage ahead, no random roll) knocks the Pokemon out
  from full HP, the trainer attacks instead.
- Full Heal: on sleep, freeze, paralysis, burn or poison, as Crystal.
- Finish first stays in front: with a knock-out in hand the trainer
  attacks.
- CRYSTAL and IMPROVED keep the engine's rule.

## 1. The bags (`gleaming_difficulty`)

- `src/Bag.lua`: pure rules (`Bag.fill(items, ctx)`, ctx = difficulty,
  badges, top level, own-bag class) and the potion steps; on
  `battle.started` for a trainer battle of a boss class, fill the battle's
  `trainer.items` in place. Runs in either order with `gleaming_scaling`'s
  `liftBag` (both only lift).
- Export `Difficulty.OWN_BAG_CLASSES`; `gleaming_rivals` adds Cap and
  Laser's classes to it in `ready`.
- `tools/boss_report.sh` prints each boss's bag; the debug tab's boss row
  shows the bag.
- Unit tests (every band, counts by badges and difficulty, Full Heal not
  counted, Red/Blue kept, own bag, NORMAL untouched); simulator runs on
  HARD and ULTRA before and after (item uses per boss).
- `gleaming_difficulty` README and CHANGELOG.

## 2. When SHARP heals and closing (`gleaming_ai`)

- `src/Switches.lua` (SHARP only): the "last Pokemon standing" and "not
  wasted" checks around `Ai.chooseItem`; counted in `Switches.stats` and
  shown in the AI tab's "What it did".
- Unit tests; simulator `--policy human` on HARD: heals used, heals
  skipped as wasted, and wins before and after.
- `gleaming_ai` README, CHANGELOG, this plan's Status line.

## Order

PR 1, then PR 2 (PR 2 can be coded in parallel; it is measured with PR 1's
bags).

## Left out

- Items for ordinary trainers (the owner's pick).
- X items, Dire Hit and Guard Spec for bosses (the owner's pick).
- Crystal's random rolls and item flags in the engine's item choice.
- The modern held items for trainers (`gleaming_items`' own later plan).

Status: PR 2 (when SHARP heals) done; PR 1 (the bags) in progress.

PR 2 measured with Crystal's own bags (before PR 1), SHARP, HARD,
`--policy human`, seeds 1 to 3, main before -> after: heal items 7 -> 10,
8 -> 9, 8 -> 10; heals by the last Pokemon 3, 2, 1; heals kept as wasted
1, 0, 2; AI wins 61 -> 60, 62 -> 60, 60 -> 63 (noise). The rule matters more
once PR 1 fills the bags.
