# Gleaming Split

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

The physical/special split for the original Pokemon Crystal: every move is physical or special by itself, as in the fourth generation and later, instead of by its type. Crunch hits with Attack, Shadow Ball with Special Attack.

**Status: in development.** Nothing changes in a battle yet. The plan is [docs/dev/split-plan.md](../../docs/dev/split-plan.md).

## What it will change

- The damage formula, Reflect and Light Screen, and Thick Club and Light Ball follow the move's category.
- Counter answers physical moves and Mirror Coat special moves, by category.
- What the trainer AI reads about your moves follows the category too.
- The battle move box and the summary show each move's category.
- On by default; an option turns it off.

## The move table

Only the moves whose category differs from what their type gives in Crystal are listed, in [src/Categories.lua](src/Categories.lua), written by hand from the later games (no ROM data). 35 moves change:

- Special now: Razor Wind, Sonicboom, Hyper Beam, Swift, Tri Attack, Snore, Hidden Power, Gust, Aeroblast, Acid, Smog, Sludge, Sludge Bomb, Mud-Slap, Ancientpower, Night Shade, Shadow Ball.
- Physical now: Fire Punch, Flame Wheel, Sacred Fire, Waterfall, Clamp, Crabhammer, Vine Whip, Razor Leaf, Thunderpunch, Spark, Ice Punch, Outrage, Bite, Thief, Faint Attack, Pursuit, Crunch, Beat Up.

Crystal's learnsets were made for the type rule, so some Pokemon gain or lose from the split (Gengar has no special Ghost move, Gyarados loses its physical Water move). That is the split working, not a bug.

## Compatibility

- Pokemon Crystal only, gen1recomp v0.4.7 or newer.
- Not together with Modern Johto (it has its own split): the two are marked as conflicting.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).
