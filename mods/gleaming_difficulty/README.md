# Gleaming Difficulty

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Hard and Ultra for the original Pokemon Gold, Silver and Crystal: trained bosses and a sharper trainer AI. The DIFFICULTY option picks NORMAL (the default, Crystal as it is), HARD or ULTRA.

Part of the [Hard Mode Pack](../gleaming_pack_challenge/README.md).

## What it changes

- **Bosses are trained.** The Johto and Kanto leaders, the Elite Four, the Champion, Red, your rival and Team Rocket's executives bring Pokemon with EVs, as a player's are trained: 510 in all, 252 a stat at most. Each Pokemon puts them where it is strong: the side it attacks with, then Speed if it is fast or HP if it is not.
- **The Johto leaders and your rival bring their own teams** on HARD and ULTRA (`src/teams/johto.lua`): Crystal's levels, new moves and a held item each. The early leaders keep to the move power you can have by then (60 to Bugsy, 65 for Whitney, 80 for Morty, the rival's battles before them too), every leader keeps the Pokemon it is known for, and your rival keeps all of his. Bugsy's cocoons come evolved; Jasmine brings a Magneton and a Skarmory.
- **Bosses bring their own teams** on HARD and ULTRA (`src/teams/`): the Elite Four, Lance, Team Rocket's executives, the Kanto leaders, Blue and Red keep Crystal's Pokemon and levels with new moves, a held item each and their own EV spread. Every move is one that Pokemon can have in Crystal; the tactics are the ones the SHARP AI plays well (sleep, paralysis, Toxic, Leech Seed, Curse, screens, healing, Haze), with no evasion, Spikes, Baton Pass or trapping, and no luck items. Bruno's Onix is a Steelix; Red's six never change. The executives met in Mahogany keep to the early gyms' move power (80).
- **HARD** grows with your badges: a third of the training for Falkner and Bugsy, two thirds for Whitney, all of it from Morty on.
- **Bosses bring as many Pokemon as in Polished Crystal** on HARD (`src/teams/ultra.lua`, the rows marked `hard`): the size each boss has there with the badges you usually hold, so Falkner brings three, Bugsy five, Whitney and every leader after her six, your rival four in Azalea and six from the Burned Tower on, the Mahogany password executive four, the lone Golbat executive four, the director's office executive five, and every Kanto leader and the Elite Four six. The added Pokemon are Polished's for that boss (Whitney's Teddiursa, Morty's Misdreavus and Noctowl, Chuck's Farfetch'd and Hitmonlee, Pryce's Sneasel, Cloyster and Lapras...), or the nearest Gen 2 Pokemon to one Crystal does not have; they come before the boss's strongest one, at its team's lowest level, with the same rules as its own team. Crystal's executive with six Koffing keeps his six.
- **ULTRA** gives all of it from the first boss, and **every boss brings six Pokemon** (`src/teams/ultra.lua`): a boss with fewer gets HARD's Pokemon first and more of its own kind after them, before its strongest one. The lone Golbat executive in the Radio Tower brings a whole Team Rocket team; your rival brings Geodude, Magnemite and Sneasel in Azalea.
- **With Gleaming Moveset installed** (MOVESETS GLEAMING) the bosses' own teams use its moves (`src/teams/moveset.lua`): every move legal with Moveset's lists, picked for Gleaming Split's categories and on Moveset's numbers, under the same early power caps. Gengar's Shadow Ball is special, Morty sets up Hex with Toxic and Will-O-Wisp, Pryce's Dewgong brings hail for Blizzard, Ariados lays Toxic Spikes, Gyarados and a Dragonite of Lance's use Dragon Dance, Brock's Omastar and Red's Blastoise Shell Smash, your rival's Feraligatr Wave Crash in Kanto. Species, levels, items and EVs stay. The one move over its stage's power is Whitney's Miltank's Play Rough. With MOVESETS CRYSTAL, Crystal's moves come back.
- **With Gleaming Abilities installed** every Pokemon of the bosses' own teams (and ULTRA's extras) has the ability that suits its set best, hidden ones included (`src/teams/abilities.lua`): Alakazam Magic Guard, Dragonite Multiscale, Espeon and Xatu Magic Bounce, Ninetales Drought, Feraligatr Sheer Force, Machamp No Guard, Murkrow Prankster, Weezing Neutralizing Gas. On NORMAL, and for every other trainer, Gleaming Abilities' own rule.
- **Bosses heal from the bag** on HARD and ULTRA (`src/Bag.lua`): the leaders, the Elite Four, Lance, Red, Blue, your rival, Kris and the executives carry potions by their team's top level (Super Potion up to 19, Hyper Potion to 39, Max Potion to 54, Full Restore from 55). HARD brings one heal up to four badges and two from the fifth (Johto and Kanto together); ULTRA one more. Crystal's own potions are lifted to that step, never lowered; a Full Heal is not counted and stays, as do Janine's Dire Hit and Red and Blue's two Full Restores. Cap and Laser keep their own bag, plus one heal on ULTRA. Only healing items are added. The AI drinks one when its strongest Pokemon is at half HP or less (Crystal's rule).
- **ULTRA with Gleaming Scaling installed** always raises the bosses to two levels above your team, even with LEVEL SCALING OFF (ordinary trainers follow the option).
- The bosses' Defense, Speed and Special DVs go up with their training (to 15 at the full share). Their Attack DV stays Crystal's, so every Pokemon keeps the gender Crystal gives it, and a trainer's Pokemon is never shiny.
- **On HARD and ULTRA every trainer plays with Gleaming AI's SHARP**, whatever TRAINER AI says.
- **Ordinary trainers are tougher on HARD and ULTRA**, from your first badge on:
  - their Pokemon come evolved when their level is past the evolution (a Rattata at 22 is a Raticate), with Gleaming Scaling's rules;
  - a trainer with one or two Pokemon may bring one more, from the wild Pokemon of the place you meet it, or of its own type in a gym or a building (a grunt brings one of Team Rocket's). On HARD a third of them do, always the same ones; on ULTRA all of them, up to three;
  - a Pokemon Crystal gives its last four level-up moves gets a real set instead: its best attacks of different types, a useful status move (sleep, paralysis, Toxic, a set-up, a recovery...) and, from two badges, at most one TM. New moves keep to the early gyms' power (60 with one badge, 65 with two, 80 with three, 90 up to seven badges). Moves the game wrote for a trainer stay as they are;
  - every Pokemon holds an item: a Berry or the booster of its best attack's type; from four badges a Gold Berry, Leftovers on a wall and Light Ball, Thick Club, Metal Powder or Stick on their own species; from six a MiracleBerry. No Quick Claw, King's Rock, BrightPowder, Focus Band or Scope Lens.
  - with Gleaming EVs, its Pokemon are trained as the bosses' are (510 in all, 252 a stat at most, where each one is strong): on HARD a third of it up to three badges, two thirds with four and five, all of it from the sixth; on ULTRA all of it.
- **With Gleaming Natures installed, natures on HARD and ULTRA**: the bosses' Pokemon (your rivals too: Silver, and Kris, Cap and Laser with Gleaming Rivals) from the first battle, apart from each rival's very first battle, ordinary trainers' from your third badge, get a nature that fits its spread. A fast one raises Speed (Jolly or Timid), a wall the defence it trained (Bold, Impish, Calm or Careful), any other the attack it hits with (Adamant or Modest), and each lowers the attack it does not use. A Pokemon given a nature already (Cap's, Laser's and Kris's written ones, with Gleaming Rivals) keeps it.
- **The marts sell battle items on HARD and ULTRA**, by your badges (Johto's and Kanto's together), added to the shelf each time a mart opens (`src/Marts.lua`). The general marts (Violet, Azalea, Cianwood, Goldenrod 2F, Olivine, Ecruteak, Mahogany, Blackthorn and Kanto's, Indigo Plateau; not Cherrygrove):
  - from 1 badge: the 17 type boosters at ¥1,000 (CHARCOAL and DRAGON SCALE too), BERRY ¥200, MINT BERRY ¥250;
  - from 3 badges, all but Violet and Azalea: LEFTOVERS, FOCUS BAND, BRIGHTPOWDER ¥4,000, and with Gleaming Items MUSCLE BAND, WISE GLASSES, SHELL BELL ¥4,000 and EVIOLITE ¥2,000;
  - from 4 badges GOLD BERRY ¥600, from 6 MIRACLEBERRY ¥800.
  - From 6 badges, with Gleaming Items, Goldenrod 3F, Celadon 5F and the Indigo Plateau sell the CHOICE BAND, SPECS and SCARF, LIFE ORB, FOCUS SASH, ROCKY HELMET, EXPERT BELT and ASSAULT VEST at ¥4,000.
  - At 6 badges, with Gleaming Items, Laser phones once to tell you about Goldenrod 3F (Elm when Gleaming Rivals is not installed or you don't have Laser's number), on a step outside.
  - An item already on the shelf is not repeated, and no price is under Crystal's but the boosters': on HARD and ULTRA CHARCOAL and DRAGON SCALE sell for half the shelf's ¥1,000 (¥500), not half of Crystal's ¥9,800 and ¥2,100, so selling back never makes money. NORMAL keeps Crystal's shelves.
- Your rival's first battle, in Cherrygrove, the Battle Tower and link battles stay as Crystal has them.
- Nothing is stored: each team is worked out when the battle starts, so a changed option counts from the next battle, with no restart.

## For other mods

    local difficulty = mod.find("gleaming_difficulty")
    if difficulty then
      local level = difficulty.exports.difficulty()  -- "normal", "hard" or "ultra"
      local share = difficulty.exports.share()       -- thirds of the full spread a boss gets now
      local how = difficulty.exports.Legal.how(data.pokemon, "MACHAMP", 46, "ROCK_SLIDE")  -- nil: no rule gives it
      local gleamed = difficulty.exports.movesetOn()  -- the bosses on Gleaming Moveset's moves now
      difficulty.exports.OWN_BAG_CLASSES.MY_CLASS = true  -- this class brings its own bag per battle
    end

A trained Pokemon, and every Pokemon of an ordinary trainer on HARD and ULTRA, carries `gleamingDifficulty`; one added to a short team carries `gleamingCompany`, a boss's extra on ULTRA `gleamingUltraExtra` (on HARD `gleamingHardExtra`), one evolved by level `gleamingEvolvedFrom`. The mod wraps `trainer.party` at priority 10, further out than Gleaming Scaling, so a raised team is trained at its new level.

## Testing it by hand

`tools/boss_report.sh` builds every boss team on each DIFFICULTY on your own ROM and checks their EVs and moves (`--ordinary`: every other trainer's team; `--mods "gleaming_ai gleaming_evs gleaming_split gleaming_moveset gleaming_difficulty"`: against Moveset's lists; with `gleaming_abilities` in `--mods` it also checks each written Pokemon's ability); `tools/ai_report.sh --difficulty hard --mods "gleaming_ai gleaming_evs gleaming_difficulty"` plays them. `tests/drivers/difficulty.lua` (run with `tools/driver.sh`) fights Whitney on each DIFFICULTY and drives the debug rows.

With Gleaming Debug installed, the debug menu's Mods page has a **Difficulty** card: DIFFICULTY, the share of the spread a boss gets now (Boss spread), whose moves the bosses use (Boss moves: Crystal or Gleaming), and **Preview a boss**, every boss's team as the battle would bring it now (level, held item, moves, EV total, the bag it brings) with Fight.

## Installing

From gen1recomp's mod manager, or download `gleaming_difficulty-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip it into gen1recomp's `mods/` folder, with Gleaming AI and Gleaming EVs. It needs your own Pokemon Gold, Silver or Crystal ROM, imported by gen1recomp.

## Compatibility

- Pokemon Gold, Silver and Crystal, gen1recomp v0.4.7 or newer.
- Needs Gleaming AI and Gleaming EVs.
- Beside Gleaming Scaling, bosses are trained at their raised level, and on ULTRA it always raises them (its `request`). Beside Gleaming Split, the side a Pokemon trains follows its moves' own categories. Beside Gleaming Moveset, the bosses' own teams take its moves. Beside Gleaming Abilities, they take their written abilities. Beside Gleaming Natures, trainers' natures from the third badge. Beside Gleaming Debug, the Difficulty tab.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).

## Gold and Silver

The mod works on Pokemon Gold and Silver as on Crystal ([plan](../../docs/dev/gold-silver-ai-plan.md)). Their bosses are the same trainers with the same teams as Crystal's, so the written teams fit them as they are. The written teams keep their moves there on purpose, so on HARD and ULTRA a boss may know a move you cannot teach that Pokemon in Gold or Silver: Flamethrower, Thunderbolt and Ice Beam (Crystal's move tutor; Gold and Silver have none), and moves Crystal added to a few lists: Crunch on the executives' Arbok, Metal Claw on Whitney's Teddiursa, Tri Attack on Magneton. With [Gleaming Moveset](../gleaming_moveset/README.md) installed, the three tutor moves are TMs in Mahogany, so you can teach them too. Gleaming Debug's rows are Crystal's only.

## Plan

For developers, how it was designed: [docs/dev/ai-scaling-difficulty-plan.md](../../docs/dev/ai-scaling-difficulty-plan.md).
