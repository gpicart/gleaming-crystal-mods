# The trainer card as a mod: plan

Gleaming Crystal's trainer card for the ORIGINAL Pokemon Crystal on
gen1recomp: the licence with three buttons, Badges, Records and Stats,
each opening a card of its own. The GleamingUI plan
([ui-plan.md](ui-plan.md)) did not list it, and the events plan
([events-plan.md](events-plan.md)) gave Gleaming Records a RECORDS page
in Crystal's look on Crystal's own card. This plan is the card itself.

Status: done, gleaming_card 1.0.0 (pull requests #164, #174, #177 and the closing one). The
picture the owner approved was taken in the real game with a throwaway mod
over Gleaming UI's kit; the Kanto badges were redrawn once before PR 2.
The Pokedex star counts every Pokemon but Mew and Celebi (Crystal only
gives them through events), the same list as Gleaming Records' mark.

## What exists today

**In gen1recomp (v0.4.7), for Crystal**

- The trainer card is a screen the START menu opens, registered by name,
  so a mod can answer its own screen in its place (as Gleaming Menus does
  with START). It keeps the save, the player's picture and its palette.
- Page one is the status (name, ID, money, Pokedex, play time). Page two
  is the eight Johto leaders' faces with the badges spinning over them.
  A third page exists in the engine for Kanto, but Crystal's ROM has
  nothing to put on it: it is the Johto page drawn again.
- So Crystal has **no art for the Kanto badges and no small faces of the
  Kanto leaders**. The eight Johto badges share one palette on the card
  (all of them pink and grey).
- The leaders' battle pictures, Kanto's too, are in the game's data with
  each class's own colours.

**In Gleaming Crystal**

- A model that reads everything once when the screen opens and a pure
  view that answers a list of draws: the licence (a band whose colour
  follows the rank, four rank stars, the picture, the lines), three
  buttons with a number each, and the cards: Badges (a row per region, a
  cursor, the leader of the badge under it in a footer), Records (marks
  with a check), Stats (the counters at the left, Completion's parts with
  a bar each at the right).
- The view uses only what Gleaming UI's kit already exports (the small
  font, pills, the draw list), so it is carried over nearly as it is.

**In Gleaming Records (in progress)**

- The counters, with `rows()` (key, label, value as text) and
  `register{key, label, value, after}` for other mods' rows.
- The achievements (tiers of the counters, with prizes) and COMPLETION
  come in its pull requests 3 and 4.
- It has no list of milestones such as Gleaming's Records card shows
  (Champion, Red, the Pokedex...). That list is new work: decision 5.

**Not in Crystal, so not carried over**

- The Orange Islands' row, the randomizer's seed, the challenges and the
  Nuzlocke memorial (the mod index has mods for those rules).
- The marks of Gleaming's own extras (the facilities of the Frontier,
  the Trial Isle, the rivals).

## One mod

`gleaming_card` ("Gleaming Card"), of the GleamingUI family. It needs
Gleaming UI and nothing else. Gleaming Records is an optional
dependency: the card looks for its exports when the game is ready.

| With | The card shows |
| --- | --- |
| Gleaming UI only | The licence and the Badges button |
| Gleaming Records too | Records and Stats as well, each with what that mod exports at the time |

It is not a part of Gleaming Records because the licence and the badges
are worth having without counting anything, and because a screen's look
belongs to the UI family, where an option turns it back to Crystal's.

## Decisions

1. **The engine's screen stays the one START opens.** The mod registers
   its own screen under the same name: a subclass that keeps the
   engine's constructor (the save, the picture, its palettes, closing)
   and replaces input and drawing.
2. **TRAINER CARD GLEAMING or CRYSTAL**, GLEAMING by default, read each
   time the card opens. With CRYSTAL the engine's screen is answered
   untouched, and Gleaming Records' own page shows on it as today.
3. **The licence** has the name in the game's font, the ID, Money,
   Pokedex and Play time, and the four rank stars: the Hall of Fame
   entered, the sixteen badges, the 251 Pokemon caught, and COMPLETION
   at 100% (that last one only with Gleaming Records). The band takes
   the rank's colour as in Gleaming: blue, bronze, silver, gold, and the
   rainbow with all four.
4. **Badges.** Johto always; Kanto's row once a Kanto badge is won. Each
   Johto badge is Crystal's own drawing, given its own colours by hand
   (decided with a picture). **The eight Kanto badges are drawn for the
   mod**, sixteen pixels square, in the kit's row format: the one piece
   of this plan that is art. The footer's face is Crystal's small face
   for Johto and the head cut out of the battle picture for Kanto, in
   the class's colours. Blaine's gym is on Seafoam Island, Janine's is
   Fuchsia's, Blue's has no type.
5. **Records is a list of milestones, and Gleaming Records owns it.**
   The data and the rule of each milestone live in that mod, with an
   export the card reads (`marks()`: key, label, met) and one for other
   mods to add their own (`addMark`). The card only draws. The first
   list, to be settled in that mod's pull request, all of it readable
   from Crystal's save: Champion, 16 Badges, Red, Pokedex, Unown, the
   three beasts, Lugia, Ho-Oh, the Red Gyarados, Sudowoodo, Snorlax, the
   Battle Tower, the Bug Contest, a level 100, a shiny, the five Eevee
   evolutions. The other events mods add theirs (the leaders' rematches,
   a heist won). Two columns of nine, the label in the small font.
6. **Stats** is the counters at the left, as `rows()` gives them, each
   with its next achievement tier once Gleaming Records' pull request 3
   exports it ("214/250"), and COMPLETION's parts at the right with a
   bar each and the total on the button, once pull request 4 exports
   them. Until then the right half says nothing and the button shows no
   percentage. More than eight rows on a side scroll with up and down.
7. **Buttons that have nothing are not drawn.** Without Gleaming Records
   the licence has one button, Badges; the buttons keep their place and
   size so the card does not jump when a mod is added.
8. **Gleaming Records' RECORDS page in Crystal's look stays as small as
   it is.** With TRAINER CARD GLEAMING nobody sees it; it is the card's
   CRYSTAL side. No more work goes into it.
9. **Names in mixed case**, as in every GleamingUI mod; the labels in
   one table for a later translation.
10. **A drawing that fails gives Crystal's card for the session**, with
   a line in the log, as the START phone does.
11. **Gleaming Debug** gets a Card tab in the closing pull request: the
   licence at each rank, the badges all won, the cards with sample rows.

## Pull requests

A picture taken in the real game, sent for approval, comes before every
pull request that changes a screen. Each one has a unit test of its view
and a driver on the Crystal ROM, and updates the mod's README and the
CHANGELOG.

**gleaming_card (4)**
1. Skeleton, the option, the licence with its stars and the buttons'
   row; Crystal's card with CRYSTAL.
2. The Badges card: Johto's badges in their own colours, the eight
   Kanto badges drawn, the cursor and the leader's footer. Picture
   first, of all sixteen badges.
3. The Records and Stats cards over Gleaming Records' exports, and the
   fourth star.
4. Closing: the debug tab, the docs, the index listing, 1.0.0.

**gleaming_records (inside its own five)**
- The milestones and their exports (`marks`, `addMark`) join its pull
  request 3; the tier of a counter (`tier(key)`: the next one, or nil)
  with it; COMPLETION's rows and total (`completion()`) with its pull
  request 4.

Order: pull requests 1 and 2 of the card need nothing from Gleaming
Records and can start now. Pull request 3 waits for that mod's exports
and is written against whichever of them exist that day.

## Left out

The Nuzlocke memorial, the challenges, a photo or a signature on the
licence, trading cards with another player, and a card for the rival.
