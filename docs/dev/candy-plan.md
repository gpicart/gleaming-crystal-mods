# Plan: Gleaming Crystal's Exp. Candies

Gleaming Crystal has Polished Crystal's five Exp. Candies, kept in a
Candy Jar. The original Pokemon Crystal has none, so the mods give a
Rare Candy where Gleaming gives a candy (Cap and Laser's gifts, the daily
missions). This plan brings the candies to Crystal inside `gleaming_exp`,
which goes to 1.1.0, and has the other mods give them when it is installed.

| What | Goes into | Pull requests |
| --- | --- | --- |
| The Candy Jar, the five candies, their use with Crystal's boxes | `gleaming_exp` | 1 |
| The jar's screen in Gleaming's look | `gleaming_exp` | 2 |
| The candy man in Goldenrod's Underground | `gleaming_exp` | 3 |
| Candies from Cap and Laser, the daily missions and COMPLETION; closing | `gleaming_house`, `gleaming_daily`, `gleaming_records`, `gleaming_exp` | 4 |

## What was checked

- Gleaming Crystal (`cart/runtime/CandyJar.lua`, `ui/CandyJar.lua`):
  the candies are not in the bag. Each has a count, at most 99, behind the
  CANDY JAR key item. XS 100, S 800, M 3,000, L 10,000, XL 30,000 Exp.
  Points. The jar's screen picks the Pokemon, the candy and how many, and
  shows the level they reach. The candies give the moves of every level
  passed, then the Pokemon evolves. The candy man (Goldenrod Underground)
  gives the jar with one S candy, then sells them at one yen a point.
- Where Gleaming gives candies: daily missions (S under 4 badges, M under
  8, M or L after, only with the jar), Cap and Laser's house visits
  (3 S under 6 badges, 2 M after), COMPLETION's Badges row at 50%
  (3 L), the house's CANDY row, the Rogue mode. The last two stay out.
- gen1recomp v0.4.7 (`.upstream`): an item record with action `"candy"`
  (`src/core/gen2/ItemEffects.lua`, the Rare Candy's) hands `learned` to
  `Game2:afterRareCandy`, which offers the moves and runs a level
  evolution. A candy that passes several levels can use the same path with
  the moves of all the levels passed.
- `gleaming_exp`'s LEVEL CAP wraps the Rare Candy's record to refuse it at
  the cap. `gleaming_moveset`'s line moves wrap the same record. The
  candies need both.
- The mods' COMPLETION page (`gleaming_records/src/Completion.lua`) has no
  prizes per row; its achievements pay items at tiers
  (`src/Achievements.lua`).
- The mock: `candy/maqueta/maqueta-candy-jar.png` in the project's files,
  approved by the owner before coding.

## Rules for every pull request

- Candies live in `gleaming_exp`'s save data (`mod.save`), one count per
  size, at most 99, never in the bag. The CANDY JAR is a real key item
  (KEY_ITEM pocket, use from the bag).
- A gift of candies to a player with no jar brings the jar first
  ("<PLAYER> received CANDY JAR."). No mod falls back to a Rare Candy while
  `gleaming_exp` is installed.
- LEVEL CAP ON: a candy stops at the first Exp. Point of the cap's level;
  a Pokemon at the cap is refused with Crystal's "It won't have any
  effect.". Lv 100 is refused the same way. Unused candies stay in the jar.
- Exports (`gleaming_exp`): `candies()` the sizes in order with id, name,
  points; `hasJar(save)`; `giveCandy(id, n)` (with the jar when missing,
  the lines for the text box); `count(id)`.
- Every player-facing pull request updates `CHANGELOG.md` and the mod's
  `README.md`.

## 1. The Candy Jar with Crystal's boxes

- The CANDY JAR key item: used from the bag, Crystal's party menu ("Use on
  which PKMN?"), then the text box "Which candy for <MON>? (LvN)" with a
  list of the five ("CANDY S  ×5"); a candy with none says "You don't have
  any.". Then Crystal's quantity box (×01 up to what the jar has and what
  the Pokemon can use before Lv 100 or the cap, with the level reached in
  the text box), then "×N EXP.CANDY S: LvA → LvB. Use?" YES/NO.
- Use: the points go in, the level and stats go up, "<MON> grew to level
  B!" and Crystal's stat box, the moves of every level passed (with
  `gleaming_moveset`'s line moves when it is installed), then a level
  evolution, as the Rare Candy does.
- The candy names as the jar shows them: CANDY XS, S, M, L, XL; as items in
  lines: EXP.CANDY XS ... XL.
- Debug (with `gleaming_debug`): the Exp tab gets "Candy Jar" (the jar and
  5 of each) and "Empty the jar".
- Unit tests (points, how many fit before a level, the cap) and a driver
  with the real party menu.

## 2. The jar's screen in Gleaming's look

- With `gleaming_ui`, the jar opens Gleaming's screen (the mock's bottom
  left): the Pokemon's name, level and mini at the top, the five rows with
  their points and counts (none greyed), the level bar and "One Candy S:
  reaches Lv14" at the foot. Up and down pick the candy, left and right
  the count, A uses, B goes back to the party.
- The five icons are drawn for the mod (pink crystals of growing size, as
  Gleaming's); no art of Polished's.
- Without `gleaming_ui`, PR 1's boxes.

## 3. The candy man in Goldenrod's Underground

- A Super Nerd on the open floor between the two pairs of counters
  (the mock's red square), every day.
- First talk: who he is, the CANDY JAR with one S candy. After: Crystal's
  mart with the five candies at one yen a point (XS ¥100, S ¥800,
  M ¥3,000, L ¥10,000, XL ¥30,000); a size at 99 says the jar is full.
- Driver: walk to him, the jar, a buy.

## 4. The other mods, and closing

- `gleaming_house`: Cap and Laser's visit gifts (`src/Visitors.lua`,
  `Visitors.RIVAL_GIFTS`, given by `Guests.lua`'s TALK) give 3 EXP.CANDY S
  (under 6 badges) or 2 EXP.CANDY M (6 and over), as in Gleaming, instead
  of the Rare Candies that stand in for them, when `gleaming_exp` is
  installed.
- `gleaming_daily`: the missions' list gets Gleaming's two candy rewards,
  sized by badges (S under 4, M under 8, M or L after), when
  `gleaming_exp` is installed.
- `gleaming_records`: when the COMPLETION Badges row reaches half (8 of
  16), a prize box as the achievements' pays 3 EXP.CANDY L, once a save,
  when `gleaming_exp` is installed. A save already past 8 badges gets it
  at its next idle moment.
- Closing: `gleaming_exp` 1.1.0, README, CHANGELOG, the repository's
  README and docs reviewed.
