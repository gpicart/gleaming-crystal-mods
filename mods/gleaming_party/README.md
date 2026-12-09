# Gleaming Party

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Gleaming Crystal's party menu for the original Pokemon Crystal. It needs [Gleaming UI](../gleaming_ui/README.md), whose pieces it draws with.

The plan is [docs/dev/ui-plan.md](../../docs/dev/ui-plan.md) (gleaming_party, 5 pull requests; this is the first). The summary and the screens that learn and forget moves come next.

## What it changes

- **PARTY MENU** GLEAMING (the default) or CRYSTAL, on the mod's own page under START > MODS. It changes at once.
- With GLEAMING the party list is one screen of its own:
  - a dark bar on top with a red PARTY chip and the question at its right ("Choose a Pokémon", "Use on which Pokémon?", "Move to where?");
  - your six Pokemon as rows: Crystal's icon, the name and gender, the status as a coloured badge (PSN, PAR, SLP, BRN, FRZ, FNT), the HP bar in Crystal's colours and the HP in numbers. The row under the cursor is lit, the one SWITCH holds is outlined, a fainted one is grey;
  - on the right, a card for the Pokemon under the cursor: its picture (with a gold star for a shiny), its types, its level, its held item and its four moves. An Egg's card shows the Egg and how close it is to hatching;
  - teaching a TM or HM, each row shows Able, Not able or Learned (it already knows the move) on a coloured label in place of the HP numbers.
- There is no CANCEL row: B leaves, as in the bag. With no Pokemon, A leaves too.
- The menu on a Pokemon (STATS, SWITCH, MOVE, ITEM, the field moves) and the messages are Crystal's boxes, cards with Gleaming UI's FRAME, over the card on the right.
- Every party list uses it: the field's, the bag's, a TM's, the battle's, the Day-Care's, the Move Tutor's.
- With CRYSTAL Crystal's own party list is back, CANCEL row included.

## Installing

From gen1recomp's mod manager, or download `gleaming_party-<version>.zip` and `gleaming_ui-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip them into gen1recomp's `mods/` folder. It needs your own Pokemon Crystal ROM, imported by gen1recomp.

## Compatibility

- Pokemon Crystal only, gen1recomp v0.4.7 or newer.
- It draws the engine's party list in place of Crystal's (`PartyMenu:drawPanel`, `count` and `isCancel`; permission `engine_internals`). Another mod that draws on that screen through the same function is not seen while PARTY MENU is GLEAMING. If anything goes wrong while drawing, Crystal's screen is drawn instead and the reason is logged.
- Gleaming Comforts' CAN EVOLVE shows as a small orange arrow after the name, where the row has room.

## For other mods

A mod that marks a row draws its mark itself, at the place this one leaves after the name:

```lua
local party = mod.find("gleaming_party")
if party and party.exports.addRowMark then
  party.exports.addRowMark(function(place)
    -- place = { slot, mon, menu, x, y, room }, in pixels of the 160x144 screen
  end)
end
```

`exports.on()` says whether PARTY MENU is GLEAMING now.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).
