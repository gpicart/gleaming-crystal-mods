# Gleaming Moveset

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Gleaming Crystal's movesets for the original Pokemon Gold, Silver and Crystal: level-up, egg, TM and tutor lists written by role, and the newer moves those lists need. Needs [Gleaming Split](../gleaming_split/README.md).

Part of the [Modern Battle Mechanics Pack](../gleaming_pack_modern/README.md).

## What it changes

- **94 new moves**: Gleaming Crystal's own (Wave Crash, Liquidation, Triple Axel, Phantom Force, Pixie Slap...) and the later games' moves its lists use (Close Combat, U-turn, Knock Off, Dragon Dance, Scald, Stone Edge...). Each has its type, category, power, accuracy, PP, description and its own animation made of Crystal's pieces. The few with new mechanics (switching out, knocking items off, Hail, Toxic Spikes, Trick Room) work as in the later games, and trainers know how to use them.
- **The Fairy type** and seven Fairy moves; Clefairy's, Jigglypuff's, Togepi's, Snubbull's and Marill's lines and Mr. Mime are Fairy or part Fairy.
- **Gleaming Crystal's lists** for 247 of the 251 Pokemon: level-up (never above level 65, with evolution moves), egg, TM, HM and tutor lists, written by role. Your evolved Pokemon can still learn their pre-evolutions' moves.
- **40 of Crystal's own moves on their modern numbers** (Flamethrower 90, Leech Life 80, Tackle 40...), since the lists were written for them.
- **55 new TMs, TM51 to TM105**, sold in the marts or found where Gleaming Crystal has them, **five new move tutors** and an **egg-move tutor** on Route 34.
- **The MOVESETS option**: `GLEAMING` (default) or `CRYSTAL`, which gives back every one of Crystal's lists and numbers, at once and with no restart. The new moves, the Fairy type, the TMs and the tutors stay either way.

## In detail


