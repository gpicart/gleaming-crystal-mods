-- Cap and Laser together, no battle (docs/dev/cap-laser-plan.md, pull
-- request 4): Gleaming Crystal's rivals/Scenes.lua on Crystal's maps.
-- Azalea and Ecruteak's west gate are at Gleaming's cells (Crystal's maps
-- have floor there); Saffron's ways in are Crystal's gates and the Magnet
-- Train station's corridor.  The invitation is in Gleaming House's room
-- (pull request 7a); Lavender's, after the summit, one row up from
-- Gleaming's (Crystal's row 16 is the ledge) (pull request 7b).
--
-- A scene's record:
--   key, map           its key (its lines are LINES[key]) and map
--   actors             { who, at = {x, y}, facing, leave = {{x, y}...} }:
--                      where each waits, and the cells he walks off to
--                      (the first one reachable) after his own last line
--   triggers           the cells that start it (talking to either starts
--                      it too)
--   anywhere           the player's first step anywhere on the map starts
--                      it too (a Fly, a door); when neither is on screen
--                      they walk in to the player and leave the same way
--   when, lapse        Encounters.holds conditions; { won = "cap" }: his
--                      last story battle won; { all = { ... } }; { finale =
--                      "beaten" }: the finale's stage (src/Finale.lua),
--                      "won" once the summit is won
--   notice             the line at which they see the player: a "!" over
--                      that line's speaker, and both turn to the player
--   music              their encounter song while it plays
-- Seen once; gone once it lapses.
--
-- The lines are Gleaming's in Crystal's way of writing names (CAP, BUG
-- GYM, MT.SILVER, RED).  { who, text }; \n the second line, \v scrolls
-- on, \f a new box; 18 glyphs a line, {PLAYER} counted as 7.
local CapLaserScenes = {}

CapLaserScenes.LINES = {
  -- Azalea, after Falkner's badge and before Whitney's: the first time the
  -- player sees the two together, arguing over how to beat the Bug Gym.
  azalea = {
    { "cap", "Three steps for\nthe BUG GYM. One:\vparalyze SCYTHER." },
    { "laser", "Or burn it. One\nstep." },
    { "cap", "And if it dodges?\nSee? You need\vstep two!" },
    { "laser", "It didn't dodge.\nI've got the\vBADGE." },
    { "cap", "Oh! {PLAYER}!\fTell him! You\nthink first,\vright?" },
    { "laser", "The kid needs to\nhurry up.\fI'm off to ILEX\nFOREST. Don't\vfall behind." },
    { "cap", "The forest? Wait,\nI know a shortcut!\vSee ya, {PLAYER}!" },
  },
  -- Ecruteak's west gate, after Morty's badge and before Chuck's: the
  -- player walks in on one of their battles, forty turns in, and it stops.
  ecruteak = {
    { "cap", "Hey! We weren't\ndone!" },
    { "laser", "It's been forty\nturns, CAP." },
    { "cap", "You always quit!\nRight when I've\vgot you!" },
    { "laser", "And somebody just\nwalked in. Like\valways." },
    { "cap", "Oh! {PLAYER}!\fYou saw it! I had\nhim, right?" },
    { "laser", "Leave the kid out\nof it.\fWe never finish\none. Not since\vwe were six.\fI'm off to\n" ..
      "OLIVINE. Don't\vfall behind." },
    { "cap", "OLIVINE? Then I'm\ngoing somewhere\velse! Not because\vof you!\fSee ya, {PLAYER}!" },
  },
  -- Saffron, once both last story battles are won: both back in Kanto, on
  -- their way to Mt. Silver.  The player beat each one with the other's
  -- way of battling.
  saffron = {
    { "laser", "Both beaten by the\nsame kid. Again." },
    { "cap", "The kid outlasted\nme! Me!" },
    { "laser", "And finished me\nin a hurry." },
    { "cap", "…Huh. Our own\nmoves. Used on\vus." },
    { "cap", "Oh! {PLAYER}!\fWe're both off to\nMT.SILVER. To\vbeat RED!" },
    { "laser", "I'll be quick.\nWatch me." },
    { "cap", "I've studied him\nfor weeks! See\vya, {PLAYER}!" },
  },
  -- The house, the day after the player and both last story battles: they
  -- have beaten RED too, and want a witness who has beaten both.
  invitation = {
    { "cap", "{PLAYER}! Nice\nplace!" },
    { "laser", "Don't touch\nanything, CAP." },
    { "cap", "Guess what? We\nbeat RED! Both of\vus!" },
    { "laser", "The day after\nyou. I went first." },
    { "cap", "By an hour! My\nplan fell apart.\vI just attacked." },
    { "laser", "I couldn't rush\nhim. I had to\vwait. Fifty turns." },
    { "cap", "But we still\nhaven't finished\vours." },
    { "laser", "The one from\nLAVENDER. When we\vwere six." },
    { "laser", "It needs someone\nwatching. So\vnobody walks off." },
    { "cap", "Someone who's\nbeaten us both!" },
    { "laser", "The CHAMPION." },
    { "cap", "Come to the top of\nMT.SILVER.\fFirst you fight\nus. One, then the\vother!" },
    { "laser", "Then you watch.\nDon't be late." },
  },
  -- Lavender Town by the tower, once, after the summit: the first battle
  -- of their childhood, told plainly for the only time.
  lavender = {
    { "laser", "You came.\fSee that tower?\nThat's where it\vstarted." },
    { "cap", "Our first battle.\nWe were six." },
    { "laser", "My first POKéMON\nfell ill halfway\vthrough." },
    { "cap", "We stopped. A\nweek later I left\vfor JOHTO." },
    { "laser", "And never said a\nword about it." },
    { "cap", "Neither did you." },
    { "laser", "…No." },
    { "cap", "That's why I kept\nturning up, you\vknow. Wherever you\vwent." },
    { "laser", "I know. That's\nwhy I let you." },
    { "laser", "It's not alone up\nthere. It has the\vghosts. And us." },
    { "cap", "You want to know\nwho won up\vthere?\fMe!" },
    { "laser", "Me.\fWe start again\ntomorrow.\fDon't fall\nbehind, {PLAYER}." },
  },
}

