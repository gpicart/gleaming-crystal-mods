# Gleaming Voxel

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Fixes for [Gmarc's Gen 2 Voxel Mod](https://github.com/gmarcmods/gmarcs_gen2_voxel_mod) on the original Pokemon Gold, Silver and Crystal. Without the voxel mod installed and on, it does nothing. Checked on the voxel mod's version 1.0.19.

## What it changes

- **The 3 key** steps the 3D view's angles, OFF, 15, 35, 50, 75, 1ST and 3RD, as the voxel mod means it. The voxel mod takes 3 through Gen 1's key handler, and on Gold, Silver and Crystal the game answered 3 with its own flat TILT first (which the voxel mod holds at zero), so the view could only be changed from OPTIONS. In free roam 3 is now the voxel mod's step, and TILT and GBC FX stay off; in a menu, during a warp or a scene, 3 is what it was.
- **The labs' bookcases** stand two cells deep. Gold, Silver and Crystal draw a lab bookcase two cells tall and the game blocks both cells; the voxel mod built it as a box half a cell deep at the back, so the cell in front of it looked like floor. In Elm's lab the aisle between the bookcases seemed to open left and right a row before it does. The front keeps its drawing and the top runs to the new front. Elm's, Oak's and Ivy's labs share the bookcase.

## How

The voxel mod lets another mod add shapes only under tileset names of its own (`exports.profileExtensions`). The lab tileset's record in the game's data gets this mod's name, `GLEAMING_VOXEL_LAB`, registered with a copy of the voxel mod's own lab profile where only the bookcase changes. A cartridge that gives its tilesets names of its own, such as Gleaming Crystal, is left alone: it has its own lab.

## Tests

- `tests/voxel_test.lua`: the deep bookcase and the 3 key on stand-in tables (no ROM).
- `tests/drivers/lab.lua`: the real game with the voxel mod, which is never committed here; pass its folder to the driver:

      CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_voxel" \
        tools/driver.sh mods/gleaming_voxel/tests/drivers/lab.lua <gmarcs_gen2_voxel_mod folder>
