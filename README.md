# Gleaming Crystal Mods

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

**The Johto you remember, with the comforts, the battles and the look of the newer games.** Thirty-seven mods for the original Pokemon Crystal on [gen1recomp](https://github.com/bryanthaboi/gen1recomp), twenty-six of them for Gold and Silver too. They bring the features of [Gleaming Crystal](https://github.com/gpicart/gleaming-crystal) to the original games, one feature per mod. Take one, take a pack, or take them all.

**[Download the latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest)** · [Every mod in detail](docs/mods.md) · [What changed](CHANGELOG.md)

![Gleaming Crystal Mods: the menus, the party, the Pokegear, the battles and more, on the original Pokemon Crystal](https://github.com/gpicart/gleaming-crystal-mods/releases/download/v1.0.2/gleaming-mods-showcase.png)

> **About AI.** I make these mods with the help of AI (Claude, by Anthropic), which writes most of the code under my direction. The design and every decision are mine. More in [Use of AI](#use-of-ai).

## What you get

### A new look

START opens a phone. The bag, the marts, the party, the PC boxes, the Pokedex, the Pokegear and the trainer card are all redrawn, and battles get cards, coloured buttons and an INFO panel with every stat change. Prefer an original screen? Almost every one has its own switch back.

### Battles like the later games

- The physical and special split, the Fairy type, 94 newer moves and 55 new TMs.
- Abilities, hidden ones included, natures, modern EVs and IVs, and items such as the Life Orb and the Choice Scarf.

### A challenge, if you want one

- **HARD and ULTRA**: bosses with trained teams, held items and potions, and trainers that weigh their moves. The AI never reads the move you picked.
- **Level scaling**: trainers, and wild Pokemon if you like, keep up with your team.
- **Run rules** at NEW GAME: a Nuzlocke, Monotype, Solo, an inverse type chart, a randomizer with a seed, or any starter you want.

### Less waiting, more playing

Running, autosaves, "Use another Repel?", trade evolutions without a trade, forgotten moves relearned from the party menu, a retry after losing to a boss, a party-wide Exp. Share and a level cap. Each comfort you can switch has its own row in OPTIONS.

### A Johto that goes on without you

- **Every day**: an outbreak, weather, an alpha Pokemon, a wandering trainer, missions and a market.
- **New rivals**: Kris, the protagonist you did not choose, and Gleaming Crystal's Cap and Laser, with eleven story battles between them.
- **Team Rocket comes back** and takes over a place for three days, unless you drive them out.
- **A house of your own** in Cherrygrove, to decorate and upgrade, with visitors, a garden and a pen where wild Pokemon come to stay.

### More to do than the story

- **Trial Isle**, a tower of ten floors with bosses and a prize, the Battle Hall, the Battle Arcade, a weekly cup and a Battle Point shop.
- Rematches with the trainers you have beaten, new teams for the sixteen leaders once you beat Red, records and achievements.

### A Pokedex you can fill

The DexNav shows what lives where you stand and lets you chain it. You choose the shiny odds. Gold's and Silver's wild Pokemon, the fossils, the Kanto legends and Celebi's event, with its trip to the past, can all be had in Crystal.

## Pick a pack

A pack installs its mods in one go, and packs stack. Every mod stays its own: switch it off, update it or remove it whenever you like.

| Pack | What it brings | Games |
| --- | --- | --- |
| [Modern UI](mods/gleaming_pack_look/README.md) | The new look | Gold, Silver, Crystal |
| [Modern Battle Mechanics](mods/gleaming_pack_modern/README.md) | Split, moves, Fairy, abilities, natures, EVs, IVs, items | Gold, Silver, Crystal |
| [Hard Mode](mods/gleaming_pack_challenge/README.md) | HARD and ULTRA, a sharper AI, scaling, run rules | Gold, Silver, Crystal |
| [Quality of Life](mods/gleaming_pack_comforts/README.md) | Comforts and experience options | Gold, Silver, Crystal |
| [Living World](mods/gleaming_pack_world/README.md) | Clock, agenda, daily events, Rockets, rivals, the house | Crystal |
| [Postgame Content](mods/gleaming_pack_postgame/README.md) | Trial Isle, rematches, records | Crystal |
| [Shiny & Pokedex Hunting](mods/gleaming_pack_collector/README.md) | DexNav, shiny odds, more wild Pokemon, Celebi | Crystal |

### Or one cartridge

| <img src="carts/gleaming_complete/label.png" width="240" alt="Gleaming Complete's label"> | <img src="carts/gleaming_hard/label.png" width="240" alt="Gleaming Hard's label"> |
| :---: | :---: |
| **Gleaming Complete**: every mod, for Crystal | **Gleaming Hard**: the new look, modern battles and HARD, for Crystal |

A cartridge sets up the whole game in one click, with saves of its own. You can still change every option.

## Installing

You need gen1recomp v0.4.7 or newer and your own Pokemon Crystal, Gold or Silver ROM.

1. Download a pack, a mod or a cartridge (`.g1rcart`) from the [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest).
2. Drop it on gen1recomp's launcher.
3. For a pack, press **Pull All Available** and wait for its mods to download.

[More ways to install, and what to do if a mod is missing](docs/mods.md#packs).

## Credits

- **[gen1recomp](https://github.com/bryanthaboi/gen1recomp)** by BOIS CLUB GAMES, LLC, which runs the games and every mod here.
- **[Polished Crystal](https://github.com/Rangi42/polishedcrystal)** by Rangi42 and its contributors, which Gleaming Crystal is based on. Some teams, tutor lists, item numbers and one sprite here come from it.
- **[pret](https://github.com/pret)**, whose disassemblies of [Crystal](https://github.com/pret/pokecrystal) and [Gold and Silver](https://github.com/pret/pokegold) document the original games.
- **[Gmarc's Gen 2 Voxel Mod](https://github.com/gmarcmods/gmarcs_gen2_voxel_mod)**, the 3D view that Gleaming Battle and Gleaming Voxel work with. It is a separate mod, not included here.
- **Pokemon** is the property of Nintendo, Creatures Inc. and GAME FREAK inc.

This is an unofficial project. It is not affiliated with BOIS CLUB GAMES, Nintendo, Creatures Inc. or GAME FREAK inc.

## Use of AI

I build these mods with Claude (Anthropic) as a coding assistant. The design, the testing and every decision are mine; the commits and pull requests that Claude wrote carry a `Co-Authored-By: Claude` line.

This covers only this project's own work: the mods' code, their tests, their tools and their docs. The work this project builds on is its authors' own and is not part of it: Pokemon Crystal, pokecrystal by pret, gen1recomp by BOIS CLUB GAMES, LLC, and the other third-party work it uses. Problems found here are this project's, not theirs.

## License

**GPLv3 with gen1recomp's Additional Terms** (Section 7), the same as gen1recomp, because the mods hook into its code. See [LICENSE.md](LICENSE.md), which is what counts. In short: you may use, change and share these mods if you keep the same license, share the source, keep the copyright notices, and credit gen1recomp visibly in your README and in-app credits with the line at the top of this page. It gives no right to the names or logos of BOIS CLUB GAMES, LLC.

### What the license does not cover

The license covers only this project's own code, tests, tools and documents. It does not cover the following, and this repository includes none of it but the drawings named below:

- **Pokemon Crystal**: its code, names, text, graphics, music and data. Pokemon and all related names and content are the property of Nintendo, Creatures Inc. and GAME FREAK inc. The player supplies a ROM they own, and gen1recomp imports it on their computer. Facts about the games that the mods use (such as which later games' category a move has) are written here by hand, never read out of a ROM.
- **Polished Crystal** by Rangi42 and its contributors, which [Gleaming Crystal](https://github.com/gpicart/gleaming-crystal) is based on. Some teams, tutor lists and item numbers here follow it.
- **Drawings that are not mine**, kept in the code as rows of pixels. They stay their owners', and the license gives no right to them:
  - the sprite of Nora and the house advisor in Gleaming House (`mods/gleaming_house/src/LadySprite.lua`) is Polished Crystal's Lady;
  - the five Exp. Candy icons in Gleaming Exp (`mods/gleaming_exp/src/JarScreen.lua`) and Gleaming Menus (`EXP_CANDY_*` in `mods/gleaming_menus/src/ItemArt.lua`) are traced from the official ones, which are the property of Nintendo, Creatures Inc. and GAME FREAK inc.
- **gen1recomp** itself, which is not in this repository and keeps its own license, including its proprietary Launcher.
- **Other mods** these can work beside: their files are never copied here.

## For developers

[CONTRIBUTING.md](CONTRIBUTING.md) has the rules and the checks, [docs/developers.md](docs/developers.md) the layout and the tools, and [docs/dev/](docs/dev/) the plan of each feature.
