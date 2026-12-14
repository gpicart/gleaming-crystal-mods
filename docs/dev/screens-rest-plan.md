# The screens still in Crystal's look: plan

Gleaming's look for the screens the Look pack still leaves as Crystal
draws them. The owner asked for all of them but a few (see "Left out").

Status: done, all ten merged: PR 1 (MENUS and `kit.ListBox`, rows in Title Case by the owner's pick, #306), PR 2 (SIGN, #310), PR 3 (NAMING, #311), PR 4 (MAIL, #309), PR 5 (PC: the item PC, DECORATION, the Bank of Mom, the elevator, the Day-Care's card, #313), PR 6 (the new game's screens, NEW GAME row, #312), PR 7 (FLY MAP, #315), PRs 8-10 (`gleaming_moments`: evolution and hatching #314, the Hall of Fame #317, the debug tab and the closing #319; it joined the Look pack and both cartridges in PR 8, as the repository's tests require every mod in a pack).

## Where we are

An audit on `main` at 9fca8df (gen1recomp v0.4.7, every mod installed)
pushed each of the engine's Gen 2 screens and shot it. With the Look pack
on:

- **Done**: START, the bag, the marts (the BP and house shops too),
  OPTIONS (and the run rules), saving and the title menu, the party
  menu, the summary, learning and forgetting moves, the PC boxes, the
  Pokedex, DexNav, the Pokegear with the Agenda, the battle, the trainer
  card, and the mods' own screens drawn with the kit (guest book, trophy
  case, EFFORT, the Hall's types, the Arcade's roulette, TM Radar, the
  Candy Jar).
- **Half done**: every screen made of Crystal's boxes. `gleaming_ui`
  turns the box into a card, but what is inside is Crystal's: capitals,
  the arrow cursor, no highlight. That is the PC's menus (the Center's,
  Bill's, the item PC and its lists, MAILBOX), DECORATION, the Day-Care's
  talk, the Bank of Mom, the elevator, GIVE / TAKE, the mail's READ /
  TAKE, Buena's password, the Battle Tower's desk, the clock and Mom's
  weekday, Crystal's boy-or-girl question. The same goes for the
  repository's own menus built on a copied `ListBox` (Gleaming Natures'
  tea, Gleaming IVs' Hyper Trainer, Gleaming Exp's candy sizes, Gleaming
  Moveset's egg-move tutor, Gleaming House's Nora, advisor, counters,
  Day-Care and pen); Gleaming House's decorating bar gets decision 4 with
  them.
