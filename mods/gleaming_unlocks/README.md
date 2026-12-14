# Gleaming Unlocks

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Gleaming Crystal's info key items for the original Pokemon Crystal, Gold and Silver. Along the story, the leaders and Prof. Elm hand out eight key items, and each one opens a piece of information the other Gleaming mods otherwise keep back. Who does not install this mod sees everything, as before.

The plan is [docs/dev/helpers-plan.md](../../docs/dev/helpers-plan.md), section 5 (gleaming_unlocks, 3 pull requests).

## What it changes

- Each giver hands the item over right after their TM (Prof. Elm right after the S.S.TICKET): one line, Crystal's "received" box with the key item jingle, and one line on what it does.

| Giver | Item | Without it |
| --- | --- | --- |
| Bugsy | TM RADAR | no TM Radar (below) |
| Whitney | STAT SCOPE | the summary shows the stats alone: no IVs (or DVs), no EVs (or stat experience), no EV total |
| Morty | EVO CHIP | the Pokedex's evolution conditions read ??? |
| Chuck | MOVE JOURNAL | the party menu has no RELEARN row |
| Jasmine | NAV ANTENNA | the DexNav's call button says "Need Antenna!" |
| Pryce | TYPE PRISM | Hidden Power's type reads ??? on the summary, and its effectiveness mark is not shown |
| Clair | MOVE CHIP | the Pokedex's level-up list stops at your party's highest level ("to Lv23") |
| Prof. Elm, after the Hall of Fame | NAV BOOSTER | the DexNav builds no chain |

- A save whose giver's scene is already past gets the item silently, when it loads and on every map entered.
- **INFO** STORY (the default) or ALL, on the mod's own page under START > MODS. ALL opens everything from the start; the items are still handed out.
- The items are key items: they cannot be tossed or sold. Only the TM RADAR does something from the bag.

## The TM Radar

- **USE** on the TM RADAR in the KEY pocket, or **NEED** in the TM/HM pocket's START menu (with Gleaming Menus), opens it: every TM you do not hold, in number order, with where to get it ("Route 36 - Gift", "Goldenrod City - ¥3,000"). Up and down move, **A** shows every place for that TM, **B** goes back.
- The places are read off the game's own data when it opens: item balls, gifts, leaders, the Game Corner's prizes and the marts with their price. A mod that adds TMs to maps or shops (Gleaming Moveset) shows up by itself.
- Kanto's places read "In Kanto" until you enter the Hall of Fame (or with INFO ALL), and come after the places you can already reach.
- A TM no script gives reads "Nowhere known" (TM09 Psych Up, in the three games). HMs are left out.
- It needs Gleaming UI for its screen; without it, the TM RADAR does nothing from the bag, as in Crystal.

## In the debug menu

With Gleaming Debug installed (a development tool, never in a Release), the Mods page has an Unlocks card: the option, then the rows. **All keys** puts the eight key items in the bag and **No keys** takes them out (a past giver does not hand them back until the game restarts). One row a key shows Have or -- and turns it. **Every TM** puts every TM in the bag (the radar's list empties), **No TMs** takes them all out, and **TM Radar** opens the radar.

## Installing

From gen1recomp's mod manager, or download `gleaming_unlocks-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip it into gen1recomp's `mods/` folder. It needs your own Pokemon Crystal, Gold or Silver ROM, imported by gen1recomp. It needs no other mod (the TM Radar's screen needs Gleaming UI): it only keeps back what Gleaming Party, Gleaming IVs, Gleaming EVs, Gleaming Dex, Gleaming DexNav and Gleaming Comforts show, when they are installed.

## Gold and Silver

The mod runs on Pokemon Gold and Silver as on Crystal: the same eight givers hand over the same items right after the same TMs (the events they set have the same names there), and a past giver's item comes on the next map. The TM Radar reads Gold's or Silver's own balls, gifts, prizes and marts. Their landmark numbers are one lower than Crystal's from Route 40 on (Crystal added the Battle Tower), so the radar reads Kanto's range off the game's own maps. Where this page says Crystal, read the game you play. Gleaming Debug is for Crystal only, so the Unlocks tab is Crystal's only.

On Gold and Silver, with this mod, Gleaming Party, IVs, EVs, Dex, DexNav and Comforts keep back what the keys open, as on Crystal; without it they show everything, as before.

## Compatibility

- Pokemon Crystal, Gold and Silver, gen1recomp v0.4.7 or newer.
- The gifts are found in the game's scripts by what they do (the event each giver sets after the TM), not by address. A giver whose script another mod rewrote is skipped and logged; the item still comes on the next map.
- Removing the mod leaves eight key items in the bag that do nothing.

## For other mods

    local u = mod.find("gleaming_unlocks")
    if u and u.exports and not u.exports.has("STAT_SCOPE") then
      -- keep it back
    end

`has(id[, save])` answers whether a screen shows what `id` opens (the item in the bag, or INFO ALL); an id it does not know is open. Also `owned(id[, save])`, `all()`, `ITEMS`, `BY_ID` and `openRadar([game])`.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).
