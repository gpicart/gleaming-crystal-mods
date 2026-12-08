# gleaming_exp, gleaming_shiny, gleaming_comforts: plan

Gleaming Crystal's customizable options for the ORIGINAL Pokemon Crystal on
gen1recomp, as three mods: how fast the team grows, how often a shiny
appears, and the comforts that change no battle.

Status: done. The three mods are at 1.0.0.

## What exists today

- gen1recomp 0.4.7 has none of these: no experience or shiny option, no
  autosave, no "use another Repel?", no running in Gen 2. Its text speeds
  are Crystal's three.
- It does have the public hooks most of this needs: `exp.gain`,
  `battle.exp_award`, `shiny.roll`, `movement.speed`,
  `fieldmove.eligibility`, `catch.party_full`, `pokemon.before_give`,
  `battle.menu_auxiliary`, `battle.overlay`, `ui.list_menu`,
  `ui.options.rows`.
- The mod index has no shiny odds, experience rate or party Exp. Share for
  Crystal. It does have `gen2run` (hold B to run, with running sprites) and
  `modern-field-moves` (field moves without the HM slave). Our AUTORUN and
  FREE HMS rows exist so that the comforts come in one mod; the README
  names both and says ours are plainer.

## Why three mods

The repository's rule is one feature per mod, each installable alone. A
player who hunts shinies wants only that; one who finds Crystal with
`gleaming_scaling` too generous wants only less experience. The comforts
are many small things with one switch each, and nobody wants them one zip
at a time.

None depends on another mod. All three put their rows in the engine's
OPTIONS through `ui.options.rows`, in a group of their own, as the other
mods here do, and keep their values in the save.

## gleaming_exp

| Row | Values | Default |
| --- | --- | --- |
| EXP RATE | 100%, 75%, 50%, 25% | 100% |
| EXP SHARE | HELD, PARTY, REDUCED | HELD |
| LEVEL CAP | OFF, ON | OFF |

- **EXP RATE** multiplies the amount each Pokemon is paid, floored, after
  everything else (traded, trainer battle, Lucky Egg) and never below 1.
  Hook: `exp.gain`.