- **Crystal only**: the naming screen and the mail's keyboard, reading a
  letter, the Hall of Fame (inducting and the PC's viewer), evolution,
  hatching, the Fly map and the town map on the wall, the map's name
  sign.

Gleaming Crystal (gpicart/gleaming-crystal) drew almost all of them in
its own look, and those drawings are the starting point:
`cart/runtime/ui/Naming.lua`, `MailView.lua`, `HallView.lua`,
`EvolutionView.lua`, `HatchView.lua`, `PcItemsView.lua`, `BankView.lua`,
`ElevatorView.lua`, `DecorView.lua`, `DayCareCard.lua`, `ClockCard.lua`,
`PhotoMenu.lua`, `ScrollMenu.lua`, `MapSignBanner.lua` and the Fly part
of `Pokegear.lua` (plans `naming-plan.md`, `moment-screens-plan.md`,
`services-plan.md`, `last-screens-plan.md` there). As with the other
Gleaming UI mods, the look carries over and Polished Crystal's data under
it does not: Crystal has no abilities, natures, sign kinds or third
player picture unless a mod of this repository adds them.

## Where each screen goes

Each screen goes to the mod that already draws the screens beside it,
and one new mod takes the story's moments:

| Mod | Adds |
| --- | --- |
| `gleaming_ui` | every box menu's highlight and mixed case; `kit.ListBox`; the map's name sign |
| `gleaming_menus` | naming and the mail's keyboard; the mail; the PC's menus and item lists, DECORATION, the Bank of Mom, the elevator, the Day-Care's card; the clock, Mom's weekday and the boy-or-girl question |
| `gleaming_pokegear` | the Fly map and the town map on the wall |
| `gleaming_moments` (new) | evolution, hatching, the Hall of Fame |

`gleaming_moments` needs `gleaming_ui`, like the others, and joins the
Look pack (`gleaming_pack_look`'s dependencies).

## Decisions

Say so to change one; merging this PR approves them.

1. **The engine's screens keep their logic.** Inputs, phases, timings,
   sounds, music, the evolution's arithmetic, the write to the save: the
   engine's. The mods draw over them (`drawPanel` and the helpers under
   it, through `engine_internals`), as the bag and the party do.
2. **The animations are not redrawn.** Evolution, hatching and the Hall
   of Fame play Crystal's frames on a stage under a bar, and close on a
   card (Gleaming Crystal's design B).
3. **Every screen has a GLEAMING / CRYSTAL row** on its mod's page, on by
   default and taking effect at once, as the rest of the Look pack:
   `gleaming_ui` MENUS and SIGN, `gleaming_menus` NAMING, MAIL and PC,
   `gleaming_pokegear` FLY MAP, `gleaming_moments` MOMENTS. If one ever
   fails to draw, Crystal's screen takes over for the session and the log
   says why.
4. **Box menus**: with MENUS GLEAMING every menu in a box (a script's
   menu, the PC's, GIVE / TAKE, Buena's, the Battle Tower's) gets the
   yellow highlight YES / NO has, and its rows in mixed case ("Withdraw
   item", "Deposit Pokémon"; HP, PP, TM, HM and PC stay in capitals).
   The text of the game's lines is not touched.
5. **`kit.ListBox`**: the scrolling list on the right that five mods
   copied becomes one of the kit's exports, drawn as a card list with the
   highlight. Each mod keeps its own copy for when `gleaming_ui` is
   missing and uses the kit's when it is there (the rule of the other
   marks: optional in both directions).
6. **The map's sign** is a small card that slides up from the bottom
   with the place's name, its colour by the kind of map (town, route,
   cave, building, water), from the map's own data. Crystal's timing
   stays. In 3D it is drawn after the voxel mod, as `gleaming_ui`'s
   Voxel3d does for the picture window.
7. **Naming**: Gleaming Crystal's A design on Crystal's board: a dark bar
   with what is named, who is named (icon, species), the entry with
   "5/10", the keys as white cards, the picked one yellow, the three
   buttons with their shortcuts ("SEL Shift", "B Del", "START OK"). The
   board and its keys stay Crystal's. The mail's keyboard takes the same
   keys and bar.
8. **The mail**: the letter as a sheet on its stationery's colour under a
   pink "Mail" bar; MAILBOX as the bag's cards.
9. **The PC**: the item PC's Withdraw and Toss lists as the bag's cards
   (four in view, the engine's scroll), the rest of its menus by decision
   4; DECORATION as rows with the owned pieces; the Bank of Mom as a
   keypad panel; the elevator as a list of floors with the one you are
   on; the Day-Care's talk with a card of the two Pokemon in its care.
10. **The new game**: the clock as one card for hour and minutes (the
    engine's values, its wraparound), the same card for Mom's weekday;
    the boy-or-girl question as two licence cards (Crystal's two
    pictures). The yes / no after the hour and the minutes stays: it is
    Elm's lines, and taking it out is a change of the game, not of its
    look.
11. **Fly and the wall map** use `gleaming_pokegear`'s map (its drawing,
    or Crystal's tiles with MAP CRYSTAL) under a "Fly" or "Town map" bar,
    with a ring on each place Fly can reach. The keys stay Crystal's.
12. **Evolution**: the stage, the "Evolution" bar with "B Stop" while B
    can stop it, and a closing card after any move it learns: the new
    picture and name, the old icon beside "evolved!", the types, the
    level, the six stats with what each gained, the moves it learned.
    A stopped evolution ends as today, with no card.
13. **Hatching**: the stage under an "Egg" bar; it closes on the
    newborn's card (picture, name, gender, shiny star, types, its moves
    and how many are egg moves) before "came out of its egg" and the
    nickname question, which stay Crystal's.
14. **The Hall of Fame**: each Pokemon slides in as in Crystal, on a gold
    stage under a "Hall of Fame" bar that counts "1/6", with its card
    (nickname, gender, level, types, number, ID). A team photo closes
    it: the party and the player, the name, "Champion", the play time,
    the badges and the Pokedex. The PC's viewer opens each team on its
    photo; the keys stay Crystal's.
15. **Other mods' data shows where they are installed**: the ability
    (Gleaming Abilities), the nature (Gleaming Natures) and the IVs
    (Gleaming IVs) on the evolution's and the newborn's cards, through
    their exports, as on the summary.
16. **Gold and Silver**: everything runs there too, except what those
    games lack (Buena, the Battle Tower, the boy-or-girl question). Each pull request's driver runs on Crystal, and on
    Gold where the screen exists.

## Pull requests

A mock painted over the real game, sent for approval, comes before every
pull request. Each has unit tests of its views, a driver on the ROM, and
updates its mod's README and the CHANGELOG.

**gleaming_ui (2)**
1. Box menus: highlight and mixed case (MENUS); `kit.ListBox`, and the
   five mods' copies use it when it is there.
2. The map's name sign (SIGN), in 2D and 3D.

**gleaming_menus (4)**
3. Naming and the mail's keyboard (NAMING).
4. The mail: the letter and MAILBOX (MAIL).
5. The PC: the item lists, DECORATION, the Bank of Mom, the elevator,
   the Day-Care's card (PC).
6. The clock, Mom's weekday and the boy-or-girl question.

**gleaming_pokegear (1)**
7. The Fly map and the wall map (FLY MAP).

**gleaming_moments (3)**
8. The mod, the stage, evolution and hatching (MOMENTS).
9. The Hall of Fame, inducting and the PC's viewer.
10. Closing: README, the Look pack, the index listing, debug rows, docs.

Order: PR 1 first (the highlight and `kit.ListBox` are used by 4 and 5).
After it every other one can run in parallel: they touch different mods
or different screens of one.

## Left out

By the owner's choice: the trade's animation, the slot machine and Card
Flip, the Unown puzzle, the diploma, the Ruins of Alph's stamp, the photo
studio. Also the intros, the title screen and the credits (films, not
screens).

## Changes while coding

- **PR 6**: decision 3 named no row for the new game's screens; they have
  their own, `gleaming_menus` NEW GAME (GLEAMING / CRYSTAL), beside FILE
  CARD. Elm's yes / no is two buttons on the clock's card, so left and
  right pick one too (up, down and B as in Crystal). The period's pill
  reads the world's own ladder (Morning, Day, Night), not Polished
  Crystal's four.
