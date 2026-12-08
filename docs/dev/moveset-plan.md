# gleaming_moveset: plan

A standalone mod for the ORIGINAL Pokemon Crystal on gen1recomp: Gleaming
Crystal's movesets (own level-up, egg, TM and tutor lists for every species,
written by role) and the moves those lists need, the Fairy type included.
Second mod of this repository, after `gleaming_split`.

Status: proposed. Merging this pull request is gpicart's OK to start coding.

## What was measured

Gleaming Crystal's level-up lists (`cart/runtime/learnsets/` at `bdac178`)
against Crystal's 251 moves (gen1recomp v0.4.7, `rom_manifest_crystal.json`):

| | moves | rows |
| --- | --- | --- |
| All rows | 362 | 2293 |
| Moves Crystal has | 161 | 1504 |
| Gleaming's own new moves (Wave Crash, the fangs, Draco Meteor...) | 23 | 84 |
| Modern moves Gleaming took for granted (Knock Off, Close Combat, U-turn...) | 70 | 552 |
| Crystal moves under another name or merged (Healinglight, Fresh Snack...) | 8 | 53 |

So "the new moves" are about 93, not 23, and they are 28% of the rows.
Crystal has no Fairy type, no regional forms and none of the species after
its 251; 18 form lines and every later evolution drop out.

gpicart chose the complete scope: all 93 moves, the Fairy type, new TMs and
tutors, and an own animation for every new move.

## The mod

- Id `gleaming_moveset`, folder `mods/gleaming_moveset/`, games `["crystal"]`,
  `game_version` `>=0.4.7`, license and README rules as `gleaming_split`.
- **Depends on `gleaming_split`** (`dependencies`, not optional). The lists
  are written by role and make no sense when Waterfall is special. Each new
  move's category is handed to the split through its `exports.register`.
- One option, `MOVESETS`: `GLEAMING` (default) or `CRYSTAL`. It switches the
  lists (level-up, egg, TM and tutor compatibility). The new moves, the Fairy
  type and the new TM items exist either way, so a save never holds a move
  the game does not know while the mod is installed.
- Saves keep moves by string id (engine docs, "Mod script indices"), so going
  past 251 moves breaks nothing. What a save does after the mod is removed is
  checked in PR 1 and written in the README.

## Rules

- Never touch the engine: registries first (`moves`, `move_effects`,
  `type_chart`, `battle_anims`, `rom_text`, `ai_classes`, `pokemon`, `items`,
  `marts`), hooks next, `Patch.wrap` only where neither reaches.
- Clean room. Nothing comes from a ROM and nothing from Polished Crystal's
  data or code:
  - A move's numbers, type and category are facts about the later games,
    typed by hand. Where Gleaming chose its own numbers, those are ours.
  - The lists are Gleaming's own work and are carried over as they are.
    Gleaming's TM compatibility is stored as differences against a ROM's
    lists, so it cannot be carried: here every TM and tutor list is written
    whole, drafted from the public learnsets of the later games and reviewed
    by hand.
  - Gleaming's 23 animations are scripts made of Polished's pieces and are
    not copied. Every animation here is composed again from Crystal's own
    objects, graphics, background effects and sounds, by name through the
    `battle_anims` registry.
- Anything the player sees on a screen or a map (the Fairy type's name and
  colour, a new person, an item ball) is shown to gpicart as a picture before
  it is coded. Every animation is shown as a gif before its PR merges.
- The repository's rules (CONTRIBUTING.md): English, no-reply commits, one
  squashed commit per PR, tests in `mods/gleaming_moveset/tests/`, CHANGELOG
  and README in the same PR as what the player sees.

## The moves, by what each one costs

The exact rows are fixed in each PR; this is the estimate the PR list is
sized by.

