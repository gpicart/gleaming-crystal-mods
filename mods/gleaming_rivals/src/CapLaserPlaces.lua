-- Where and when Cap and Laser wait for the player, and what they say
-- (docs/dev/cap-laser-plan.md, pull requests 2 and 3).  Gleaming Crystal's
-- rivals/Cap.lua and rivals/Laser.lua, on Crystal's maps: the cells are
-- Gleaming's wherever Crystal's map has floor there, and the owner's picks
-- where it has not (Cap's Route 36 and Vermilion cells).
--
-- A rival's record:
--   key, walkUp            "cap" / "laser"; walkUp: the encounter song
--                          starts first and the "!" goes over the player
--   battles[n]             map, at {x, y}, facing, triggers {{x, y}...},
--                          leave {x, y}, when, lapse, canLose, hidden, also
--                          (a second place for the same battle)
--   lines[n]               before, win, loss, after, afterLoss
--   late                   his opening when he catches up with a battle
--                          the player walked past
--
-- Conditions: { always = true }, { event = "EVENT_..." } (Crystal's names)
-- or { badge = "RISING" }.
--
-- The lines are Gleaming's in Crystal's way of writing names (CAP,
-- LAVENDER TOWN, POKéMON); Lyra is Kris here (%KRIS%: Kris or Chris, the
-- protagonist the player did not choose).  \n the second line, \v scrolls
-- on, \f a new box; 18 glyphs a line.
local CapLaserPlaces = {}

local CAP = {
  key = "cap",
  walkUp = true,
  battles = {
    {
      map = "ROUTE_31_VIOLET_GATE", at = { 1, 3 }, facing = "right",
      triggers = { { 3, 4 }, { 4, 4 }, { 3, 5 }, { 4, 5 } }, leave = { 0, 4 },
      when = { always = true }, lapse = { event = "EVENT_BEAT_FALKNER" }, canLose = true,
    },
    {
      -- Up the path north to Route 37 (Gleaming's cell is a tree here), so
      -- he walks down to the player past Sudowoodo's spot.
      map = "ROUTE_36", at = { 31, 6 }, facing = "down",
      triggers = { { 36, 9 }, { 37, 9 }, { 38, 9 } }, leave = { 30, 0 },
      when = { event = "EVENT_BEAT_WHITNEY" }, lapse = { event = "EVENT_BEAT_MORTY" },
    },
    {
      -- On the east side, away from Amphy: he walks round to the player.
      map = "OLIVINE_LIGHTHOUSE_6F", at = { 15, 11 }, facing = "left",
      triggers = { { 7, 7 }, { 8, 7 }, { 9, 7 }, { 10, 7 }, { 7, 8 }, { 10, 8 },
        { 8, 9 }, { 9, 9 }, { 10, 9 } },
      leave = { 9, 14 },
      when = { event = "EVENT_BEAT_WHITNEY" }, lapse = { event = "EVENT_JASMINE_RETURNED_TO_GYM" },
    },
    {
      -- Out of sight at Route 44's edge until a trigger, then he walks in.
      map = "MAHOGANY_TOWN", at = { 19, 9 }, facing = "left", hidden = true,
      triggers = { { 16, 8 }, { 16, 9 }, { 18, 16 }, { 18, 17 } }, leave = { 19, 9 },
      when = { event = "EVENT_BEAT_PRYCE" }, lapse = { event = "EVENT_BEAT_CLAIR" },
    },
    {
      map = "ROUTE_26", at = { 9, 7 }, facing = "down",
      triggers = { { 12, 10 }, { 13, 10 } }, leave = { 7, 6 },
      when = { event = "EVENT_BEAT_CLAIR" }, lapse = { event = "EVENT_BEAT_ELITE_FOUR" },
    },
    {
      -- Beside the port's door (Gleaming's cell is a wall here).
      map = "VERMILION_CITY", at = { 21, 30 }, facing = "left",
      triggers = { { 18, 30 }, { 19, 30 }, { 20, 30 } }, leave = { 19, 24 },
      when = { event = "EVENT_BEAT_ELITE_FOUR" },
    },
  },
  lines = {
    {
      before = "Hey! You there!\fYou're the new\ntrainer from NEW\vBARK, right?\fI'm CAP. I never\nrush a battle.\f"
        .. "I slow you down,\nwear you out,\vthen I strike!\fMy rival LASER\njust hits things.\vNo patience.\f"
        .. "We both grew up\nin LAVENDER TOWN.\fSome red-haired\nkid shoved past me\vback there.\f"
        .. "No one shoves CAP.\nI'll warm up on\vyou instead!",
      win = "Whoa! My tactic\ndidn't work!",
      loss = "Ha! Worked like a\ncharm, rookie!",
      after = "You've got some\nfire. I like that.\fI'll figure you\nout by next time!\fIf you meet a guy\n"
        .. "called LASER…\fPurple jacket.\nAlways in a hurry.\fTell him CAP says\nhi! See ya!",
      afterLoss = "Told you! Brains\nbeat a rush!\fTrain up a bit\nmore, rookie.\fIf you meet a guy\n"
        .. "called LASER, tell\vhim CAP says hi!\fSee ya!",
    },
    {
      before = "Yo, {PLAYER}! Took\nyou long enough!\fThat red-haired\nguy says POKéMON\vare just tools.\f"
        .. "LASER says I'd\nwin more if I\vjust attacked.\fAttack first?\nWhere's the fun\vin that?\f"
        .. "Watch. First I\nslow you down.\vGo!",
      win = "Tch! You got\nlucky!",
      after = "I had you all\nfigured out! How\vdid you do that?\fBack to the\ndrawing board.\vSee ya!",
    },
    {
      before = "{PLAYER}! So you\ncame up here too.\fAMPHY looks awful.\nGood thing mine's\vin top shape.\f"
        .. "I've been reading\nyour battles. I\vknow your tricks.\fLet's see if I\nread you right.\vBring it!",
      win = "No way… You're\nthe real deal.",
      after = "Fine. You win\nthis round.\fGo get AMPHY's\nmedicine. I'll\vtrain while you\vrun errands!",
    },
    {
      before = "There you are!\fI've got the same\nbadges you do.\vStep for step!\fI tried LASER's\nway once. All\v"
        .. "out, no setup.\fLost in four\nturns. Never\vagain!\fMy team's all\nevolved now. No\vmore warm-ups!",
      win = "Seriously?!\nAgain?",
      after = "Okay. You're good.\nReally good.\fYou think AND you\nhit hard. That's\vcheating!\f"
        .. "I'll see you at\nthe LEAGUE!",
    },
    {
      before = "Took your sweet\ntime, {PLAYER}!\fThat red-haired\nguy, %KRIS%, LASER…\vAll up ahead.\f"
        .. "LASER left me a\nnote. Three\vwords.\fIt says: just\nattack, CAP.\f…I might try\nit. Once. Don't\v"
        .. "tell him!\fYou and me. One\nmore time!",
      win = "Argh! So close!",
      after = "Go on. Win it all.\fIf you don't, I'll\nbe really mad!",
    },
    {
      before = "Hey, CHAMPION\n{PLAYER}!\fHa! Has a nice\nring to it.\fFirst time back in\nKANTO since I was\v"
        .. "a kid.\fLAVENDER's just\nup the road.\fLASER's already\nthere. He went\vhome first.\f"
        .. "We left a battle\nthere. Half done.\vA long time ago.\fThis is my best\nteam ever. No\vholding back!",
      win = "That's it. You're\nthe best, CHAMP.",
      after = "Heh. I lost, but\nI'm not done.\fOne day I'll beat\nyou. Count on it!\fNow, LAVENDER.\n"
        .. "I've put it off\vlong enough.\fSee you around,\n{PLAYER}!",
    },
  },
  late = "There you are!\fYou walked right\npast me back\vthere!\fNobody skips CAP.\nWe do this now!",
}

CapLaserPlaces.LIST = { CAP }
CapLaserPlaces.BY_KEY = { cap = CAP }

function CapLaserPlaces.byKey(key) return CapLaserPlaces.BY_KEY[key] end

return CapLaserPlaces
