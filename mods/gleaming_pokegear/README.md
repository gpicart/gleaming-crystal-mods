# Gleaming Pokegear

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Gleaming Crystal's Pokegear for the original Pokemon Gold, Silver and Crystal, as an app. It needs [Gleaming UI](../gleaming_ui/README.md), whose pieces it draws with.

Part of the [Modern UI Pack](../gleaming_pack_look/README.md).

## What it changes

- **POKEGEAR** GLEAMING (the default) or CRYSTAL, on the mod's own page under START > MODS. It changes at once.
- **MAP** GLEAMING (the default) or CRYSTAL: the map card's own drawing or Crystal's tiles, under the same cursor and bar (with POKEGEAR GLEAMING).
- **FLY MAP** GLEAMING (the default) or CRYSTAL: Fly's map and the town map on the wall in the map card's look (below), or Crystal's own. It changes at once, and works whatever POKEGEAR says.
- **PHONE BOOK** NO LIMIT (the default): the phone holds every number in the game, not Crystal's ten. CRYSTAL gives the ten back; numbers already held past ten stay, only new ones are refused.
- **EXTRA STATIONS** ON (the default): two more stations on the radio, heard everywhere, from Gleaming Crystal. **Chill Channel** (FM 11.5) plays Crystal's calm town and route themes, **Battle Channel** (FM 14.5) its battle themes, each in a shuffled order with no repeat until the list is done; the box names the song and A plays the next one. The song stays on when you close the Pokegear and when you walk into another map; on Battle Channel the battles play the station's song too, on Chill Channel a battle plays its own theme and the song comes back after. OFF takes both off the dial. It works with either look.
- **PHONE OFFERS** KEEP (the default): a trainer's rematch and the gift a trainer keeps for you wait until you go for them; Crystal drops both at midnight. DAILY is Crystal's. The rest of the daily reset (call times, swarms, the sale) is untouched.
- With GLEAMING the Pokegear opens on its **home**, the clock card made new, on a white card:
  - a sky in the colours of the time of day (morning, day or night, Crystal's hours), with the sun or the moon over its hour and stars at night;
  - a bar of the day's 24 hours in the three periods' colours, with a pointer at the time;
  - the period's name, the time at twice its size in Crystal's 12-hour clock (`10:40 PM`), how long until the next period and until the new day (midnight);
  - the weekday at the right of the title bar;
  - a **dock** with a button for each app you own (map, phone, radio), each in its own place. Left and right move the yellow cursor, A opens the app; B, START or SELECT close the Pokegear.
- A dark **title bar** takes the place of Crystal's icon strip and its arrow: on an app it shows the app's button and name, and leaves the card's own right half (the map's place name, the phone's signal, the radio's hint) as it is.
- **B on an app goes back home**, with the cursor on that app; on the phone, a call and the Call/Delete menu keep their own B. Left and right on an app still turn to the next card, as in Crystal.
- The **phone** is a card of four rows, as Crystal's four: each number's overworld sprite (a mod's own numbers name theirs: `sprite`, and optionally `spritePalette` and `spriteColors`; `trainerClass` gives their SELECT card a battle pic), its name, and under it the trainer's class and place in a small font. The empty slots Crystal lists are gone; up and down walk the numbers you hold. A mark at the right says what waits: crossed swords for a trainer ready for a rematch, a present for a gift (Beverly's Nugget...), a blue notice for news (Ralph's Qwilfish, Anthony's Dunsparce, Arnie's Yanma, Todd's sale). The title bar says SELECT Info and shows the signal (its last bar empty where there is none).
- **SELECT on a number opens its card**: the trainer's battle portrait (the sprite at twice its size for those who are not trainers), the name, class and place, the day and time the trainer calls (`Calls: Mon day`), and what waits in words (`Wants a rematch!`, `Has a gift: Nugget`); for Mom, Prof. Elm, Bill, the Bike Shop and Buena, what calling them does. Up and down go to the next number, B or SELECT back to the list.
- The box under the list (Whom do you want to call?, a call's lines) and the Call / Delete / Cancel menu are cards too; Delete takes out the number picked.
- The **map** has a free cursor: the four directions move it a square at a time over the region (held, it repeats), from the square you are in, and it stops at the map's edges. Every square of a road, a town or a place names it in the bar under the map, in mixed case (`Route 35` on each of its squares); over sea, mountains or plain land the bar is empty. Where several places share a square (Goldenrod and the Radio Tower, Ecruteak and its two towers, Violet, Olivine, Azalea, Ice Path, Route 10) the bar says which one (`1/2`) and START picks the next. With MAP GLEAMING the map is drawn anew from Crystal's own geography: bright green land with a light rim, tan mountains, a lilac sea with fine lines, coasts rounded off, thick white roads with a dark edge, every town a little house with a red roof, every city one with a blue roof, Goldenrod and Saffron a tower, every place an icon of its kind (a cave's arch, a tree for the National Park, a blue node for the Lake of Rage, a big snowy peak for Mt. Silver, a green node for the rest), the sea routes as blue roads, and decoration of its own: little hills over the mountains, trees here and there and round the forests, whirlpools round the Whirl Islands. The map sits one row higher in a thin frame, the region's name at the right of the title bar. A fresh press against the left or right edge turns to the next card, as Crystal's arrows did. Kanto's places stay hidden until the Hall of Fame, as in Crystal.
- The **radio** is a dial: the scale from 0.5 to 20.5 with a coloured dot for each station you can hear where you stand, the tuned one larger under a red needle. Up and down jump from station to station, with no dead air between them; past the last one the needle stays, and down from the lowest turns the radio off (the map's music comes back when you close the Pokegear). Under the dial, the station's name in mixed case (`Oak's Pokémon Talk`), an icon of its own, who is on (`Mary & Prof. Oak`, `DJ Ben & DJ Fern`, `Reed`...), the frequency (`FM 8.5`) and its place (`3 of 4 here`). The show's two lines stay in the box under it. The places' own stations are dots too: the Unown's at the Ruins of Alph, the signal near the Lake of Rage, the Poké Flute in Kanto with the EXPN card. While Team Rocket holds the Radio Tower, the tuned station says so.
- With FLY MAP GLEAMING, **Fly's map** and the **town map on the wall** (the ones on the walls, and the Town Map poster in your room) are drawn like the map card: the map card's own drawing (Crystal's tiles with MAP CRYSTAL), one row up in the thin frame. A dark bar over it takes the place of Crystal's "Where?" bubble: a wing button and "Fly" with the cursor's place among the ones you can fly to (`3/10`), or a map button and "Town Map"; the region at the right. Under the map the bar names the place in mixed case, with the keys at the right (`A Fly  B Back`, or `B Back` on the wall). A white ring marks each place Fly can reach (the one under the cursor in yellow): on Fly the places you have visited of that map, on the wall map the visited ones of its region too. On Fly the cursor is still the flying Pokemon's icon, and the player's icon stays where the player is (not on the other region's map); on the wall map the cursor is Crystal's arrow. The keys are Crystal's: up and down walk the places in Crystal's order, A flies, B leaves.
- With CRYSTAL the Pokegear is Crystal's own.

## In the debug menu

With Gleaming Debug installed (a development tool, never in a Release), the Mods page has a Pokegear card: the mod's options, then **Pokegear** (opens it over the menu, as START does), **All cards** (the map, phone and radio cards, and the EXPN card for Kanto's Poke Flute station), **Every number** (every number of the game in the phone, to see PHONE BOOK NO LIMIT), **Offers waiting** (every rematch and gift waiting, to see the phone's marks and PHONE OFFERS), **Station** (the song on Chill or Battle Channel; A plays the next), **Fly map** (Fly's map with the party's first Pokemon and the places you have visited, to look at: A names the place and comes back, without flying) and **Town map** (the map on the wall).

## Gold and Silver

The mod runs on Pokemon Gold and Silver as on Crystal: the clock home, the dock, the phone, the map, Fly's map, the wall's town map and the radio, with Chill Channel and Battle Channel. Gold and Silver have no Buena's Password, so the radio lists the stations those games have; Battle Channel leaves out Suicune's battle theme, which is Crystal's own. A trainer ready for a rematch shows its mark in the phone list (Gold and Silver keep it in an event flag, which the mod reads too); the gift and news marks are Crystal's flags, so they do not show there. PHONE OFFERS changes nothing there: Gold and Silver never drop a rematch at midnight. POKEGEAR's, MAP's, FLY MAP's and PHONE BOOK's CRYSTAL choice reads ORIGINAL there. Where this page says Crystal, read the game you play.

## Installing

From gen1recomp's mod manager, or download `gleaming_pokegear-<version>.zip` and `gleaming_ui-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip them into gen1recomp's `mods/` folder. It needs your own Pokemon Gold, Silver or Crystal ROM, imported by gen1recomp.

## Compatibility

- Pokemon Gold, Silver and Crystal, gen1recomp v0.4.7 or newer.
- It changes the engine's Pokegear screen (`src/ui/gen2/Pokegear.lua`: `update`, `drawClock`, `drawStrip`, `drawModeArrow`, for the phone `phoneSelection`, `updatePhone`, `updatePhoneSubmenu`, `drawPhone`, for the map `mapCursorIndex`, `moveMapCursor`, `drawMap`, for the radio `drawRadio`, `stations`, `tuneRadio`, for Fly's map and the wall's `drawMap`; the engine's `Phone.state`, `Apricorns.dailyReset`, `Music.update`, `Music.duckForFanfare` and the `music.select` hook; permission `engine_internals`). If anything goes wrong while drawing, Crystal's Pokegear takes over for the rest of the session and the mod logs why.
- Another mod that redraws the Pokegear's clock card, strip, phone, map or radio card, or Fly's map, would clash with this one, and so would one that adds radio stations at 11.5 or 14.5 (EXTRA STATIONS OFF leaves those knobs to it).
- Other mods can add an app to the dock: `exports.addApp({ id, name, colour, rows, update = function(gear, input) end, draw = function(gear, ctx) end })` (call it at `game.ready`; `rows` is the 16 x 16 icon, '#' white). The dock then spreads its buttons to fit; the app gets the title bar with its button and name, `update` while it is open (B goes home, unless the app gives `ownsBack = function(gear)` answering true while it takes its own B), and `draw` under the bar. `exports.appsOn()` says whether the dock is drawn now (POKEGEAR GLEAMING, nothing failed). Gleaming Agenda is such an app.
- With MAP GLEAMING the map's drawing is lent to other mods: `exports.mapArt(region, game.data)` answers the region's picture (144 x 112, drawn at (8, 24) over Crystal's tilemap), or nil with MAP CRYSTAL. Gleaming Dex's Area page uses it.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).

## Plan

For developers, how it was designed: [docs/dev/ui-plan.md](../../docs/dev/ui-plan.md), [docs/dev/screens-rest-plan.md](../../docs/dev/screens-rest-plan.md).
