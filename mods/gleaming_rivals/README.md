# Gleaming Rivals

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Rivals for the original Pokemon Crystal, beside Silver. The first is **Kris**: the protagonist you did not choose (Kris when you play the boy, Chris when you play the girl), an optimistic rival who cheers you on.

The plan is [docs/dev/rivals-plan.md](../../docs/dev/rivals-plan.md) (6 pull requests). All six are in: Kris at home, Kris's teams, the scene in Elm's lab, the seven meetings on the way and the Gleaming Debug tab. More rivals may come later.

## What it changes

- **Kris in Elm's lab.** When Elm tells you to choose your Pokemon, Kris walks in: Elm greets them (he promised them a Pokemon too) and Kris lets you pick first. Then Kris takes the starter weak against yours and waits by the door. After Elm's aide gives you the Potion, Kris asks for a battle: their starter at level 5, never changed by another mod (like Silver's first battle). Losing is fine: Elm heals your Pokemon and the story goes on. Win or lose, Kris thanks you, gives you their number and a Potion, and leaves for home.
- **Kris on the way.** Kris catches up with you after each stretch of the story, cheers you on with a hint for what comes next, battles you and gives you a present: on Route 32 heading to Union Cave (with the Zephyr badge; 2 Super Potions), on Route 34 just out of Ilex Forest (Hive badge; 3 Great Balls), in Ecruteak as you leave the Burned Tower (after the legendary beasts run; 2 Revives), on Route 43 at the Mahogany gate (after the Lake of Rage; 2 Hyper Potions), on Route 26 at Victory Road's gate (Rising badge; 2 Full Restores), on Route 25 out of Bill's house (once you are Champion; 5 Ultra Balls) and at Mt. Silver's cave mouth (once Mt. Silver opens; 2 Max Revives). Only one meeting waits at a time: once the next one's moment comes, a missed one is gone. These are normal trainer battles: a loss is a loss, as with Silver after the first, and Kris catches up again next time you pass.
- **Kris next door.** In New Bark Town, in the house next to yours, lives the protagonist you did not choose (home once you have your first Pokemon and the lab is behind you), with Crystal's own walking sprite, by the stools.
- **The number.** For a save already past Elm's lab (the mod installed later), Kris is at home: the first time you talk to them, they introduce themselves and offer their number (yes or no; a full phone gets a "come back"). The number cannot be deleted, like Mom's and Elm's.
- **Lines that follow your badges.** Talking to Kris, or calling them from the Pokegear, gives a cheering line for where you are: the first gym, Goldenrod, the Burned Tower, the Lake of Rage, the League, the Champion, all sixteen badges.
- **Kris's teams.** Kris battles as a RIVAL with Crystal's own Kris or Chris portrait, in the colours Crystal paints its player with. When Kris walks up you hear their own song (Crystal's "Show Me Around", heard only once in the game, with the Cherrygrove guide), then the rival's battle theme. Their starter is the one weak against yours, and the team grows with the story, never bigger than Silver's at the same point: HOPE the Togepi line, BEACON the Mareep line, CHAMP the Heracross, BUBBLES the Marill line (Azumarill with HUGE POWER when Gleaming Abilities is installed) and DREAM the Dratini line. Every Pokemon has its nickname.
- **The first battle is like Silver's.** Kris's level 5 starter in Elm's lab is never raised by Gleaming Scaling nor toughened by Gleaming Difficulty, and has no EVs. Later battles are bosses like Silver's: scaled, and on HARD or ULTRA a written team with moves and items.

## Debug

With Gleaming Debug (a development tool, not in a Release) installed, the Mods page has a Rivals tab: Kris (KRIS or CHRIS), Number (held or not yet), Lab (waiting, in the lab or done), Next meeting (the one due now and its map), Meetings (the seven on the way, each due, done, later or missed; A takes you onto its first cell and starts it whatever the story says, present included), Teams (Kris's eight teams; A fights one as a test battle that marks nothing) and Meetings again (every meeting can happen again).

## Installing

From gen1recomp's mod manager, or download `gleaming_rivals-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip it into gen1recomp's `mods/` folder. It needs your own Pokemon Crystal ROM, imported by gen1recomp.

## Compatibility

- Pokemon Crystal only, gen1recomp v0.4.7 or newer.
- Kris is one more object in `PLAYERS_NEIGHBORS_HOUSE` (its script and texts added to the game's own tables), a phone contact of the engine's `phone_contacts` registry (index 38, explicit so saves keep it), and a wrap of `Phone.canDelete` (`src/core/gen2/Phone.lua`, permission `engine_internals`) that keeps the number out of Delete. A mod that also puts something on that map, or a contact at index 38, can collide.
- The lab scene adds Kris to `ELMS_LAB` and three calls to Crystal's own lab scripts, found by what they do (Elm's introduction that ends on "choose", the ball scripts' end that gives Elm's number, the aide's Potion at the door): another mod that rewrites those scripts can collide. Without them, there is no scene and Kris waits at home. Kris's song is their class's encounter music. A wrap of `World.setMap` (`src/world/gen2/World.lua`) puts Kris in place before each map is built. A wrap of `World.tryCoordScript` starts a meeting when you step on its cells (whatever the map's scene). The mod's event flags are 4600 to 4603 and 4612 to 4628.
- Kris's teams are two trainer classes of the engine's `trainers` registry (`KRIS` index 240, `CHRIS` index 241; 45 teams each) and a `trainer.party` hook that names the Pokemon and picks their abilities. A mod using those class indices collides.
- With Gleaming Scaling and Gleaming Difficulty installed, Kris's classes are added to their boss lists, and the first battle's teams to their untouched lists (the same way Silver's first battle is), at `game.ready`.
- The portrait is Crystal's own Kris and Chris pictures from the imported ROM; nothing is shipped.
- With Gleaming UI, Kris's lines carry their name in the speaker tab.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).
