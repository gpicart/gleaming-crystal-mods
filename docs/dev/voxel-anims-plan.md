# Plan: move animations in 3D battles (Gleaming Voxel)

Written 2026-12-15, after a playtest report on Crystal with the mods and Gmarc's Gen 2 Voxel Mod 1.0.19: Flame Charge and other moves "do not show" in a 3D battle. This plan brings the Gleaming cartridge's fixes for move animations in 3D (gpicart/gleaming-crystal, `cart/runtime/compat/VoxelBattle.lua` installFx and `cart/runtime/compat/VoxelScreenFx.lua`) into **gleaming_voxel**. No code is written until the owner approves this plan.

Written on `main` at 38b6f04 (gen1recomp v0.4.7 pin, Gmarc's Gen 2 Voxel Mod 1.0.19).

## Where we are (measured)

Every one of Gleaming Moveset's 94 animations was played from the player's side in a wild battle on Route 29 (Mew against Mew), with every mod of this repository on and the voxel mod, in 2D and in 3D, a shot every third frame. The shots and the list are in the project files, `gleaming-crystal-mods/voxel-3d-anims/`.

- Every animation plays to its end in 3D. Nothing is missing from the data.
- **Effects over the player's Pokemon are hidden behind its card.** The voxel mod draws every move object on one billboard at the arena's midpoint (`lib/BattleScene.lua` fxCard), depth-tested like the rest of the scene. The player's card stands nearer the camera than that midpoint, so it covers whatever is drawn over it: Calm Mind's rings, Nasty Plot's marks, Gyro Ball's ring, most of Flame Charge's flames. The billboard also takes the sun's cast shadows, so effects in the player's shadow come out dark.
- **Effects on the whole screen never reach the 3D field.** The mod calls the engine's `BattleAnimView.present` once per side with only that side's picture (`lib/GoldBattle.lua` sideTexture), so the background registers act inside each card. A shake (`scx`, `scy`) only shifts the picture inside its card, a wave (`lyBackup`, WHIRLPOOL and PSYCHIC) only bends it, and a dark or flashing palette (`bgp`) turns the two Pokemon black or inverted while the field stays bright.
- In the 94: 52 shake the screen, 39 flash it, 10 or more darken it, 4 wave it, and 47 draw objects over the user's side. Only 13 have none of these. Crystal's own moves have the same kinds (Earthquake's shake, Thunder's flash, Psychic's wave), so the fixes help them too.
- The engine has no 3D of its own: only the render pipelines slot that a mod fills. These fixes wrap tables of Gmarc's mod (BattleScene, Voxel3D, GoldBattle, CanvasOrientation), so they act only with that mod. Without it, or with its tables not as expected, gleaming_voxel leaves the battle as it is, with one log line.

## What the player gets

- A move's effects aimed at the player's Pokemon are drawn in front of its card, and still behind a tree or a ledge between the camera and the arena. They are not darkened by the cards' shadows.
- A move that shakes the screen shakes the whole 3D picture. A move that waves it bends the whole 3D picture in bands, one per Game Boy scanline. A move that darkens or flashes the screen darkens or flashes the whole 3D picture, and the Pokemon keep their own colours meanwhile.
- The battle cards (Gleaming Battle's or the voxel mod's), the menu and the text box stay still and keep their colours.
- 2D does not change. With the voxel mod's 3D battles off, or without the voxel mod, nothing changes. Gleaming Voxel already lists Gold and Silver: the same fixes work there.

## Decisions for the owner

These are the cartridge's decisions (its plan of 2026-11-18 and the fixes after it), proposed again as they are:

1. **The HUD stays still.** Only the 3D picture takes the shake, wave or flash.
2. **Flashes are softened.** An inverted flash blends 70% towards the inverted picture; white and black fades stop at 70%. A whole monitor flashing is much harsher than a 160 by 144 panel.
3. **An option to turn the screen effects off.** BATTLE FX: FULL / CARDS ONLY, default FULL, in Gleaming Voxel's own options group. CARDS ONLY is today's look. The effects billboard in front of the cards (PR 1) is not an option: it is a plain fix.
4. **Waves in bands, not smooth,** with the 2D game's own table.
5. **The cards stop doing the whole-screen part** while the 3D picture does it, so a Pokemon never moves twice. Effects on one battler (Tackle's lunge, the fades of one Pokemon, Flame Charge's glow) stay in its card.
6. **The edges repeat the border pixel,** so a shake never shows a black bar.
7. **Rotating colours stay in the cards for Confuse Ray only.** CYCLE_BGPALS_INVERTED is not a flash: read as one, the whole picture strobed (the cartridge's playtest, PRs #682 and #690). While it runs the picture does not flash, the cards stay at rest, and only Confuse Ray's cards rotate their colours, as on the Game Boy.

## The pull requests

1. **Effects in front of the cards** (gleaming_voxel). New `src/FxCard.lua`: wraps the mod's `BattleScene.fxCard` to note the billboard and its pull, and `Voxel3D.draw` so that billboard is pulled toward the eye by the gap to the nearer card's feet plus half a card (the cartridge's `fxPull`), drawn through `Voxel3D.drawAmbient` (no cast shadows). Unit tests: the pull for a low and a raised camera, the fall back with the mod's tables missing. Driver `tests/drivers/fx3d.lua` (voxel mod folder as argument): Calm Mind, Nasty Plot, Gyro Ball and Flame Charge from the player's side; the pull ran on their frames, and before/after shots for the PR.
2. **Whole-screen effects** (gleaming_voxel). New `src/ScreenFx.lua`: the cartridge's VoxelScreenFx without its Polished-only pink tint. `read(runner)` (love-free) turns the registers into a shift, a flash and a row table; wraps of `GoldBattle.render` and `CanvasOrientation.draw` draw the finished 3D canvas through one shader; a wrap of `BattleAnimView.present` hands the cards a runner without the whole-screen part. The BATTLE FX option. Unit tests for `read` (each kind, a one-battler wave answers nothing, Confuse Ray's cycle) and for the cards' filtered registers. Driver `screenfx3d.lua`: Earthquake, Thunder, Psychic, Water Pulse, Calm Mind, Discharge, Confuse Ray and Tackle; the shader ran where 2D's registers are not at rest and not for Tackle; shots. Docs: gleaming_voxel README, CHANGELOG, the root table's line.
3. **The rest, checked on plain Crystal first** (no code unless something fails). The cartridge has other 3D fixes that may apply to Crystal too: Surf's water under its crest, Black/White sprites sharp and at true size (Lugia), the arena kept on level ground, Fly's bird and Cut's tree drawn in 3D, hidden people kept hidden, people on seats drawn on top of them, the Route 43 gate's doors. Each one gets a driver shot on Crystal with the mods. The owner gets the list of the ones that fail, and each failing one becomes its own pull request with its own picture first.

Not in this plan: the cartridge's fixes for Polished's maps and tilesets (houses, mountains, caves, islands), its own features (gym battlefield, clouds, Mt. Silver's summit, PIC LOOP, 3D back picture), and what the mods already have (the engine's screen overlays in Gleaming UI, the 3 key and the lab bookcases in Gleaming Voxel, Gleaming Battle's YES/NO, Gleaming Party's forget list).

## Status

Plan written 2026-12-15, waiting for the owner's approval.
