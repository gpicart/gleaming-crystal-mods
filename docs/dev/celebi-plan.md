# Plan: Gleaming Celebi

Celebi's event for the original Pokemon Crystal, with the trip to the past
that HeartGold and SoulSilver added: the GS Ball, Kurt, the Ilex Forest
shrine, Celebi, and then a journey three years back to see Giovanni leave
Team Rocket and to fight him.

A new mod, `gleaming_celebi`, member of the Living Johto pack
(`gleaming_pack_world`, [packs-plan.md](packs-plan.md)).

Status: done, gleaming_celebi 1.0.0 (pull requests #283, #285, #286, #287,
#284 and the closing one).

## What Crystal already has, and why it is locked

Crystal carries a whole GS Ball event in its ROM. After the Hall of Fame,
the receptionist of Goldenrod's Pokemon Center gives the GS Ball; Kurt keeps
it a day; outside his house he hands it back and says the forest is
restless; placed in the Ilex Forest shrine, the ball wakes Celebi, level 30.

Outside Japan the event was never switched on: the receptionist only offers
the ball when a save flag (`sGSBallFlag`) says so, and only the Mobile System
GB (and, in 2018, the 3DS Virtual Console) set it. The recompilation reads
that flag through `special BattleTowerAction` (`BATTLETOWERACTION_GSBALL`,
engine `src/script/gen2/specials/battle_tower.lua`), which answers "available"
only for a save converted from one that already had it. On a new game the
event never starts.

There is no trip to the past in Gen 2. It comes from HeartGold and SoulSilver:
with an event Celebi leading the party, the shrine sends the player three
years back to Route 22, where Giovanni tells young Silver that Team Rocket is
over and walks away; then to a cave under Tohjo Falls, where Giovanni listens
on a radio to his executives taking Goldenrod's Radio Tower, and battles the
player. Win, and Giovanni does not go; lose, and the player is sent back to
before the trip and may try again. Lyra (or Ethan) comes along.

## What the player sees

1. **The GS Ball.** After the Hall of Fame, the receptionist in Goldenrod's
   Pokemon Center calls the player over and gives the GS Ball, with Crystal's
   own lines. From there Crystal's own event runs untouched: Kurt, Azalea,
   the shrine.
2. **Celebi comes down.** At the shrine, Celebi floats down from the top of
   the screen to the player, swaying, while its music plays (Crystal only
   flashes the screen), then the battle at level 30.
3. **The shrine again.** With Celebi caught and leading the party, the
   shrine reacts: Celebi glows, the screen turns white, and the player is in
   the past.
4. **Route 22, three years ago.** Giovanni and young Silver stand by the
   League gate. Giovanni says he will disband Team Rocket after his loss to
   a child, and to train alone; he walks off east, towards Viridian (west
   of the gate is a cliff in Crystal's map), stopping by the player for a
   moment. Silver, angry, runs into the player, says something cold and
   follows him. Celebi glows again.
5. **The cave under Tohjo Falls.** A small new cave room, reached only by
   Celebi. A man in black stands by a crackling radio: the executives
   calling Giovanni from the Radio Tower. He notices the player, says their
   look reminds him of a boy he lost to, and battles.
6. **The return.** Won: Giovanni decides not to answer the call, Celebi
   takes the player back to the shrine, and the event is over. Lost: back to
   the shrine as before the trip, with the party healed; the trip can be
   made again.

Kris, the rival of Gleaming Rivals, plays Lyra's part when that mod is
installed: they walk into the forest behind the player, come along and
speak a line in each place. Without it, the player goes alone.

## Decisions (recommended; the owner confirms on the plan)

1. **One mod, `gleaming_celebi`**, in the Living Johto pack. Crystal only
   (Gold and Silver have no GS Ball event in the ROM to unlock). It
   declares a conflict with `gmarcs_gen2_celebi_time_travel` from the
   official index, which tells the same story its own way; the two must not
   run together. Nothing of that mod is copied.
2. **The GS Ball comes from Crystal's own event** (the owner's pick): the
   mod answers `BATTLETOWERACTION_GSBALL` as "available" once the Hall of
   Fame has been entered, and does nothing else to the receptionist, Kurt
   or Azalea. Gleaming Crystal's way (Kurt holding the ball, a Pichu with
   it) came from Polished and is left out.
