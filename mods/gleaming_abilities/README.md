# Gleaming Abilities

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

The later games' abilities for the original Pokemon Gold, Silver and Crystal: each of the 251 Pokemon gets the abilities the later games gave it, hidden ones included, and they work in battle.

Every ability works as in the newest games, in battle and, for the ones that have a use there, outside it (below). Also here: the summary's ABILITY page, the battle's line, hidden abilities in the wild, two items to change an ability, trainers with mixed abilities and a small layer on Crystal's AI, and abilities on Gleaming Difficulty's bosses.

Part of the [Modern Battle Mechanics Pack](../gleaming_pack_modern/README.md).

## What there is now

- **The later games' table, whole.** 132 abilities for Crystal's 251 species: 92 in the two ordinary slots and 40 that only appear as hidden ones. 241 species have a hidden ability; 164 have two ordinary ones. Where the games changed a Pokemon's ability over the years, the newest one counts (Gengar's Cursed Body, Weezing's Neutralizing Gas).
- **Names in mixed case** ("Speed Boost", "Compound Eyes"), and a short line saying what each one does, for the summary.
- **The ABILITIES option**, ON by default, on the mod's page under START > MODS (and on the Battles page of OPTIONS with Gleaming Menus). OFF is Crystal's battle exactly.

## On screen

- **The summary's ABILITY page.** Crystal's summary gets a fourth page, orange, after the blue one, with its own square beside the other three: the ability's name, a line saying what it does, and HIDDEN when it is the hidden one. Left and right go round the four pages; A turns the page on the first three and closes on the fourth, as on Crystal's last page. With Gleaming Party's GLEAMING summary the page is not added: its Stats page shows the ability under the stats instead, in Gleaming Crystal's look. ABILITIES OFF gives Crystal's three pages back.
- **The battle's line.** When an ability does something, the text box says so first ("GYARADOS's Intimidate!", "Enemy SNUBBULL's Intimidate!"), then its effect in Crystal's own words. An ability that only changes a number says nothing, as in the later games.
- **With Gleaming Battle's cards** (BATTLE HUD GLEAMING), the line also hangs a purple tab with the ability's name on that Pokemon's card while it and its effect are read, and START's INFO panel writes each Pokemon's ability on its card: yours always, the foe's once it has shown in that battle ("Ability ?" until then). See [Gleaming Battle](../gleaming_battle/README.md).

## Which rules work