- **Wave Crash**, the first new move: Water, physical, 120 power, 100 accuracy, 10 PP; the user takes a quarter of the damage back (Crystal's recoil). It has its own animation (see Animations below).
- **Sixteen more of Gleaming Crystal's own moves**, each on an effect Crystal already has and with its own animation.

  | Move | Type | Category | Power | Acc. | PP | Effect |
  |---|---|---|---|---|---|---|
  | Liquidation | Water | physical | 85 | 100 | 10 | 20% Defense down |
  | Lava Plume | Fire | special | 80 | 100 | 15 | 30% burn |
  | Mud Shot | Ground | special | 55 | 95 | 15 | lowers Speed |
  | Poison Fang | Poison | physical | 50 | 100 | 15 | 50% poison |
  | Discharge | Electric | special | 80 | 100 | 15 | 30% paralysis |
  | Leaf Blade | Grass | physical | 90 | 100 | 15 | high critical ratio, as Slash |
  | Shadow Sneak | Ghost | physical | 40 | 100 | 30 | goes first, as Quick Attack |
  | Dual Chop | Dragon | physical | 40 | 90 | 15 | hits twice |
  | Struggle Bug | Bug | special | 50 | 100 | 20 | lowers Sp. Atk |
  | Signal Beam | Bug | special | 75 | 100 | 15 | 10% confusion |
  | Snarl | Dark | special | 55 | 95 | 15 | lowers Sp. Atk |
  | Mirror Shot | Steel | special | 65 | 85 | 10 | 30% accuracy down |
  | Psycho Cut | Psychic | physical | 70 | 100 | 20 | high critical ratio, as Slash |
  | Vacuum Wave | Fighting | special | 40 | 100 | 30 | goes first, as Mach Punch |
  | Triple Axel | Ice | physical | 20 | 90 | 10 | three kicks, each harder (20, 40, 60); every kick rolls its own accuracy and the move stops at the first miss |
  | Phantom Force | Ghost | physical | 90 | 100 | 10 | vanishes on the first turn, strikes on the second; nothing reaches it in between, not even Gust or Thunder |

- **Moves with a small rule each** (from the later games; each has its own animation):
  - **Fire Fang, Ice Fang, Thunder Fang** (65 power, 95 accuracy): a 10% burn, freeze or paralysis and a separate 10% flinch.
  - **Draco Meteor** (Dragon, special, 130) lowers the user's Special Attack two stages; **Close Combat** (Fighting, physical, 120) its Defense and Special Defense one each; **Flame Charge** (Fire, physical, 50) raises its Speed one.
  - **Calm Mind** (Special Attack and Special Defense), **Bulk Up** (Attack and Defense), **Dragon Dance** (Attack and Speed), **Hone Claws** (Attack and accuracy), **Nasty Plot** (Special Attack +2) and **Shell Smash** (Attack, Special Attack and Speed +2, Defense and Special Defense -1). A stat already at the top does not stop the others from rising.
  - **Flare Blitz** (Fire, physical, 120): a quarter of the damage back (Crystal's recoil), a 10% burn, and a frozen user thaws out to use it.
  - **Will-O-Wisp** (Fire, 85 accuracy) burns the target; never a Fire type.
  - **Foul Play** (Dark, physical, 95) hits with the target's own Attack and its stages; **Psystrike** (Psychic, special, 100) hits the target's Defense.
  - **Hex** (Ghost, 65) doubles against a target with a status, **Venoshock** (Poison, 65) against a poisoned one, **Acrobatics** (Flying, 55) when the user holds no item; **Gyro Ball** (Steel) is stronger the slower the user is, up to 150.
  - **Hurricane** (Flying, special, 110, 70 accuracy): may confuse; like Thunder, never misses in rain and is less accurate in sun, and it reaches a target up with Fly.
  - Trainers know these rules: they do not throw Will-O-Wisp at a Fire type or set up with every stat at the top, and the smarter ones save Hex for a target with a status, Gyro Ball for when they are slower, and Hurricane for the rain.
- **Six moves with rules of their own**, each with its own animation.
  - **U-turn** (Bug, physical, 70) and **Volt Switch** (Electric, special, 70): hit, then the user goes back if someone can take its place. Yours is replaced by your first able Pokemon in party order (there is no menu in the middle of a turn); a trainer sends in one that resists your Pokemon if it has one. No switch if the target fainted, the hit missed or did not affect, or the user is wild.
  - **Knock Off** (Dark, physical, 65): knocks away the target's held item, and hits 1.5 times as hard while it holds one. Not through a Substitute; Mail stays.
  - **Trick** (Psychic, status): swaps held items with the target. Fails if neither holds anything, against a Substitute, or with Mail.
  - **Bug Bite** (Bug, physical, 60): eats the target's Berry and gets what it does (HP, a cure, PP). Berry Juice is not a Berry.
  - **Sucker Punch** (Dark, physical, 70, 5 PP): moves first (like Quick Attack), but fails unless the target picked an attack this turn and has not moved yet.
  - Items your Pokemon lose to Knock Off or Trick are back when the battle ends. Your own Trick on a wild Pokemon is a real trade. A Berry eaten by Bug Bite is gone, as one its holder eats.
  - Trainers know when these are worth it: a Trick that would fail is never used, Knock Off and Bug Bite are favoured against an item or a Berry, Sucker Punch after an attack, and U-turn when your Pokemon have the upper hand.
- **Hail** (Ice, 10 PP): a fourth weather beside rain, sun and sandstorm. For five turns every mon that is not Ice-type loses a sixteenth of its max HP at the end of each turn, and Blizzard never misses. Rain Dance, Sunny Day and Sandstorm replace it, and it replaces them. It has its own animation: hailstones falling on a white screen.
- **Toxic Spikes** (Poison, 20 PP): up to two layers on the foe's side. A mon that walks in on one layer is poisoned, on two badly poisoned. Flying-types float over them, Steel-types and a side under Safeguard are not poisoned, and a Poison-type that walks in takes them all away. Rapid Spin blows them away too. Its animation throws Spikes' spikes and poison bubbles rise on the foe.
- **Trick Room** (Psychic, 5 PP, goes last): for five turns, the turn it is used included, the slower mon moves first among moves of the same priority. Quick Claw still works. Using it again while it lasts ends it. Its animation warps the screen while red panels flicker all over it.
- Trainers use these three where they help: hail when it only hurts the other side, Toxic Spikes while you have Pokemon left to send in (never a third layer), Trick Room when their mon is the slower one.
- **The Fairy type.** Fairy hits Fighting, Dragon and Dark for double and Fire, Poison and Steel for half; Poison and Steel hit it for double, Fighting, Bug and Dark for half, and Dragon does not affect it. No other matchup of Crystal changes. Clefairy, Clefable, Cleffa, Togepi, Snubbull and Granbull are Fairy; Jigglypuff, Wigglytuff and Igglybuff Normal/Fairy; Togetic Fairy/Flying; Marill and Azumarill Water/Fairy; Mr. Mime Psychic/Fairy. Charm, Sweet Kiss and Moonlight are Fairy moves. The summary and the battle print FAIRY like any other type, and the Pokedex search has it last on its type wheel, after STEEL.
- **Seven Fairy moves**, each with its own animation:

  | Move | Category | Power | Accuracy | PP | Effect |
  |---|---|---|---|---|---|
  | Moonblast | special | 95 | 100 | 15 | 30% chance to lower special attack |
  | Play Rough | physical | 90 | 90 | 10 | 10% chance to lower attack |
  | Dazzling Gleam | special | 80 | 100 | 10 | none |
  | Disarming Voice | special | 40 | never misses | 15 | none |
  | Draining Kiss | special | 50 | 100 | 10 | heals three quarters of the damage |
  | Spirit Break | physical | 75 | 100 | 15 | lowers special attack |
  | Pixie Slap | physical | 40 | 100 | 30 | none; Gleaming Crystal's own early Fairy move |
- **40 moves from the later games** that the lists use, each with its modern type, power, accuracy, PP, category and added effect, built on effects Crystal already has: Aerial Ace and Aura Sphere never miss; Aqua Jet, Bullet Punch and Ice Shard go first; Icicle Spear and Rock Blast hit two to five times; Drain Punch drains; Giga Impact needs a turn to recharge; Night Slash, Shadow Claw and Stone Edge land critical hits more often. Two are simpler than in the later games: Roost heals half without losing the Flying type, and Brave Bird gives back a quarter of the damage, as Crystal's recoil does. Each has its own animation. The full list: Aerial Ace, Air Slash, Aqua Jet, Aqua Tail, Astonish, Aura Sphere, Brave Bird, Bug Buzz, Bulldoze, Bullet Punch, Dark Pulse, Dragon Claw, Dragon Pulse, Drain Punch, Earth Power, Energy Ball, Extrasensory, Flash Cannon, Focus Blast, Giga Impact, Gunk Shot, Hyper Voice, Ice Shard, Icicle Crash, Icicle Spear, Iron Head, Night Slash, Poison Jab, Power Gem, Power Whip, Rock Blast, Roost, Scald, Seed Bomb, Shadow Claw, Stone Edge, Water Pulse, Wild Charge, X-Scissor, Zen Headbutt.
- **MOVESETS** option: `GLEAMING` (default) or `CRYSTAL`. With `GLEAMING`, the Pokemon learn Gleaming Crystal's lists; with `CRYSTAL`, every list is Crystal's own. It takes effect at once, no restart. The new moves exist either way.
- **Level-up lists** (with `GLEAMING`): 247 of Crystal's 251 Pokemon learn Gleaming Crystal's lists, written by role, never above level 65: Pikachu gets Volt Switch, Nasty Plot and Wild Charge, Clefairy Moonblast and Calm Mind, Charizard Air Slash and Hurricane, Feraligatr Liquidation, Wave Crash and Close Combat. Wild Pokemon and trainers without moves of their own learn from them too. Ditto, Unown, Wobbuffet and Smeargle keep Crystal's lists: their moves are their gimmick. Twenty lines that go one stage further in the later games (Magneton, Electabuzz, Rhydon, Sneasel, Togetic, Porygon2 and others) were reviewed for the stage that is the last one here: Electabuzz, which leans special in Crystal, learns Thunderbolt at 40 and Thunder at 55.
- **The line's moves** (with either MOVESETS): your own evolved Pokemon also learn their pre-evolutions' level-up moves, each at the level of the nearest pre-evolution that learns it, on a level-up, a Rare Candy and in the Day-Care; a move it learns itself keeps its own level. With `CRYSTAL`, 42 Pokemon get 138 moves this way (Victreebel gets back Weepinbell's and Bellsprout's Growth, Wrap, Poisonpowder, Stun Spore, Acid and Slam). Gleaming Crystal's lists were written for each stage, so with `GLEAMING` only 18 Pokemon get something (53 moves: Ampharos gets Flaaffy's Thunder at 46; also Beedrill, Bellossom, Butterfree, the Eeveelutions, Gyarados, Politoed, Poliwrath, Scizor, Slowbro, Slowking, Steelix, Sunflora, Ursaring). Wild and trainer Pokemon keep the species' own list. [Gleaming Comforts](../gleaming_comforts/README.md)' RELEARN and [Gleaming Dex](../gleaming_dex/README.md)'s Moves page show the full list.
- **Evolution moves** (with `GLEAMING`): a Pokemon learns some moves the moment it evolves, as in the later games: Charizard gets Wing Attack, Dragon Claw, Air Slash and four more, Arbok Crunch and two fangs, Arcanine Extreme Speed, Gyarados Bite and Aqua Jet, Rhydon Iron Head, Ursaring Bulldoze, Crobat X-Scissor.

- **Crystal's own moves on modern numbers** (with `GLEAMING`): the lists were written for the later games' numbers, so 40 of Crystal's moves take them.

  | Move | Now |
  | --- | --- |
  | Tackle | 40 power, 100% |
  | Vine Whip | 45 power, 25 PP |
  | Leech Life | 80 power, 10 PP |
  | Lick | 30 power |
  | Rock Smash | 40 power |
  | Rapid Spin | 50 power |
  | Fire Spin | 35 power, 85% |
  | Giga Drain | 75 power, 10 PP |
  | Dig | 80 power |
  | Pin Missile | 25 power, 95% |
  | Crabhammer | 100 power, 90% |
  | Hi Jump Kick | 130 power, 10 PP |
  | Outrage, Thrash, Petal Dance | 120 power, 10 PP |
  | Zap Cannon | 120 power |
  | Flamethrower, Ice Beam, Thunderbolt, Surf | 90 power |
  | Fire Blast, Blizzard, Thunder, Hydro Pump | 110 power |
  | Disable, Glare, Scary Face | 100% |
  | Toxic, Wrap, Thunder Wave | 90% |
  | Swagger | 85% |
  | Absorb | 25 PP |
  | Mega Drain | 15 PP |
  | Swords Dance, Barrier, Growth | 20 PP |
  | Waterfall | may make the foe flinch (20%) |
  | Crunch | may lower Defense (20%) instead of Special Defense |
  | Acid | may lower Special Defense (10%) instead of Defense |
  | String Shot | lowers Speed by two stages |

  Only numbers change: Growth still raises Special Attack alone, Rapid Spin does not raise Speed, Low Kick is not by weight, and the healing moves keep Crystal's PP. With `CRYSTAL`, every move has Crystal's numbers again. A Pokemon's PP follow at the next full heal.

- **Egg lists** (with `GLEAMING`): Gleaming Crystal's egg moves for every line that can breed. Each line keeps Crystal's egg moves and gains the ones the later games give it, plus moves Gleaming's level-up lists took out that it can learn no other way (Bulbasaur Ancient Power, Squirtle Close Combat, Growlithe Dragon Dance, Marill Play Rough, Larvitar Close Combat...). The special attackers lose Crystal's weak physical egg moves: Cyndaquil's list becomes Extrasensory, Flare Blitz and Calm Mind; Magby keeps Flare Blitz as its one physical move; Natu, Yanma and Houndour are cut the same way, and Yanma gets Baton Pass. With `CRYSTAL`, every egg list is Crystal's again. The legendaries cannot breed, so they have none.

- **55 new TMs, TM51 to TM105**: the moves that are TMs in Gleaming Crystal and not in Crystal, Crystal's tutor moves Flamethrower, Thunderbolt and Ice Beam among them. They sit in the TM/HM pocket after TM50 and before HM01, and the pocket has room for all of them beside Crystal's 50 TMs and 7 HMs; the rows of TM100 to TM105 move their cursor and move name one tile right so the third digit fits. They are used like Crystal's: one teaching each.

  TM51 Dragon Claw, TM52 Calm Mind, TM53 Hail, TM54 Bulk Up, TM55 Venoshock, TM56 Hone Claws, TM57 Ice Beam, TM58 Light Screen, TM59 Safeguard, TM60 Bulldoze, TM61 Thunderbolt, TM62 Reflect, TM63 Flash Cannon, TM64 Flamethrower, TM65 Aerial Ace, TM66 Substitute, TM67 Flame Charge, TM68 Rock Slide, TM69 Dazzling Gleam, TM70 Leech Life, TM71 Roost, TM72 Focus Blast, TM73 Energy Ball, TM74 False Swipe, TM75 Scald, TM76 X-Scissor, TM77 Wild Charge, TM78 Dark Pulse, TM79 Dragon Pulse, TM80 Drain Punch, TM81 Will-O-Wisp, TM82 Acrobatics, TM83 Water Pulse, TM84 Explosion, TM85 Shadow Claw, TM86 Poison Jab, TM87 Giga Impact, TM88 U-turn, TM89 Stone Edge, TM90 Volt Switch, TM91 Thunder Wave, TM92 Gyro Ball, TM93 Swords Dance, TM94 Liquidation, TM95 Mud Shot, TM96 Snarl, TM97 Psycho Cut, TM98 Phantom Force, TM99 Thunder Fang, TM100 Triple Axel, TM101 Foul Play, TM102 Play Rough, TM103 Fire Fang, TM104 Ice Fang, TM105 Discharge.

- **Where the new TMs are found**: most are sold in Crystal's marts, each in the town whose leader is of its type, and nine lie in the world. A mart sells its TMs only once you have that town leader's badge, so a TM never helps against the gym of its own town. And Gleaming Crystal's power rule holds wherever a TM or a tutor move is found: below five Johto badges it hits for 60 at most, below eight for 80 at most, so each one sits where you already have the badges for it and you can use it the moment you find it (Thunder Fang, Fire Fang, Ice Fang, Triple Axel, Foul Play and Discharge stay where Gleaming Crystal has them).
  - Violet: Aerial Ace, Acrobatics. Azalea: False Swipe. Goldenrod Dept. Store 5F: Fire Fang, Ice Fang, Thunder Fang, Hone Claws, Calm Mind, Swords Dance, Light Screen, Reflect, Safeguard, Substitute, Thunder Wave, Bulldoze, and with the eight Johto badges Ice Beam, Thunderbolt and Flamethrower. Ecruteak: Will-O-Wisp, Flame Charge. Olivine: Water Pulse, Flash Cannon, Gyro Ball. Cianwood: Drain Punch, Bulk Up, Shadow Claw. Mahogany, once Team Rocket's shop is gone: Hail. Blackthorn: Dragon Claw, Dragon Pulse, Roost.
  - Viridian: U-turn, Explosion. Pewter: Rock Slide, Stone Edge. Cerulean: Scald, Liquidation. Vermilion: Wild Charge, Volt Switch. Lavender (no gym, from the eight Johto badges): Dark Pulse. Celadon Dept. Store 3F: Energy Ball, Giga Impact. Fuchsia: Poison Jab. Saffron: Dazzling Gleam, Focus Blast, Psycho Cut, Play Rough.
  - In balls: Mud Shot in Union Cave, Snarl in Ilex Forest, X-Scissor on Route 43, Leech Life on Route 44, Venoshock in Team Rocket's hideout, Triple Axel in the Ice Path. Given once: Discharge by the Olivine Lighthouse's keeper, Foul Play by the Radio Tower's producer once Team Rocket is gone, Phantom Force by a medium in Lavender Town. These nine are also sold at Celadon Dept. Store 3F, so none is a one-time TM.
  - Two phone calls tell you: once Falkner is beaten, Cap (or Prof. Elm, without [Gleaming Rivals](../gleaming_rivals/README.md) or Cap's number) says the marts sell TMs now and each leader you beat opens their town's; with the eight Johto badges, Kris (or Prof. Elm) says Ice Beam, Thunderbolt and Flamethrower are on Goldenrod's 5th floor. Each rings once, on a step outside.
- **Five new move tutors**, free and as often as you like: Signal Beam at the Lake of Rage, Vacuum Wave in Cianwood City, Dual Chop in Blackthorn City, Draco Meteor in the Dragon's Den, Lava Plume on Cinnabar Island. They teach through Crystal's tutor screen (the party with ABLE / NOT ABLE). Every move tutor, Crystal's own in Goldenrod too, wears Gleaming Crystal's tutor clothes, a mortarboard and a gown in purple, so a tutor is known from far away. (Crystal's Goldenrod tutor teaches nothing on gen1recomp v0.4.7, whose tutor routine is still a stub; his three moves are TMs here anyway, at Goldenrod's 5th floor.) Who learns the five moves is Gleaming Crystal's lists, with either MOVESETS.
- **Polished Crystal's tutors**, free and as often as you like, in the same purple clothes: the 18 of Polished Crystal 3.2.3's tutor moves that Crystal never teaches. Pay Day in the Goldenrod Game Corner, Baton Pass in a Goldenrod house, Charm in Route 35's National Park gate, Trick in the Battle Tower, Agility in Mahogany's shop, Knock Off on Route 44, Seed Bomb on Route 45, Hyper Voice in Lavender's Radio Tower, Earth Power on Route 27, Seismic Toss in a Pewter house, Iron Head and Aqua Tail on Route 4 by Mt. Moon, Counter in the Celadon Dept. Store, Trick Room in Route 16's gate, Zen Headbutt in Mr. Psychic's house, Double-Edge in the Safari Zone warden's home, Sucker Punch on Route 15, Body Slam on Route 1. They follow the power rule too: Hyper Voice, Earth Power, Knock Off and Seed Bomb stand later than in Polished. Who learns them is Gleaming Crystal's lists (Polished's with Gleaming's gains), with either MOVESETS. Skill Swap is left out; Polished's other 12 tutor moves are Crystal TMs. Gold and Silver have no Battle Tower, so no Trick tutor there. [Gleaming House](../gleaming_house/README.md)'s Tutor Master teaches all of them and Crystal's own tutor and TM moves Gleaming Crystal gave him, 35 in all, each with its leader's badge and the power rule (`exports.masterMoves`, src/MasterList.lua; [plan](../../docs/dev/polished-tutors-plan.md)).
- **The egg-move tutor**: a new person in the Day-Care's house on Route 34, by the PC, in the tutors' clothes. He teaches a party Pokemon one of its line's egg moves (the first stage's list: a Quilava gets Cyndaquil's Calm Mind, Extrasensory and Flare Blitz) for ¥3,000 a move, half with [Gleaming Comforts](../gleaming_comforts/README.md)' CASUAL. The list is the one MOVESETS gives (Gleaming's egg lists, or Crystal's). B on the move list goes back to the party; the money is taken only once the move is learned. [Gleaming House](../gleaming_house/README.md)'s Tutor Master teaches them free as his EGG MOVE row. The moves follow Gleaming Crystal's power rule, as the TMs: below five Johto badges he offers the ones of up to 60 power (status moves always), below eight up to 80, from eight all of them; the rest show up as the badges come, and a Pokemon whose moves are all too strong is told to come back with more badges. Cap (or Prof. Elm) calls at five badges and Prof. Elm at eight to say so.

- **Who learns each TM, HM and tutor move** (with `GLEAMING`): every list is written whole, following the newest game each Pokemon is in, and no Pokemon loses a TM, HM or tutor move Crystal gives it (Totodile gains Liquidation, Azumarill Play Rough, Gengar Phantom Force, Scizor U-turn, Dragonite Dragon Claw...). Discharge was never a TM in any game: here every Electric type, the Porygon line and Mew learn it. With `CRYSTAL`, Crystal's 50 TMs, its HMs and its tutor moves are taught as in Crystal; the 55 new TMs keep their lists either way.

## Animations

Every new move has its own animation. They play out as in Gleaming Crystal, but are made only of Crystal's own animation pieces (its objects, sheets, screen effects and sounds, some objects in another of Crystal's palettes), taken from your own imported game, so they look like the rest of the game's.

The moves: Wave Crash, Liquidation, Lava Plume, Mud Shot, Poison Fang, Discharge, Leaf Blade, Shadow Sneak, Dual Chop, Struggle Bug, Signal Beam, Snarl, Mirror Shot, Psycho Cut, Vacuum Wave, Triple Axel, Phantom Force (it fades into the dark on the first turn), Fire Fang, Ice Fang, Thunder Fang, Draco Meteor, Foul Play, Spirit Break and Pixie Slap; then every move with a small rule (Close Combat, Calm Mind, Bulk Up, Dragon Dance, Hone Claws, Shell Smash, Flame Charge, Flare Blitz, Will-O-Wisp, Hex, Venoshock, Acrobatics, Gyro Ball, Psystrike, Hurricane, Nasty Plot), U-turn, Volt Switch, Knock Off, Trick, Bug Bite, Sucker Punch, Hail, Toxic Spikes, Trick Room and the other Fairy moves (Moonblast, Play Rough, Dazzling Gleam, Disarming Voice, Draining Kiss). Draining Kiss has no animation in Gleaming Crystal: its own is a kiss on the foe and red orbs of strength flowing back to the user. And the 40 moves from the later games: Brave Bird dives off the screen and comes back down, Earth Power raises columns of fire from the ground as in Gleaming Crystal, Bulldoze shakes the field like Magnitude.

## Saves

New moves are saved by name, like every move of gen1recomp, so a save made with this mod loads back the same, whatever other mods are installed.

If you remove the mod, the save still loads and nothing crashes, but a Pokemon that knows a new move keeps it as an empty slot: the move shows its name with no type or power, and choosing it in battle only says it has no move to use. Teach the Pokemon another move over it (or install the mod again) to get the slot back. Fairy Pokemon go back to their Crystal types. The new TMs stay in the bag by name but teach nothing until the mod is back.

## Installing

From gen1recomp's mod manager, or download `gleaming_moveset-<version>.zip` and `gleaming_split-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip both into gen1recomp's `mods/` folder. It needs your own Pokemon Gold, Silver or Crystal ROM, imported by gen1recomp.

## Compatibility

- Pokemon Gold, Silver and Crystal, gen1recomp v0.4.7 or newer.
- Asks for gen1recomp's `engine_internals` permission, for what has no hook: the Pokedex type wheel; one of Crystal's move effects that no Crystal move uses (lowering Special Attack after a hit); hail, Toxic Spikes and Trick Room's end of turn; the moves that act after they hit, Triple Axel's kicks, Flare Blitz's thaw, Draining Kiss's drain and Phantom Force's first line; the moves learned on evolving; the TM/HM pocket's size, order and three-digit rows; and the tutors' sprite and its colour.
- Another mod that also adds a Fairy type, or changes the same species' types, conflicts with this one.
- Needs Gleaming Split 1.0.0 or newer: the lists are written for moves that are physical or special by themselves. With SPLIT turned off, the new moves follow their type like Crystal's.
- Beside Gleaming Abilities: Sticky Hold keeps its item from Knock Off (the hit is still harder), Trick and Bug Bite; hail does not hurt a Pokemon with Magic Guard, Overcoat, Snow Cloak or Ice Body, nor anybody while a Cloud Nine Pokemon is out.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).

## Gold and Silver

The mod works on Pokemon Gold and Silver as on Crystal ([plan](../../docs/dev/gold-silver-ai-plan.md)): the same lists, new moves, Fairy type, TMs in the same marts and places, the move tutors and the egg-move tutor. Gold and Silver have no move tutor in Goldenrod; Flamethrower, Thunderbolt and Ice Beam are TMs of this mod at Goldenrod's 5th floor, as on Crystal.

## Plan

For developers, how it was designed: [docs/dev/moveset-plan.md](../../docs/dev/moveset-plan.md).
