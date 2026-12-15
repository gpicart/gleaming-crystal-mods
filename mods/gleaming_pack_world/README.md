# Gleaming Pack: Living Johto

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

One install for a world that goes on without you in Pokemon Crystal: the game's own clock, the AGENDA, daily events, Team Rocket's heists, new rivals, a house of your own, Celebi's event and Gold's and Silver's wild Pokemon. The pack has no code of its own. It asks for its members, and each member is still its own mod, switched on and off and updated on its own.

The plan is [docs/dev/packs-plan.md](../../docs/dev/packs-plan.md).

## Members

| Mod | What it does |
| --- | --- |
| [Gleaming Clock](../gleaming_clock/README.md) (`gleaming_clock`) | The game's own clock for Pokemon Crystal: a game day every 72 real minutes (or 24, 3 hours, or the computer's clock), kept in the save. |
| [Gleaming Agenda](../gleaming_agenda/README.md) (`gleaming_agenda`) | Gleaming Crystal's AGENDA for Pokemon Crystal: what is on today and this week (the Bug-Catching Contest, the weekday siblings, Lapras, the swarms, the Lucky Number, Buena's password, the phone's rematches and gifts), a GUIDE, a news station on the radio, and a registry the other Gleaming events mods add to. |
| [Gleaming Daily](../gleaming_daily/README.md) (`gleaming_daily`) | Things that change every day in Pokemon Crystal: an outbreak, the weather, an alpha, a wandering trainer, missions and more. |
| [Gleaming Rockets](../gleaming_rockets/README.md) (`gleaming_rockets`) | Team Rocket comes back to Pokemon Crystal: once the Radio Tower is free, a squad holds one place for three days, then another, until you drive them out. |
| [Gleaming Rivals](../gleaming_rivals/README.md) (`gleaming_rivals`) | Rivals for Pokemon Crystal beside Silver. The first is Kris, the protagonist you did not choose: an optimistic rival who walks into Elm's lab, battles you at the door and catches up with you seven times on the way, and lives next door in New Bark Town. |
| [Gleaming House](../gleaming_house/README.md) (`gleaming_house`) | A house of your own for Pokemon Crystal, in Cherrygrove City: bought from Nora in Goldenrod, decorated by you, with visitors, a basement of services and a Day-Care, and a yard with a garden, a pen and your boxed Pokemon. |
| [Gleaming Celebi](../gleaming_celebi/README.md) (`gleaming_celebi`) | Celebi's event for Pokemon Crystal: after the Hall of Fame, the receptionist in Goldenrod's Pokemon Center gives the GS Ball, and Crystal's own event runs, Kurt and the Ilex Forest shrine; then, with Celebi leading, a trip three years back to Route 22 and a battle with Giovanni. |
| [Gleaming Wild](../gleaming_wild/README.md) (`gleaming_wild`) | Gold's and Silver's wild Pokemon on Pokemon Crystal's maps, mixed with Crystal's at every encounter, so Mareep, Vulpix, Mankey and Girafarig can be caught. |

It also needs Gleaming UI ([`gleaming_ui`](../gleaming_ui/README.md)), which another member needs: the launcher can only offer the pack's own dependencies, one level, so the pack lists it too. It is not counted as a member.

## Installing

- **By hand:** download `gleaming_pack_world-<version>.zip` from the [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and drop it on gen1recomp's launcher. The launcher opens its Dependency Resolver with every member; press **Pull All Available** and keep the window open until the downloads finish: closing it pauses them.
- **From the mod index:** install the pack, then open its actions in the mod manager and press **Check dependencies**, then **Pull All Available**. (gen1recomp 0.4.7 does not open that window by itself after an install from the index.)
- If a member is still missing afterwards, press **Check dependencies** again: the launcher lists what is left.

Every member comes from this repository's latest Release, the same zips as installing them one by one.

## What it does not do

- It has no options and no save data, and it changes nothing in the game.
- Removing the pack leaves its members installed. Remove them one by one if you want them gone.
- Switching a member off is fine: the member stops, and the launcher marks the pack as needing it. The pack itself does nothing either way.
- A member's optional companions (another Gleaming mod it works with when present) are not part of the pack.