- **EXP SHARE.** HELD is Crystal's item. PARTY pays every live Pokemon of
  the party: those that fought get their whole amount with no split, the
  rest half, with one line for all of them ("The rest of your team gained
  EXP. Points!"). REDUCED is PARTY with a quarter for the rest. With PARTY
  or REDUCED the Exp. Share item does nothing. Stat experience follows the
  same recipients; with `gleaming_evs` installed its own rule decides the
  EVs (to check in pull request 2 and written in both READMEs). Hook:
  `battle.exp_award` (the engine's `applyShare` pays, levels and teaches).
- **LEVEL CAP.** A Pokemon at the cap gains no experience, and a Rare Candy
  is refused. The cap is the level of the strongest Pokemon of the next gym
  leader to beat: Johto in the gyms' order, then the Champion with eight
  badges, then the weakest Kanto leader left, then Red with sixteen, then
  none. The team is read as Crystal writes it (the owner's choice in pull
  request 3: a team raised by `gleaming_scaling` sits at the player's level
  plus two, so a cap read from it would rise with the player and never
  stop anything; `gleaming_difficulty` changes no levels). The Day-Care is
  not capped. The cap is shown on the row's value ("ON  LV 20"): option
  rows have no description.

Everything starts as Crystal. A changed row counts from the next battle.

## gleaming_shiny

One row: **SHINY ODDS**, CRYSTAL, 1/4096, 1/2048, 1/1024, 1/512, 1/256,
1/128, 1/64, 1/32, 1/16, 1/8, 1/4, 1/2, ALWAYS.

- An extra roll on top of Crystal's own, only when Crystal's said no. It
  applies when a Pokemon is created for the player: wild Pokemon, gifts,
  and Eggs. Never a trainer's Pokemon, the Battle Tower's, a trade's or a
  link opponent's. The Odd Egg and the red Gyarados keep their own rules.
- **A shiny by the mod has Crystal's shiny DVs**: Defense, Speed and
  Special 10, Attack one of the eight values. In Gen 2 the shiny IS the
  DVs, so this is the only way it stays shiny in a trade, on a link and
  for every other mod. The price is Crystal's own: those DVs, and a
  species that is one female in eight is always male when shiny. The
  README says both. The roll is made once, at creation; the `shiny.roll`
  hook is read on every draw and gets no roll of ours.
- **Default 1/512.** A one-row mod that does nothing when installed
  confuses; CRYSTAL is one press away. (The owner may change this default
  in the review of this plan.)
- Seams, to confirm in pull request 1: the wild Pokemon when the battle
  builds it, `pokemon.before_give` for gifts, the Day-Care's egg. Where no
  hook hands over the DVs, a `Patch.wrap` with its reason.

## gleaming_comforts

One row each, in two waves. The first needs no new drawing; the second
draws on a screen, so each of its pull requests shows a mock-up first.

Wave 1:

| Row | What it does | Default |
| --- | --- | --- |
| REPEL AGAIN | When a Repel wears off and the bag holds one, asks "Use another?" (the kind last used, else the weakest) | ON |
| QUICK HEAL | The nurse heals in one line, no greeting and no question | OFF |
| AUTOSAVE | Two autosaves of the mod's own, written in turn after a map change or a battle, never over the player's save; CONTINUE offers a newer one | ON |
| RETRY BOSSES | A lost battle against a leader, the Elite Four, the Champion, the rival or Red asks "Try again?" and puts you back before it, nothing paid | OFF |
| LAST ITEM | SELECT on the battle menu uses again the last item used from the bag in a battle | ON |
| GIFTS TO PC | A gift Pokemon or Egg received with a full party goes to the box, with a line saying where | ON |
| RIDE MUSIC | OFF keeps the map's music on the bike and on the water | ON |
| PAGE JUMP | Left and right jump a page in the marts' lists and the item PC | ON |
| INSTANT TEXT | Every page of text printed whole at once (a row of its own: Crystal's TEXT SPEED and the save keep their three speeds) | OFF |
| RUN | OFF, HOLD B, ALWAYS (B walks): on foot at twice the pace, with the walking frames. Not on the bike or the water | HOLD B |
| FREE HMS | A field move works with its badge and its machine in the bag even if nobody in the party can learn it: the seven HMs, and Rock Smash with its TM. Headbutt, Dig, Teleport and Sweet Scent still need the Pokemon | OFF |
| UNLIMITED TMS | A TM stays in the bag after it teaches its move, as an HM does (added after the plan, at the owner's request; locks with `infinite_tms`) | OFF |

Wave 2 (mock-up first):

| Row | What it does | Default |
| --- | --- | --- |
| EFFECTIVENESS | A mark next to each move in battle saying how it fares against the foe, for species already seen | OFF |
| CATCH RATE | OFF, MARKS, PERCENT: each ball's chance of a catch in a wild battle's bag | OFF |
| STAT TAGS | Each side's stat changes as small tags in the battle HUD | ON |
| CAN EVOLVE | A small arrow in the party list next to a Pokemon that can evolve now | ON |

Rules for the defaults: a comfort that changes no rule is on; one that
changes what a loss costs, what the game asks of the party or what the
player knows is off. RUN starts on HOLD B because B does nothing on
Crystal's map.

With `gen2run` (or the two other running mods for Crystal, `rby_run_forrest`
and `running_shoes`) or `modern-field-moves` (id `surf_without_hm_red`)
installed, RUN or FREE HMS shows as locked on OFF and the other mod's rule plays, so two mods never answer the
same press.

Left out, each for its reason: REMATCH and DAY LENGTH (mods of their own,
later); the phone START menu (the index has one); CASUAL; and the comforts
that live on Polished Crystal's or GleamingUI's screens (the map's marks,
the AGENDA, the news station, the fishing chain, the critical capture).

## Engine seams

Public hooks first; a `Patch.wrap` (permission `engine_internals`) only
where the table says so, each in one file with its reason.

| Feature | Seam |
| --- | --- |
| EXP RATE, LEVEL CAP | `exp.gain`; the Rare Candy through the item's effect (wrap) |
| EXP SHARE | `battle.exp_award` |
| SHINY ODDS | creation of the wild Pokemon, `pokemon.before_give`, the Day-Care's egg |
| REPEL AGAIN | `World:repelWoreOff` (wrap), `World:useRepel` |
| QUICK HEAL | the nurse's script (`script.started` / wrap) |
| AUTOSAVE | `map.entered`, `battle.ended`, the mod's storage, `ui.title_menu.items` |
| RETRY BOSSES | `trainer.before_battle` (snapshot), `world.blacked_out` / the battle's end |
| LAST ITEM | the Gen 2 battle screen's `useItem` and `update` (wraps: `battle.menu_auxiliary` is START only) |
| GIFTS TO PC | `pokemon.before_give`, the give command (wrap) |
| RIDE MUSIC | `World:playBikeMusic` and the surf song (wrap) |
| PAGE JUMP | `MartMenu:updateBuy`, `ItemPcMenu:update` (wraps: Gen 2's `ui.list_menu` only covers script menus) |
| INSTANT TEXT | `TextBox:update` and the Gen 2 `Typer:delay` (wraps) |
| RUN | `movement.speed` |
| FREE HMS | `fieldmove.eligibility` |
| Wave 2 | `battle.overlay`, the bag in battle, `ui.party.submenu` / the party list's draw (wrap) |

## For the debug menu

With `gleaming_debug` installed (optional dependency, as in the other
mods), each mod adds a tab to its Mods page:

- **Exp**: the three rows, the cap now and whose team sets it, "Fight for
  experience" (a wild Pokemon of a chosen level, with what each party
  member would be paid shown first).
- **Shiny**: the row, "Roll 10,000" (how many shinies the current odds
  give), "Wild here" and "Gift" as SHINY ODDS would create them.
- **Comforts**: every row, "Repel: 1 step left", "Autosave now", "Fight
  a boss" (lose it to see "Try again?"), "Fill the party" and "Gift a
  Pokemon" (for GIFTS TO PC), "Give the HMs" (for FREE HMS), and the last
  item and the nurse's list to read.

## Pull requests

gleaming_exp:

1. Skeleton, the OPTIONS group, EXP RATE. Unit tests on the real `exp.gain`
   chain; a driver that defeats a wild Pokemon at each rate.
2. EXP SHARE (PARTY, REDUCED), the line, the check with `gleaming_evs`.
3. LEVEL CAP, the debug tab, README, CHANGELOG, index listing: 1.0.0.

gleaming_shiny:

1. Skeleton, the row, the roll, wild Pokemon. A test that the odds hold
   over many rolls and that a forced shiny has Crystal's shiny DVs.
2. Gifts and Eggs, the exceptions, the debug tab, closing: 1.0.0.

gleaming_comforts:

1. Skeleton, the OPTIONS group, REPEL AGAIN, QUICK HEAL, RIDE MUSIC.
2. AUTOSAVE.
3. RETRY BOSSES and GIFTS TO PC.
4. LAST ITEM, PAGE JUMP, INSTANT TEXT.
5. RUN and FREE HMS, with the two locks.
6. EFFECTIVENESS and STAT TAGS (mock-up first).
7. CATCH RATE and CAN EVOLVE (mock-up first).
8. The debug tab, README and CHANGELOG reviewed, index listing: 1.0.0.

The three mods are independent and start in parallel. Inside
`gleaming_comforts`, pull requests 2 to 7 are independent after 1.

## Rules

The repository's own (CONTRIBUTING.md): English, public hooks first and
`Patch.wrap` only where no hook exists, no ROM data, no screenshots in the
tree, one squashed commit per pull request, CHANGELOG and README in every
pull request the player can notice. Every row is tested with the real
Crystal ROM by a driver before its pull request merges.
