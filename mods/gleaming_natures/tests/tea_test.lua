-- Gleaming Natures, PR 3 (docs/dev/natures-plan.md): the mint tea lady.
-- Her place in the Flower Shop (added once), her menus, her lines' width,
-- and the talk itself with a script VM stand-in: a cup, the nature it
-- already has (free), B at each step (nothing charged), an Egg, too little
-- money, another's lines and Gleaming Comforts' price.
--
-- No ROM: the map and the species are typed below.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Tea = require("mods.gleaming_natures.src.Tea")
local Natures = require("mods.gleaming_natures.src.Natures")

-- ---------------------------------------------------------- the menus

T.eq(#Tea.RAISE_LABELS, 5, "five stats to bring out")
T.eq(table.concat(Tea.natureRow(1), ","), "Hardy,Lonely,Brave,Adamant,Naughty", "Attack's row")
T.eq(table.concat(Tea.natureRow(3), ","), "Timid,Hasty,Serious,Jolly,Naive", "Speed's row")
local labels = Tea.natureLabels(1)
T.eq(labels[1], "HARDY", "the neutral one lowers nothing")
T.eq(labels[4], "ADAMANT  -SPA", "Adamant lowers Sp. Atk")
T.eq(Tea.natureLabels(3)[1], "TIMID    -ATK", "Timid lowers Attack")
local widest = 0
for row = 1, 5 do
  for _, l in ipairs(Tea.natureLabels(row)) do widest = math.max(widest, #l) end
end
T.check(widest <= 16, "every row fits a box on the right (" .. widest .. ")")

-- ---------------------------------------------------------- the lines

local function glyphs(s) return #(s:gsub("\195\169", "e"):gsub("\194\165", "Y"):gsub("\226\128\166", ".")) end
for key, text in pairs(Tea.TEXT) do
  local filled = Tea.line(key, { PRICE = "1,000", NAME = "NNNNNNNNNN", NATURE = "ADAMANT" })
  for line in (filled .. "\n"):gmatch("([^\n\v\f]*)[\n\v\f]") do
    T.check(glyphs(line) <= 18, key .. " fits the text box: " .. line)
  end
  T.check(text ~= "", key)
end
T.eq(Tea.line("hello", { PRICE = Tea.thousands(500) }):find("¥500", 1, true) ~= nil, true, "the price said")
T.eq(Tea.line("bye", nil, { bye = "Later!" }), "Later!", "another's line takes her place")
T.eq(Tea.line("raise", nil, { bye = "Later!" }), Tea.TEXT.raise, "her lines where the other has none")

-- ---------------------------------------------------------- the map

do
  local data = { gen2Maps = { GOLDENROD_FLOWER_SHOP = { objects = {
    { sprite = "SPRITE_TEACHER", x = 2, y = 4, index = 1 }, { sprite = "SPRITE_LASS", x = 5, y = 6, index = 2 },
  } } } }
  T.check(Tea.apply(data), "she is added")
  T.check(Tea.apply(data), "a second time")
  local objects = data.gen2Maps.GOLDENROD_FLOWER_SHOP.objects
  T.eq(#objects, 3, "once")
  local o = objects[3]
  T.eq(o.x .. "," .. o.y, "4,1", "between the back wall's flower boxes")
  T.eq(o.sprite, "SPRITE_GRANNY", "Crystal's granny")
  T.eq(o.index, 3, "after the shop's own people")
  T.eq(o.scriptKey, Tea.SCRIPT, "her script")
  T.eq(data.gen2Scripts[Tea.SCRIPT][3].verb, Tea.TALK, "which runs the talk")
  T.check(not Tea.apply({ gen2Maps = {} }), "no Flower Shop, no lady")
end

-- ---------------------------------------------------------- the talk

-- A stand-in for the script VM: the lines shown, the party pick, the menus
-- (ListBox.ask goes through S.block) and YES / NO (a coroutine yield).
local function talk(steps, opts)
  opts = opts or {}
  local shown = {}
  local mon = opts.mon or { species = "EEVEE", dvs = { attack = 10, defense = 10, speed = 10, special = 10 } }
  if mon.dvs and opts.nature then Natures.write(mon.dvs, Natures.indexes(opts.nature)) end
  local player = { money = opts.money or 3000 }
  local answers = {}
  for _, a in ipairs(steps) do answers[#answers + 1] = a end
  local function nextAnswer() return table.remove(answers, 1) end
  local S = {
    showRawHeld = function(_, text) shown[#shown + 1] = text end,
    selectMon = function() local a = nextAnswer() if a then return 1, mon end return nil end,
    block = function() return nextAnswer() end,
  }
  local vm = { showRaw = function(_, text) shown[#shown + 1] = text end }
  local game = { data = { pokemon = { EEVEE = { name = "EEVEE" } } }, save = { player = player }, stack = {} }
  local sounds = {}
  local deps = {
    game = game, S = S, price = opts.price,
    get = function(m) return Natures.name(m.dvs) end,
    set = function(m, name) Natures.write(m.dvs, Natures.indexes(name)) return Natures.name(m.dvs) end,
    sfx = function(name) sounds[#sounds + 1] = name end,
  }
  local co = coroutine.create(function() return Tea.run(deps, vm, opts.run) end)
  local ok, out = coroutine.resume(co)
  while ok and coroutine.status(co) == "suspended" do ok, out = coroutine.resume(co, nextAnswer()) end
  T.check(ok, "the talk ran: " .. tostring(out))
  return out, player.money, mon, shown, sounds
end

do
  -- YES, the Eevee, SPEED, JOLLY.
  local result, money, mon, shown, sounds = talk({ true, true, 3, 4 }, { nature = "Hardy" })
  T.eq(result, "changed", "a cup")
  T.eq(Natures.name(mon.dvs), "Jolly", "Jolly now")
  T.eq(money, 2500, "for ¥500")
  T.eq(sounds[1], "Sfx_Transaction", "with the till's sound")
  T.check(shown[#shown]:find("JOLLY", 1, true) ~= nil, "she says it: " .. shown[#shown])

  result, money, mon = talk({ true, true, 3, 4 }, { nature = "Jolly" })
  T.eq(result, "same", "the nature it has")
  T.eq(money .. " " .. Natures.name(mon.dvs), "3000 Jolly", "is free and changes nothing")

  T.eq((talk({ false })), "no", "NO: nothing")
  local steps = { { true, false }, { true, true, 0 }, { true, true, 3, 0 } }
  for i, s in ipairs(steps) do
    result, money, mon = talk(s, { nature = "Hardy" })
    T.eq(result .. " " .. money .. " " .. Natures.name(mon.dvs), "none 3000 Hardy",
      "B at step " .. i .. ": nothing charged")
  end

  result, money = talk({ true, true }, { mon = { species = "EEVEE", isEgg = true, dvs = {} } })
  T.eq(result .. " " .. money, "egg 3000", "an Egg drinks no tea")

  result, money, mon = talk({ true }, { money = 300, nature = "Hardy" })
  T.eq(result .. " " .. money .. " " .. Natures.name(mon.dvs), "poor 300 Hardy", "too little money")

  local his = { nature = "Hardy", run = { lines = { serve = "Down the hatch!" } } }
  local _
  result, _, mon, shown = talk({ true, true, 1, 4 }, his)
  T.eq(result .. " " .. Natures.name(mon.dvs), "changed Adamant", "another's talk, the same rules")
  local said = false
  for _, s in ipairs(shown) do if s == "Down the hatch!" then said = true end end
  T.check(said, "in his words")

  _, money = talk({ true, true, 1, 4 }, { nature = "Hardy", price = function(n) return n / 2 end })
  T.eq(money, 2750, "CASUAL's half price")
end

-- Its scrolling menu is Gleaming UI's kit.ListBox when that mod is there
-- (docs/dev/screens-rest-plan.md, decision 5), its own copy when not.
do
  local Own = require("mods.gleaming_natures.src.ListBox")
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

T.finish("gleaming_natures tea")
