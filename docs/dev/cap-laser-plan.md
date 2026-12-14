# Plan: Cap and Laser in Gleaming Rivals

**Done.** Pull requests #231 (trainers), #240 (Cap's six), #243 (Laser's
five), #244 (scenes), #246 (phone and tips), #247 (house visits), #254 and
#258 (the ending, split in two), #261 (frontier, records, shiny) and the
closing pull request (debug tab, docs). Choices made on the way: the summit
cells are (7,12) and (11,12) and Lavender's scene is one row up from
Gleaming's; Laser fights second the first time at the summit, then they
swap with each win; the weekly cup's final rival is Kris until Cap and
Laser are retired, then Cap, Laser and Kris in turn. The repository's mods
share one version number and 1.0.0 is not released yet, so the version
stays 1.0.0 (not 1.1.0 as written below).

Gleaming Crystal's two extra rivals, **Cap** and **Laser**, ported into
`gleaming_rivals` for the original Pokemon Crystal, beside Kris. The owner's
rule: as close to Gleaming as possible; only what vanilla Crystal lacks
(Polished's maps, pictures, songs, items, natures) is adapted, with Crystal's
own species, pictures and songs.

Source: gpicart/gleaming-crystal `cart/runtime/Rivals.lua`,
`rivals/Cap.lua`, `rivals/Laser.lua`, `rivals/Scenes.lua`,
`RivalsFinale.lua`, `RivalPhone.lua`, `rivals/Calls.lua`,
`rivals/TipLines.lua`, `battle/Nicknames.lua`, and docs/extras.md ("The
rivals", "Cap and Laser's ending", "More of Cap and Laser").

## What the player sees (as in Gleaming)

- **Cap**, a cheerful strategist from Lavender Town (Squirtle and Mareep),
  meets you six times: Route 31's gate, Route 36, the Olivine Lighthouse's
  top floor, Mahogany Town, Route 26 and Vermilion's dock.
- **Laser**, a cocky rival from Lavender Town (Gastly and Charmander),
  walks up from off screen five times: Route 33, the Lighthouse's door,
  Route 42 (Gleaming's Cliff Cave, see decision 4), Blackthorn (or Route 26
  for a player who flew off with the badge) and Lavender Town.
- Their first battles can be lost without blacking out. No story battle can
  be skipped: the trigger cells close the way, and a battle missed anyway
  (Fly, an Escape Rope) is fought when he catches up with you on the next
  town or route, his team raised to your level.
- Each gives his number after the first battle (it cannot be deleted).
- Four scenes of the two together: Azalea (after Falkner), Ecruteak's west
  gate (after Morty, forty turns into their own battle), Saffron (both last
  battles won) and Lavender (after the summit).
- With Gleaming House: friends' visits until their last battle, rematch
  visits after it, and the invitation in the house's room.
- The ending: once Red is beaten and both last battles won, they beat Red
  the next day, invite you (house or phone), and wait at Mt. Silver's summit
  for two fights in a row (heal question between them). First win: closing
  lines, a decoration from each (Gleaming House), a Gold Bottle Cap (Gleaming
  IVs) and 10 BP (Gleaming Frontier). A week after each win, a rematch for
  5 BP. GLEAMING NEWS carries the news (Gleaming Agenda).
- Calls and tips: Laser takes three of the announcing calls (two badges, the
  Radio Tower freed, Red), Cap phones the invitation, and each has tips in
  his own field about the installed mods.
- Gleaming Frontier: the weekly cup's final rival takes turns among Kris,
  Cap and Laser; Trial Isle's floor 10 bosses include both.
- Gleaming Records: RIVALS (both last story battles) and SUMMIT marks.
- Nicknames on all their Pokemon; Gleaming Shiny's trainer shinies.

## Decisions

1. **Pictures and sprites.** Crystal has neither Palmer's nor the Walker's
   picture. Crystal's own trainer pictures and overworld sprites, recoloured
   as Gleaming does (Cap's coat blue, Laser's jacket purple), read from the
   player's ROM. Candidates in a picture first.
2. **Music.** Crystal's songs only: encounter (both)
   `Music_MysticalmanEncounter`; battle Cap `Music_JohtoGymLeaderBattle`,
   Laser `Music_KantoGymLeaderBattle`; from Gleaming's `summitFrom` battle
   on (Cap's 5th, Laser's 4th), `Music_ChampionBattle`.
3. **Teams.** Gleaming's species, levels, sizes (six from Ecruteak on) and
   moves. Without Gleaming Moveset each modern move falls back to a Crystal
   one (table in pull request 1). Items Crystal lacks map to Crystal's
   (Oran -> BERRY, Sitrus -> GOLD_BERRY, Lum -> MIRACLEBERRY, Life Orb and
   Focus Sash -> the type's booster). No natures (vanilla has none). EVs as
   written with Gleaming EVs. Abilities from Gleaming Abilities' species
   table (Vaporeon keeps Water Absorb: no Drizzle).
4. **Cliff Cave** does not exist: Laser's third battle (Chuck's badge until
   the Rising Badge) moves to Route 42, on the way to Mahogany. Picture first.
5. **Kris's sixth meeting** (Route 26, row 9) sits on Cap's Route 26
   triggers (row 10). Cap keeps Gleaming's place; Kris moves back to Route
   27, as in the rivals plan. Picture first.
6. **Lyra** is not in Crystal: lines and tips that name her say Kris.
7. **Without Gleaming House**, Cap phones the invitation on the first day
   (Gleaming's no-house rule).
8. **Optional mods only.** Every link (house, agenda, frontier, records,
   shiny, ivs, evs, moveset, abilities, scaling, difficulty, comforts'
   RETRY) is read when installed; without them the battles and scenes work
   alone. No grinding gates.

## Pull requests

1. **Cap and Laser as trainers.** Classes, pictures, palettes, sprites,
   music, the eleven story teams with move and item fallbacks, nicknames,
   the first battles kept out of scaling, difficulty and EVs (as Kris's).
2. **The battle engine and Cap's six.** Kris's Meetings generalized to
   several rivals (walk-up, hidden start, `also` place, owed battles caught
   up later, trigger cells that close the way), Cap's six battles, Kris's
   sixth meeting to Route 27.
3. **Laser's five.**
4. **Scenes**: Azalea, Ecruteak's gate, Saffron.
5. **Phone**: both numbers, calling them, their calls (Gleaming Agenda's
   announcing calls) and tips.
6. **House**: friends' visits, rematch visits, the invitation.
7. **The ending**: summit, weekly rematch, Lavender, news, prizes.
8. **Frontier, Records, Shiny**: cup rival rotation, Trial Isle bosses,
   RIVALS/SUMMIT marks, trainer shinies.
9. **Closing**: Gleaming Debug tab, README, CHANGELOG, listing, 1.1.0.

Pull requests 4 to 8 can go in parallel once 2 is merged. Each map or
screen change gets a picture first; every player-facing pull request updates
CHANGELOG and the docs.
