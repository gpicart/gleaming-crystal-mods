-- Gleaming Moveset, the egg-move tutor (docs/dev/helpers-plan.md, PR 2):
-- the moves offered, the person on the Day-Care's house, and the talk with
-- a stand-in script VM (party pick, move list, price, money, B back).
--
-- No ROM: the lists below are stand-ins.  The real game is the driver's
-- (tests/drivers/egg_tutor.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local EggTutor = require("mods.gleaming_moveset.src.EggTutor")
local ListBox = require("mods.gleaming_moveset.src.ListBox")

local function data()
  return {
    pokemon = {
      PICHU = { name = "PICHU", eggMoves = { "SING", "BIDE", "NASTY_PLOT", "MISSING_MOVE" },
        evolutions = { { into = "PIKACHU" } } },
      PIKACHU = { name = "PIKACHU", eggMoves = {}, evolutions = { { into = "RAICHU" } } },
      RAICHU = { name = "RAICHU", eggMoves = {}, evolutions = {} },
      DITTO = { name = "DITTO", eggMoves = {}, evolutions = {} },
    },
    moves = { SING = { name = "SING" }, BIDE = { name = "BIDE", power = 0 }, NASTY_PLOT = { name = "NASTY PLOT" },
      EXTREMESPEED = { name = "EXTREMESPEED", power = 80 }, OUTRAGE = { name = "OUTRAGE", power = 120 },
      DUAL_CHOP = { name = "DUAL CHOP", power = 40 } },
    gen2Maps = { DAY_CARE = { objects = { { index = 1, x = 2, y = 3 }, { index = 2, x = 5, y = 3 } } } },
  }
end

local function join(t) return table.concat(t, " ") end

-- ------------------------------------------------------------ the moves

do
  local d = data()
  T.eq(join(EggTutor.movesFor(d, { species = "RAICHU", moves = { { id = "BIDE" } } })), "SING NASTY_PLOT",
    "Raichu: its line's first stage's (Pichu's) list, minus the moves it knows and those the game lacks")
  T.eq(join(EggTutor.movesFor(d, { species = "PICHU", moves = {} })), "SING BIDE NASTY_PLOT", "Pichu: its own")
  T.eq(#EggTutor.movesFor(d, { species = "PIKACHU", isEgg = true, moves = {} }), 0, "an Egg: none")
  T.eq(#EggTutor.movesFor(d, { species = "DITTO", moves = {} }), 0, "a line with no egg moves: none")
end

-- The power rule by Johto badges (Places.powerCap): 60 at most below five,
-- 80 below eight, anything from eight; Places.POWER's numbers count.
do
  local d = data()
  d.pokemon.PICHU.eggMoves = { "SING", "EXTREMESPEED", "OUTRAGE", "DUAL_CHOP" }
  local mon = { species = "PICHU", moves = {} }
  local moves, held = EggTutor.movesFor(d, mon, 60)
  T.eq(join(moves), "SING", "60: status moves only here (Dual Chop hits for 80)")
  T.eq(held, 3, "three left out")
  moves, held = EggTutor.movesFor(d, mon, 80)
  T.eq(join(moves), "SING EXTREMESPEED DUAL_CHOP", "80: ExtremeSpeed and Dual Chop too")
  T.eq(held, 1, "Outrage left out")
  moves, held = EggTutor.movesFor(d, mon)
  T.eq(join(moves), "SING EXTREMESPEED OUTRAGE DUAL_CHOP", "no cap: all")
  T.eq(held, 0, "none left out")
end

-- ------------------------------------------------------------ the map

do
  local d = data()
  T.check(EggTutor.apply(d, "SPRITE_TUTOR"), "applies to the game's data")
  EggTutor.apply(d, "SPRITE_TUTOR")
  local objs = d.gen2Maps.DAY_CARE.objects
  T.eq(#objs, 3, "one person added, once")
  local o = objs[3]
  T.check(o.x == 7 and o.y == 4 and o.sprite == "SPRITE_TUTOR" and o.index == 3,
    "by the PC (7,4), in the tutors' sprite, the next index")
  T.eq(o.scriptKey, EggTutor.SCRIPT, "with its script")
  T.eq(d.gen2Scripts[EggTutor.SCRIPT][3].verb, EggTutor.TALK, "which runs the talk")
  T.check(not EggTutor.apply({ gen2Maps = {} }, "X"), "no Day-Care map: nothing")
end

-- ------------------------------------------------------------ the talk

-- A stand-in VM: the lines shown, a queue of answers for the party pick,
-- the move list and YES/NO.
local function session(answers)
  local shown = {}
  local vm = { showRaw = function(_, text) shown[#shown + 1] = text end }
  local d = data()
  local learned = {}
  local game = { data = d, save = { player = { money = 5000 } },
    learnMoveOn = function(_, mon, move, done)
      local ok = answers.learn ~= false
      if ok then mon.moves[#mon.moves + 1] = { id = move } learned[#learned + 1] = move end
      done(ok)
    end }
  local S = {
    selectMon = function()
      local pick = table.remove(answers.mons, 1)
      return pick and 1 or nil, pick
    end,
    showRawHeld = function(_, text) shown[#shown + 1] = text end,
    block = function(_, start)
      local out
      start(function(v) out = v end)
      return out
    end,
  }
  local savedAsk = ListBox.ask
  ListBox.ask = function(_, _, _, text, labels)
    shown[#shown + 1] = text .. " [" .. table.concat(labels, ",") .. "]"
    return table.remove(answers.rows, 1) or 0
  end
  local co = coroutine.create(function()
    return EggTutor.run({ game = game, S = S, price = answers.price, cap = answers.cap }, vm, answers.opts)
  end)
  local ok, res = coroutine.resume(co)
  while ok and coroutine.status(co) == "suspended" do
    ok, res = coroutine.resume(co, table.remove(answers.yes, 1))
  end
  ListBox.ask = savedAsk
  T.check(ok, "the talk runs: " .. tostring(res))
  return { shown = shown, result = res, money = game.save.player.money, learned = learned }
end

do
  local raichu = { species = "RAICHU", moves = { { id = "BIDE" } } }
  local r = session({ mons = { raichu }, rows = { 2 }, yes = { true } })
  T.eq(r.result, "NASTY_PLOT", "the move chosen is taught")
  T.eq(r.money, 2000, "and ¥3,000 is paid")
  T.check(r.shown[1]:find("¥3,000", 1, true) ~= nil, "the hello names the price")
  T.check(r.shown[3]:find("SING,NASTY PLOT", 1, true) ~= nil, "the list names the moves: " .. r.shown[3])
  T.eq(r.shown[#r.shown], EggTutor.TEXT.taught, "Use it well!")

  local half = session({ mons = { { species = "RAICHU", moves = {} } }, rows = { 1 }, yes = { true },
    price = function(n) return math.floor(n / 2) end })
  T.eq(half.money, 3500, "CASUAL's price: ¥1,500")

  local back = session({ mons = { { species = "RAICHU", moves = {} }, nil }, rows = { 0 }, yes = {} })
  T.eq(back.result, nil, "B on the list goes back to the party, B there ends")
  T.eq(back.money, 5000, "nothing paid")
  T.eq(back.shown[#back.shown - 1], EggTutor.TEXT.which, "the party again after B")

  local no = session({ mons = { { species = "RAICHU", moves = {} } }, rows = { 1 }, yes = { false } })
  T.eq(no.money, 5000, "NO: nothing paid")
  T.eq(#no.learned, 0, "and nothing taught")

  local notLearned = session({ mons = { { species = "RAICHU", moves = {} } }, rows = { 1 }, yes = { true },
    learn = false })
  T.eq(notLearned.money, 5000, "a move not learned after all is not paid")

  local egg = session({ mons = { { species = "PICHU", isEgg = true, moves = {} } }, rows = {}, yes = {} })
  T.check(egg.shown[3] == EggTutor.TEXT.egg, "an Egg: its line")
  local ditto = session({ mons = { { species = "DITTO", moves = {} } }, rows = {}, yes = {} })
  T.check(ditto.shown[3]:find("no\nEGG moves", 1, true) ~= nil, "nothing to teach: its line")

  local free = session({ mons = { { species = "RAICHU", moves = {} } }, rows = { 1 }, yes = {},
    opts = { price = 0 } })
  T.eq(free.result, "SING", "free (the Tutor Master's row): taught with no question")
  T.eq(free.money, 5000, "and nothing paid")
  T.eq(free.shown[1], EggTutor.TEXT.which, "no hello")
end

-- With few badges: the hello says stronger moves need more; a Pokemon
-- whose moves are all too strong is told so.
do
  local strong = session({ mons = { { species = "RAICHU", moves = {} } }, rows = { 1 }, yes = { true },
    cap = function() return 60 end })
  T.eq(strong.shown[2], EggTutor.TEXT.more, "the hello's second box: more badges, stronger moves")
  T.eq(strong.result, "SING", "a move under the cap is taught")
  local saved = data
  data = function()
    local d = saved()
    d.pokemon.PICHU.eggMoves = { "OUTRAGE" }
    return d
  end
  local none = session({ mons = { { species = "RAICHU", moves = {} } }, rows = {}, yes = {},
    cap = function() return 60 end })
  data = saved
  T.check(join(none.shown):find("strong for now", 1, true) ~= nil, "only strong moves: come back with badges")
  local all = session({ mons = { { species = "RAICHU", moves = {} } }, rows = { 1 }, yes = { true },
    cap = function() return math.huge end })
  T.check(all.shown[2] ~= EggTutor.TEXT.more, "eight badges: no word about badges")
end

-- Not enough money: the line, nothing taught.
do
  local shownPoor
  local function run()
    local r = session({ mons = { { species = "RAICHU", moves = {} } }, rows = { 1 }, yes = { true },
      price = function() return 9000 end })
    shownPoor = r
  end
  run()
  T.eq(#shownPoor.learned, 0, "¥9,000 with ¥5,000: nothing taught")
  T.check(join(shownPoor.shown):find(EggTutor.TEXT.poor, 1, true) ~= nil, "You don't have enough money.")
end

-- Its scrolling menu is Gleaming UI's kit.ListBox when that mod is there
-- (docs/dev/screens-rest-plan.md, decision 5), its own copy when not.
do
  local Own = require("mods.gleaming_moveset.src.ListBox")
  local saved = Own.kit
  local made = nil
  local Kit = { new = function(_, o) made = o return { kit = true } end }
  Own.kit = function() return Kit end
  local made_box = Own.new(nil, { labels = { "CANCEL" } })
  T.check(made_box.kit == true and made and made.labels[1] == "CANCEL", "kit.ListBox draws it with Gleaming UI")
  Own.kit = function() return nil end
  local own_box = Own.new(nil, { labels = { "CANCEL" } })
  T.check(rawget(own_box, "kit") == nil and own_box.list ~= nil, "its own copy without it")
  Own.kit = saved
end

T.finish("gleaming_moveset egg tutor")