- **Intimidate**: on entering battle (both leads, the faster first, after the send-outs) and on every switch-in, the foe's Attack drops one stage through Crystal's own rules (Mist stops it, a Substitute too). Inner Focus, Own Tempo, Oblivious and Scrappy keep their Attack, as in the newest games.
- **Overgrow, Blaze, Torrent, Swarm**: at a third of its HP or less, its Grass, Fire, Water or Bug moves are half again as strong.
- **Drizzle, Drought, Sand Stream**: rain, harsh sunlight or a sandstorm for five turns on entering (both leads, the faster first, so the slower one's weather stands); nothing when that weather is already up.
- **Trace**: copies the foe's ability for the battle (not Trace, Imposter or Neutralizing Gas) and uses it at once (a traced Intimidate lowers the foe's Attack).
- **Download**: Attack up one if the foe's Defense is lower than its Sp. Def, else Sp. Atk up one.
- **Frisk**, **Anticipation**, **Forewarn**: on entering, the foe's held item; a shudder when the foe knows a super-effective or one-hit KO move; the foe's strongest move (one-hit KO counts 150, Counter and Mirror Coat 120, a move of varying power 80).
- **Natural Cure**: its status heals when it switches out and when the battle ends. **Regenerator**: a third of its HP back when it switches out. Both silent.
- **Static, Poison Point, Flame Body**: a contact move on it paralyzes, poisons or burns the attacker 30% of the time (not an Electric, Poison or Steel, or Fire type). **Effect Spore**: 30% for poison, paralysis or sleep (Grass types and Overcoat are immune). **Cute Charm**: 30% to make an attacker of the other gender fall in love. **Aftermath**: knocked out by a contact move, the attacker loses a quarter of its HP (Damp stops it). **Poison Touch**: its own contact moves poison 30% of the time.
- **Weak Armor**: a physical hit lowers its Defense one and raises its Speed two. **Justified**: a Dark move raises its Attack. **Rattled**: a Bug, Ghost or Dark move, or Intimidate, raises its Speed.
- **Speed Boost**: Speed up one at every turn's end, not on the turn it came in.
- **Rain Dish**: a sixteenth of its HP back in the rain. **Dry Skin**: an eighth back in the rain and an eighth lost in the sun; Water moves heal it a quarter instead of hurting, Fire moves hit it a quarter harder. **Solar Power**: Sp. Atk half again in the sun, an eighth of its HP lost each turn there. **Ice Body**: a sixteenth back in a hailstorm (Crystal has none; Gleaming Moveset's Hail brings it).
- **Shed Skin**: 30% at each turn's end to heal its status. **Hydration**: its status heals at the turn's end in the rain.
- **Sand Veil, Sand Rush, Sand Force, Overcoat**: the sandstorm does not hurt them (Sand Veil's, Sand Rush's and Sand Force's other effects are under The numbers below, Overcoat's powder part under Moves stopped or drunk).

### The numbers

As in the newest games in a single battle, and silent there, except Sturdy. Cloud Nine on the field turns the weather off for all of them.

- **Damage it deals.** Huge Power doubles its Attack. Hustle raises it by half, and its physical moves' accuracy falls to 80%. Guts raises it by half while it has a status, and a burn does not halve it. Technician: moves of 60 power or less hit half again as hard. Iron Fist: punching moves x1.2. Reckless: recoil and crash moves x1.2 (not Struggle). Sand Force: Rock, Ground and Steel moves x1.3 in a sandstorm. Rivalry: x1.25 against its own gender, x0.75 against the other, nothing against a Pokemon with none. Analytic: x1.3 when it moves after the foe. Adaptability: the same-type bonus is x2 instead of x1.5. Sniper: a critical hit does half again as much. Tinted Lens: a not-very-effective hit does double. Scrappy: Normal and Fighting moves hit Ghosts.
- **Damage it takes.** Thick Fat halves Fire and Ice moves. Marvel Scale raises its Defense by half while it has a status. Filter: super-effective hits do three quarters. Multiscale: half damage at full HP. Sturdy: at full HP a hit that would knock it out leaves it on 1 HP ("GEODUDE's Sturdy!", then Crystal's "Endured the hit!"), and the one-hit KO moves do not affect it. Rock Head: no recoil (Struggle's still hurts).
- **Critical hits.** Battle Armor and Shell Armor: none against it. Super Luck: one step up Crystal's critical ladder, as Scope Lens.
- **Accuracy.** Compound Eyes x1.3. No Guard: every move by it or on it hits, even one aimed at a Pokemon up in the air (Fly) or underground (Dig). Keen Eye: the target's raised evasion is ignored. Sand Veil (in a sandstorm) and Snow Cloak (in hail, Gleaming Moveset's weather): moves on it x0.8. Tangled Feet: x0.5 while it is confused. Wonder Skin: status moves on it hit at most half the time.
- **Speed and priority.** Swift Swim, Chlorophyll and Sand Rush double its Speed in rain, harsh sunlight and a sandstorm. Quick Feet raises it by half while it has a status, and paralysis does not cut it. Prankster: its status moves come one step sooner (the later games' rule that Dark types ignore them is not here: Crystal's moves do not say whom they aim at).
- **Light Metal** halves its weight, and no move in Crystal reads weight, so it does nothing, as in a battle with no such move.

### Moves stopped or drunk

The ability is asked after Protect and Fly or Dig, and before accuracy: a drunk move never misses. The user still spends its PP. The charge turn of a two-turn move does not reach the target, so Solar Beam is drunk on the turn it fires.

- **Volt Absorb, Water Absorb**: an Electric or Water move aimed at it (Thunder Wave too) heals a quarter of its HP instead.
- **Lightning Rod, Sap Sipper**: an Electric or Grass move aimed at it (Sleep Powder too) raises its Special Attack or Attack one stage instead, even on a Ground type.
- **Flash Fire**: a Fire move aimed at it (Will-O-Wisp too) does nothing, and its own Fire moves are half again as strong until it leaves the field.
- **Levitate**: damaging Ground moves miss it (Sand-Attack still lands).
- **Soundproof**: sound moves aimed at it do nothing; Perish Song counts for everyone else.
- **Overcoat**: powder moves do nothing.
- **Damp**: nobody on the field can use Self-Destruct or Explosion; the user keeps its HP.
- **Suction Cups**: Roar and Whirlwind fail.
- **Oblivious**: Attract does nothing.