CapLaserScenes.PLACES = {
  {
    -- On the road west of the well's path, off every door and person; the
    -- trigger is the one cell (31,11) between Route 33's road and the
    -- town.  Both go west, to Ilex Forest, Laser first.
    key = "azalea", map = "AZALEA_TOWN",
    actors = {
      { who = "cap", at = { 25, 9 }, facing = "right", leave = { { 14, 11 }, { 14, 10 } } },
      { who = "laser", at = { 26, 9 }, facing = "left", leave = { { 13, 10 }, { 13, 11 } } },
    },
    triggers = { { 31, 11 } },
    when = { event = "EVENT_BEAT_FALKNER" }, lapse = { event = "EVENT_BEAT_WHITNEY" },
    notice = 5,
    music = true,
  },
  {
    -- Inside the gatehouse: its corridor (rows 4 and 5) is the only way
    -- between Ecruteak and Route 38, so the first step in from either door
    -- starts it.  They wait on row 5; row 4 stays open.  Laser goes west,
    -- to Olivine; Cap back east.
    key = "ecruteak", map = "ROUTE_38_ECRUTEAK_GATE",
    actors = {
      { who = "cap", at = { 4, 5 }, facing = "right", leave = { { 9, 5 }, { 9, 4 } } },
      { who = "laser", at = { 5, 5 }, facing = "left", leave = { { 0, 4 }, { 0, 5 } } },
    },
    triggers = { { 8, 4 }, { 8, 5 }, { 1, 4 }, { 1, 5 } },
    when = { event = "EVENT_BEAT_MORTY" }, lapse = { event = "EVENT_BEAT_CHUCK" },
    notice = 5,
    music = true,
  },
  {
    -- In the square south of Silph Co.  The triggers are in front of
    -- Crystal's four gates and on the Magnet Train station's corridor;
    -- and the first step anywhere in the city starts it too.  The square
    -- is off screen from all of them, so they walk in to the player.
    key = "saffron", map = "SAFFRON_CITY",
    actors = {
      { who = "cap", at = { 28, 24 }, facing = "right", leave = { { 2, 24 }, { 2, 23 } } },
      { who = "laser", at = { 29, 24 }, facing = "left", leave = { { 17, 32 }, { 16, 32 } } },
    },
    triggers = { { 16, 32 }, { 17, 32 }, { 38, 22 }, { 38, 23 }, { 1, 24 }, { 1, 25 },
      { 18, 4 }, { 8, 5 }, { 9, 5 } },
    anywhere = true,
    when = { all = { { won = "cap" }, { won = "laser" } } }, lapse = { finale = "climbed" },
    notice = 5,
    music = true,
  },
  {
    -- Gleaming House's room (with that mod), the day the two have beaten
    -- RED: above the table, where the day's visitor would wait (nobody
    -- else comes that day).  The first step off the door's cells starts
    -- it; they leave by the rug.
    key = "invitation", map = "GLEAMING_HOUSE_1F",
    actors = {
      { who = "cap", at = { 4, 3 }, facing = "down", leave = { { 4, 6 }, { 3, 6 }, { 2, 6 } } },
      { who = "laser", at = { 5, 3 }, facing = "down", leave = { { 5, 6 }, { 6, 6 }, { 7, 6 } } },
    },
    triggers = { { 4, 6 }, { 5, 6 }, { 3, 7 }, { 6, 7 } },
    when = { finale = "beaten" },
    notice = 1,
  },
  {
    -- Lavender, after the summit's first win, until seen: by the street
    -- where Laser's last battle was, one row above the ledge.  The same
    -- triggers as that battle; Laser goes where his battle sent him, Cap
    -- east.
    key = "lavender", map = "LAVENDER_TOWN",
    actors = {
      { who = "laser", at = { 15, 15 }, facing = "right", leave = { { 13, 12 } } },
      { who = "cap", at = { 16, 15 }, facing = "left", leave = { { 19, 15 }, { 19, 14 } } },
    },
    triggers = { { 10, 13 }, { 11, 13 }, { 10, 14 }, { 10, 15 }, { 11, 15 } },
    when = { finale = "won" },
    notice = 1,
  },
}

CapLaserScenes.BY_KEY = {}
for _, scene in ipairs(CapLaserScenes.PLACES) do CapLaserScenes.BY_KEY[scene.key] = scene end

-- The speaker's name as Crystal writes it.
CapLaserScenes.NAMES = { cap = "CAP", laser = "LASER" }

return CapLaserScenes
