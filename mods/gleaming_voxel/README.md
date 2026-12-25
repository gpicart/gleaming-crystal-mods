# Gleaming Voxel

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Fixes for [Gmarc's Gen 2 Voxel Mod](https://github.com/gmarcmods/gmarcs_gen2_voxel_mod) on the original Pokemon Gold, Silver and Crystal, most of them brought from the Gleaming Crystal cartridge's own fixes for it. Also CUT's animation, which the game is missing in 2D too. Without the voxel mod installed and on, only CUT's animation is on. Checked on the voxel mod's version 1.0.19.

Every fix wraps one table of the voxel mod. When a table is missing or not the shape this mod knows (a newer voxel mod), that fix is left out with one line in the log, and the others still go on. 2D battles and the 2D overworld do not change, except CUT.

Part of the [Modern UI Pack](../gleaming_pack_look/README.md).

## The overworld

- **The 3 key** steps the 3D view's angles, OFF, 15, 35, 50, 75, 1ST and 3RD, as the voxel mod means it. The voxel mod takes 3 through Gen 1's key handler, and on Gold, Silver and Crystal the game answered 3 with its own flat TILT first (which the voxel mod holds at zero), so the view could only be changed from OPTIONS. In free roam 3 is now the voxel mod's step, and TILT and GBC FX stay off; in a menu, during a warp or a scene, 3 is what it was.
- **The labs' bookcases** stand two cells deep. Gold, Silver and Crystal draw a lab bookcase two cells tall and the game blocks both cells; the voxel mod built it as a box half a cell deep at the back, so the cell in front of it looked like floor. In Elm's lab the aisle between the bookcases seemed to open left and right a row before it does. The front keeps its drawing and the top runs to the new front. Elm's, Oak's and Ivy's labs share the bookcase.
- **Fly** shows its bird and the leaves in 3D. The voxel mod's frame drew only the emote bubble, so in 3D the player just vanished and appeared in the next town. The Game Boy's flight is drawn standing on the player's spot, at the size the perspective gives it there.
- **Hidden people stay hidden** in 3D. DIG and the ESCAPE ROPE hide the player while the screen fades, and the game hides people a scene has sent away: the 3D frame drew them anyway.
- **People on seats** sit on them. A person on a stool or a cushion the voxel mod builds with no height of its own (Elm's house table, Kurt's cushions) stood on the floor with the stool hiding their legs; they now stand on its top. The seats the voxel mod already lifts (the Pokemon Centers') are left alone.
- **The gates' doors** are walked through at floor level. A door cell raised to the wall's height (Route 43's gate) put the player on top of the wall for a step; a raised door now answers the height of the floor next to it.
- **CUT** splits the tree in two halves that slide apart, or blows the grass away in four leaves on a growing circle, for 32 frames, as Crystal's OWCutAnimation does, in 2D and in 3D. gen1recomp swapped the block with no animation, so the tree or the grass just vanished. This one is on with or without the voxel mod.

## 3D battles

- **Move effects in front of the cards.** The voxel mod draws a move's objects on one billboard at the arena's midpoint, behind the player's Pokemon's card, so Calm Mind's rings, Nasty Plot's marks, Gyro Ball's ring and most of Flame Charge's flames were hidden. The billboard is now drawn in front of the nearer card (still behind a tree or a ledge between the camera and the arena) and without the cards' cast shadows, as move effects are light on the Game Boy.
- **Whole-screen effects on the whole picture.** A move that shakes, flashes, fades or waves the screen does it to the whole 3D picture, as the screen does in 2D: Earthquake shakes the field, Thunder flashes it, Psychic and Water Pulse bend it in bands, one per Game Boy scanline. Before, the Pokemon shook inside their own cards and turned black on a dark fade while the field stayed still. The Pokemon keep their colours; the HP cards, the menu and the text box stay still; flashes are softened to 70% (a whole monitor flashing is harsher than a small Game Boy screen); the picture's edges repeat, so a shake never shows a black bar; effects on one Pokemon only (Tackle's lunge) stay in its card; Confuse Ray's colours still rotate on the Pokemon only. A move's objects are inverted with the picture on an inverted flash (Thunder's bolt turns blue), unlike the Game Boy.
- **BATTLE FX** (FULL by default), in Gleaming Voxel's options, on the Look page with Gleaming Menus: CARDS ONLY keeps the voxel mod's own look for the whole-screen effects.
- **Surf's water.** Crystal's Surf draws only the wave's crest, which on the 3D field was a blue thread over the grass. A body of water is drawn under the crest as it rises and falls, a checkerboard of Game Boy pixels in the crest's light colour, half seen through: the field and the Pokemon show between its squares.
- **BLACK/WHITE sprites sharp and at their true size.** With the voxel mod's BTL SPRITES at BLACK/WHITE, a frame was fitted into a Game Boy picture's 56-pixel box by its longer side, and drawn on a Game Boy sized canvas. A Black/White frame is as wide as its whole animation sweeps: Lugia's is 153 wide for its wings, so it stood at 37% of its size beside a Vaporeon at 97%, and big frames lost pixels. A frame is now fitted by its height alone (56, what the battle camera is made for) and drawn one to one on a canvas as big as it needs, moved so its feet stay on its cell. The Game Boy's own pictures do not change.
- **The arena on level ground.** The voxel mod stages a 3D battle on the nearest open patch of the map, and open is the walk test, which the slopes of its raised ground pass too: on Route 33, Route 4, Mahogany Town, Mt. Silver's outside and more, one Pokemon could float over the other or stand inside the hill (about one start in five on the routes and towns). The mod's patch is kept when it is level at the player's height; otherwise the nearest level patch at the player's height is taken, then any level one, else the mod's choice. The voxel mod's test for whether the camera sees the Pokemon reads the ground, not trees or roofs, so a tree can still stand in front of one (Route 33); for the same reason the arena is not turned a quarter round, as Gleaming Crystal does, which put the camera inside a house by Mahogany Town.

## How

The bookcases: the voxel mod lets another mod add shapes only under tileset names of its own (`exports.profileExtensions`). The lab tileset's record in the game's data gets this mod's name, `GLEAMING_VOXEL_LAB`, registered with a copy of the voxel mod's own lab profile where only the bookcase changes. A cartridge that gives its tilesets names of its own, such as Gleaming Crystal, is left alone: it has its own lab.

The rest wrap the voxel mod's library tables (`exports.lib`): `Gen2.worldCtx` (Fly, CUT), `VoxelScene.render` (hidden people), its structures and `groundAt` (seats, doors), `BattleScene.fxCard` and `Voxel3D.draw` (effects in front), `GoldBattle.render`, `CanvasOrientation.draw` and `BattleAnimView.present` (whole-screen effects, through one shader), `BattleAnimView.drawObjects` (Surf), `BattleSprites.frame`, `BattleSprites.withFrame` and `BattleScene.render` (Black/White frames), `BattleArena.search` (the arena). CUT wraps the engine's `World` (runCut, replaceBlock, stepBody, busy, drawFlyAnim). The plan: [docs/dev/voxel-anims-plan.md](../../docs/dev/voxel-anims-plan.md).

## Tests

On stand-in tables (no ROM):

- `tests/voxel_test.lua`: the deep bookcase, the 3 key and the effects' pull in front of the cards.
- `tests/screenfx_test.lua`: the registers read as a shake, a flash or a wave, the cards' filtered runner, the shader's wraps.
- `tests/overworld_test.lua`: Fly, hidden people, seats, doors and CUT.
- `tests/battle_test.lua`: the level arena, the Black/White frames and Surf's water.

The real game with the voxel mod, which is never committed here: pass its folder to the driver. Each driver also takes the "before" shots when DRIVER_MODS leaves gleaming_voxel out.

      CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_SPEED=1 xvfb-run -a -s "-screen 0 1280x960x24" \
        tools/driver.sh mods/gleaming_voxel/tests/drivers/<driver>.lua <gmarcs_gen2_voxel_mod folder>

- `lab.lua`: Elm's lab's bookcases and the 3 key (DRIVER_MODS="gleaming_voxel").
- `world3d.lua`: Fly, DIG, Elm's stool, Route 43's gate door, CUT on a tree and on grass (DRIVER_MODS="gleaming_voxel").
- `fx3d.lua`: Calm Mind, Nasty Plot, Gyro Ball and Flame Charge in front of the cards (DRIVER_MODS="gleaming_voxel gleaming_moveset gleaming_split").
- `screenfx3d.lua`: Earthquake, Thunder, Psychic, Water Pulse, Calm Mind, Discharge, Confuse Ray and Tackle, with FULL and CARDS ONLY.
- `battle3d.lua`: Surf, a Black/White Lugia against a Vaporeon (BW_DIR: a folder with your own Black/White frames 249.png and 134.png; the pack comes from your Black/White ROM), and battles on Route 33, Route 4 and Mahogany Town's slopes.

## Installing

From gen1recomp's mod manager, or download `gleaming_voxel-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip it into gen1recomp's `mods/` folder. It needs your own Pokemon Gold, Silver or Crystal ROM, imported by gen1recomp, v0.4.7 or newer.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).
