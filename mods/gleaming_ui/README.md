# Gleaming UI

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Gleaming Crystal's look for the original Pokemon Crystal, the base. Four more mods are planned on top of it (the battle, the menus, the party and the Pokegear), each needing this one.

The plan is [docs/dev/ui-plan.md](../../docs/dev/ui-plan.md) (gleaming_ui, 3 pull requests; this is the first).

## What it changes

- **FRAME** GLEAMING (the default) or CRYSTAL, on the mod's own page under START > MODS.
- With GLEAMING every box Crystal draws with a frame is a card: white, with rounded corners, a thin navy outline and a soft shadow, inside the box's own place, with the world showing at the corners. That is the dialogue box, YES/NO, START, the marts and their lists, the PC, the battle's boxes and every other framed box.
- The dialogue box's "more" arrow is a small blue triangle inside the card, blinking as Crystal's does.
- A screen that tints its boxes keeps its colour: a box over the Pokegear stays on the Pokegear's cream paper. With the OPTION screen's grey colour modes the card takes the screen's own shades.
- With CRYSTAL the boxes are Crystal's, in whichever frame the OPTION screen's FRAME picked. The change shows at once, with no restart.
- The battle's HP boxes are not framed boxes and do not change here.

## For other mods

The other Gleaming UI mods draw with the pieces this mod exports, and so do the marks other mods add to Crystal's screens when they want to match:

    local ui = mod.find("gleaming_ui")
    local kit = ui and ui.exports
    if kit then
      local Draw, Palette = kit.Draw, kit.Palette
      local list = {}
      Draw.card(list, 8, 8, 64, 24)                      -- a card in pixels
      Draw.pill(list, "Fire", 12, 12, Palette.type("FIRE"))
      Draw.hpBar(list, 12, 26, 48, 30, 52)
      Draw.list(list)                                     -- in love.draw
    end

- `kit.SmallFont`: the small font, seven pixels high (`width`, `fit`, `print`).
- `kit.Palette`: the colours (`COL`, `STATUS`, `TYPES`, `type(t)`, `hp(frac)`, `inkOn(c)`, `tint(c, parts)`).
- `kit.Card`: the card (`drawPixels(x, y, w, h, colours)`, `drawTiles(tx, ty, tw, th, colours)`).
- `kit.Draw`: the draw list and its pieces: `card`, `pill`, `typePill`, `badge`, `hpBar`, `bar` (the dark top bar), `button`, `fit`, `gender`, `statusKey`, and `list` to draw it.
- `kit.frameOn()`: whether FRAME is GLEAMING now.
- `kit.KIT`: the kit's version, 1.

## Installing

From gen1recomp's mod manager, or download `gleaming_ui-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip it into gen1recomp's `mods/` folder. It needs your own Pokemon Crystal ROM, imported by gen1recomp.

## Compatibility

- Pokemon Crystal only, gen1recomp v0.4.7 or newer.
- It changes how the engine's `Font.drawBox`, `Chrome.paletteBox` and the dialogue box's drawing work (permission `engine_internals`: no hook reaches them). Another mod that redraws the boxes the same way: use one or the other.
- Every other mod of this repository works beside it. Gleaming Comforts' marks are drawn in Crystal's font, as before.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).
