-- The house's visitors (docs/dev/house-plan.md, decision 8, pull request
-- 10).  Gleaming Crystal's (gpicart/gleaming-crystal,
-- cart/runtime/HouseVisitors.lua) for the original game:
--
--   * one visitor a day or none.  Drawn from the day and the trainer ID
--     among those the story has opened, never yesterday's again (unless
--     nobody else can come), and one day in four nobody comes.  Kept in the
--     mod's save data once drawn, so a reload neither draws again nor gives
--     a gift twice;
--   * by group, then by person: whoever never came goes first;
--   * family (Mom, Prof. Elm, Prof. Oak, from the purchase), friends (Kurt
--     once the Slowpoke Well is cleared, Bill once he gave you Eevee, Kris or
--     Chris with gleaming_rivals once their number is held), rivals (Silver
--     after Mt. Moon; Cap and Laser with gleaming_rivals from their first
--     story battle) and the sixteen leaders with gleaming_rematch, each
--     from their badge;
--   * a gift visit (Mom, Elm, Oak, Kurt, Bill), a friend's (Kris: a gift,
--     then a battle asked) or a battle (Silver, the leaders).  Cap and Laser
--     come as friends until their last story battle (Gleaming Crystal's
--     gift, then a battle with the team of the last one fought), then for
--     a battle.  NO leaves them there for the day;
--   * gifts of Crystal's items that grow with the badges (4 to 7, 8 to 15,
--     16 or the Hall of Fame); Oak's with the Pokedex's caught count;
--   * the battles can be lost (BATTLETYPE_CANLOSE), the party is healed
--     after them either way; the team's levels go up together until the
--     highest is the player's highest (never down);
--   * the guest book counts { visits, wins, losses, firstWin } a person;
--     the first win against each brings home a decoration not owned yet,
--     else a Rare Candy.
--
-- Pure: the game is reached through `env` tables.
local base = (...):gsub("Visitors$", "")
local Day = require(base .. "Day")

local Visitors = {}

Visitors.SALT = "house_visitor"
Visitors.EMPTY_ONE_IN = 4
-- The cell above the table's right half, facing down.
Visitors.CELL = { x = 5, y = 3 }
Visitors.BP = 2
Visitors.GROUPS = { "family", "friends", "rivals", "leaders" }

-- The tiers of the gifts: the first whose `below` the badge count is
-- under; the Hall of Fame counts as the last.
Visitors.TIER_BELOW = { 8, 16 }

function Visitors.tier(badges, hof)
  if hof then return 3 end
  badges = tonumber(badges) or 0
  for i, below in ipairs(Visitors.TIER_BELOW) do
    if badges < below then return i end
  end
  return 3
end

-- ------------------------------------------------------------ the people

