# Gleaming Rivals

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Rivals for the original Pokemon Crystal, beside Silver. The first is **Kris**: the protagonist you did not choose (Kris when you play the boy, Chris when you play the girl), an optimistic rival who cheers you on.

The plan is [docs/dev/rivals-plan.md](../../docs/dev/rivals-plan.md) (6 pull requests). **In progress**: Kris at home is in; Kris as a trainer, the scene in Elm's lab and the meetings on the way come next.

## What it changes

- **Kris next door.** In New Bark Town, in the house next to yours, lives the protagonist you did not choose, with Crystal's own walking sprite, by the stools.
- **The number.** The first time you talk to them, Kris introduces themselves and offers their number (yes or no; a full phone gets a "come back"). The number cannot be deleted, like Mom's and Elm's.
- **Lines that follow your badges.** Talking to Kris, or calling them from the Pokegear, gives a cheering line for where you are: the first gym, Goldenrod, the Burned Tower, the Lake of Rage, the League, the Champion, all sixteen badges.

## Installing

From gen1recomp's mod manager, or download `gleaming_rivals-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip it into gen1recomp's `mods/` folder. It needs your own Pokemon Crystal ROM, imported by gen1recomp.

## Compatibility

- Pokemon Crystal only, gen1recomp v0.4.7 or newer.
- Kris is one more object in `PLAYERS_NEIGHBORS_HOUSE` (its script and texts added to the game's own tables), a phone contact of the engine's `phone_contacts` registry (index 38, explicit so saves keep it), and a wrap of `Phone.canDelete` (`src/core/gen2/Phone.lua`, permission `engine_internals`) that keeps the number out of Delete. A mod that also puts something on that map, or a contact at index 38, can collide.
- With Gleaming UI, Kris's lines carry their name in the speaker tab.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).