**Data only (about 60).** One record on an effect Crystal already has, plus
the split's category and a description:
Wave Crash, Liquidation, Lava Plume, Mud Shot, Poison Fang, Discharge,
Shadow Sneak, Dual Chop, Struggle Bug, Snarl, Signal Beam, Mirror Shot,
Vacuum Wave, Triple Axel, Leaf Blade, Psycho Cut, Aerial Ace, Air Slash,
Aqua Jet, Aqua Tail, Astonish, Aura Sphere, Brave Bird, Bug Buzz, Bulldoze,
Bullet Punch, Dark Pulse, Dragon Claw, Dragon Pulse, Drain Punch, Earth
Power, Energy Ball, Extrasensory, Flash Cannon, Focus Blast, Giga Impact,
Gunk Shot, Hyper Voice, Ice Shard, Icicle Crash, Icicle Spear, Iron Head,
Nasty Plot, Night Slash, Poison Jab, Power Gem, Power Whip, Rock Blast,
Roost, Scald, Seed Bomb, Shadow Claw, Stone Edge, Water Pulse, Wild Charge,
X-Scissor, Zen Headbutt, Phantom Force (Fly's effect and its own charge
line). High critical moves join the engine's `highCriticalMoves` table.

**A small rule each (about 20).** The effect is close to one Crystal has:
the three fangs (status and flinch), Draco Meteor and Close Combat (the
user's own stats fall), Calm Mind, Bulk Up, Dragon Dance, Hone Claws and
Shell Smash (several stats at once), Flame Charge, Flare Blitz, Foul Play,
Will-O-Wisp, Hex, Venoshock, Acrobatics, Gyro Ball, Psystrike, Hurricane
(never misses in rain).

**New mechanics (9).** U-turn and Volt Switch (hit, then switch), Knock Off,
Trick, Bug Bite, Sucker Punch, Hail, Toxic Spikes, Trick Room.

**Fairy (7).** Moonblast, Play Rough, Dazzling Gleam, Disarm Voice, Draining
Kiss, Spirit Break, Pixie Slap: data only once the type exists.

**Crystal names for Gleaming's merged moves.** Healinglight becomes Morning
Sun, Synthesis or Moonlight by line; Fresh Snack becomes Softboiled or Milk
Drink; Fury Strikes becomes Fury Attack or Fury Swipes; the rest are
spelling (Faint Attack, Bubblebeam, Solarbeam, Sonicboom, Doubleslap).

Simplifications proposed, to keep the rules small (say no to any of them):

- Roost heals half and does not take the Flying type away for the turn.
- Wave Crash, Brave Bird, Wild Charge and Flare Blitz use Crystal's recoil
  (a quarter), not a third.
- Knock Off removes the item for the battle and has no power bonus.

## Crystal's own moves

Gleaming's lists were balanced on modern numbers. In Crystal, Leech Life has
20 power, Giga Drain 60 and Dig 60, so a list that counts on them is weak.
PR 4 updates the numbers of the Crystal moves the lists rely on, from a table
gpicart approves first (only the moves that change, old and new numbers side
by side). They follow `MOVESETS`: `CRYSTAL` gives the original numbers back.

## The Fairy type

- `type_chart`: the type and its rows (strong against Fighting, Dragon and
  Dark; weak to Poison and Steel; immune to Dragon; resisted by Fire, Poison
  and Steel). No other row of Crystal's chart changes.
- Species: Clefairy, Clefable, Cleffa, Togepi, Snubbull and Granbull become
  Fairy; Jigglypuff, Wigglytuff and Igglybuff Normal/Fairy; Togetic
  Fairy/Flying; Marill and Azumarill Water/Fairy; Mr. Mime Psychic/Fairy.
- Crystal moves that became Fairy later: Charm, Sweet Kiss, Moonlight.
- Screens that print or filter by type (summary, Pokedex entry and its type
  search, the battle move box) are found and listed in the PR; the name and
  colour are shown as a picture first.
- It lives in its own module of this mod, with no code of the lists reaching
  into it, so it can become its own mod later if that is ever wanted.

## The lists

- **Level-up**: Gleaming's lists for Crystal's 251 species; no row above
  level 65; Ditto, Unown, Wobbuffet and Smeargle keep Crystal's. A line whose
  last stage Crystal lacks (Yanma, Aipom, Murkrow, Misdreavus, Gligar,
  Sneasel, Togetic, Piloswine, Porygon2, Tangela, Lickitung, Rhydon,
  Electabuzz, Magmar, Magneton, Scyther, Ursaring, Stantler and others) was
  written for that stage's role: each is reviewed so the list fits the stage
  that is now the last one. gpicart sees those rewritten lists as a table
  before the PR.
- **Egg**: Gleaming's `Eggs.lua` rows, kept to Crystal's species and written
  whole (Crystal's egg moves stay, ours are added, the drops are kept).
- **TMs**: Crystal's TM01 to TM50 and the HMs keep their numbers and moves.
  New TMs from TM51 on teach the moves that are TMs in Gleaming and not in
  Crystal; the list (number, move, where it is found) is a table gpicart
  approves before PR 12. Compatibility of old and new TMs is written whole.
- **Tutors**: Crystal's three stay. The five new tutors (Signal Beam in
  Azalea, Vacuum Wave in Cianwood, Dual Chop and Draco Meteor in Blackthorn,
  Lava Plume on Cinnabar) are people on the map, shown as pictures first.
- **Trainers and wild Pokemon** that have no moves of their own in Crystal's
  data read the level-up lists, so they follow `MOVESETS` too. Trainers with
  written movesets are not touched.

## Animations

No move is ever without one: from the PR that adds it, a new move plays the
animation of the Crystal move nearest to it (a borrowed script, by name).
PRs 14 to 16 then replace all 93 with their own scripts composed of
Crystal's pieces, in three waves, each with a gif per move for gpicart.
Gifs are recorded with a driver on gpicart's computer and his own ROM.

## The trainer AI

A move on an effect Crystal has is already scored by Crystal's AI. Every new
effect gets its scoring in the same PR, as a layer through `ai_classes`
(never use Trick Room when slower turns hurt, switch moves when a switch is
good, Sucker Punch against attackers, set-up when it is safe), and a test
that the AI does not pick the move where it does nothing.

## PRs

1. **Skeleton and one move end to end.** Manifest, dependency on the split,
   `MOVESETS`, CI. Wave Crash as the pilot: record, category, description,
   borrowed animation, one species learning it, a save round trip, and what
   happens to that save without the mod.
2. **Data-only moves, ours** (about 16).
3. **Data-only moves, modern** (about 42).
4. **Crystal's own moves on modern numbers** (table approved first).
5. **Small-rule moves** and their AI.
6. **Mechanics I**: U-turn, Volt Switch, Knock Off, Trick, Bug Bite, Sucker
   Punch, and their AI.
7. **Mechanics II**: Hail, Toxic Spikes, Trick Room, their texts and AI.
8. **The Fairy type** (picture first) and its seven moves.
9. **Level-up lists, Kanto's 151.**
10. **Level-up lists, Johto's 100**, and the review of the lines cut short.
11. **Egg lists.**
12. **New TMs**: items and compatibility (table approved first).
13. **Where the TMs are and the five tutors** (pictures first).
14. **Own animations, wave 1**: Gleaming's 23, composed again.
15. **Own animations, wave 2.**
16. **Own animations, wave 3.**
17. **Closing**: README, CHANGELOG, a full driver pass on gpicart's computer,
   and the release together with `gleaming_split`.

PRs 2 to 8 depend only on PR 1 and can be coded in parallel; 9 to 11 need
the moves; 12 and 13 need 9 and 10; the animations can start after PR 3.

## Risks

- **The engine may not let a registered TM past TM50 work** (the TM pocket
  and the species' `tmhm` list are read in several places). PR 12 starts
  with that check; if it fails, the way around is chosen with gpicart
  before anything else of that PR is coded.
- **A registered effect may not reach every place Crystal dispatches by
  effect** (the AI's scoring, the charge turn, the fail texts). Each
  mechanic PR lists the places it found.
- **Composing 93 animations from Crystal's pieces** is the largest part of
  the work and the one where the result is a matter of taste; the gifs are
  the control.
- **Balance**: trainers and wild Pokemon get stronger lists. This is wanted,
  and it is said in the README.

## Tests

Per PR, in `mods/gleaming_moveset/tests/`, on LuaJIT against the real engine
modules: every row of every list names a move the game has and a species
Crystal has; no level above 65; every new move has a category, a
description that fits the box, and an animation; each rule and mechanic
through the engine's own battle code; the AI's choices; the type chart.
Drivers on gpicart's computer for what needs the ROM.

## Changes while coding

- PR 1: MOVESETS is applied to the game's data when the game is ready and again when the option changes (`mod.options_changed`), so it needs no restart; Crystal's list of each touched species is kept the first time.
- PR 1: until PRs 9 and 10 bring whole lists, `Lists.LEVEL_ADD` adds rows to Crystal's lists (Feraligatr, Wave Crash at 54).
- PR 1: Wave Crash uses Crystal's recoil (a quarter); gpicart kept the quarter for every recoil move (PR 4).
- PR 1, measured: without the mod a save keeps the new move's id; it loads, the summary and battle open, the slot shows the name with no type, and using it says the Pokemon has no move to use (README, "Saves").
- PR 2: the sixteen are the data-only moves of Gleaming's own 23 (Wave Crash was PR 1; the fangs, Draco Meteor and Foul Play go to PR 5, Spirit Break and Pixie Slap to PR 8). Triple Axel first went in on Triple Kick's rule; gpicart then asked for Gleaming's: three kicks, one accuracy roll per kick, stop at the first miss (`everyKickRolls`, `src/Rules.lua`, wraps on useMove/hitOnce/hitTimesText for those moves only).
- PR 2, found: Crystal lists EFFECT_SP_ATK_DOWN_HIT but no move of its own uses it, so the engine neither knows the id nor lowers anything. PR 8 landed first with the same fix (`src/Effects.lua` and the registration loop in `main.lua`), so Struggle Bug and Snarl use it.
- PR 2: a record's `highCrit` puts the move in Crystal's high critical table when the game is ready; `chargeLine` gives a two-turn move its own first line (Phantom Force), which needs the permission `engine_internals` (Effects.chargeText is wrapped; no hook reaches the line).
- PR 5: each small-rule move stands on a Crystal effect where one covers part of it (the fangs on the status hits, the set-up moves on the one-stat raise, Flare Blitz on the recoil, Hurricane on the confusion hit) and the rest is added by move id (`src/SmallRules.lua`): a wrapper on `Battle.useMove` for what comes after the move, the public `battle.damage` and `battle.accuracy` hooks, and a wrapper on `Battle.canAct` for Flare Blitz's thaw. The mod now asks for `engine_internals`.
- PR 5: Will-O-Wisp uses the engine's own `EFFECT_BURN` record (no Crystal move has it). Nasty Plot (moved here from PR 3) stands on `EFFECT_SP_ATK_UP_2`, which no Crystal move uses either: the mod registers the engine's bare "full" marker for it and makes the whole +2 itself.
- PR 5: Flare Blitz uses Crystal's recoil (a quarter), like Wave Crash, pending the answer on the proposed simplification.
- PR 5: two AI layers through `ai_classes`: `GLEAMING_MOVESET_BASIC` (runs with AI_Basic: no Will-O-Wisp on a Fire type, no set-up with every stat at the top) and `GLEAMING_MOVESET_SMART` (runs with AI_Smart). The set-up moves are also scored by Crystal's own AI_Setup and AI_Smart through their Crystal effect.
- PR 4: the table gpicart approved is `src/ModernNumbers.lua` (40 moves: power, accuracy, PP, and four moves moved to another of Crystal's effects with an own description). Applied with MOVESETS at game.ready and on option change; Crystal's values are kept from the game's data the first time, never typed. Left out as new rules: Growth's Attack, Rapid Spin's Speed, Low Kick by weight, Explosion's halving, Hi Jump Kick's crash; Scarlet and Violet's 5 PP healing moves not taken.
- PR 6: the six moves run on effects of this mod's own (`EFFECT_SWITCH_HIT`, `EFFECT_KNOCK_OFF`, `EFFECT_TRICK`, `EFFECT_BUG_BITE`, `EFFECT_SUCKER_PUNCH`), "primary" `move_effects` records that hit through the battle's own `hitOnce` and then do their part; Sucker Punch's +1 is a `battle.turn_order` hook, its check reads what each side chose from `battle.turn_started`; the AI is one `ai_classes` layer. No `Patch.wrap`.
- PR 6: U-turn and Volt Switch bring in the player's first able Pokemon in party order, as gen1recomp's own Baton Pass does: the engine resolves a whole turn at once, so a menu mid-turn would need the battle screen changed. No switch when the target fainted.
- PR 6: Knock Off keeps the 1.5x power against a held item (the proposed simplification was not needed: it costs one line). Items the player loses to Knock Off or Trick come back at `battle.ended`; the player's own Trick on a wild Pokemon stays.
- PR 7: the three mechanics have effects of this mod's own (`EFFECT_HAIL`, `EFFECT_TOXIC_SPIKES`, `EFFECT_TRICK_ROOM`, `move_effects` records). Seams: `Battle:tickWeather` wrapped for hail (Crystal's own knows three weathers), `Battle:spikesDamage` wrapped for the walk-in, `Battle:useMove` wrapped for Rapid Spin, `Battle:tickScreens` wrapped for Trick Room's count, hooks `battle.turn_order` and `battle.accuracy`. Hail takes a sixteenth (Advance's), Trick Room's priority is -7. The AI is one `ai_classes` layer (`GLEAMING_MOVESET_FIELD`) with no flag, so it runs for any trainer with AI; the battle it reads is kept from `battle.started`.
- PR 6 after PR 7: Sucker Punch's battle.turn_order wrap sits outside Trick Room's (priority 100), so priority is settled first and Trick Room only reverses moves of equal priority.
- PR 8: the Fairy type is `src/Fairy.lua` (type byte 28, after DARK's 27, so Conversion 2 can pick it). Its chart adds the canon rows the plan left out: Fighting, Bug and Dark do half to Fairy. Name and look picked by gpicart from screenshots: plain FAIRY text like every Crystal type, last on the Pokedex search wheel. The wheel and EFFECT_SP_ATK_DOWN_HIT (no Crystal move uses it, so gen1recomp's port has no row for it) are patched in the engine's tables: the mod now asks for `engine_internals`.
- PR 8: the move ids are Gleaming Crystal's (`DAZZLINGLEAM`, `DISARM_VOICE`) so its lists carry over. Draining Kiss first used Crystal's drain (half back); gpicart then chose the canon three quarters (src/Drain.lua wraps `useMove` and `Effects.drainAmount`).
- PR 3: Nasty Plot went to PR 5 (no Crystal move uses its effect). Phantom Force, one of Gleaming's own, went in PR 2. So PR 3 is 40 moves.
- PR 3: all 40 are data only, each on an effect a Crystal move uses (Swift, Bite, Quick Attack, Psychic, Icy Wind, Giga Drain, Hyper Beam, Sludge, Spike Cannon, Recover, Ember, Psybeam, Take Down). Roost and Brave Bird use the proposed simplifications (heal half, no type lost; a quarter of recoil). Night Slash, Shadow Claw and Stone Edge carry PR 2's `highCrit`.
- PR 9: the lists are written by `tests/tools/lists_from_gleaming.lua` (left out of the zip) from Gleaming Crystal's own `cart/runtime/learnsets/` into `src/lists/Kanto.lua` (`{ level, move }` rows, Crystal's dex 1 to 151). Moves Gleaming renamed carry Crystal's ids (Feint Attack, BubbleBeam, SolarBeam, SonicBoom); its merged moves get the Crystal move that fits the species: Fury Strikes is Fury Attack (Fury Swipes for Mankey, Primeape, Meowth, Persian), Healing Light is Synthesis (Moonlight for Clefairy's and Jigglypuff's lines, Morning Sun for Butterfree), Fresh Snack is Softboiled.
- PR 9: Crystal teaches on evolving only the rows at the Pokemon's level, so Gleaming's evolution moves (level-1 rows the earlier stage lacks, `EVOLVE`) are put first in what the engine's `Evolution.learnedOnEvolve` returns, with MOVESETS GLEAMING.
- PR 9: the Kanto lines that end earlier in Crystal (Magnemite and Magneton, Electabuzz, Magmar, Mankey and Primeape, Lickitung, Rhyhorn and Rhydon, Tangela) keep Crystal's lists (`src/lists/Hold.lua`) until PR 10's review table.
- PR 11: the egg rows are applied to Crystal's own lists in the game's data (`src/EggLists.lua`, switched with MOVESETS like the level-up lists): Crystal's egg moves stay, a row's `add` and `ours` are added and its `drop` taken out; Crystal's list is never written in the repository. A row's list goes to the line's first stage (the species an egg hatches as). Gleaming's merged moves are Crystal's again (Healing Light is Moonlight for the night lines, Nidoran, Vulpix and Sneasel, and Synthesis for Paras; Feint Attack Faint Attack, Fury Strikes Fury Swipes); later stages and later species are left out of the rows; the legendaries' rows are left out (they cannot breed and Crystal has no egg move tutor).
- PR 11: Gleaming's rows were changes to a list Crystal does not have, so the role cuts its CHANGELOG states are written out for Crystal: Cyndaquil's line ends with Extrasensory, Flare Blitz and Calm Mind (Crystal's Submission dropped too), Magby's keeps Flare Blitz as its one physical move (Crystal's Mega Punch dropped too).
- PR 12: gpicart picked all 55 TMs (TM51 to TM105, Facade and Avalanche left out as moves this mod lacks), and, from screenshots, the rows of TM100 to TM105 moving cursor and name a tile right; those six TMs have names of 11 letters at most. Engine checked first: a registered `TM_<MOVE>` item with `pocket = "TM_HM"` and `teaches` works in the pack, the party and the teaching. Three seams (`src/TmItems.lua`): `Bag.capacity` (the pocket held 57), `PackMenu.tmhmKey` (they sorted after the HMs) and `PackMenu.drawList`. No `tmNumber`: gen1recomp's save converter reads 51 to 57 as the HMs. Attributes are copied from Crystal's TM01 in the player's data.
- PR 12: the lists (`src/Machines.lua`) are drafted by `mods/gleaming_moveset/tests/tools/teach_draft.py` from Showdown's public learnsets with Gleaming's rule, plus a level-up move in the game read counts (a Pokemon that learns a move by level is not also listed for its TM) and generation 2's TM and tutor codes (Crystal's own), so the driver finds no species losing anything on the real ROM. With CRYSTAL the old machines read Crystal's lists from the game and the new TMs keep theirs. Prices by power, 2000 to 5500; places and shops are PR 13.
- PR 13: gpicart chose the places from in-game pictures: the nine of Gleaming Crystal's own TM places that Crystal's maps allow (balls and gifts, `src/Places.lua`), the other 46 in marts by the leader's type, the nine also sold at Celadon 3F (Crystal's TMs are used up), and the five tutors in their Gleaming towns. Every cell is checked on the real maps by the driver (`tests/drivers/places.lua`: free floor, reached from the warps by `Map:stepPermitted` onto walkable collision). Balls are copies of one of Crystal's item balls; the balls' and gifts' event flags start at 4096, past Crystal's 2048 (the save keeps the bitfield sparse). Mart rows are appended to the game's own shelves when the game is ready. A tutor's script ends in a mod command that opens gen1recomp's `src/ui/gen2/MoveTutor.lua` screen and waits for it; the five tutor moves join the species' `tmhm` lists (what that screen reads), with either MOVESETS. Their lists are Gleaming's, kept to Crystal's species.
- PR 13: every move tutor wears Gleaming Crystal's tutor sprite (gpicart): the same drawing, baked through `Assets.compose` (no picture file), on a copy of SPRITE_SAGE; Crystal has eight object palettes and none purple, so a ninth is added for every time of day. Crystal's own Goldenrod tutor is found by its script reaching `special MoveTutor`. In gen1recomp v0.4.7 that special is still a stub that answers "cancelled", so Crystal's tutor teaches nothing; his three moves are TMs here anyway (Mahogany).
- PR 10: Johto's lists are `src/lists/Johto.lua` (same tool). Smeargle keeps Crystal's list as the plan says (Gleaming's Sketch every five levels stays Gleaming's). Gleaming's Double Slap is Crystal's DoubleSlap; Fresh Snack is Milk Drink for Miltank; Healing Light is Moonlight for Cleffa, Igglybuff and Umbreon, Morning Sun for Espeon; Fury Strikes is Fury Swipes for Sentret's, Aipom's, Sneasel's and Teddiursa's lines.
- PR 10, the review of the twenty lines cut short: Gleaming's stages share their levels, so seventeen lists already carry every move of the missing stage and stay as written. gpicart approved three changes (`src/lists/Review.lua`, applied by the tool): Electabuzz gets Thunderbolt at 40 and Thunder at 55 (Wild Charge to 43, Cross Chop to 46), since Crystal's Electabuzz leans special and the list was written for a physical Electivire; Rhydon gets Rhyperior's Iron Head and Ursaring Ursaluna's Bulldoze as evolution moves. `src/lists/Hold.lua` is gone, and so is `Lists.LEVEL_ADD`.
- PR 15: the 70 moves after wave 1 were split by block: wave 2 (PR 15) has the 30 of PRs 5 to 8, wave 3 (PR 16) the 40 modern ones. Each later wave lives in its own file (`src/anims/Wave2.lua`, `Wave3.lua`) merged by `Anims.addWave`. Draining Kiss has no script in Gleaming Crystal: its own is composed from Sweet Kiss, Absorb's orbs in red and Giga Drain's glimmers.
- PR 16: the 40 modern moves' animations are `src/anims/Wave3.lua`, added to `src/Anims.lua` with `Anims.addWave`. Gleaming Crystal plays the later games' animation for 38 of them, its own composed lava columns for Earth Power and Magnitude's for Bulldoze; each follows that choreography with Crystal's pieces. Pieces that draw wrong in Crystal's palettes were swapped: sludge blobs rise as green bubbles, a tinted Zap Cannon ball draws black so Aura Sphere throws Shadow Ball's ball in another palette, Psych Up's rays look like marks so Zen Headbutt uses Flash rays, Gunk Shot keeps the screen's palette. Ice rocks (Icicle Crash, Icicle Spear) are Crystal's rocks in the blue palette.
- PR 17: closing. All 18 unit suites and all 13 drivers of both mods passed in one pass on the real game with gpicart's own Crystal ROM (run in the cloud, not on gpicart's computer). The `field` driver's two failures were the driver's: since the lists came in, the second Snorlax used Crunch, and with the battle's roller at 0 (every hit critical) it knocked the foe out on turn 6, before Trick Room's last end of turn; it now uses Defense Curl. README, CHANGELOG and the index description now describe the finished mod. The Release (with Gleaming Split) waits for gpicart, who holds it until more mods are ready.
