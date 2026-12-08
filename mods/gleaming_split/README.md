# Gleaming Split

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

The physical/special split for the original Pokemon Crystal: every move is physical or special by itself, as in the fourth generation and later, instead of by its type. Crunch hits with Attack, Shadow Ball with Special Attack.

**Status: in development.** Everything below is in; what is left is the release (driver runs with a real ROM, zip, Release). The plan is [docs/dev/split-plan.md](../../docs/dev/split-plan.md).

## What it will change

- The damage formula (which Attack and Defense, stat stages, burn, badge boosts), Reflect and Light Screen, and Thick Club and Light Ball follow the move's category. The two items keep Crystal's rule: Thick Club doubles Attack, so it helps Cubone's and Marowak's physical moves; Light Ball doubles Special Attack, so it helps Pikachu's special moves (Swift yes, Thunderpunch no). *(done)*
- Counter answers physical moves and Mirror Coat special moves, by category (Counter returns a Crunch, Mirror Coat a Shadow Ball). *(done)*
- What the trainer AI reads about your moves (how many physical or special attacks you used, whether your last one was special) follows the category too; its tactics stay Crystal's. *(done)*
- The battle move box shows the selected move's category, with a 16x8 mark of this mod's own left of the PP: orange with a burst for physical, blue with a ring for special, grey with two dots for status. Drawn in code, no picture files. *(done)*
- On by default; the SPLIT option turns it off, effective on the next hit, no restart. *(done)*

## For other mods

    local split = mod.find("gleaming_split")
    if split and split.exports.enabled() then
      local category = split.exports.categoryOf(moveId, moveType, types)  -- "physical", "special" or "status"
    end
    split.exports.register("MY_NEW_MOVE", "special")  -- a move your mod adds

It wraps `battle.damage` at priority 1000, so a mod further in already sees the move's category in `c.opts.types`.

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
