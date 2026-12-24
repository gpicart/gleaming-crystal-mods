# adv_split: plan

The physical/special split for the Gen 3 games on gen1recomp (Emerald, Ruby,
Sapphire, FireRed, LeafGreen): every move is physical or special by itself
(the Gen 4 rule), not by its type. First mod of the Gen 3 family in this
repository; the Gen 3 Challenge mods (`adv_ai`, `adv_difficulty`,
`adv_scaling`, `adv_pack_challenge`) share its engine pin, its driver and its
naming.

Status: proposal, waiting for gpicart's OK.

## Why

Gen 3 decides the category by type: types 0 to 8 (Normal to Steel) are
physical, the rest special. No mod in the official index (checked
2026-12-24, 265 mods) brings the split to Gen 3. The Gen 2 one,
[gleaming_split](../../mods/gleaming_split/README.md), is the model: same
rules, same scope, new code, because the Gen 3 battle engine
(`src/core/game3/battle`, a port of pret's pokefirered/pokeemerald) has
nothing in common with Gen 2's.

## Names

- Id `adv_split`, title "Advance Split". No "gleaming" in Gen 3 names
  (gpicart, 2026-12-24); `adv_` marks the family and is free in the index.
- Folder `mods/adv_split/`, beside the Gen 2 mods.
- Manifest: `games: ["gen3"]`, `api: 3`, `permissions: ["engine_internals"]`,
  `game_version: ">=0.4.20"`.

## Where Gen 3 decides by type (gen1recomp v0.4.20)

All of them call `Types.isPhysical(typeId)` (`battle/types.lua`), looked up on
the module table at every call:

| Place | What it decides |
| --- | --- |
| `Damage.base` (`battle/damage.lua`) | Attack or Sp. Atk, Defense or Sp. Def, their stages, burn, Reflect or Light Screen, which stat a type-boosting item (Charcoal, Black Belt...) raises |
| `Damage.calc` | the `physical` flag handed to Counter, Mirror Coat and the hit record |
| `Hit.dealDamage` (`battle/effects/hit.lua`) | `lastPhysicalDamageTaken` / `lastSpecialDamageTaken` (what Counter and Mirror Coat answer), the `kind` of the `battle.damage_dealt` event |
| `Ctx:accuracyCheck` (`battle/engine.lua`) | Hustle's accuracy drop |
| OHKO line in `engine.lua` | the hit record of Fissure/Guillotine/Horn Drill/Sheer Cold |
| `moves.lua` `from_rom` | the `category` a move view shows other mods |

The engine's own type overlay (`types` registry, `category` per type) only
changes a whole type, so it cannot do the split.

## How

- **One scoped answer.** The mod replaces `Types.isPhysical` with a function
  that, while a known move is being worked out, answers that move's category,
  and otherwise falls through to the engine's own. The scope is opened by
  wrapping the functions above (`Damage.calc`, `Damage.base`,
  `Hit.dealDamage`, `Ctx.accuracyCheck`, the OHKO path) with the move they
  already receive, and closed when they return (also on error). Confusion's
  self-hit and other typeless damage have no move, so they keep the engine's
  answer.
- **Move views.** `Moves.get` results get the move's own `category`, so
  other mods and the summary read the same thing.
- **The table.** `src/Categories.lua`, written by hand from the later games,
  lists only the damaging moves whose own category differs from their type's
  (54 of the 354), with the type next to each: a test fails on an entry that
  agrees with its type. Status moves keep "status" (power 0, as the engine
  says). A mod that adds moves can register a category.
- **SPLIT option**, on by default, read on every call: off gives the engine's
  answer byte for byte.
- **Exports** for the other Gen 3 mods: `enabled()`, `category(moveId)`
  ("physical", "special" or "status"), `register(moveId, category)`.
  `adv_ai` uses `category` when the split is installed and on, else the type.

What follows the category, then: the stats and stages used, burn, Reflect and
Light Screen, type-boosting items, Choice Band (Attack), Thick Club, Light
Ball, Deep Sea Tooth/Scale and Soul Dew (they raise a stat, so they help the
moves that use it), Hustle, Counter and Mirror Coat, and the AI's damage
estimates (they call the same `Damage` functions).

Not changed: the native AI scripts judge Reflect, Light Screen, Attack Down
and Sp. Atk Down by the TARGET POKEMON's types (`PhysicalTypeList` /
`SpecialTypeList` in the ROM's AI scripts), not by its moves. That rough
guess is as rough with the split as without it; a better read belongs to
`adv_ai`.

## The 54 moves

Special now: Razor Wind, Gust, Sonic Boom, Acid, Hyper Beam, Night Shade,
Smog, Sludge, Swift, Tri Attack, Snore, Aeroblast, Sludge Bomb, Mud-Slap,
Hidden Power, Ancient Power, Shadow Ball, Uproar, Spit Up, Hyper Voice,
Weather Ball, Air Cutter, Silver Wind, Signal Beam, Mud Shot, Doom Desire.

Physical now: Fire Punch, Ice Punch, Thunder Punch, Vine Whip, Bite,
Razor Leaf, Waterfall, Clamp, Crabhammer, Thief, Flame Wheel, Feint Attack,
Outrage, Spark, Sacred Fire, Pursuit, Crunch, Beat Up, Knock Off, Dive,
Blaze Kick, Ice Ball, Needle Arm, Bullet Seed, Icicle Spear, Dragon Claw,
Volt Tackle, Leaf Blade.

## PRs

1. **Engine pin, driver, skeleton and table.** `tools/upstream3.sh` pins
   gen1recomp v0.4.20 (ed201a9) in `.upstream3/`, apart from the Gen 2 pin
   (v0.4.7), so no Gen 2 mod is retested. `tools/driver3.sh` runs a driver on
   a Gen 3 game (`VERSION=emerald|firered|leafgreen`, ROM paths from the
   environment), for every Gen 3 mod. Manifest, README stub,
   `Categories.lua` with all 354 moves resolved, tests (every id exists in
   the engine's move names, no redundant entry, every move resolves), a
   first driver that boots Emerald and FireRed with the mod and prints a
   few categories. No gameplay change yet.
2. **Damage, Counter and Mirror Coat.** The scoped `Types.isPhysical`, the
   wraps, the move views, the option and the exports. Unit tests on the real
   `Damage` functions with lopsided mons (Attack 200 / Sp. Atk 20): which
   stat, which stage, which screen, which item, burn, Hustle, Counter vs
   Crunch, Mirror Coat vs Shadow Ball, option off = engine's numbers. Driver:
   a real battle in Emerald and in FireRed with a moved move.
3. **The player sees it.** Mock first (gpicart's rule). A small mark of the
   mod's own (physical / special / status) in the battle move box beside
   TYPE, the same art as gleaming_split, drawn at the box's place in the
   240x160 frame. The battle screen is shared by all five games, so one place.
   The summary screens (one for Emerald/RS, another for FR/LG) are left for
   later.
4. **Release.** README (what changes, install, compatibility, credits,
   license, use of AI), CHANGELOG, `tools/release.sh` learns the Gen 3
   folder, index listing files, drivers on all three ROMs.

PRs 2 and 3 can run in parallel after PR 1.

## Compatibility

- Mods that add moves: unknown ids keep the type rule unless registered.
- Mods that wrap `battle.damage`: untouched; the split works below the hook,
  inside the formula.
- Mods that override the `types` registry's category: the split asks the
  engine's answer for moves it does not know, so an overlay still applies to
  those.

## Known balance note

Gen 3 learnsets were built for the type rule: Sneasel and Houndoom gain,
Gyarados and Gengar change. That is the split working, not a bug.

## Tests

- Unit (LuaJIT, in CI) against the pinned `.upstream3/` modules.
- Drivers in the cloud with gpicart's Emerald, FireRed 1.1 and LeafGreen 1.1
  ROMs.
