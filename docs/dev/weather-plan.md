# Plan: snow, sandstorm and MIST as daily weathers

Gleaming Daily's DAILY WEATHER (events-plan PR 3) gives three routes a day rain or harsh sunlight: a picture over the map, and every battle on the route starts in that weather. This plan adds three more kinds, asked for on 2026-12-15:

| Kind | On the map | In battle |
| --- | --- | --- |
| Snow | white flakes drifting down with a sway, over a pale blue shade | hail (Gleaming Moveset's HAIL: 1/16 a turn to all but Ice, Blizzard never misses); without Gleaming Moveset, the picture only |
| Sandstorm | sand grains crossing right to left in two tones, over a sand shade | Crystal's sandstorm (1/8 a turn to all but Rock, Ground and Steel) |
| MIST | slow white fog banks over a white shade | the move Mist on both sides for the whole battle: no Pokemon's stats can be lowered by the other side (Intimidate, Growl, Screech... do nothing) |

The mocks (the real game on Route 31 at 16:9, a prototype of PR 1) are in the project files, `gleaming-crystal-mods/daily-lluvia/maqueta-climas-3d.png`. Every kind covers the whole window, in 2D and in Gmarc's Gen 2 Voxel Mod's 3D (PR #328 for rain and sun).

## Decisions taken (gpicart, 2026-12-15)

- Snow is hail in battle, not Gen 9's Snow.
- MIST blocks the other side's stat drops for both sides, the move Mist's rule (CheckMist: a Pokemon's own drops, like Overheat's or Close Combat's, still happen). A weather move (Rain Dance, Sandstorm, Hail, Sunny Day) replaces it, as every weather replaces another.
- Still three routes a day. Each picks its kind among the ones its place allows:
  - every route: rain, sunlight;
  - snow: the cold routes, Route 44, Route 45 and Route 28 (Mt. Silver's), with Lake of Rage's north if it is in the pool;
  - sandstorm: rocky or dusty routes, Route 46, Route 45, Route 26, Route 27, and in Kanto Route 3, Route 4, Route 9, Route 10;
  - MIST: forest, lake and marsh routes, Route 29, Route 30, Route 31, Route 32, Route 34, Route 38, Route 39, Route 43, Lake of Rage, and in Kanto Route 2, Route 12, Route 13, Route 14, Route 15, Route 24, Route 25.
  The lists are cut to the routes in the pool (Johto's routes with grass, Kanto's after the Hall of Fame), so a name that is not there costs nothing. Rain and sun keep their share: a route with four kinds rolls one in four.

## The pull requests

1. **The map** (gleaming_daily). Weather.pick rolls among the place's kinds; Weather.draw draws snow, sand and MIST over the whole window (the prototype's flakes, grains and banks, more flakes than in the mock), cut at a text box like rain. The AGENDA's rows, map marks and news name the new kinds; the debug tab can force any kind on the current route. Tests: pick only gives a kind the route allows, the same day always gives the same kinds, draw covers the window for each kind. Driver: each kind on Route 31, 2D and 3D, at 16:9 and 4:3.
2. **The battles** (gleaming_daily). A battle on a snow route starts in hail when Gleaming Moveset's HAIL is there ("It started to hail!"), on a sand route in Crystal's sandstorm ("A sandstorm brewed!"), both for 255 turns like rain and sun. MIST: battle.weather "mist" with its start line ("A thick MIST covers the field!"), no line each turn, Battle:changeStageAgainstMist answering as if both sides had Mist while it lasts, and Battle:tickWeather wrapped so the engine leaves "mist" alone (as Gleaming Moveset's Hail does for hail). Tests on the engine's battle: Growl and Intimidate fail in MIST, Overheat still lowers its user, Rain Dance ends MIST, hail and sandstorm hurt. Driver: one wild battle per kind.
3. **The look in battle and the closing** (gleaming_battle, docs). The weather chip, 2D and 3D, gets a MIST drawing (snow uses hail's, sand sandstorm's, from PR #327); WeatherAnim plays Crystal's Mist animation for MIST's start line. README, CHANGELOG, the AGENDA's help page and gleaming_daily's README.

Out: fog that lowers accuracy (Gen 4's), snow that is not hail, weather in caves or towns.
