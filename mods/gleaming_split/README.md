# Gleaming Split

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

The physical/special split for the original Pokemon Gold, Silver and Crystal: every move is physical or special by itself, as in the fourth generation and later, instead of by its type. Crunch hits with Attack, Shadow Ball with Special Attack.

Part of the [Modern Battle Mechanics Pack](../gleaming_pack_modern/README.md).

## What it changes

- The damage formula (which Attack and Defense, stat stages, burn, badge boosts), Reflect and Light Screen, and Thick Club and Light Ball follow the move's category. The two items keep Crystal's rule: Thick Club doubles Attack, so it helps Cubone's and Marowak's physical moves; Light Ball doubles Special Attack, so it helps Pikachu's special moves (Swift yes, Thunderpunch no).
- Counter answers physical moves and Mirror Coat special moves, by category (Counter returns a Crunch, Mirror Coat a Shadow Ball).
- What the trainer AI reads about your moves (how many physical or special attacks you used, whether your last one was special) follows the category too; its tactics stay Crystal's.
- The battle move box shows the selected move's category, with a 16x8 mark of this mod's own left of the PP: orange with a burst for physical, blue with a ring for special, grey with two dots for status. Drawn in code, no picture files.
- On by default; the SPLIT option turns it off, effective on the next hit, no restart.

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

## Installing

From gen1recomp's mod manager, or download `gleaming_split-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip it into gen1recomp's `mods/` folder. It needs your own Pokemon Gold, Silver or Crystal ROM, imported by gen1recomp.

## Compatibility

- Pokemon Gold, Silver and Crystal, gen1recomp v0.4.7 or newer.
- Not together with Modern Johto (it has its own split): the two are marked as conflicting.
- Gmarc's Gen 2 Voxel Mod: works beside it; the mark is drawn on the battle screen as in 2D. With [Gleaming Battle](../gleaming_battle/README.md) (BATTLE HUD GLEAMING) the move box, in 3D and on the flat screen, is that mod's card, and the mark sits on its tab instead.
- [Gleaming Party](../gleaming_party/README.md) (SUMMARY GLEAMING): the summary's Moves page shows the same mark beside each move's type.
- Other mods that add moves: an unknown move keeps its type's category unless the mod registers one (below).

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).

## Gold and Silver

The mod works on Pokemon Gold and Silver as on Crystal ([plan](../../docs/dev/gold-silver-ai-plan.md)): gen1recomp plays the three games with the same Gen 2 battle code, and the moves are the same.

## Plan

For developers, how it was designed: [docs/dev/split-plan.md](../../docs/dev/split-plan.md).
