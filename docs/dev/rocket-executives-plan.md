# Plan: the Rocket executives get their names

Crystal's four Rocket executives have no names: the battle says "EXECUTIVE",
the two pictures (a man and a woman) are shared, and they walk the map as
grunts. Gleaming Crystal named them as the later games do: **Archer,
Ariana, Proton and Petrel**. This brings the names to the original Crystal
in `gleaming_rockets`, the mod that already owns the story's Rocket teams
(ROCKET TEAMS) and the heists' executive.

This changes decision 11 of [events-plan.md](events-plan.md) ("the
executives keep Crystal's class names"): changed on 2026-12-15. The
classes stay Crystal's EXECUTIVEM and EXECUTIVEF; what changes is the
words the battle shows (the class reads EXECUTIVE, Crystal's ROCKET, and
the row the executive's name) and the picture's colours.

| What | Goes into | Pull requests |
| --- | --- | --- |
| Names, portraits, speaker tab, the option | `gleaming_rockets` | 1 |
| The heists' four executives, docs | `gleaming_rockets` | 1 |
| Map sprites in their colours | `gleaming_rockets` | 1 |

## What was checked

- Where each executive row is fought (pret/pokecrystal `maps/*.asm`), and
  who Gleaming Crystal says it is (gleaming-crystal
  `cart/runtime/ui/SpeakerNames.lua`, Polished Crystal's naming):

  | Row | Where | Team (Crystal) | Name |
  | --- | --- | --- | --- |
  | `EXECUTIVEF_2` | Mahogany hideout B2F, with Lance | 3, Lv 23-25 | Ariana |
  | `EXECUTIVEM_4` | Mahogany hideout B3F, the password | 3, Lv 22-24 | Petrel |
  | `EXECUTIVEM_2` | Radio Tower 4F | Golbat Lv 36 | Proton |
  | `EXECUTIVEM_3` | Radio Tower 5F, the fake director | 6 Koffing | Petrel |
  | `EXECUTIVEF_1` | Radio Tower 5F | 3, Lv 32 | Ariana |
  | `EXECUTIVEM_1` | Radio Tower 5F, the boss | Houndour, Koffing, Houndoom | Archer |

- The engine (gen1recomp v0.4.7): a trainer class's `pic` in the trainers
  registry wins over the ROM's sheet, and `trueColor` skips the 4-shade
  remap (`src/ui/gen2/BattleState.lua` `trainerArt`), so a portrait can
  carry more colours than Crystal's two. `src/render/Assets.compose(path,
  fn)` makes an image from the player's own ROM the first time it is drawn
  (`gleaming_celebi`'s radio does it), so no ROM picture is in the mod.
- `gleaming_ui`'s speaker tab already shows "CLASS NAME" for a trainer's
  `trainertext`; the scenes with `loadtrainer` (the fake director, the boss,
  B2F, B3F) need `Speaker.as(name, ...)`.
- The heists' executive is EXECUTIVEM or EXECUTIVEF by period
  (`src/Squad.lua`), with a team drawn from `src/Teams.lua`'s lines
  (rattata, zubat, koffing, ekans, grimer, houndour, murkrow, drowzee,
  gastly, sneasel).

## The portraits

Crystal's two executive pictures, read from the player's ROM, with each
one's hair colour, and Archer's and Ariana's suits light as in HeartGold
and SoulSilver (Proton's and Petrel's stay dark):

The mock: `ejecutivos/retratos-mock.png` in the project's files.

| Name | Picture | Hair | Suit |
| --- | --- | --- | --- |
| Archer | the man | light blue | light grey |
| Proton | the man | green | dark |
| Petrel | the man | purple | dark |
| Ariana | the woman | red | light grey |

The hair is the picture's dark shade above the neck; the rest of the head's
dark shade becomes a skin shadow.

## 1. Names, portraits, the option (`gleaming_rockets`)

- A new row on the mod's page: **EXECUTIVES** NAMES / CRYSTAL, NAMES by
  default. CRYSTAL leaves everything as Crystal has it.
- `src/Executives.lua`: the table above (row -> name), the colours, the
  portrait maker (pure: shades in, colours out), and the battle's name.
- The trainer row's name is the executive's, so the battle reads "EXECUTIVE
  ARCHER wants to battle!" and the speaker tab shows it for `trainertext`;
  the four `loadtrainer` scenes arm the tab with `Speaker.as` when
  `gleaming_ui` is there.
- The portrait: per battle, the class's `pic` is the executive's composed
  picture (`trueColor`), put back when the battle ends.
- ROCKET TEAMS and Gleaming Difficulty's HARD sets are keyed by the row and
  do not change.
- Unit test of the table and the colouring; driver: the six story battles'
  intros (name and picture), pictures for review.

## 2. The heists, docs (`gleaming_rockets`)

- On the map they kept the grunt's sprite. The executive's palette on it
  was tried and dropped (2026-12-15): Crystal's Rocket sprite is black but
  for the face and hands, so an OBJ palette only tints the skin. See "Map
  sprites" below for what came instead.
- The heists: the team's ace from the executive's own line (Archer
  houndour, Ariana ekans, Proton zubat, Petrel koffing). The four in turn
  (Proton, Petrel, Ariana, Archer) with their names and portraits came
  with pull request 1, so a heist never read "EXECUTIVE EXECUTIVE".
- The agenda's and the debug tab's lines name the executive.
- README, CHANGELOG, the index listing (the repository's mods share one
  version, 1.0.0, not released yet).

## 3. Map sprites (`gleaming_rockets`)

Picked from a mock on 2026-12-15 (cap and hair coloured, suit black, over
the suit coloured). `src/Sprites.lua`:

- Four sprites of their own, `SPRITE_GLEAMING_<NAME>`: Crystal's
  `SPRITE_ROCKET` (Ariana `SPRITE_ROCKET_GIRL`) read from the ROM with
  `Assets.compose`, the black inside the head's outline (cap and hair)
  turned to the palette's third colour. Outline, eyes and suit stay black;
  the girl's grey trim goes black so only the hair is coloured.
- Four object palettes (ids 9 to 12; Gleaming Moveset's tutors take 8):
  `PAL_OW_RED`'s white, skin and black with the hair colour of the portrait,
  for every time of day.
- Who wears them: Proton (Radio Tower 4F, by his trainer row), Ariana (5F,
  by her row; the hideout's B2F, by `EVENT_TEAM_ROCKET_BASE_B2F_EXECUTIVE`),
  Petrel (the hideout's B3F, by `EVENT_TEAM_ROCKET_BASE_B3F_EXECUTIVE`),
  Archer (5F, the Rocket by the director's desk at 13,5) and the heists'
  executive. The fake director keeps his disguise. The palette byte goes
  to 0 so the sprite's own palette counts (Ariana's object has
  `PAL_NPC_RED`).
- CRYSTAL puts Crystal's sprite and palette byte back, from the next map.

## Left out

- **Proton in the Slowpoke Well.** Polished put him there; in Crystal the
  well's leader is a grunt and his text says so.
- **Own pictures.** Drawing them is a later step if the recoloured ones
  are not enough.
