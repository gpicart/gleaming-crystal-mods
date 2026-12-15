-- The pen's talks in the game (pull request 6): its visitors, its sign and
-- the honey tree.  The rules are src/Pen.lua's; this file gives them the
-- game's clock, progress, menus, money and battles.
--
--   PenTalk.install(mod, deps) -> PenTalk
--     deps: game(), today(), has(key) (an upgrade bought), ivs() (the
--     gleaming_ivs exports or nil)
--   PenTalk.update()            the arrivals due now (on entering the yard)
--   PenTalk.visitors(world)     Yard.apply's `visitors`
local base = (...):gsub("PenTalk$", "")
local Pen = require(base .. "Pen")
local Yard = require(base .. "Yard")
local ListBox = require(base .. "ListBox")
local PenView = require(base .. "PenView")
local PenScreens = require(base .. "PenScreens")

local PenTalk = {}
PenTalk.state = {}

PenTalk.TEXT = {
  visitor = "A wild %s is\nvisiting the pen!",
  shiny = "A wild %s is\nvisiting the pen!\fIts colour looks\nunusual...",
  left = "The %s went\nback to the wild.",
  sign = "GARDEN PEN\fWild #MON come\nto stay here, one\veach morning, day\vand night.\f%s",
  which = "Who may visit?",
  group = "%s:\f%s",
  locked = "Not yet.",
  tree = "A big tree. Its\nbark smells sweet.\fSpread some honey?",
  buy = "%s for\n¥%s. Spread it?",
  still = "The %s\nhas %d %s left.\fA new honey takes\nits place.\f",
  spread = "%s spread\nthe %s!\fRare #MON may\ncome to the pen!",
  group_spread = "%s spread\nthe %s!\fRare ones of its\ngroup may come!",
  poor = "You don't have\nenough money.",
  sign_short = "The garden pen:\nwho may visit.",
}

-- The list's names for the commons and the groups (Gleaming's, the
-- groups by what opens them).
PenTalk.COMMON_TITLES = { MORN = "Morning and day", NITE = "Night" }
PenTalk.GROUP_TITLES = {
  babies = "From the start", johto4 = "4 badges", johto8 = "8 badges", starters = "The Elite Four",
  kanto4 = "12 badges", kanto8 = "16 badges", red = "Red",
}

