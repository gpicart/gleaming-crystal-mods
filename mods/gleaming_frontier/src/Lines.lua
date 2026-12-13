-- Trial Isle's run: what the people say (Gleaming Crystal's lines, in
-- Crystal's capitals, at most 18 letters a line).  {N}, {KIND}, {D1}..{D3},
-- {ITEM}, {BP}, {MON}, {PLAYER} and the records' are filled in when shown.
return {
  -- The lobby's receptionist.
  hello = "Welcome to the\nTRIAL ISLE TOWER!\fTen floors, three\ndoors on each.\v"
    .. "Bosses wait on\nfloors 5 and 10.\fYour POKéMON keep\ntheir HP and PP\vfrom room to room.",
  ask = "Will you take the\nchallenge?",
  helloNo = "Come back when\nyou're ready.",
  noMon = "You need a POKéMON\nthat can battle.",
  askBag = "Use items from\nyour PACK?",
  bagYes = "Your PACK is yours\nto use, then.",
  bagNo = "No items, then.\nDouble points!",
  go = "Your team is\nhealed. Go on up!",
  over = "The challenge is\nover. You reached\vfloor {N}.",
  overBp = "You earned {BP} BP.",
  won = "You cleared all\nten floors!\fCongratulations!",
  -- The hallway.
  floor = "Floor {N} of 10.",
  doors3 = "Left: {D1}\nMiddle: {D2}\vRight: {D3}",
  doors1 = "One door: the\nBOSS!",
  door = "Behind this door:\n{KIND}. Go in?",
  shut = "This door won't\nopen.",
  quit = "Quit the\nchallenge?",
  quitKeep = "You keep the BP\nyou earned.",
  stay = "Good luck!",
  save = "Your run is saved\nwith the game.",
  -- The rooms.
  heal = "Let me heal your\nPOKéMON.",
  healed = "Your POKéMON are\nfully healed!",
  balls = "Three POKé BALLS!\nWhich one?",
  got = "{PLAYER} got\n{ITEM}!",
  full = "But there's no\nroom for it...",
  wild = "A wild POKéMON\nis here!",
  boss = "The boss of this\nfloor awaits!",
  lost = "Your team can't\nbattle any more...",
  bp = "{PLAYER} earned\n{BP} BP!",
  -- The ??? rooms.
  vendor = "Psst! Want to buy\nsomething for BP?",
  vendorBye = "Good luck up\nthere!",
  hard = "A tough trainer\nblocks the way!",
  strong = "A strong wild\nPOKéMON is here!",
  trainee = "I'm a trainee\nnurse! Let me\vheal one POKéMON.",
  traineeDone = "{MON} is\nfully healed!",
  traineeNo = "Oh... Maybe next\ntime, then.",
  empty = "The room is\nempty...",
  -- The tenth floor's prize.
  prize = "As your prize,\npick a POKéMON!",
  prizeGot = "{PLAYER} got\n{MON}!",
  prizeBox = "{MON} was sent\nto the PC.",
  prizeKeep = "No room! I'll\nkeep {MON}\vuntil you have.",
  prizeHere = "Here's the POKéMON\nI kept for you!",
  -- The lobby's records sign.
  records = "TRIAL ISLE TOWER\nRECORDS\fBest floor: {BEST}\nRuns: {RUNS}\v"
    .. "Wins: {WINS}\nNo PACK: {NOBAG}\vMost BP: {MOSTBP}",
  -- The bag's lock.
  locked = "Items can't be\nused here.",
}