### Status

A status move aimed at an immune Pokemon says so after the ability's line; an added effect (Body Slam's paralysis) just does not happen. A Pokemon that has the status anyway (from before the mod) is cured as it enters and after every move.

- **Limber, Insomnia, Vital Spirit, Immunity, Magma Armor, Water Veil**: never paralyzed, asleep, poisoned, frozen or burned. Insomnia and Vital Spirit make Rest fail.
- **Leaf Guard**: no new status in harsh sunlight (Rest fails there too).
- **Own Tempo**: never confused (Swagger still raises the Attack).
- **Inner Focus**: never flinches, King's Rock included.
- **Shield Dust**: moves' added effects do not reach it (a stat drop, a status, a flinch); a move's effect on its own user still happens.
- **Serene Grace**: its moves' added effects come twice as often.
- **Synchronize**: when a foe burns, poisons or paralyzes it, the foe gets the same.
- **Early Bird**: sleeps half as long, Rest included.

### Stat drops

Only a foe's drops; a Pokemon's own (Close Combat) pass. Growl, Screech and Intimidate say so; an added effect (Aurora Beam's) just does not happen.

- **Clear Body**: no stat lowered. **Hyper Cutter**: its Attack. **Big Pecks**: its Defense. **Keen Eye, Illuminate**: its accuracy.
- **Defiant, Competitive**: when a foe lowers one of its stats, its Attack or Special Attack rises two stages (Intimidate too).

### Trapping and running

- **Shadow Tag**: the foe cannot switch out or run, unless it has Shadow Tag too. **Arena Trap**: a foe on the ground (not Flying, not Levitate). **Magnet Pull**: a Steel foe.
- A Ghost is never trapped. Baton Pass, U-turn and a foe's Roar still take a trapped Pokemon out. A trainer does not switch out a trapped Pokemon; a trapped wild Pokemon does not flee.
- **Run Away**: always gets away from a wild Pokemon, even from Mean Look, Wrap and the three above.

### The hard ones

- **Mold Breaker**: says so on entering; while its move runs, the target's defensive abilities (Levitate, Sturdy, Thick Fat, Magic Bounce, Unaware, Contrary, Sticky Hold and the like, as the later games list them) count for nothing.
- **Neutralizing Gas**: says so on entering ("Neutralizing gas filled the area!"); while its holder is out every other ability does nothing. When it leaves or faints, "The neutralizing gas wore off!"; the other side's entry abilities do not run again then.
- **Cloud Nine**: says so on entering; while it is out the weather changes nothing (moves, speed, sandstorm damage), though it still counts down.
- **Imposter**: on entering it transforms into the foe with Crystal's own Transform (after the send-outs, drawn as itself first), unless the foe is behind a Substitute, out of reach or transformed. A transformed Pokemon has the foe's ability, the move Transform's too.
- **Magic Bounce**: a status move aimed at it (Growl, Thunder Wave, Toxic, Spikes, Roar, Leech Seed, Will-O-Wisp, Toxic Spikes...) goes back to its user, whose turn and PP are spent.
- **Magic Guard**: only attacks hurt it: no recoil (Struggle's too), crash, poison, burn, Leech Seed, Curse, Nightmare, trap, Spikes, sandstorm or (Gleaming Moveset's) hail damage. Another mod's damage asks `indirectOk`.
- **Unaware**: ignores the foe's stat stages in its own sums: the foe's Attack and accuracy when hit, its Defense and evasion when attacking.
- **Contrary**: every stat change on it goes the other way.
- **Sheer Force**: moves with an added effect (a status, a stat change, a flinch) are 30% stronger and the effect never comes.
- **Skill Link**: two-to-five-hit moves hit five times; Triple Kick three.
- **Infiltrator**: its moves go through Reflect, Light Screen, Safeguard, Mist and a Substitute.
- **Pressure**: says so on entering; a foe's move aimed at it spends two PP.
- **Unnerve**: says so on entering; the foe's Berries are not eaten while it is out.
- **Moody**: at each turn's end one stat rises two stages and another drops one (not accuracy or evasion).
- **Harvest**: at each turn's end a Berry it ate grows back half the time, always in harsh sunlight.
- **Pickpocket**: hit by a contact move while holding nothing, it takes the attacker's item. An item a foe takes this way from your Pokemon comes back after the battle.
- **Sticky Hold**: Thief and Pickpocket cannot take its item; with Gleaming Moveset, Knock Off does not knock it off (it still hits harder), Trick fails and Bug Bite does not eat its Berry.
- **Stench**: a damaging move with no flinch of its own flinches one time in ten.
- **Liquid Ooze**: Absorb, Mega Drain, Giga Drain, Leech Life, Dream Eater and Leech Seed hurt the drainer instead of healing it.
- **Anger Point**: a critical hit maxes its Attack.
- **Steadfast**: flinching raises its Speed.
- **Cursed Body**: three times in ten, the move that hit it is disabled for four turns.
- **Moxie**: knocking a foe out raises its Attack.
- **Unburden**: its Speed doubles once the item it held is gone.
- **Plus, Friend Guard, Healer, Telepathy** only matter in double battles, and **Gluttony** only with Berries Crystal does not have: they have nothing to do here and are done as they are.

## Outside battle

As in the later games, the first Pokemon of the party (fainted or not, never an Egg) changes what happens on the way, with ABILITIES ON:

- **Stench, Quick Feet, Infiltrator**: wild Pokemon turn up half as often. **Illuminate, Arena Trap, No Guard**: twice as often.
- **Intimidate, Keen Eye**: a wild Pokemon five or more levels below it is turned away half the time.
- **Hustle, Pressure, Vital Spirit**: half the time the wild Pokemon comes at the highest level of the place's list.
- **Static, Lightning Rod** pull Electric Pokemon, **Magnet Pull** Steel, **Flash Fire** Fire, **Harvest** Grass: half the time the wild Pokemon is one of that type from the place's list, when it has any.
- **Cute Charm**: two times in three the wild Pokemon is of its other gender (species with both).
- **Compound Eyes, Super Luck**: a wild Pokemon holds its usual item 60 times in 100 and its rare one 20 (Crystal: about 23 and 2).
- **Suction Cups, Sticky Hold**: a rod that would not bite gets a second try.
- **Flame Body, Magma Armor**, anywhere in the party: Eggs hatch in half the steps.
- **Pickup**: after every battle not lost, each Pokemon with Pickup and no held item has one chance in ten to be holding an item it found, silently, as in the games: Potions and Poke Balls at first, up to Rare Candy, PP Up, Max Elixer and Nuggets late (never a Master Ball or a key item).
- **Honey Gather** does nothing: Crystal has no Honey.
- **Synchronize** needs [Gleaming Natures](../gleaming_natures/README.md): with it, when the first Pokemon of your party has Synchronize, a wild Pokemon takes its nature one time in two (the rule lives in that mod). Without it, Crystal has no natures and it does nothing outside battle.

Sweet Scent and scripted encounters ignore the rate and Intimidate; the Bug-Catching Contest keeps its own list.

## Which ability a Pokemon has

A Pokemon keeps a **slot**, not a name: the first or second ordinary ability, or the hidden one. The ability is read from its species, so an evolving Pokemon keeps its slot and takes its new species' ability, as in the later games (a Bulbasaur with Chlorophyll becomes a Venusaur with Chlorophyll).

- **A trainer's Pokemon** take the first or the second from the trainer and their place in the team, so a trainer's team is mixed and plays the same abilities in every rematch (Crystal gives a whole class the same DVs, so the DV rule below would hand a team one slot). Never the hidden one by this rule; a slot another mod writes (Gleaming Difficulty's bosses) is kept.
- **A Pokemon without a slot** (one caught before the mod, a trade, a link opponent's) gets the first or the second from its DVs: always the same answer for the same Pokemon, half of them each way. A species with one ordinary ability has it in both.
- **Your Pokemon get their slot written** the first time the mod sees them: when you load or save, when you catch one, receive one in a trade, or the Day-Care makes an Egg. A hatchling takes the Egg's slot.
- **The slot is kept** in the save, in the boxes, at the Day-Care (which rebuilds the Pokemon when you take it back) and through evolution and hatching.
- **Hidden abilities**: a wild Pokemon, a gift and an Egg roll their slot when they are made: the hidden one one time in twenty (when the species has one), else the first or second evenly. An Egg whose mother has her hidden ability gets it six times in ten (beside a Ditto, the other parent passes it). ABILITYPATCH gives one (below).

## Changing an ability

Two new items, sold right after the vitamins at Goldenrod Dept. Store 4F and Celadon Dept. Store 5F (after Gleaming EVs' Zinc and Fresh Mochi when that mod is installed). Use them from the PACK on a Pokemon in the party.

- **ABILITY CAP** (¥6000) swaps the Pokemon's two ordinary abilities (a Staryu with Illuminate gets Natural Cure, and back).
- **ABILITYPATCH** (¥14000) gives the Pokemon its hidden ability, or takes it back to the first one.

A Pokemon the item would not change refuses it with "It won't have any effect." and the item is kept: the cap on a hidden ability or on a species with one ordinary ability, the patch on a species with no hidden one. Not on an Egg.

## Trainers

Crystal's trainer AI does not know abilities. The mod adds one small layer to it: once a trainer has seen your Pokemon's ability at work in this battle (its line in the text box), it no longer picks a move that ability makes useless: a Ground attack on a Levitate Pokemon, an Electric move on Volt Absorb, a sleep move on Insomnia, Growl on Clear Body or Hyper Cutter, a stat drop on Defiant or Competitive, a status move on Magic Bounce, a one-hit KO on Sturdy, Confuse Ray or Swagger on Own Tempo, Self-Destruct beside Damp. The first time it can still walk into it, as a person would. Its own Pokemon's ability it always knows: no Rest under Insomnia. With Gleaming AI at IMPROVED or SHARP the layer steps aside and that mod reads abilities itself.

## Gold and Silver

The mod runs on Pokemon Gold and Silver as on Crystal: the same abilities and rules, the ABILITY page, hidden abilities in the wild, ABILITY CAP and ABILITYPATCH (sold after the vitamins at Goldenrod Dept. Store 4F and Celadon Dept. Store 5F, as in Crystal) and the layer on the trainer AI. Where this page says Crystal, read the game you play. Gleaming Difficulty, Gleaming AI, Gleaming Party, Gleaming Battle and Gleaming Moveset run there too and work beside it as on Crystal; Gleaming Debug is for Crystal only, so the debug rows are not there.

## In the debug menu

With Gleaming Debug installed (a development tool, never in a Release), the party editor's Pokemon page has an **Ability** row after Shiny: the ability now ("(H)" for the hidden one); A opens the species' slots (the one it has in green) and A writes the picked one. The Mods page has an **Abilities** card: the option, **Lead's ability** (the same slots for your first Pokemon), **Fight an ability** (every ability some species has, in two tabs, A-M and N-Z, each with the first species that has it; A fights it wild at your lead's level, in that slot, and your party stays as the battle leaves it) and **Coded** (how many of the 132 have their rule).

## Removing the mod

The slot is one field on the Pokemon that nothing else reads. The save is Crystal's.

## For other mods

`mod.find("gleaming_abilities").exports`: `on()`, `of(mon)` (the ability's id and slot), `list(species)` (the three slots), `name(id)`, `text(id)`, `works(id)` (whether its rule is coded yet), `setSlot(mon, slot)`, `active(battle, mon)` (its ability in this battle, after Transform, Imposter, Mold Breaker and Neutralizing Gas; nil with ABILITIES OFF), `weather(battle)` (the weather as abilities see it: none under Cloud Nine), `indirectOk(battle, mon)` (false for a Magic Guard Pokemon), `useless(battle, attacker, defender, moveId)` (the ability that makes a move useless, whoever holds it, or nil; the attacker's Mold Breaker counts), `seen(battle, mon[, id])` (whether that Pokemon's ability line was shown in this battle), `traps(battle, holder, foe)` (the Shadow Tag, Arena Trap or Magnet Pull of `holder` that keeps `foe` from switching out, or nil), `onShown(fn)` (fn(battle, mon, id) as an ability's line is queued, for a HUD that draws it its own way; the line's message event also carries `ability` and `abilitySide`), `flags(move)` and `hasFlag(move, mark)` (a move's marks), `addFlags(moveId, marks)` (marks for a mod's own moves).

The marks are contact, sound, punch, bite, pulse, powder and ball, as the later games give them, for Crystal's 251 moves and Gleaming Moveset's 94. A mod that adds other moves gives them their marks with `addFlags`.

## Installing

From gen1recomp's mod manager, or download `gleaming_abilities-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip it into gen1recomp's `mods/` folder. It needs your own Pokemon Gold, Silver or Crystal ROM, imported by gen1recomp, v0.4.7 or newer.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).

## Plan

For developers, how it was designed: [docs/dev/abilities-plan.md](../../docs/dev/abilities-plan.md).