3. **Celebi's descent** as in Gleaming Crystal: Celebi's own picture, in its
   colours, from above the screen to the tile above the player, swaying, for
   320 frames (the length of Crystal's own wait), then the battle. In 3D,
   the same drawing over the map.
4. **The trip needs Celebi first in the party** and the shrine's event done
   (the ball placed, Celebi met). Any Celebi counts, caught or traded.
5. **Two new maps, both the mod's own** (`mod.content.maps:register`, as
   Gleaming House does): `CELEBI_ROUTE_22_PAST`, Crystal's Route 22 with its
   people removed and Giovanni and young Silver placed; `CELEBI_TOHJO_CAVE`,
   a small cave room built from Crystal's cave tiles, with a radio (Crystal
   has no radio sprite: the bedroom radio's four tiles, copied from the
   player's ROM pictures into a one-frame sprite when the game first draws
   it, the owner's pick from the picture of the cave). Pictures
   of both are sent to the owner before any map is coded. Neither has a
   door: Celebi brings the player and takes them back.
6. **Young Silver** uses Crystal's rival sprite. **Giovanni** has no
   overworld sprite in Crystal (he only appears in Gold/Silver/Crystal as a
   name, with no sprite and no picture of him in the ROM); pull request 3
   dresses the ROM's Rocket (the executives' sprite) in a black suit (the
   owner's pick, from a picture of the Rocket, a Cooltrainer and the
   Gentleman). His battle
   picture is Crystal's Rocket executive's, unless the ROM has a better one.
7. **Giovanni's team, from the 251**: Nidoking 42, Murkrow 43 (in place of
   Honchkrow, which is not in Gen 2), Nidoqueen 46, Kangaskhan 40, HGSS's
   levels. A HARD team with abilities is written as for every hand-made team
   (gleaming_difficulty and gleaming_abilities read it when present). Level
   scaling and EVs apply as to any boss when those mods are installed.
8. **Lines** are new and short, written for this mod in the spirit of the
   HGSS scenes, never copied from them.
9. **Kris as the companion** when gleaming_rivals is installed (its exports
   name the rival, the sprite and the speaker tab); alone otherwise.
10. **Losing** sends the player back to the shrine before the trip, party
    healed, no money lost, and the trip stays open. Winning closes the event
    for good; nothing else is given (HGSS gives nothing either).
11. **Hints**, each only when its mod is installed: a GUIDE entry in
    Gleaming Agenda ("Celebi" after the Hall of Fame, "The shrine again"
    once Celebi is caught); Kris calls once after the Hall of Fame (the
    receptionist has something for you) and once after Celebi is caught (the
    shrine); RECORDS gets a CELEBI mark (the trip won), and with this mod
    the Pokedex mark and COMPLETION count Celebi (Mew stays out).
12. **One ON/OFF row**, CELEBI EVENT, default ON. Off: the receptionist
    stays silent as in Crystal and the shrine never sends anyone back.
13. **Tests**: luajit units for the gate, the descent's path, the scene
    lists and the maps' shape; a driver with the owner's Crystal ROM in the
    cloud walks the whole event (Hall of Fame set by the debug menu).

## Pull requests

1. **The mod and the GS Ball.** Manifest, option row, the
   `BATTLETOWERACTION_GSBALL` answer after the Hall of Fame, the conflict
   with Gmarc's mod, pack membership, README and tests. Driver: receptionist
   gives the ball, Kurt and Azalea run, the shrine battle starts.
2. **Celebi comes down.** The descent over the map in 2D and 3D. A picture
   of three frames for the owner first.
3. **Route 22, three years ago.** The map (picture first), the shrine's
   second reaction with Celebi leading, the white flash, the Giovanni and
   Silver scene, Kris's part.
4. **The cave and Giovanni.** The cave room (picture first), the radio, the
   battle with NORMAL and HARD teams, win and loss, the return to the shrine.
5. **Hints and closing.** GUIDE entries, Kris's two calls, the RECORDS mark
   and Celebi counted, debug rows (jump to each step), CHANGELOG, README and
   the pack's docs.

Pull requests 2, 3 and 5 depend only on 1; 4 needs 3.

## Not in this plan

- Gleaming Crystal's Pichu with the ball, and its spiky-eared form.
- Gold and Silver.
- Any change to Crystal's own receptionist, Kurt or Azalea scenes.
- Lyra (Gleaming Rivals' Kris takes the part).