-- `mod`: needs that mod installed.  `event`: needs that Crystal event set.
Visitors.PEOPLE = {
  { key = "mom", name = "MOM", sprite = "SPRITE_MOM", group = "family", kind = "gift" },
  { key = "elm", name = "PROF.ELM", sprite = "SPRITE_ELM", group = "family", kind = "gift" },
  { key = "oak", name = "PROF.OAK", sprite = "SPRITE_OAK", group = "family", kind = "gift" },
  { key = "kurt", name = "KURT", sprite = "SPRITE_KURT", group = "friends", kind = "gift",
    event = "EVENT_CLEARED_SLOWPOKE_WELL" },
  { key = "bill", name = "BILL", sprite = "SPRITE_BILL", group = "friends", kind = "gift",
    -- Bill gives you Eevee at his home in Goldenrod (Crystal sets
    -- EVENT_MET_BILL on a new game: it names Bill's PC).
    event = "EVENT_GOT_EEVEE" },
  { key = "kris", name = "KRIS", sprite = "SPRITE_KRIS", group = "friends", kind = "friend",
    mod = "gleaming_rivals" },
  { key = "silver", name = "SILVER", sprite = "SPRITE_RIVAL", group = "rivals", kind = "fight",
    event = "EVENT_BEAT_RIVAL_IN_MT_MOON", class = "RIVAL2",
    -- MountMoon.asm: the player's Totodile meets member 1 (his Chikorita),
    -- Chikorita member 2, Cyndaquil member 3.
    rows = { TOTODILE = 1, CHIKORITA = 2, CYNDAQUIL = 3 } },
  -- Gleaming Rivals' Cap and Laser: `rival` people, whose look and team
  -- the rivals mod answers (env.rival(key)).
  { key = "cap", name = "CAP", sprite = "SPRITE_COOLTRAINER_M", group = "rivals", kind = "rival",
    mod = "gleaming_rivals" },
  { key = "laser", name = "LASER", sprite = "SPRITE_ROCKER", group = "rivals", kind = "rival",
    mod = "gleaming_rivals" },
}

-- The sixteen leaders, each from their badge (gleaming_rematch's list):
-- { class, badge, sprite, name }.
Visitors.LEADERS = {
  { "FALKNER", "ZEPHYR", "SPRITE_FALKNER", "FALKNER" }, { "BUGSY", "HIVE", "SPRITE_BUGSY", "BUGSY" },
  { "WHITNEY", "PLAIN", "SPRITE_WHITNEY", "WHITNEY" }, { "MORTY", "FOG", "SPRITE_MORTY", "MORTY" },
  { "CHUCK", "STORM", "SPRITE_CHUCK", "CHUCK" }, { "JASMINE", "MINERAL", "SPRITE_JASMINE", "JASMINE" },
  { "PRYCE", "GLACIER", "SPRITE_PRYCE", "PRYCE" }, { "CLAIR", "RISING", "SPRITE_CLAIR", "CLAIR" },
  { "BROCK", "BOULDER", "SPRITE_BROCK", "BROCK" }, { "MISTY", "CASCADE", "SPRITE_MISTY", "MISTY" },
  { "LT_SURGE", "THUNDER", "SPRITE_SURGE", "LT.SURGE" }, { "ERIKA", "RAINBOW", "SPRITE_ERIKA", "ERIKA" },
  { "JANINE", "SOUL", "SPRITE_JANINE", "JANINE" }, { "SABRINA", "MARSH", "SPRITE_SABRINA", "SABRINA" },
  { "BLAINE", "VOLCANO", "SPRITE_BLAINE", "BLAINE" }, { "BLUE", "EARTH", "SPRITE_BLUE", "BLUE" },
}
for _, l in ipairs(Visitors.LEADERS) do
  Visitors.PEOPLE[#Visitors.PEOPLE + 1] = { key = l[1]:lower(), name = l[4], sprite = l[3], group = "leaders",
    kind = "fight", leader = true, class = l[1], badge = l[2], mod = "gleaming_rematch" }
end

local byKey = {}
for i, p in ipairs(Visitors.PEOPLE) do
  p.order = i
  byKey[p.key] = p
end

function Visitors.person(key) return byKey[key] end

-- Whether `key` fights (a battle visit or a friend's battle).
function Visitors.fights(key)
  local p = byKey[key]
  return p ~= nil and (p.kind == "fight" or p.kind == "friend" or p.kind == "rival")
end

-- How `key` comes: "gift", "friend" or "fight".  A rival is a friend until
-- their last story battle (`guest`: the rivals mod's answer), then fights.
function Visitors.mode(key, guest)
  local p = byKey[key]
  if not p then return "gift" end
  if p.kind == "rival" then return (guest and guest.done) and "fight" or "friend" end
  return p.kind
end

-- ------------------------------------------------------------ the pool

-- The keys that can come now, in the people's order.  `env`: owned,
-- event(name), badge(name), has(modId), krisNumber(), rival(key) (the
-- rivals mod's guest: started, away).
function Visitors.pool(env)
  local out = {}
  if not (env and env.owned) then return out end
  for _, p in ipairs(Visitors.PEOPLE) do
    local on = true
    if p.mod and not (env.has and env.has(p.mod)) then on = false end
    if on and p.event and not (env.event and env.event(p.event)) then on = false end
    if on and p.badge and not (env.badge and env.badge(p.badge)) then on = false end
    if on and p.key == "kris" and not (env.krisNumber and env.krisNumber()) then on = false end
    if on and p.kind == "rival" then
      local g = env.rival and env.rival(p.key)
      on = type(g) == "table" and g.started == true and not g.away
    end
    if on then out[#out + 1] = p.key end
  end
  return out
end

-- Everybody who could ever come with the mods installed now (the guest
-- book's "N/M guests").
function Visitors.everyone(has)
  local n = 0
  for _, p in ipairs(Visitors.PEOPLE) do
    if not p.mod or (has and has(p.mod)) then n = n + 1 end
  end
  return n
end

-- The day's draw: a key or false (nobody).  `yesterday`: yesterday's key,
-- left out while anybody else can come.  `visited(key)`: whether that
-- person came before; while anyone in the pool never has, the draw is
-- among them.
function Visitors.draw(day, trainerId, pool, yesterday, visited)
  if Day.roll(Visitors.EMPTY_ONE_IN, day, trainerId, Visitors.SALT, "empty") == 0 then return false end
  local list = {}
  for _, k in ipairs(pool or {}) do
    if k ~= yesterday then list[#list + 1] = k end
  end
  if #list == 0 then return false end
  if visited then
    local fresh = {}
    for _, k in ipairs(list) do if not visited(k) then fresh[#fresh + 1] = k end end
    if #fresh > 0 then list = fresh end
  end
  local groups, members = {}, {}
  for _, k in ipairs(list) do
    local g = byKey[k] and byKey[k].group or "family"
    if not members[g] then
      members[g] = {}
      groups[#groups + 1] = g
    end
    table.insert(members[g], k)
  end
  local from = members[Day.pick(groups, day, trainerId, Visitors.SALT, "group")]
  return Day.pick(from, day, trainerId, Visitors.SALT, "person")
end

-- ------------------------------------------------------------ the book

-- The guest book in the save: { [key] = { visits, wins, losses, firstWin } }.
function Visitors.guest(book, key)
  if type(book[key]) ~= "table" then book[key] = { visits = 0, wins = 0, losses = 0 } end
  return book[key]
end

function Visitors.visited(book, key)
  local g = type(book) == "table" and book[key]
  return type(g) == "table" and (tonumber(g.visits) or 0) > 0
end

-- A visit counted; `result` "gift", "won", "lost" or "refused" (a friend's
-- gift is counted once, its battle after it with `again`).  Answers whether
-- it was the first win against that person.
function Visitors.count(book, key, result, again)
  local g = Visitors.guest(book, key)
  if not again then g.visits = (g.visits or 0) + 1 end
  if result == "won" then
    g.wins = (g.wins or 0) + 1
    if not g.firstWin then
      g.firstWin = true
      return true
    end
  elseif result == "lost" then
    g.losses = (g.losses or 0) + 1
  end
  return false
end

-- The book's rows, in the people's order: { key, sprite, name, visits,
-- fights, wins, losses }.  `name(key)`: a name for a key (Kris's).
function Visitors.rows(book, name)
  local out = {}
  for _, p in ipairs(Visitors.PEOPLE) do
    local g = type(book) == "table" and book[p.key]
    if type(g) == "table" and (tonumber(g.visits) or 0) > 0 then
      out[#out + 1] = { key = p.key, sprite = p.sprite, name = (name and name(p.key)) or p.name,
        visits = g.visits, fights = Visitors.fights(p.key), wins = g.wins or 0, losses = g.losses or 0 }
    end
  end
  return out
end

-- ------------------------------------------------------------ the gifts

Visitors.GIFTS = {
  mom = {
    { kinds = { "BERRY", "PRZCUREBERRY", "PSNCUREBERRY", "BURNT_BERRY", "ICE_BERRY", "MINT_BERRY",
      "BITTER_BERRY" }, count = 3 },
    { kinds = { "GOLD_BERRY", "MIRACLEBERRY", "MYSTERYBERRY" }, count = 3 },
    { kinds = { "GOLD_BERRY", "MIRACLEBERRY", "MYSTERYBERRY" }, count = 5 },
  },
  elm = {
    { rows = { { "PP_UP", 1 }, { "ETHER", 2 }, { "MYSTERYBERRY", 2 } } },
    { rows = { { "PP_UP", 1 }, { "ETHER", 2 }, { "MYSTERYBERRY", 2 } } },
    { rows = { { "PP_UP", 1 }, { "MAX_ETHER", 1 }, { "ELIXER", 1 } }, rare = { "RARE_CANDY", 1 }, rareOneIn = 5 },
  },
  -- Kurt's: a ball of one colour and Apricorns of another.
  kurt = { { balls = 2, apricorns = 2 }, { balls = 3, apricorns = 3 }, { balls = 5, apricorns = 3 } },
  bill = { { count = 1 }, { count = 1 }, { count = 2 } },
  kris = {
    { rows = { { "HYPER_POTION", 2 }, { "GREAT_BALL", 3 }, { "REVIVE", 2 } } },
    { rows = { { "FULL_RESTORE", 1 }, { "ULTRA_BALL", 3 }, { "PP_UP", 1 } } },
    { rows = { { "FULL_RESTORE", 2 }, { "ULTRA_BALL", 5 }, { "MAX_REVIVE", 1 } } },
  },
}
-- Cap's and Laser's, Gleaming Crystal's by their own badge tiers (the
-- first whose `below` the badge count is under; one row a visit).  Crystal
-- has no Exp. Candy: with Gleaming Exp installed the row gives Gleaming's
-- candies (`candy`, `candies`: 3 S, then 2 M) through its jar, else a Rare
-- Candy stands in.  No X Sp. Def nor Zinc.
Visitors.RIVAL_GIFTS = {
  cap = {
    { below = 3, rows = { { "REVIVE", 2 }, { "SUPER_POTION", 3 } } },
    { below = 6, rows = { { "PP_UP", 1 }, { "RARE_CANDY", 1, candy = "EXP_CANDY_S", candies = 3 }, { "REVIVE", 3 } } },
    { rows = { { "PP_UP", 2 }, { "RARE_CANDY", 2, candy = "EXP_CANDY_M", candies = 2 }, { "MAX_REVIVE", 1 } } },
  },
  laser = {
    { below = 4, rows = { { "X_ATTACK", 2 }, { "X_SPECIAL", 2 }, { "X_SPEED", 2 }, { "X_DEFEND", 2 } } },
    { below = 8, rows = { { "HP_UP", 1 }, { "PROTEIN", 1 }, { "IRON", 1 }, { "CARBOS", 1 }, { "CALCIUM", 1 } } },
    { rows = { { "HP_UP", 2 }, { "PROTEIN", 2 }, { "IRON", 2 }, { "CARBOS", 2 }, { "CALCIUM", 2 } } },
  },
}
-- Kurt's balls and the Apricorns, in the same colour order (Red Level,
-- Blue Lure, Yellow Moon, Green Friend, White Fast, Black Heavy, Pink Love).
Visitors.KURT_BALLS = { "LEVEL_BALL", "LURE_BALL", "MOON_BALL", "FRIEND_BALL", "FAST_BALL", "HEAVY_BALL",
  "LOVE_BALL" }
Visitors.APRICORNS = { "RED_APRICORN", "BLU_APRICORN", "YLW_APRICORN", "GRN_APRICORN", "WHT_APRICORN",
  "BLK_APRICORN", "PNK_APRICORN" }
Visitors.STONES = { "FIRE_STONE", "WATER_STONE", "THUNDERSTONE", "LEAF_STONE", "MOON_STONE", "SUN_STONE" }
-- Oak's by the Pokedex's caught count.
Visitors.OAK = {
  { below = 35, item = "POKE_BALL", count = 5 },
  { below = 80, item = "GREAT_BALL", count = 5 },
  { below = 155, item = "ULTRA_BALL", count = 5 },
  { item = "ULTRA_BALL", count = 10 },
}

-- What `key` brings on `day`: a list of { item, count }.  `ctx`: badges,
-- hof, caught.
function Visitors.gift(key, day, trainerId, ctx)
  ctx = ctx or {}
  local tier = Visitors.tier(ctx.badges, ctx.hof)
  local function roll(n, what) return Day.roll(n, day, trainerId, Visitors.SALT, key, what) end
  if key == "oak" then
    local caught = tonumber(ctx.caught) or 0
    for _, row in ipairs(Visitors.OAK) do
      if not row.below or caught < row.below then return { { row.item, row.count } } end
    end
  end
  local rival = Visitors.RIVAL_GIFTS[key]
  if rival then
    local badges = tonumber(ctx.badges) or 0
    for _, t in ipairs(rival) do
      if not t.below or badges < t.below then
        local row = t.rows[roll(#t.rows, "row") + 1]
        return { { row[1], row[2], candy = row.candy, candies = row.candies } }
      end
    end
  end
  local t = Visitors.GIFTS[key] and Visitors.GIFTS[key][tier]
  if not t then return {} end
  if key == "mom" then
    return { { t.kinds[roll(#t.kinds, "kind") + 1], t.count } }
  end
  if key == "kurt" then
    local n = #Visitors.KURT_BALLS
    local ball = roll(n, "ball") + 1
    local apricorn = (ball + roll(n - 1, "apricorn")) % n + 1
    return { { Visitors.KURT_BALLS[ball], t.balls }, { Visitors.APRICORNS[apricorn], t.apricorns } }
  end
  if key == "bill" then
    return { { Visitors.STONES[roll(#Visitors.STONES, "stone") + 1], t.count } }
  end
  if t.rare and roll(t.rareOneIn, "rare") == 0 then return { { t.rare[1], t.rare[2] } } end
  local row = t.rows[roll(#t.rows, "row") + 1]
  return { { row[1], row[2] } }
end

-- ------------------------------------------------------------ the lines

-- 18 glyphs a line: \n the second line, \v scrolls, \f a new box.
-- {N}: the badges (Kris) or the caught count (Oak); {PLAYER}.
Visitors.LINES = {
  mom = {
    hello = {
      "Hi, honey! I was\nin CHERRYGROVE, so\vI dropped by.",
      "What a lovely\nhouse! Are you\veating well?",
      "Oh, it's so tidy!\nI'm proud of you.",
    },
    gift = "I brought some\nBERRIES from home!",
  },
  elm = {
    hello = {
      "Hello! My research\nbrought me nearby.",
      "So this is your\nhouse! Very nice.",
      "I needed a break\nfrom the lab. Hope\vyou don't mind!",
    },
    gift = "Take this. It may\nhelp your POKéMON!",
  },
  oak = {
    hello = { "Hello! I was in\nthe area, so I\vthought I'd visit.\fLet me see your\nPOKéDEX… {N}\vcaught. Splendid!" },
    gift = "These should help\nyou fill it up!",
  },
  kurt = {
    hello = { "Hm! So this is\nyour place. Not\vbad at all." },
    gift = "I made you some\nBALLS. And some\vAPRICORNS, so you\ncan bring me more!",
  },
  bill = {
    hello = { "Hiya! BILL here.\nNice place you\vgot!" },
    gift = "I found this in my\nfolks' attic in\vGOLDENROD. Maybe\nyou can use it!",
  },
  kris = {
    hello = { "{PLAYER}! I came\nto see your house!\f{N} badges\nalready? Wow!" },
    gift = "Here, a present!\nFor the road\vahead.",
    ask = "Hey… a quick\nbattle? Just for\vfun!",
    later = "Okay! I'll hang\naround a bit.",
    win = "Wow! You're\namazing, {PLAYER}!",
    loss = "I won? I won!\nHehe!",
    after = "Thanks for having\nme! See you!",
  },
  -- Cap and Laser: `ask` after the gift while they are friends, `rematch`
  -- once their last story battle is won (Gleaming Crystal's lines).
  cap = {
    hello = { "Hey! {N} badges,\nhuh? The road's\vlong, though." },
    gift = "Take this for the\nroad. You'll need\vit more than me.",
    ask = "Got a minute? I\nhave a new trick\vto try out.\fA quick match?",
    rematch = "Hey, the house\nlooks great!\fHow about a match\nbefore I go?",
    later = "Sure, I'll hang\naround.", win = "Ha! You got me\nagain!",
    loss = "Got you this\ntime!", after = "See you on the\nroad!",
  },
  laser = {
    hello = { "{N} badges. Hmph.\nI have more." },
    gift = "Take this. Maybe\nthen you'll keep\vup with me.",
    ask = "Gift's done. Now\nthe real reason.\fBattle. Quick.",
    rematch = "Your house, huh?\nIt's quiet here.\fLet's make some\nnoise. Battle!",
    later = "I'll be right\nhere.", win = "Not bad at all.",
    loss = "Too slow!", after = "Don't fall\nbehind.",
  },
  silver = { ask = "…Nice place.\nDon't think it\vmakes you soft.\fBattle me. Now.",
    later = "Hmph. I'll wait.", win = "…Tch. You're still\nthe better one.",
    loss = "See? Don't get\ncomfortable.", after = "I'll be back." },
  falkner = { ask = "I flew over to see\nyour house!\fA friendly battle\nbefore I go?",
    later = "I'll perch here a\nwhile, then.", win = "You still soar\nabove me!",
    loss = "My birds needed\nthat one!", after = "I'll fly by again!" },
  bugsy = { ask = "I found a rare bug\nnear your yard!\fWant to battle\nwhile I'm here?",
    later = "Okay! I'll look\nfor more bugs.", win = "You're so strong!\nI'll study more.",
    loss = "My research paid\noff!", after = "See you around!" },
  whitney = { ask = "Wow, cute house!\fNow let's battle!\nNo crying today!",
    later = "Aww… I'll wait,\nthen!", win = "Waaah! …Just\nkidding! Fun!",
    loss = "Yay! I won! Don't\ncry, okay?", after = "Bye-bye! Come see\nme in GOLDENROD!" },
  morty = { ask = "I foresaw this\nvisit.\fShall we see what\nelse I foresee?",
    later = "I'll wait. I see\nyou'll come.", win = "I didn't see that\none coming.",
    loss = "As I foresaw.", after = "Until we meet\nagain." },
  chuck = { ask = "Wahahah! Nice\nplace! Strong\vwalls!\fLet's test your\nstrength too!",
    later = "I'll do push-ups\nuntil you're set!", win = "Wahah! What a\nworkout!",
    loss = "Wahahah! Train\nharder!", after = "Back to the\nwaterfall!" },
  jasmine = { ask = "Um… Hello. Your\nhouse is lovely.\fWould you… battle\nwith me?",
    later = "Oh… That's fine.\nI'll wait.", win = "You are strong…\nas steel.",
    loss = "Oh! I won… Sorry.", after = "I should check on\nAMPHY. Bye…" },
  pryce = { ask = "Hm. A warm house.\nToo warm.\fLet's cool it\ndown with a\vbattle.",
    later = "Hm. I've waited\nlonger.", win = "Hmph. The ice\nthaws again.",
    loss = "Old ice still\nbites.", after = "Stay warm, child." },
  clair = { ask = "So this is where\nyou live.\fBattle me. I want\nto see how much\vyou've grown.",
    later = "Hmph. Don't keep\nme waiting.", win = "…Fine. You're\nstill the better.",
    loss = "See? I'm the\nbest!", after = "Don't slack off." },
  brock = { ask = "Hey! Rock-solid\nhouse you've got.\fHow about a\nfriendly battle?",
    later = "Sure thing. I'll\nwait.", win = "Solid as ever.\nGreat battle!",
    loss = "My rocks held\nfirm this time!", after = "Take care, now!" },
  misty = { ask = "So this is your\nplace! Not bad!\fCome on, let's\nbattle!",
    later = "Fine, I'll wait.\nDon't be long!", win = "Ugh! You splashed\nme again!",
    loss = "Ha! Water wins!", after = "Bye! Come swim at\nCERULEAN!" },
  lt_surge = { ask = "Hey, kid! Nice\nbase you got!\fReady for a\nshock?",
    later = "Roger that. I'll\nstand by.", win = "Whoa! You're\nelectrifying!",
    loss = "Ha! Zapped!", after = "Dismissed, kid!" },
  erika = { ask = "Oh my, what a\nlovely garden.\fWould you care\nfor a battle?",
    later = "Of course. I'll\nenjoy the flowers.", win = "Lovely… You\nbloom so well.",
    loss = "My flowers won\ntoday.", after = "I must go water\nmine. Farewell." },
  janine = { ask = "Surprise! You\ndidn't see me\vcome in, did you?\fBattle me!",
    later = "I'll hide until\nyou're ready.", win = "Ugh… Father would\nbe impressed.",
    loss = "Ninja victory!", after = "Poof! …I mean,\nbye!" },
  sabrina = { ask = "I knew you would\nbe home today.\fShall we battle?",
    later = "I know you'll\nsay yes later.", win = "I foresaw this…\nbut still.",
    loss = "As I saw it.", after = "Farewell." },
  blaine = { ask = "Hah! Nice place!\nHot enough?\fLet's heat things\nup! Battle!",
    later = "Hah! I'll warm up\nmeanwhile.", win = "Hah! You've still\ngot the fire!",
    loss = "Hah! Burned!", after = "Back to my\nvolcano!" },
  blue = { ask = "Yo! So this is\nyour place.\fCome on, show me\nwhat you've got!",
    later = "Tch. Don't make\nme wait.", win = "Tch… You're still\nthe best, huh?",
    loss = "Smell ya later!", after = "See ya. Don't get\nrusty." },
}

Visitors.TEXT = {
  toPc = "The BAG is full,\nso it went to the\vPC.",
  prizeDeco = "{WHAT}\nwas sent home!",
  prizeItem = "{PLAYER} received\n{WHAT}!",
  bp = "{PLAYER} got\n{N} BP!",
}

-- Gleaming Agenda's GUIDE entry.
Visitors.GUIDE = {
  "Most days somebody visits your house in CHERRYGROVE and waits in the room: family and friends "
    .. "with a gift that grows with your badges, rivals and gym leaders for a battle.",
  "A battle at home can be lost: no money is lost, and your team is healed after it. "
    .. "The first win against each brings a decoration home.",
  "The table holds the guest book: everyone who came, and the battles won and lost.",
}

-- With Gleaming Rivals, one more page.
Visitors.GUIDE_RIVALS = "With Gleaming Rivals, CAP and LASER come once you have fought them: a gift and a "
  .. "battle while the story goes on, a battle once you have beaten them for the last time."

-- "PROF.ELM" -> "Prof.Elm"; a name in mixed case stays.
function Visitors.mixed(name)
  name = tostring(name or "")
  if name:upper() ~= name then return name end
  return (name:lower():gsub("(%a)([%w']*)", function(a, b) return a:upper() .. b end))
end

-- A line with its tokens filled.
function Visitors.fill(text, t)
  return (tostring(text or ""):gsub("{(%u+)}", function(k)
    local v = t and t[k]
    if v == nil then return "{" .. k .. "}" end
    return (tostring(v):gsub("%%", "%%%%"))
  end))
end

-- The day's greeting of `key` (gift and friend visits).
function Visitors.hello(key, day, trainerId)
  local lines = Visitors.LINES[key]
  local list = lines and lines.hello
  if not list then return nil end
  return Day.pick(list, day, trainerId, Visitors.SALT, key, "hello")
end

-- ------------------------------------------------------------ the fight

-- The levels raised: every level up by the amount that brings the highest
-- to `top` (never down), at most 100.  Answers the new levels and the
-- amount.
function Visitors.scaled(levels, top)
  local high = 0
  for _, l in ipairs(levels) do high = math.max(high, tonumber(l) or 0) end
  local delta = math.max(0, math.floor(tonumber(top) or 0) - high)
  local out = {}
  for i, l in ipairs(levels) do out[i] = math.min(100, (tonumber(l) or 1) + delta) end
  return out, delta
end

-- The species `species` grows into by level `to` (level evolutions only;
-- Gleaming Scaling's own rule when it is installed, passed as `evolve`).
function Visitors.grown(pokemon, species, to, evolve)
  if evolve then
    local ok, s = pcall(evolve, pokemon, species, to)
    if ok and s then return s end
  end
  local current = species
  for _ = 1, 3 do
    local def = pokemon and pokemon[current]
    local nextOne
    for _, row in ipairs(def and def.evolutions or {}) do
      if row.method == "EVOLVE_LEVEL" and (tonumber(row.level) or 101) <= to then nextOne = row.into break end
    end
    if not nextOne or not (pokemon and pokemon[nextOne]) then break end
    current = nextOne
  end
  return current
end

-- Silver's member for the player's starter ("TOTODILE", "CHIKORITA",
-- anything else).
function Visitors.silverMember(starter)
  local rows = byKey.silver.rows
  return rows[starter] or rows.CYNDAQUIL
end

-- Kris's last team: the highest meeting done (2 to 8), else the lab's (1).
function Visitors.krisTeam(done)
  local n = 1
  for m = 2, 8 do if done and done(m) then n = m end end
  return n
end

return Visitors
