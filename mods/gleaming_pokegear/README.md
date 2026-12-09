# Gleaming Pokegear

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Gleaming Crystal's Pokegear for the original Pokemon Crystal, as an app. It needs [Gleaming UI](../gleaming_ui/README.md), whose pieces it draws with.

The plan is [docs/dev/ui-plan.md](../../docs/dev/ui-plan.md) (gleaming_pokegear, 5 pull requests; this is the first).

## What it changes

- **POKEGEAR** GLEAMING (the default) or CRYSTAL, on the mod's own page under START > MODS. It changes at once.
- With GLEAMING the Pokegear opens on its **home**, the clock card made new, on a white card:
  - a sky in the colours of the time of day (morning, day or night, Crystal's hours), with the sun or the moon over its hour and stars at night;
  - a bar of the day's 24 hours in the three periods' colours, with a pointer at the time;
  - the period's name, the time at twice its size in Crystal's 12-hour clock (`10:40 PM`), how long until the next period and until the new day (midnight);
  - the weekday at the right of the title bar;
  - a **dock** with a button for each app you own (map, phone, radio), each in its own place. Left and right move the yellow cursor, A opens the app; B, START or SELECT close the Pokegear.
- A dark **title bar** takes the place of Crystal's icon strip and its arrow: on an app it shows the app's button and name, and leaves the card's own right half (the map's place name, the phone's signal, the radio's dial) as it is.
- **B on an app goes back home**, with the cursor on that app; on the phone, a call and the Call/Delete menu keep their own B. Left and right on an app still turn to the next card, as in Crystal.
- The map, the phone and the radio keep Crystal's look under the bar for now; the next pull requests redraw them.
- The Fly map and the town map on the wall are not changed.
- With CRYSTAL the Pokegear is Crystal's own.

## Installing

From gen1recomp's mod manager, or download `gleaming_pokegear-<version>.zip` and `gleaming_ui-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip them into gen1recomp's `mods/` folder. It needs your own Pokemon Crystal ROM, imported by gen1recomp.

## Compatibility

- Pokemon Crystal only, gen1recomp v0.4.7 or newer.
- It changes the engine's Pokegear screen (`src/ui/gen2/Pokegear.lua`: `update`, `drawClock`, `drawStrip`, `drawModeArrow`; permission `engine_internals`). If anything goes wrong while drawing, Crystal's Pokegear takes over for the rest of the session and the mod logs why.
- Another mod that redraws the Pokegear's clock card or strip would clash with this one.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).