-- Names in lines of at most `width` letters, as a text box shows them:
-- the second line after \n, the others scrolled in with \v.
function PenTalk.lines(names, width)
  width = width or 18
  local lines, cur = {}, ""
  for i, nm in ipairs(names) do
    local piece = nm .. (i < #names and "," or "")
    if cur == "" then cur = piece
    elseif #cur + 1 + #piece <= width then cur = cur .. " " .. piece
    else lines[#lines + 1] = cur cur = piece end
  end
  if cur ~= "" then lines[#lines + 1] = cur end
  local out = lines[1] or ""
  for i = 2, #lines do out = out .. (i == 2 and "\n" or "\v") .. lines[i] end
  return out
end

function PenTalk.yen(n)
  local s = tostring(math.floor(n or 0))
  return (s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end

function PenTalk.install(mod, deps)
  local function game() return deps.game() end
  local function S() return require("src.script.gen2.Specials").shared end
  local store = mod.save

  local JOHTO = { "ZEPHYR", "HIVE", "PLAIN", "FOG", "STORM", "MINERAL", "GLACIER", "RISING" }
  local KANTO = { "BOULDER", "CASCADE", "THUNDER", "RAINBOW", "SOUL", "MARSH", "VOLCANO", "EARTH" }
  local function badges()
    local world = game() and game().world
    local ok, EngineFlags = pcall(require, "src.core.gen2.EngineFlags")
    if not (ok and world and world.engineFlag) then return 0 end
    local n = 0
    for _, list in ipairs({ JOHTO, KANTO }) do
      for _, b in ipairs(list) do
        local okId, id = pcall(EngineFlags.id, "ENGINE_" .. b .. "BADGE")
        if okId and id ~= nil and world:engineFlag(id) == true then n = n + 1 end
      end
    end
    return n
  end
  local function event(name)
    local g = game()
    local ok, FlagIds = pcall(require, "src.core.gen2.FlagIds")
    if not (ok and g and g.world and g.world.events) then return false end
    local okIds, ids = pcall(FlagIds.events, g.data and g.data.gen2Constants)
    local id = okIds and ids and ids[name]
    return id ~= nil and g.world.events:get(id) == true
  end
  local function hof()
    local save = game() and game().save
    local ok, HallOfFame = pcall(require, "src.core.gen2.HallOfFame")
    return ok and save ~= nil and HallOfFame.hasEntered and HallOfFame.hasEntered(save) and true or false
  end
  -- The Johto starter taken: Elm's ball's event.
  local function chosen()
    for species, ev in pairs({ CYNDAQUIL = "EVENT_GOT_CYNDAQUIL_FROM_ELM",
      TOTODILE = "EVENT_GOT_TOTODILE_FROM_ELM", CHIKORITA = "EVENT_GOT_CHIKORITA_FROM_ELM" }) do
      if event(ev) then return species end
    end
    return nil
  end
  local function progress() return { badges = badges(), hof = hof(), red = event("EVENT_BEAT_RED") } end
  local function reached() return Pen.reached(progress()) end
  local function now()
    local g = game()
    local okC, Clock = pcall(require, "src.core.gen2.Clock")
    local hour = okC and g and g.save and Clock.hour and Clock.hour(g.save) or 12
    return Pen.periodIndex(deps.today(), hour)
  end
  local function known(species)
    local g = game()
    return g and g.data and g.data.pokemon and g.data.pokemon[species] ~= nil
  end
  local function name(species)
    local g = game()
    local def = g and g.data and g.data.pokemon and g.data.pokemon[species]
    return (def and def.name) or tostring(species)
  end
  local function seen(species)
    local g = game()
    local dex = g and g.save and g.save.pokedex
    local function has(set) return type(set) == "table" and set[species] and true or false end
    return dex ~= nil and (has(dex.seen) or has(dex.caught))
  end

  function PenTalk.update()
    local g = game()
    if not (g and g.save and store) then return 0 end
    local tid = tonumber(g.save.player and g.save.player.id) or 0
    return Pen.update(store, now(), { tid = tid, odds = Pen.odds(deps.has), reached = reached(),
      chosen = chosen(), badges = badges(), known = known })
  end

  -- One arrival now, whatever the time (the debug tab's, pull request 12):
  -- the draw of a part of the day `index` (default: a random one).
  function PenTalk.arrival(index)
    local g = game()
    if not (g and g.save and store) then return nil end
    local tid = tonumber(g.save.player and g.save.player.id) or 0
    local v = Pen.draw(index or math.random(1, 1000000), { tid = tid, odds = Pen.odds(deps.has),
      reached = reached(), chosen = chosen(), badges = badges(), known = known })
    if not v then return nil end
    local r = Pen.record(store)
    r.count = (tonumber(r.count) or 0) + 1
    v.id = r.count
    Pen.arrive(r, v)
    Pen.save(store, r)
    return v
  end

  function PenTalk.visitors(world)
    local out = {}
    for _, v in ipairs(Pen.record(store).visitors) do
      local cell = Pen.CELLS[v.cell]
      local sprite = cell and world and world.breedmonSpriteDef and world:breedmonSpriteDef(v.species)
      if sprite then out[#out + 1] = { cell = cell, n = v.cell, sprite = sprite } end
    end
    return out
  end

  local function menu(vm, text, labels, money)
    local g = game()
    if not (g and g.stack) then return 0 end
    return ListBox.ask(g, S(), vm, text, labels, { money = money })
  end
  local function yesNo(vm, text)
    S().showRawHeld(vm, text)
    return coroutine.yield({ kind = "yesorno" }) and true or false
  end

  -- The screens' rows (src/PenView.lua): the commons, then each group.
  local function listRows(abilities)
    local honey = Pen.honey(store)
    local honeyed = {}
    local h = honey and Pen.HONEY_BY_KEY[honey.kind]
    for _, k in ipairs(h and h.groups or {}) do honeyed[k] = true end
    local function mons(list)
      local out = {}
      for _, id in ipairs(list) do out[#out + 1] = { species = id, seen = seen(id) } end
      return out
    end
    local rows = {
      { label = PenTalk.COMMON_TITLES.MORN, mons = mons(Pen.COMMON.MORN) },
      { label = PenTalk.COMMON_TITLES.NITE, mons = mons(Pen.COMMON.NITE) },
    }
    local open = reached()
    for _, grp in ipairs(Pen.GROUPS) do
      local list = {}
      for _, e in ipairs(Pen.groupList(grp, chosen())) do list[#list + 1] = e.species end
      local locked = not open[grp.key]
      rows[#rows + 1] = { label = PenTalk.GROUP_TITLES[grp.key] or grp.label, locked = locked, rare = true,
        hidden = (grp.hidden and abilities) or nil, honey = (honeyed[grp.key] and not locked) or nil,
        mons = locked and {} or mons(list) }
    end
    return rows
  end
  local function oddsLine()
    local odds = Pen.odds(deps.has)
    local line = ("Rare %d%%  Shiny 1/%d"):format(Pen.rareChance(odds, Pen.honey(store)), odds.shiny)
    return odds.label and (odds.label .. "  " .. line) or line
  end
  local function kit()
    local k = deps.kit and deps.kit()
    return (k and k.Draw and k.Palette and k.SmallFont) and k or nil
  end
  function PenTalk.listRows() return listRows(deps.abilities and deps.abilities()) end
  function PenTalk.oddsLine() return oddsLine() end

  -- The sign with Gleaming UI: its line, then Gleaming's list over the
  -- yard until A or B.
  local function signScreen(vm, g, k)
    vm:showRaw(PenTalk.TEXT.sign_short)
    S().block(vm, function(done)
      g.stack:push(PenScreens.list(g, k, { rows = PenTalk.listRows(), odds = oddsLine(), names = name,
        onClose = function() done(0) end }))
    end)
  end

  -- The sign: the chances, then the groups to look at.
  mod.commands:register(Yard.SIGN_COMMAND, function(ctx)
    local vm = ctx and ctx.vm
    if not (vm and game()) then return nil end
    local k = kit()
    if k and game().stack then signScreen(vm, game(), k) return nil end
    local honey = Pen.honey(store)
    vm:showRaw(PenTalk.TEXT.sign:format(Pen.oddsText(Pen.odds(deps.has), honey)))
    local open = reached()
    local rows = { { label = "MORN/DAY", list = Pen.COMMON.MORN }, { label = "NIGHT", list = Pen.COMMON.NITE } }
    for _, grp in ipairs(Pen.GROUPS) do
      local list = {}
      for _, e in ipairs(Pen.groupList(grp, chosen())) do list[#list + 1] = e.species end
      rows[#rows + 1] = { label = grp.label, list = list, locked = not open[grp.key] }
    end
    local labels = {}
    for i, r in ipairs(rows) do labels[i] = r.label end
    labels[#labels + 1] = "CANCEL"
    while true do
      local pick = menu(vm, PenTalk.TEXT.which, labels)
      local r = rows[pick]
      if not r then break end
      if r.locked then
        vm:showRaw(PenTalk.TEXT.locked)
      else
        local names = {}
        for i, id in ipairs(r.list) do names[i] = seen(id) and name(id) or "?????" end
        vm:showRaw(PenTalk.TEXT.group:format(r.label, PenTalk.lines(names)))
      end
    end
    return nil
  end)

  -- The tree's menu's rows (src/PenView.lua): every honey in order, the
  -- ones not open yet locked.
  function PenTalk.menuRows()
    local open = reached()
    local on = Pen.honey(store)
    local rows = {}
    for _, h in ipairs(Pen.HONEYS) do
      local r = { key = h.key, label = PenView.title(h.label), colour = h.colour, price = h.price,
        locked = not Pen.honeyOpen(h, open) or nil }
      if on and on.kind == h.key then r.left = on.left end
      if not h.groups then
        r.draws = PenView.FOOTER.any
      elseif not r.locked then
        local names = {}
        for _, e in ipairs(Pen.rarePool(open, chosen(), h.groups)) do
          names[#names + 1] = seen(e.species) and name(e.species) or "???"
        end
        r.draws = table.concat(names, ", ")
      end
      rows[#rows + 1] = r
    end
    return rows
  end

  -- The honey picked on the tree's menu (Gleaming's screen or the text
  -- box's list): nil for none.
  local function pickHoney(vm, g)
    local T = PenTalk.TEXT
    local k = kit()
    if k and g.stack then
      local key = S().block(vm, function(done)
        g.stack:push(PenScreens.menu(g, k, { rows = PenTalk.menuRows(),
          money = function() return tonumber(g.save.money) or 0 end,
          rare = Pen.rareChance(Pen.odds(deps.has), true),
          onClose = function(picked) done(picked or false) end }))
      end)
      return key and Pen.HONEY_BY_KEY[key] or nil
    end
    local list = Pen.honeysOpen(reached())
    local labels = {}
    for i, h in ipairs(list) do labels[i] = h.label end
    labels[#labels + 1] = "CANCEL"
    local pick = menu(vm, T.tree, labels, function() return tonumber(g.save.money) or 0 end)
    return list[pick]
  end

  -- The honey tree: a honey bought and spread.
  mod.commands:register(Yard.HONEY_COMMAND, function(ctx)
    local vm = ctx and ctx.vm
    local g = game()
    if not (vm and g and g.save) then return nil end
    local T = PenTalk.TEXT
    local honey = pickHoney(vm, g)
    if not honey then return nil end
    local q = T.buy:format(honey.label, PenTalk.yen(honey.price))
    local on = Pen.honey(store)
    if on then
      q = T.still:format(Pen.HONEY_BY_KEY[on.kind].label, on.left, on.left == 1 and "visit" or "visits") .. q
    end
    if not yesNo(vm, q) then return nil end
    local money = tonumber(g.save.money) or 0
    if money < honey.price then vm:showRaw(T.poor) return nil end
    g.save.money = money - honey.price
    Pen.spread(store, honey.key)
    local w = g.world
    if w and w.playSfxNamed then pcall(w.playSfxNamed, w, "Sfx_Transaction") end
    local player = tostring((g.save.player or {}).name or "YOU")
    vm:showRaw((honey.groups and T.group_spread or T.spread):format(player, honey.label))
    PenTalk.state.last = honey.key
    if PenTalk.onSpread then PenTalk.onSpread() end
    return nil
  end)

  -- A visitor: a wild battle.  Caught or beaten, it leaves.
  mod.commands:register(Yard.PEN_COMMAND, function(ctx, n)
    local vm = ctx and ctx.vm
    local g = game()
    local w = g and g.world
    if not (vm and g and w and w.startBattle) then return nil end
    local v = Pen.visitorAt(store, tonumber(n))
    if not v then return nil end
    vm:showRaw((v.shiny and PenTalk.TEXT.shiny or PenTalk.TEXT.visitor):format(name(v.species)))
    local mon = PenTalk.mon(g, v, Pen.odds(deps.has), deps.ivs and deps.ivs())
    if not mon then return nil end
    local outcome = S().block(vm, function(done)
      if not w:startBattle({ wild = mon }, function(result) done(result or "run") end) then done("none") end
    end)
    PenTalk.state.outcome = outcome
    PenTalk.backToMap(w, outcome)
    if outcome == "win" or outcome == "caught" then
      Pen.leave(store, v.cell)
      PenTalk.state.left = v.species
      local objects = w.map and w.map.def and w.map.def.objects or {}
      for i, obj in ipairs(objects) do
        if obj.penCell == v.cell then pcall(w.disappearObject, w, i + 1) end
      end
    end
    return nil
  end)
  return PenTalk
end

-- After a battle started from a mod command (not a script's
-- `reloadmapafterbattle`), the map's song again: nothing else plays it, so
-- the yard stayed silent.  A lost battle warps to a Pokemon Center, which
-- plays its own.
function PenTalk.backToMap(w, outcome)
  if outcome == "lose" or outcome == "none" then return false end
  if not (w and w.playMapMusic) then return false end
  return pcall(w.playMapMusic, w) and true or false
end

-- The visitor's battle mon: `perfect` stats at the best (IVs 31 with
-- Gleaming IVs, else DVs 15), shiny as it arrived.  Without Gleaming IVs a
-- shiny one has Crystal's shiny DVs (Attack 15, the rest 10): the perfect
-- ones are for the others.
function PenTalk.mon(g, v, odds, ivs)
  local Mon = require("src.battle.gen2.Mon")
  local ok, mon = pcall(Mon.new, g.data, v.species, v.level, {})
  if not (ok and mon) then return nil end
  local stats = { "hp", "attack", "defense", "speed", "specialAttack", "specialDefense" }
  local function pickStats(n)
    local open, out = {}, {}
    for _, k in ipairs(stats) do open[#open + 1] = k end
    for _ = 1, math.min(#open, n) do
      out[#out + 1] = table.remove(open, math.random(#open))
    end
    return out
  end
  if ivs and ivs.get and ivs.set then
    local cur = ivs.get(mon) or {}
    for _, k in ipairs(pickStats(odds.perfect)) do cur[k] = ivs.MAX or 31 end
    pcall(ivs.set, mon, cur, g.data)
    if ivs.setShiny then pcall(ivs.setShiny, mon, v.shiny and true or false, g.data) end
  else
    -- Crystal's four DVs (HP follows from them): a shiny has Attack 15 and
    -- the rest 10; the others `perfect` of the four at 15 (all four from 4).
    local dvs = { attack = 15, defense = 10, speed = 10, special = 10 }
    if not v.shiny then
      dvs = Mon.randomDVs()
      dvs.hp = nil
      local four = { "attack", "defense", "speed", "special" }
      for _ = 1, math.min(4, odds.perfect) do dvs[table.remove(four, math.random(#four))] = 15 end
    end
    mon.dvs = dvs
    mon.shiny = v.shiny and true or false
  end
  -- Red's group comes with its hidden ability (read by Gleaming
  -- Abilities; nothing without it).
  if v.hidden then mon.abilitySlot = 3 end
  if Mon.refreshStats then pcall(Mon.refreshStats, mon, g.data) end
  mon.hp = mon.maxHp or mon.hp
  return mon
end

return PenTalk
