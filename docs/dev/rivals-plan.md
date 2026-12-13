# Plan: Gleaming Rivals

Rivals for the original Pokemon Crystal, beside Silver. The first is
**Kris**: the protagonist the player did not choose (Kris when the player is
the boy, Chris when the player is the girl), an optimistic rival who meets
you often and cheers you on. More rivals can join the same mod later.

This replaces the neighbour of [events-plan.md](events-plan.md) (decision 7,
gleaming_agenda pull request 5): the neighbour is no longer only a voice on
the phone, they are in the story. Gleaming Agenda keeps the announcing calls,
made by this mod's rival.

## What the player sees

1. **Elm's lab.** When Elm tells you to choose a Pokemon, before you pick,
   Kris walks in. They already know Elm; Elm greets them and says the
   Pokemon he promised them is on the table. Kris waits for you to choose.
2. **The ball.** Once you pick, Kris takes the starter that is weak against
   yours (Cyndaquil -> Chikorita, Totodile -> Cyndaquil, Chikorita ->
   Totodile). Silver still steals the one strong against you, so the table
   ends empty, as the story wants.
3. **The battle.** As you walk out, Kris stops you: "What do you say we try
   a battle?" Kris has only their starter, level 5. Win or lose, the story
   goes on (lost: Elm heals you, as after Silver's first battle).
4. **After.** Kris thanks you, gives you their number (it cannot be
   deleted) and a Potion, and leaves. From then on they live in the house
   next to yours in New Bark Town, with a line that follows your badges, and
   you meet them again on the way (the list below).

The first battle is never changed by another mod: no LEVEL SCALING, no EVs,
no DIFFICULTY, at any setting, like Silver's first.

## Decisions (recommended; the owner confirms on the plan)

1. **One mod, `gleaming_rivals`**, with a small rival table so a second
   rival is data, not new code. Optional dependencies: gleaming_ui (speaker
   tab), gleaming_agenda (calls, rows), gleaming_scaling / gleaming_difficulty
   / gleaming_evs / gleaming_abilities (teams).
2. **Kris as a trainer class of their own** (`mod.content.trainers`, name
   KRIS / CHRIS), portrait = Crystal's own picture of that protagonist, read
   from the player's ROM at run time (no ROM data in the repo). Checked in
   pull request 2; if the engine cannot reach it, fall back to a drawing made
   in code (picture first).
3. **Sprite**: that protagonist's walking sprite (SPRITE_KRIS / SPRITE_CHRIS),
   already in the ROM.
4. **The Potion**: Elm's aide already gives one at the door; Kris gives
   another one. Two Potions in all.
5. **Later battles**: normal trainer battles (losing is a loss, as with
   Silver's later ones); level scaling, difficulty and EVs apply as to Silver.
   Each has a written NORMAL team and a HARD one with abilities (the rule of
   every hand-made team since gleaming_rematch).
6. **Encounters**: one after each story stretch, at a place the player must
   pass, so none is missed. Proposal (levels before scaling):

   | # | When | Where | Team |
   |---|------|-------|------|
   | 1 | The start | Elm's lab | starter Lv 5 |
   | 2 | After the Zephyr Badge | Route 32, by the Ruins gate | 2 mons, Lv 12-14 |
   | 3 | After the Hive Badge | Route 34, by the Day-Care | 3 mons, Lv 18-20 |
   | 4 | After the Burned Tower | Ecruteak, Route 38 gate | 4 mons, Lv 25-27 |
   | 5 | After the Lake of Rage | Route 43 | 5 mons, Lv 32-34 |
   | 6 | Before Victory Road | Route 27 | 6 mons, Lv 40-42 |
   | 7 | Kanto, after a few badges | Route 25, Bill's house | 6 mons, Lv 50 |
   | 8 | After all sixteen badges | Mt. Silver's Pokemon Center | 6 mons, Lv 60-65 |

   Each one: Kris walks up, a few lines (cheering on, a hint for what comes
   next), the battle, a small present (Potion, Super Potion, a TM...).
7. **Personality**: optimistic, encouraging; their lines say what comes next
   and that you can do it. All lines in a table, reviewed with the owner.

## Pull requests

1. **Skeleton and Kris at home.** `mods/gleaming_rivals/`: manifest, rival
   table, Kris by gender, the house in New Bark (object, lines by badges, the
   number as an undeletable phone contact, calling them gives the line), unit
   tests and a driver. Brings over the neighbour code written for
   gleaming_agenda pull request 5 (never merged).
2. **Kris as a trainer.** The KRIS/CHRIS class, portrait, the eight teams
   (NORMAL, HARD, abilities), the first battle kept out of scaling,
   difficulty and EVs (exports the other mods read). Legality checked with
   gleaming_difficulty's Legal in the driver.
3. **Elm's lab.** The scene above, on Crystal's own lab scripts (Elm's
   "choose" line, the ball script, the door). A picture over the real game
   first (sent: rivals/escena-lab.png).
4. **Encounters 2 to 5.** Each place's picture first.
5. **Encounters 6 to 8.** Same.
6. **Closing.** Gleaming Debug tab (place Kris, start any encounter), README,
   CHANGELOG, listing, 1.0.0.

Gleaming Agenda then has two pull requests left: the GUIDE and the announcing
calls (made by `gleaming_rivals`' Kris once their number is held), and the
news station with its closing.

## Questions for the owner

- The encounter list (places, badges, team sizes) and the present after each.
- More rivals later: who.
