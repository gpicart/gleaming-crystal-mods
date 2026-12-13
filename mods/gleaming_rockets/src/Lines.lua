-- What the squads say (Gleaming Crystal's own lines), in the game's text
-- format: \n the second line, \v a scroll, \f a new box; at most 18
-- characters a line (the test checks it).
local Lines = {}

-- Each place's: three grunts' greetings (one per post) and the
-- executive's.
Lines.PLACES = {
  slowpoke_well = {
    greetings = { "Slowpoke tails\nsell for a lot.\vGet lost!", "This well is\nRocket turf now!",
      "No Kurt to save\nthem this time!" },
    exec = "Back for the\nSlowpoke again?\vNot this time!",
  },
  underground = {
    greetings = { "This tunnel's a\ntoll road now.\vPay up, kid!", "Nobody shops down\nhere without our\vsay-so!",
      "Lost, kid? The\nwarehouse is ours!" },
    exec = "Our old warehouse\nis open again.\vKeep out, kid!",
  },
  hideout = {
    greetings = { "The lab's back in\nbusiness. Scram!", "Those statues\nsee everything!",
      "Mahogany's ours\nagain, kid!" },
    exec = "Our research is\nnot done yet.\vYou're in the way!",
  },
  union_cave = {
    greetings = { "Lapras fetch a\nfine price. Move!", "Nobody crosses\nthis cave today!",
      "The water down\nhere is ours!" },
    exec = "Poaching pays\nbetter than radio.\vNow get lost!",
  },
  radio_tower = {
    greetings = { "This is Team\nRocket radio now!", "Nobody goes up.\nBoss's orders!",
      "Stay tuned, kid.\nWe're on the air!" },
    exec = "So you're the kid\nwho ruined our\vRadio Tower plan.\nNot this time!",
  },
  power_plant = {
    greetings = { "No power for you\ntoday, kid!", "Touch those wires\nand you'll fry!",
      "We run the grid\nnow. Beat it!" },
    exec = "Without power,\nKanto is ours!\vYou can't stop it!",
  },
  game_corner = {
    greetings = { "The house always\nwins. We're the\vhouse now!", "The coins are\nours. Scram!",
      "Feeling lucky,\nkid? You're not!" },
    exec = "The Game Corner\nwas ours first.\vWe want it back!",
  },
  mt_moon = {
    greetings = { "The Moon Stones\nare ours, kid!", "Clefairy are\nworth a fortune!",
      "This mountain is\nclosed. Turn back!" },
    exec = "Mt. Moon's riches\nbelong to Team\vRocket!",
  },
}

Lines.GRUNT_WIN = "Urgh! I'm out of\nhere!"
Lines.GRUNT_LOSS = "Ha! Now scram!"
Lines.EXEC_WIN = "We'll be back.\nTeam Rocket never\vgives up!"
Lines.EXEC_LOSS = "Know your place,\nkid."
-- Before the three grunts are beaten, the executive only talks.
Lines.EXEC_WAIT = "Deal with my\ngrunts first."
Lines.EXEC_PRIZE = "Fine, take it and\nleave us alone!"
-- In the Game Corner, after the prize: the coins back as well.
Lines.EXEC_COINS = "And the coins we\ntook. All 3000!"
-- The parting line back on the map, before the Rocket warps out: one per
-- grunt post, the executive's after the prize.
Lines.GRUNT_LEAVES = {
  "Mark my words,\nwe'll be back!",
  "Retreat! Team\nRocket never\vforgets a face!",
  "This isn't over,\nkid! Later!",
}
Lines.EXEC_LEAVES = "Team Rocket,\nmove out!"

return Lines
