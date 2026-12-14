# Gold and Silver: plan

Four mods that only touch Pokemon, battles and stats also run on the
original Pokemon Gold and Silver: `gleaming_natures`, `gleaming_evs`,
`gleaming_ivs` and `gleaming_abilities`. The other mods stay Crystal-only.

Status: done. Agreed with the owner on 2026-12-14 (all four, with a Bottle
Cap source for Gold and Silver); the five pull requests are in: #257
(driver harness), #259 (EVs and abilities), #260 (IVs and the Game Corner
cap), #267 (natures) and the closing one.

## Why it is possible

- Today every manifest says `"games": ["crystal"]`, so gen1recomp's loader
  does not load any of these mods on Gold or Silver at all
  (`src/mods/Manifest.lua`, `src/mods/ModTargets.lua`). That is the only
  thing stopping them.
- gen1recomp runs Gold, Silver and Crystal on the same Gen 2 modules
  (`GameVersion` engine `gs` for Gold and Silver, `crystal` for Crystal).
  The modules these four mods wrap have no branch by version that matters
  to them: `Mon.stats`, `Mon.randomDVs`, `Mon.gainStatExp`, `Battle`,
  `Effects`, `Damage`, `SummaryMenu`, `Gift`, `Breeding`, `ItemEffects`,
  `NpcTrade`, `link/Protocol` and `box/Catalog`. The only Crystal-only
  piece near them, the caught data (`Mon.hasCaughtData`), is not used by
  any of the four.
- The items these mods add follow CALCIUM in the mart lists, which come
  from the ROM being played (`data.gen2Marts`), so they reach Gold's and
  Silver's marts the same way, as long as those marts sell CALCIUM.
- None of the four has a required dependency. Their optional ones
  (`gleaming_house`, `gleaming_frontier`, `gleaming_difficulty`,
  `gleaming_rivals`, `gleaming_debug`...) stay Crystal-only; on Gold and
  Silver they are simply not there, as when a player skips them.

## What changes for the player, said plainly

- The four mods install and work on Gold and Silver as on Crystal.
- **Gleaming IVs on Gold and Silver**: the Hyper Trainer stands in Celadon
  Mansion 2F as in Crystal. Since Gold and Silver have no Battle Tower and
  the mods that give caps in Crystal (frontier, cup, records, daily) do not
  run there, **Goldenrod's Game Corner prize counter offers a BOTTLE CAP**
  for coins, and only when `gleaming_frontier` is not installed. Caps are
  still never sold for money.
- **Gleaming Natures on Gold and Silver**: the mint tea lady stands in
  Goldenrod's Flower Shop as in Crystal.
- Gold and Silver differ only in their wild Pokemon, so one change covers
  both.

## Decisions

- Only these four mods. Every other mod keeps `"games": ["crystal"]`.
- Each manifest says `"games": ["gold", "silver", "crystal"]`; its index
  listing (`docs/dev/index-listing/<id>/meta.json`) the same, with a
  `gold`/`silver` tag beside `crystal`.
- Words: README, description and index text say "Pokemon Gold, Silver and
  Crystal" for these four. The repository keeps its name.
- Places are checked per version. A place a mod adds (the Hyper Trainer's
  cell, the tea lady's cell) comes from a small per-version table, with
  Crystal's value as the default, and a driver proves on each version that
  the cell is free and reachable.
- The Game Corner cap: a picture of the prize menu first (standing rule
  for UI changes), then code. Price in coins decided with the picture.
- Testing needs the owner's own Gold ROM (and Silver's if available),
  imported like Crystal's. Unit tests run without a ROM as today. Nothing
  is called working on Gold or Silver until a driver has run there.
- `gleaming_natures` is being coded in parallel (its plan's PRs 2-5). This
  plan does not touch its files until those merge: its Gold/Silver work is
  one PR after them, before or with its closing PR.

## Pull requests

1. **Driver harness per version** (internal). `tools/driver.sh` takes the
   version (`VERSION=gold|silver|crystal`, Crystal by default) and the ROM
   for it (`GOLD_ROM`, `SILVER_ROM`, `CRYSTAL_ROM`), with its own import
   cache per version. A driver can read the version it runs on. No mod
   changes.
2. **EVs and abilities on Gold and Silver.** Manifests, index listings,
   READMEs, CHANGELOG. Drivers `evs`, `vitamins`, `clear`, `summary`,
   `abilities`, `field`, `items` run on Gold: ZINC, FRESH MOCHI, ABILITY
   CAP and ABILITYPATCH appear in the marts that sell CALCIUM; a battle
   with abilities, the summary pages.
3. **IVs on Gold and Silver.** Manifest, listing, README, CHANGELOG; the
   Hyper Trainer's place per version, checked by the `hyper_trainer`
   driver on Gold; the Game Corner BOTTLE CAP when `gleaming_frontier` is
   absent (picture first). Drivers `ivs`, `breeding`, `summary` on Gold.
4. **Natures on Gold and Silver**, after natures PRs 2-5 merge. Manifest,
   listing, README, CHANGELOG; the tea lady's place per version, checked
   on Gold. Driver `natures` on Gold.
5. **Closing.** The repository README says which mods run on Gold and
   Silver; the four mods' drivers run once more on Gold and Silver all
   together; `tools/release.sh` and the index listing carry the new games.

PRs 2 and 3 can run in parallel after PR 1. PR 4 waits for the natures
plan. PR 5 last.

## Rules

As in every plan here: gen1recomp untouched, `Patch.wrap` only where no
hook exists, no ROM data or text copied into the repository, repository
text in English, CHANGELOG line per player-facing PR.
