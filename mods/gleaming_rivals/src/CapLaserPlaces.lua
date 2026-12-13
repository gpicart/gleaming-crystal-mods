-- Where and when Cap and Laser wait for the player, and what they say
-- (docs/dev/cap-laser-plan.md, pull requests 2 and 3).  Gleaming Crystal's
-- rivals/Cap.lua and rivals/Laser.lua, on Crystal's maps: the cells are
-- Gleaming's wherever Crystal's map has floor there, and the owner's picks
-- where it has not (Cap's Route 36 and Vermilion cells, Laser's Lavender
-- cell, and Route 42 for Gleaming's Cliff Cave).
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

local LASER = {
  key = "laser",
  walkUp = true,
  battles = {
    {
      map = "ROUTE_33", at = { 13, 15 }, facing = "up",
      triggers = { { 10, 10 }, { 11, 10 }, { 12, 10 }, { 13, 10 },
        { 10, 11 }, { 12, 11 }, { 13, 11 }, { 13, 12 } },
      leave = { 0, 15 },
      when = { always = true }, lapse = { event = "EVENT_BEAT_MORTY" }, canLose = true,
    },
    {
      -- Inside Olivine's lighthouse, by the east stairs; the door's
      -- corridor is the only way to either stair.
      map = "OLIVINE_LIGHTHOUSE_1F", at = { 13, 13 }, facing = "down",
      triggers = { { 10, 16 }, { 11, 16 } }, leave = { 16, 13 },
      when = { event = "EVENT_BEAT_MORTY" }, lapse = { event = "EVENT_BEAT_CHUCK" },
    },
    {
      -- Gleaming's Cliff Cave is not in Crystal: Route 42, out of the
      -- Ecruteak gate, on the way to Mahogany (the owner's pick).
      map = "ROUTE_42", at = { 6, 8 }, facing = "left",
      triggers = { { 2, 8 }, { 2, 9 } }, leave = { 13, 8 },
      when = { event = "EVENT_BEAT_CHUCK" }, lapse = { badge = "RISING" },
    },
    {
      -- (20, 0): the step north of the Den's door; he cannot walk there
      -- from the shore, so he comes in from a cell near the player.
      map = "BLACKTHORN_CITY", at = { 17, 15 }, facing = "up",
      triggers = { { 12, 14 }, { 13, 14 }, { 14, 14 }, { 15, 14 }, { 16, 12 }, { 16, 13 },
        { 22, 12 }, { 23, 12 }, { 24, 12 }, { 25, 12 }, { 20, 0 } },
      leave = { 13, 17 },
      when = { badge = "RISING" }, lapse = { event = "EVENT_BEAT_ELITE_FOUR" },
      -- A player who flies off with the badge meets him on Route 26, past
      -- the rest house, up the narrow path to the League's gate.
      also = {
        map = "ROUTE_26", at = { 9, 46 }, facing = "down",
        triggers = { { 8, 51 }, { 9, 51 } }, leave = { 7, 41 },
      },
    },
    {
      -- The street west of the Soul House (Gleaming's cell is a wall here).
      map = "LAVENDER_TOWN", at = { 14, 14 }, facing = "left",
      triggers = { { 10, 13 }, { 11, 13 }, { 10, 14 }, { 10, 15 }, { 11, 15 } },
      leave = { 13, 12 },
      when = { event = "EVENT_BEAT_ELITE_FOUR" },
    },
  },
  lines = {
    {
      before = "You. Out of the\ncave at last.\fName's LASER.\nFrom LAVENDER\vTOWN, in KANTO.\f"
        .. "I don't do long\nbattles. Three\vturns. Done.\fMet a loud guy\ncalled CAP yet?\f"
        .. "My rival. He\nslows you down\vand waits.\fWe started a\nbattle when we\vwere six.\f"
        .. "It never ended.\nLong story.\fYou'll be a\nshort one. Let's\vgo.",
      win = "What? That fast?",
      loss = "Quick. Told you.",
      after = "Fine. You're\nquick. Good.\fDid CAP fight you\nyet? Let me guess.\fIt took all day.\f"
        .. "Don't fall\nbehind.",
      afterLoss = "Too easy.\fCome back when\nyou can keep up.\fDon't fall\nbehind.",
    },
    {
      before = "{PLAYER}. You saw\nthat, at the gate.\fEvery battle we\nstart gets cut\vshort. Always.\f"
        .. "He stalls. I get\nbored. Somebody\vwalks in.\fMORTY? Gone\nbefore he blinked.\f"
        .. "You won't last\nlonger. Begin.",
      win = "…That took too\nlong.",
      after = "You don't fight\nlike him. Or like\vme.\fInteresting.\fDon't fall\nbehind.",
    },
    {
      before = "Took the long way,\nhuh?\fI saw CAP on the\nway. He asked how\vyou fight.\f"
        .. "I said: like him,\nbut you finish.\fHe laughed. He\nalways laughs.\fI don't have all\nday. You're\vnext.",
      win = "Tch. Too slow.\nMe, I mean.",
      after = "You waited for\nyour moment. I\vnever do.\fCAP does that.\nAnnoying.\fDon't fall\nbehind.",
    },
    {
      before = "Back from the DEN,\n{PLAYER}?\fI got that badge\nages ago. Well,\vyesterday.\f"
        .. "%KRIS% tried to\nstop me on the\vway. Didn't take\vlong.\fMy team's fully\ngrown. Nothing\v"
        .. "slows it down.\fCAP would call\nthat a dare.\vTake it.",
      win = "You slowed it\ndown. How?",
      after = "…You set that up\nturns ago. I\vdidn't see it.\fCAP's kind of\nmove. Hm.\f"
        .. "See you at the\nLEAGUE. Don't\vfall behind.",
    },
    {
      before = "Oh. It's you.\fThis is my town.\nMy first POKéMON\vrests in that\vtower.\f"
        .. "That's why I\ntrain ghosts. So\vit's never alone.\fIt fell ill in\nthe middle of a\v"
        .. "battle. With CAP.\fWe stopped. We\nnever picked it\vback up.\fEnough. Take all\n"
        .. "the turns you\vwant.\fShow me a\nCHAMPION!",
      win = "Heh… Worth every\nturn.",
      after = "You earned it,\n{PLAYER}.\fI'll be up there\nfor a while.\fCAP's back in\nKANTO. I'll have\v"
        .. "to face him.\fDon't fall\nbehind.",
    },
  },
  late = "You. Slowpoke.\fI waited for you.\nI hate waiting.\fNobody skips me.\nBattle. Now.",
}

CapLaserPlaces.LIST = { CAP, LASER }
CapLaserPlaces.BY_KEY = { cap = CAP, laser = LASER }

function CapLaserPlaces.byKey(key) return CapLaserPlaces.BY_KEY[key] end

return CapLaserPlaces
