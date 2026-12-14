# Gold and Silver: AI, scaling and difficulty

`gleaming_ai`, `gleaming_scaling` and `gleaming_difficulty` also run on the
original Pokemon Gold and Silver, after the four mods of
`docs/dev/gold-silver-plan.md` (natures, EVs, IVs, abilities).

Status: done. Agreed with the owner on 2026-12-14: all three; the
difficulty's written teams keep their Crystal moves on Gold and Silver.
Added the same day: `gleaming_split` and `gleaming_moveset` too (PR 3).
The four pull requests are in: #271 (AI), #272 (scaling), #274 (Split and
Moveset) and the closing one (difficulty).

## What was measured

On the owner's real Gold ROM (mods main ed66646), with the three manifests
opened to Gold on a local copy only:

- **Trainer data.** Gold has the same trainer classes as Crystal except
  MYSTICALMAN, and 496 roster rows against Crystal's 542. Every boss row
  (the 26 boss classes: leaders, Elite Four, CHAMPION, RED, BLUE, RIVAL1,
  RIVAL2, EXECUTIVEM, EXECUTIVEF) has the same member id and the same
  party, levels and moves as in Crystal. Only ordinary trainers differ
  (rematch rows, a few renamed rows).
- **gleaming_ai.** Works as it is. The `debug` driver passes. `ai_report`
  on Gold, seed 1, 496 battles: KOs not taken 25.2% (CRYSTAL) against 2.2%
  (IMPROVED) and 2.1% (SHARP); moves that did nothing 41, 2 and 0; no
  stalled battle. The engine plays Gold and Silver with the same Gen 2
  battle and AI modules as Crystal.
- **gleaming_scaling.** The `scaling` driver passes 59 of 61 claims on
  Gold; the two failures are the driver's own expectations for Crystal's
  Route 29 table, not the mod. One real gap: `Scaling.SCRIPTED` lists
  Ho-Oh and Lugia at Crystal's level 60, while Gold's and Silver's
  scripts load them at 40 and 70, so WILD SCALING never raises them.
  Contest, rods, Headbutt trees, Rock Smash and all 496 teams at
  reference 100 work.
- **gleaming_difficulty.** `boss_report` on Gold fails: 131 written
  Pokemon on HARD and ULTRA have a move no Gold rule gives them, almost
  all THUNDERBOLT, ICE_BEAM and FLAMETHROWER (Crystal's move tutor; no TM
  in Gen 2), plus CRUNCH on the executives' Arbok and METAL_CLAW on
  Whitney's Teddiursa. EVs and abilities: no problem.
  `gleaming_debug` stays Crystal-only, so on Gold and Silver the three
  mods' debug tabs are not there.
- **gleaming_split and gleaming_moveset** (asked after the plan). On Gold,
  with both manifests opened locally: `split` 23 of 23 claims; Moveset
  13 of its 15 drivers pass whole (animations, Fairy, TMs and marts,
  tutors, eggs, modern numbers, TM balls, egg-move tutor). The two others:
  `places` checks Crystal's Goldenrod move tutor, which Gold does not
  have; `debug` expects the debug tab's rows from before the egg-move
  tutor row (a stale claim, Crystal too). Moveset sells the THUNDERBOLT,
  ICE_BEAM and FLAMETHROWER TMs in Mahogany, so with it installed the
  difficulty's written teams are legal on Gold and Silver as well.

## Decisions

- The three mods list `"games": ["gold", "silver", "crystal"]`; index
  listings, READMEs and descriptions say "Pokemon Gold, Silver and
  Crystal".
- The written teams keep their moves on Gold and Silver (the owner's
  pick): a HARD or ULTRA boss there may know a move the player cannot
  teach that Pokemon. `boss_report` on Gold or Silver lists those moves
  apart, as "Crystal moves", and does not fail on them; it still fails on
  any other illegal move, over-cap move or EV problem.
- TRAINER AI's first value keeps its key (`crystal`) and reads
  **ORIGINAL** on Gold and Silver, CRYSTAL on Crystal.
- Ho-Oh and Lugia: WILD SCALING raises their Gold and Silver rows (40 and
  70) as it raises Crystal's 60.
- `gleaming_split` and `gleaming_moveset` run on Gold and Silver too
  (the owner's pick); Moveset's sprite for Crystal's Goldenrod tutor only
  applies where that tutor exists.
- `gleaming_debug` is not part of this plan.

## Pull requests

1. **AI on Gold and Silver.** Manifest, listing, README, CHANGELOG,
   `tests/games_test.lua`; the ORIGINAL label. The `debug` driver and
   `ai_report` (three levels) on Gold and Silver.
2. **Scaling on Gold and Silver.** Manifest, listing, README, CHANGELOG,
   `tests/games_test.lua`; Ho-Oh and Lugia rows; the `scaling` driver
   reads its Route 29 expectations from the table it runs on. Driver on
   Gold, Silver and Crystal.
3. **Split and Moveset on Gold and Silver.** Manifests, listings,
   READMEs, CHANGELOG, `tests/games_test.lua` for both; the `places`
   driver checks Crystal's Goldenrod tutor only on Crystal; the `debug`
   driver's row list brought up to date. Every Split and Moveset driver
   on Gold, Silver and Crystal.
4. **Difficulty on Gold and Silver, and closing.** Manifest, listing,
   README (the Crystal moves said plainly), CHANGELOG,
   `tests/games_test.lua`; `boss_report` per version; the `difficulty`
   driver on Gold and Silver, with and without Moveset. The repository
   README's Gold and Silver section lists the mods; this plan marked done.

PRs 1 to 3 can run in parallel. PR 4 last.

## Rules

As in every plan here: gen1recomp untouched, `Patch.wrap` only where no
hook exists, no ROM data or text copied into the repository, repository
text in English, CHANGELOG line per player-facing PR. Gold ROM:
`GOLD_ROM`, Silver's `SILVER_ROM`, through `VERSION=` in
`tools/driver.sh`.
