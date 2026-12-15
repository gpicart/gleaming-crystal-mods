# gleaming_items: plan

Gleaming Crystal's battle items for the ORIGINAL Pokemon Crystal on
gen1recomp, as their own mod, and the marts that sell them on HARD and
ULTRA, as Gleaming Crystal does to make those difficulties bearable.

Status: pull requests 1 (the items and their numbers), 2 (locks and reactive items) and 3 (icons) coded.

## What changes for the player, said plainly

- **Twelve new held items** that Crystal does not have: Muscle Band, Wise
  Glasses, Expert Belt, Life Orb, Choice Band, Choice Specs, Choice Scarf,
  Eviolite, Assault Vest, Focus Sash, Rocky Helmet and Shell Bell. They act
  in battle as in the modern games (numbers below), have their own icon and
  description, and work on Gold, Silver and Crystal.
- **On HARD and ULTRA the marts sell battle items by badges**: the type
  boosters and Berries from the first badge, Leftovers, Focus Band and
  BrightPowder from the third, the new items as below. On NORMAL every
  mart is Crystal's.
- **On any difficulty** the new items are also sold for BP at the Battle
  Tower shop (`gleaming_frontier`), so NORMAL players can get them too.

## What was checked

- Gleaming Crystal (`cart/runtime/battle/challenge/Marts.lua`): HARD and
  ULTRA only, rows added by the badges of both regions, at Polished
  Crystal's prices:
  - 1 badge, the 17 general marts from Violet to Fuchsia (not Cherrygrove,
    not Mahogany's Rocket shop): the 17 type boosters, Oran, Sitrus, Lum and
    Chesto Berries;
  - 3 badges, the same minus Violet and Azalea: Focus Band, BrightPowder,
    Muscle Band, Wise Glasses, Shell Bell, Eviolite, Leftovers;
  - 6 badges, three big stores only: the Choice items, Life Orb, Focus
    Sash, Rocky Helmet, Expert Belt, Assault Vest.
  A row the mart already sells is not repeated.
- Gleaming Crystal's battle rules for those items, read from Polished
  Crystal 3.2.3: `cart/runtime/battle/HeldItems.lua` (damage, speed, the
  Choice and Assault Vest locks, Eviolite) and `HeldItems2.lua` (Focus
  Sash, Rocky Helmet, Life Orb's recoil, Shell Bell). They are the
  reference for every number here.
- The mods today: nothing sells battle items (the Battle Tower BP shop
  sells training and evolution items). `gleaming_difficulty/src/Items.lua`
  gives HARD trainers Crystal's own items only (the Dragon booster is the
  Dragon Scale: Crystal's Dragon Fang does nothing).
- Crystal's prices (`data/items/attributes.asm`) make no sense for a shop:
  Leftovers ¥200, most boosters ¥100, Charcoal ¥9,800, Dragon Scale ¥2,100,
  every Berry ¥10. A mart pays half of Crystal's price when the player
  sells, so a shop price under Crystal's would be money for nothing
  (Charcoal at ¥1,000 sells back for ¥4,900).
- Crystal's Berries are also used from the bag: a Gold Berry heals 30 HP
  and a Super Potion 50 HP for ¥700. At Gleaming's ¥10 they would replace
  potions (the owner agreed they are too strong at that price).
- gen1recomp v0.4.7 (`.upstream`):
  - `Battle:heldEffect(mon, trigger)` and the `held_item.trigger` hook
    (priority, damage, endure, flinch, accuracy, confuse, residual);
  - the `battle.damage` hook and `Battle:hitOnce`'s `finalMultiplier`,
    where `gleaming_abilities` (`src/NumberRules.lua`) already puts its
    multipliers; `Battle:effectiveSpeed`; `Battle:dealDamage`;
  - `Battle:moveDisabled(mon, moveId)`, read by the battle menu
    (`src/ui/gen2/BattleState.lua`) and by `hasUsableMoves`: the place for
    the Choice and Assault Vest locks;
  - the mart: `MartMenu:buildEntries()` builds the buy list each time a
    mart opens, and each row carries its own price.
- New items in the mods are records copied from a Crystal item, with a
  free index (`gleaming_evs` ZINC, `gleaming_frontier` POWER_*,
  `gleaming_abilities` ABILITY_CAP, `gleaming_unlocks` TM_RADAR); icons in
  `gleaming_menus/src/ItemArt.lua`.
- Contact moves: `gleaming_abilities` already knows them (`ContactRules`).

## Decisions taken in the brainstorm

- A new mod, `gleaming_items`, for the twelve items: each mod keeps its own
  items, and these must work without the new moves of `gleaming_moveset`.
- The marts' tiers live in `gleaming_difficulty` (it owns HARD and ULTRA);
  without `gleaming_items` they sell Crystal's items only.
- Berries at potion prices and the badges at which HARD trainers get them,
  not Gleaming's ¥10 from the first badge.
- This plan gives the new items to the player only. Handing them to HARD
  and ULTRA trainers changes the difficulty a lot and needs the boss
  driver: a later plan, if the owner wants it.
- The marts are not written in the game's mart lists: rows are added when
  a mart opens (`MartMenu:buildEntries`), so they follow the badges and the
  difficulty, and nothing collides with `gleaming_moveset`'s TM rows
  (`src/Places.lua`).

## The items

Numbers are Gleaming Crystal's (Polished Crystal 3.2.3, the modern games').
Physical or special is the move's category as the battle reads it
(`gleaming_split`'s when installed, Crystal's by type otherwise).

| Item | In battle | Price |
| --- | --- | --- |
| Muscle Band | physical moves ×1.1 | ¥4,000 |
| Wise Glasses | special moves ×1.1 | ¥4,000 |
| Expert Belt | super effective moves ×1.2 | ¥4,000 |
| Life Orb | damaging moves ×1.3; the holder loses 1/10 of its max HP after a hit that dealt damage | ¥4,000 |
| Choice Band | Attack ×1.5; locked into the first move it uses until it leaves the field | ¥4,000 |
| Choice Specs | Special Attack ×1.5; the same lock | ¥4,000 |
| Choice Scarf | Speed ×1.5; the same lock | ¥4,000 |
| Eviolite | Defense and Special Defense ×1.5 if the holder can still evolve | ¥2,000 |
| Assault Vest | Special Defense ×1.5; status moves can't be chosen | ¥4,000 |
| Focus Sash | at full HP, a hit that would knock it out leaves 1 HP; used up, back after the battle | ¥4,000 |
| Rocky Helmet | a contact move's attacker loses 1/6 of its max HP | ¥4,000 |
| Shell Bell | the holder heals 1/8 of the damage it deals | ¥4,000 |

Polished Crystal sells the Assault Vest at ¥1,000, which looks like a
slip next to the rest; it is ¥4,000 here.

## The marts on HARD and ULTRA

Crystal's mart numbers (0-based, `data/items/marts.asm`). "General" is
Violet 2, Azalea 3, Cianwood 4, Goldenrod 2F 5, Olivine 13, Ecruteak 14,
Mahogany 16 (after the Rockets), Blackthorn 17, Viridian 18, Pewter 19,
Cerulean 20, Lavender 21, Vermilion 22, Celadon 2F 23, Fuchsia 29,
Saffron 30, Indigo Plateau 32. Badges count Johto's and Kanto's.

| Badges | Marts | Rows |
| --- | --- | --- |
| 1 | general | the 17 type boosters (Dragon: Dragon Scale), Berry, Mint Berry |
| 3 | general minus Violet and Azalea | Leftovers, Focus Band, BrightPowder; Muscle Band, Wise Glasses, Shell Bell, Eviolite (with `gleaming_items`) |
| 4 | general | Gold Berry |
| 6 | general | MiracleBerry |
| 6 | Goldenrod 3F 7, Celadon 5F 28, Indigo Plateau 32 | Choice Band, Choice Specs, Choice Scarf, Life Orb, Focus Sash, Rocky Helmet, Expert Belt, Assault Vest (with `gleaming_items`) |

Prices: boosters ¥1,000 (Charcoal ¥9,800 and Dragon Scale ¥2,100, never
under Crystal's); Leftovers, Focus Band, BrightPowder ¥4,000; Berry ¥200,
Mint Berry ¥250, Gold Berry ¥600, MiracleBerry ¥800; the new items as in
the table above. Goldenrod 3F and Celadon 5F are Crystal's X item floors;
Gleaming's third store, Goldenrod Harbor, does not exist in Crystal.

## Rules for every pull request

- Every item is a record copied from a Crystal held item (pocket ITEM,
  no field use), with a free index, its own id, name and description;
  `gleaming_items` exports `ITEMS` (id -> price, effect) for the other mods.
- An item that is used up in battle comes back after it (Focus Sash), as
  in Gleaming; Crystal's Berries stay as Crystal has them.
- The AI (`gleaming_ai`) counts the damage items when it reckons a hit,
  and never picks a move the Choice lock or the Assault Vest forbids;
  Crystal's own AI is kept off forbidden moves as well.
- Every player-facing pull request updates `CHANGELOG.md` and the mod's
  `README.md`; nothing in the repository is in Spanish.
- `scripts/preflight.sh` before opening each pull request and before its
  merge card.

## 1. The items and their numbers

- `gleaming_items`: the twelve records (names in Crystal's capitals, as
  the other mods' items; the Gleaming look shows them in mixed case),
  descriptions in Crystal's two lines, prices.
- Damage and speed: Muscle Band, Wise Glasses, Expert Belt, Life Orb
  (damage and recoil), the Choice items' boosts, Eviolite, Assault Vest's
  Special Defense, through the `battle.damage` hook and
  `Battle:effectiveSpeed`.
- Unit tests for every multiplier against Gleaming's numbers.
- Debug (with `gleaming_debug`): an Items tab, "All battle items" (one of
  each in the bag).

## 2. The locks and the items that react

- The Choice lock (the first move used, kept in the battle's volatile
  state, cleared on switch and at the end of the battle) and the Assault
  Vest through `Battle:moveDisabled`; the battle menu greys the forbidden
  moves with Crystal's "can't be used" line; Struggle when nothing is left.
- Focus Sash (through `Battle:dealDamage`), Rocky Helmet (contact, after
  the hit), Shell Bell (after the hit), with their battle lines
  ("<MON> hung on using its Focus Sash!", "<MON> was hurt by the Rocky
  Helmet!", "<MON> restored a little HP using its Shell Bell!").
- `gleaming_ai`: the items in its damage reckoning, the locks in its move
  choice.
- A driver: one battle per item on the real game, Crystal, Gold and Silver.

## 3. The icons and the bag

- Twelve icons for the mod in `gleaming_menus`' item art (no Polished
  art), traced pixel by pixel from the modern games' icons like the rest of
  the bag; a picture to the owner before they are coded.
- Without `gleaming_menus`, Crystal's plain item icon.

## 4. The marts, the Battle Tower shop, closing

- `gleaming_difficulty`: the tiers above through `MartMenu:buildEntries`,
  HARD and ULTRA only, rows already on the shelf not repeated; the new
  items only with `gleaming_items`.
- `gleaming_frontier`: the twelve new items on the TRAINING shelf for 24 BP
  each (`Shop.addRow`, needs `gleaming_items`), any difficulty.
- A driver: a mart at 0, 1, 3 and 6 badges on NORMAL and HARD; a buy and a
  sell (no money made by selling back).
- Closing: `gleaming_items` 1.0.0 in the packs it belongs to (Modern and
  Challenge), READMEs, CHANGELOG, this plan's status.

## Not in this plan

- HARD and ULTRA trainers holding the new items.
- Any other modern item (herbs, Air Balloon, weather rocks...).
