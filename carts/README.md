# The cartridges

Two gen1recomp cartridges (`.g1rcart`) that set up a whole game in one
click (docs/dev/packs-plan.md, PR 2). A cartridge pins mods by repository,
version and the sha256 of their Release zip; the launcher downloads each
one and checks it. It bundles no files.

| Cartridge | Pins |
| --- | --- |
| Gleaming Complete (`gleaming_complete`) | every released mod of this repository |
| Gleaming Hard (`gleaming_hard`) | the Modern UI, Modern Battle Mechanics and Hard Mode packs' mods, with DIFFICULTY on HARD |

Each folder holds:

- `cart-template.json`: the cartridge as cartkit's `cart.json`, but this
  repository's pins name only their `id` (and `enabled` or `options` when
  the cartridge sets them). `tools/release.sh` fills in `source`, `repo`,
  `version` and the `sha256` of the zip it has just built, the cartridge's
  `version` and `engine` (the mods' own), and `load_order` (the engine's own
  order).
  A pin of another repository would be written whole and left as it is;
  neither cartridge has one (no 3D: the owner's call, 2026-12-14).
- `label.png`: the label art, drawn by `tools/cart_label.py`.
- `meta.json` and `description.md`: the mod index's cart entry, without the
  values each release adds.

`tools/release.sh` writes `<id>-<version>.g1rcart` (the name the index and
the launcher look for first in a Release), and with `--github` the Lua-free
cart bundle `cart-<id>.zip` and `index-listing/carts/gpicart@<id>/`. The
engine's `tools/cartkit.py validate --strict` checks every cartridge before
it is packed. `tests/carts_test.lua` checks the templates against the mods,
and `tools/drivers/carts.lua` boots each cartridge.

Both are `open` cartridges. gen1recomp 0.4.7 gives the pinned mods of a
`sealed` or `sealed+` cartridge only the cartridge's options at every boot
(`Loader:_applyCart`), so an option the player changed in OPTIONS would be
back at the cartridge's value the next time. On an `open` cartridge the
player's own options win over the cartridge's. A pin can be switched off
there only if it ships off (`Loader.pinTogglable`); every Gleaming mod that
changes the look has its own GLEAMING/CRYSTAL row instead.
