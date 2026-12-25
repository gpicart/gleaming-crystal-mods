# Shiny & Pokedex Hunting Pack

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

One install for filling the Pokedex in Pokemon Crystal: the DexNav to find and chain what lives where you stand, the shiny odds, Gold's and Silver's wild Pokemon on Crystal's maps and Celebi's event. The pack has no code of its own. It asks for its members, and each member is still its own mod, switched on and off and updated on its own.

## Members

| Mod | What it does |
| --- | --- |
| [Gleaming DexNav](../gleaming_dexnav/README.md) (`gleaming_dexnav`) | Gleaming Crystal's DexNav for Pokemon Gold, Silver and Crystal: what lives where you stand, by way of meeting it, with each species' share and levels, a card per species, a call into a battle and a chain. |
| [Gleaming Shiny](../gleaming_shiny/README.md) (`gleaming_shiny`) | Shiny odds for Pokemon Gold, Silver and Crystal: shiny Pokemon as common as you want, from Crystal's 1 in 8192 to always. |
| [Gleaming Wild](../gleaming_wild/README.md) (`gleaming_wild`) | Gold's and Silver's wild Pokemon on Pokemon Crystal's maps, mixed with Crystal's at every encounter, so Mareep, Vulpix, Mankey and Girafarig can be caught. |
| [Gleaming Celebi](../gleaming_celebi/README.md) (`gleaming_celebi`) | Celebi's event for Pokemon Crystal: after the Hall of Fame, the receptionist in Goldenrod's Pokemon Center gives the GS Ball, and Crystal's own event runs, Kurt and the Ilex Forest shrine; then, with Celebi leading, a trip three years back to Route 22 and a battle with Giovanni. |

It also needs Gleaming UI ([`gleaming_ui`](../gleaming_ui/README.md)), which Gleaming DexNav needs: the launcher can only offer the pack's own dependencies, one level, so the pack lists it too. It is not counted as a member.

## Installing

- **By hand:** download `gleaming_pack_collector-<version>.zip` from the [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and drop it on gen1recomp's launcher. The launcher opens its Dependency Resolver with every member; press **Pull All Available** and keep the window open until the downloads finish: closing it pauses them.
- **From the mod index:** install the pack, then open its actions in the mod manager and press **Check dependencies**, then **Pull All Available**. (gen1recomp 0.4.7 does not open that window by itself after an install from the index.)
- If a member is still missing afterwards, press **Check dependencies** again: the launcher lists what is left.

Every member comes from this repository's latest Release, the same zips as installing them one by one.

## What it does not do

- It has no options and no save data, and it changes nothing in the game.
- Removing the pack leaves its members installed. Remove them one by one if you want them gone.
- Switching a member off is fine: the member stops, and the launcher marks the pack as needing it. The pack itself does nothing either way.
- A member's optional companions (another Gleaming mod it works with when present) are not part of the pack.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).

## Plan

For developers, how it was designed: [docs/dev/packs-plan.md](../../docs/dev/packs-plan.md).
