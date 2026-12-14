-- The weekly cup in the game (docs/dev/casual-cup-shiny-plan.md, part 1):
-- the steward put in the Indigo Plateau's Pokemon Center from the Hall of
-- Fame on, his script, and his talk (src/cup/Steward.lua) on the game's
-- menus and party screen; the battles (World:startBattle as the Battle
-- Tower's: no black-out, no money, no experience), INVERSE's chart, the
-- rival and the prizes.
--
-- `deps` (main.lua): game(), store() (the mod's save), exportsOf(id),
-- Patch, warn(msg), S (the engine's shared specials), Mon, Points, Copy
-- (src/annex/Copy.lua), sets() (the Hall's pool), R (src/Rules.lua).
-- Answers the exports: Cup, Steward, day(), open(), record(),
-- saveRecord(r), rule().
local Cup = require((...):gsub("Install$", "Cup"))
local Steward = require((...):gsub("Install$", "Steward"))
local Teams = require((...):gsub("Install$", "Teams"))

local Install = {}

Install.MEMBER = "GLEAMING_CUP"
-- The rival's team: Gleaming Rivals' last meeting.
Install.KRIS_MEETING = 8
-- 18 glyphs a line.
Install.KRIS = {
  before = "{PLAYER}! I signed\nup too. Same rule\vfor both of us!",
  win = "Aww... You're\nreally good!",
  loss = "Yes! This week's\nCUP is mine!",
}
-- Cap's and Laser's, Gleaming Crystal's cup lines.
Install.LINES = {
  kris = Install.KRIS,
  cap = {
    before = "Ha! Didn't see me\ncoming, huh?\fSame rule for me.\nNo excuses!",
    win = "Aw, man!\nDon't tell LASER!",
    loss = "Ha! The CUP's\nmine this week!",
  },
  laser = {
    before = "You again.\fThe steward let me\nin. Same rule as\vyou. Let's go.",
    win = "Tch. Fine. Keep\nyour little CUP.",
    loss = "Told you. Smell\nya later!",
  },
}

-- The chart turned around: super effective is not very effective, not very
-- effective and no effect are super effective.
function Install.inverse(matchups)
  local out = {}
  for i, row in ipairs(matchups or {}) do
    local m = row.multiplier
    if m == 20 then m = 5 elseif m == 5 or m == 0 then m = 20 end
    local copy = {}
    for k, v in pairs(row) do copy[k] = v end
    copy.multiplier = m
    out[i] = copy
  end
  return out
end

local function sprite(d)
  local sprites = d and (rawget(d, "gen2Sprites") or d.sprites) or {}
  for _, s in ipairs(Steward.SPRITES) do
    if sprites[s] then return s end
  end
  return nil
end

function Install.install(mod, deps)
  local S, Mon = deps.S, deps.Mon
  local function game() return deps.game() end
  local function world() local g = game(); return g and g.world end
  local function day() return Cup.today(deps.exportsOf("gleaming_clock")) end
  local function open()
    local g = game()
    local save = g and g.save
    local okH, HallOfFame = pcall(require, "src.core.gen2.HallOfFame")
    return okH and save ~= nil and HallOfFame.hasEntered(save) and true or false
  end

  -- The steward in the Center's list (or out of it), and his script.
  local function place(mapId)
    local g = game()
    local d = g and g.data
    local maps = d and d.gen2Maps
    if mapId ~= Steward.MAP or type(maps) ~= "table" then return false end
    d.gen2Scripts = d.gen2Scripts or {}
    d.gen2Scripts[Steward.SCRIPT] = Steward.script()
    return Steward.place(maps[Steward.MAP], sprite(d), open())
  end
  local okW, World = pcall(require, "src.world.gen2.World")
  if okW and type(World) == "table" then
    deps.Patch.wrap(World, "setMap", "gleaming_frontier.cup", function(original, self, mapId, ...)
      local g = game()
      if g and self == g.world then
        local ok, err = pcall(place, mapId)
        if not ok then deps.warn("the cup's steward: " .. tostring(err)) end
      end
      return original(self, mapId, ...)
    end)
  end
  -- A save loaded in the Center: the map was set before the mod had the game.
  mod.events:on("game.ready", function()
    local w = world()
    local map = w and w.map
    if map and map.id == Steward.MAP and w.rebuildPeople then
      local ok, changed = pcall(place, map.id)
      if ok and changed then pcall(w.rebuildPeople, w) end
    end
  end)

  -- The rivals' names for the finals' lines in RESULTS (Gleaming Rivals).
  local function rivalNames()
    local r = deps.exportsOf("gleaming_rivals")
    local g = game()
    local save = g and g.save
    if not (r and r.Kris and r.Kris.who and save) then return nil end
    local ok, who = pcall(r.Kris.who, save.player and save.player.gender)
    local out = { kris = ok and type(who) == "table" and who.name or nil }
    if type(r.rivalBoss) == "function" then
      for _, key in ipairs({ "cap", "laser" }) do
        local okB, b = pcall(r.rivalBoss, key)
        if okB and type(b) == "table" then out[key] = b.name end
      end
    end
    return out
  end

  local function trainerId()
    local g = game()
    local p = g and g.save and g.save.player
    return type(p) == "table" and tonumber(p.id) or 0
  end
  local function playerName()
    local g = game()
    local p = g and g.save and g.save.player
    return type(p) == "table" and p.name or "YOU"
  end
  local function say(vm, text)
    vm:showRaw((text:gsub("{PLAYER}", function() return playerName() end)))
  end
  -- The week's rule, or the debug tab's.
  local debugRule
  local function rule()
    return debugRule or Cup.rule(day())
  end
  local debugRival
  local function rivals()
    local r = deps.exportsOf("gleaming_rivals")
    if r and type(r.member) == "function" and r.KrisTrainer and r.KrisTrainer.classFor then return r end
    return nil
  end
  local function rivalIn()
    if debugRival ~= nil then return debugRival and rivals() ~= nil end
    return rivals() ~= nil and Cup.rivalWeek(day())
  end
  -- Cap's and Laser's last story battles won: they join the turn.
  local function retired()
    local r = rivals()
    if not (r and type(r.retired) == "function" and type(r.rivalBoss) == "function") then return false end
    local ok, yes = pcall(r.retired)
    return ok and yes == true
  end
  local function rivalKey() return Cup.rivalOf(Cup.record(deps.store()), retired()) end

  local function copyEnv()
    local g = game()
    return { data = g.data, Mon = Mon, evs = deps.exportsOf("gleaming_evs"),
      abilities = deps.exportsOf("gleaming_abilities") }
  end
  -- A pick as a Pokemon at level 50: a set trained by `share`, or a first
  -- stage with the moves it knows at that level.
  local function build(pick, share)
    local env = copyEnv()
    if pick.set then return deps.Copy.foe(pick.set, Cup.LEVEL, share, env) end
    return Mon.new(env.data, pick.species, Cup.LEVEL, { dvs = deps.Copy.dvs(share) })
  end

  -- A roster trainer of Crystal's Battle Tower, with its own lines.
  local function towerTrainer(rand)
    local g = game()
    local BattleTowerText = require("src.script.gen2.BattleTowerText")
    local roster = require("src.core.gen2.BattleTower").roster(g.data)
    local list = roster and roster.trainers or {}
    local index = #list > 0 and rand(#list) + 1 or nil
    local t = index and list[index] or { name = "ALEX", classId = "COOLTRAINERM" }
    local line = 0
    if roster and roster.text and index then
      local set = BattleTowerText.set(roster.text, t)
      if set and set.mask then line = BattleTowerText.roll(set, function(m) return rand(m) + 1 end) end
    end
    local function lineOf(kind)
      local ok, text = pcall(BattleTowerText.pick, roster, index, kind, line)
      if ok and type(text) == "string" then return (text:gsub("{DONE}", ""):gsub("{PROMPT}", "")) end
      return nil
    end
    local classes = g.data.trainers and g.data.trainers.classes or {}
    local class = classes[t.classId] or {}
    local className = class.name or t.classId
    return {
      class = class.index or t.class, classId = t.classId, className = className, memberId = Install.MEMBER,
      name = className and (className .. " " .. t.name) or t.name, trainerName = t.name,
      baseMoney = 0, attributes = class.attributes, items = {},
      winText = lineOf(BattleTowerText.LOSS) or Cup.TEXT.win,
      lossText = lineOf(BattleTowerText.WIN) or Cup.TEXT.loss,
    }, lineOf(BattleTowerText.INTRO)
  end

  -- The rival's member: Kris (Chris) by their last meeting, Cap or Laser
  -- by their last story battle.
  local function rivalMember(r, key)
    if key == "kris" then return r.member(Install.KRIS_MEETING) end
    local ok, b = pcall(r.rivalBoss, key)
    return ok and b and { classId = b.classId, member = b.id } or nil
  end
  local function rivalNameOf(r, g, key, rec)
    if key == "kris" then
      return r.Kris and r.Kris.who and r.Kris.who(g.save.player and g.save.player.gender).name or "KRIS"
    end
    local first = rec.trainers and rec.trainers[1]
    return first and first.name or key:upper()
  end
  -- The rival's trainer record and their last team's species.
  local function rivalTrainer(key)
    local r = rivals()
    local g = game()
    if not (r and g) then return nil end
    local m = rivalMember(r, key)
    local classes = g.data.trainers and g.data.trainers.classes or {}
    local rec = m and classes[m.classId]
    if not rec then return nil end
    local own = {}
    for i, t in ipairs(rec.trainers or {}) do
      if t.id == m.member or i == m.member then
        for _, row in ipairs(t.party or {}) do own[#own + 1] = row.species end
      end
    end
    local name = rivalNameOf(r, g, key, rec)
    local lines = Install.LINES[key] or Install.KRIS
    return {
      class = rec.index, classId = m.classId, className = rec.name, memberId = Install.MEMBER,
      name = rec.name and (rec.name .. " " .. name) or name, trainerName = name,
      baseMoney = 0, attributes = rec.attributes, items = {},
      winText = lines.win, lossText = lines.loss,
    }, own
  end

  -- The final's rival dressed: Kris's nicknames and abilities; Cap's and
  -- Laser's nicknames on the species they share.
  local function dressFinal(foes, key)
    local r = rivals()
    if not r then return end
    if key == "kris" then
      if r.KrisTrainer and r.KrisTrainer.dress then
        pcall(r.KrisTrainer.dress, foes, deps.exportsOf("gleaming_abilities"))
      end
      return
    end
    if type(r.rivalBoss) ~= "function" then return end
    local ok, b = pcall(r.rivalBoss, key)
    local names = ok and b and b.nicknames or {}
    for _, mon in ipairs(foes) do mon.nickname = names[mon.species] or mon.nickname end
  end

  local function fight(vm, w, n, ruleNow, mons, shared, final, key)
    local g = game()
    local rand = deps.R.rng(Cup.week(day()) + 1, trainerId() % 65536, n, 2804)
    local pokemon = g.data.pokemon or {}
    local trainer, intro, picks
    if final then
      local own
      trainer, own = rivalTrainer(key or "kris")
      if trainer then
        picks = Teams.rival(ruleNow, own, deps.sets(), pokemon, rand, shared)
      end
    end
    if not trainer then
      trainer, intro = towerTrainer(rand)
      picks = Teams.foe(ruleNow, n, deps.sets(), pokemon, rand, shared)
    end
    local foes = {}
    for _, p in ipairs(picks) do
      local mon = build(p, Teams.SHARE[n] or 1)
      if mon then foes[#foes + 1] = mon end
    end
    if final then dressFinal(foes, key or "kris") end
    local mine = {}
    for _, mon in ipairs(mons) do
      local copy = deps.Copy.entrant(mon, Cup.LEVEL, copyEnv())
      if copy then mine[#mine + 1] = copy end
    end
    if ruleNow == "NO_ITEMS" then
      for _, m in ipairs(mine) do m.item = nil end
      for _, m in ipairs(foes) do m.item = nil end
    end
    if #mine == 0 or #foes == 0 then return "lose" end
    if intro then say(vm, intro) end
    trainer.party = foes
    local chart = g.data.type_chart
    local saved = chart and chart.matchups
    if ruleNow == "INVERSE" and chart then chart.matchups = Install.inverse(saved) end
    local ok, outcome = pcall(S.block, vm, function(done)
      if not w:startBattle({ battleTower = true, party = mine, trainer = trainer },
        function(result) done(result or "lose") end) then done("lose") end
    end)
    if chart then chart.matchups = saved end
    if not ok then error(outcome, 0) end
    return outcome
  end

  -- The six RENTAL Pokemon of the week (the same all week).
  local function rentals()
    local g = game()
    local rand = deps.R.rng(Cup.week(day()) + 1, trainerId() % 65536, 6, 2804)
    local out = {}
    for _, p in ipairs(Teams.rentals(deps.sets(), rand)) do
      local mon = build(p, Teams.RENTAL_SHARE)
      if mon then
        if Mon.stampOT then pcall(Mon.stampOT, g.save, mon) end
        out[#out + 1] = mon
      end
    end
    return out
  end

  local function goldCap()
    local ivs = deps.exportsOf("gleaming_ivs")
    local id = ivs and ivs.GOLD_CAP
    local g = game()
    local def = id and g.data.items and g.data.items[id]
    if not def then return nil end
    local Bag = require("src.inventory.Bag")
    if not Bag.add(g.save, id, 1, g.data) and Bag.pcAdd then Bag.pcAdd(g.save, id, 1, g.data) end
    return def.name or id
  end

  mod.commands:register(Steward.VERB, function(ctx)
    local vm = ctx and ctx.vm
    local g, w = game(), world()
    if not (vm and w and g.save) then return nil end
    local Breeding = require("src.core.gen2.Breeding")
    local h = S.hooks and S.hooks(vm) or {}
    local inFinal = rivalIn()
    local who = inFinal and rivalKey() or nil
    local isRetired = retired()
    Steward.scene({
      say = function(text) say(vm, text) end,
      -- B on the menu is CANCEL.
      menu = function(text, labels)
        local width = 0
        for _, l in ipairs(labels) do width = math.max(width, #l) end
        local header = { left = 0, top = 0, right = width + 3, bottom = #labels * 2 + 1,
          dataFlags = 0x80, cursor = 1, items = labels }
        vm:showRaw(text, true)
        return tonumber(S.block(vm, function(done) w:openScriptMenu(header, "vertical", done) end)) or 0
      end,
      pick = function(list)
        local slot = S.block(vm, function(done)
          if not list then
            if not w:selectPartyMon("choose", function(index) done(index or false) end) then done(false) end
            return
          end
          local finished = false
          local function finish(index)
            if finished then return end
            finished = true
            g.stack:pop()
            done(index or false)
          end
          local ok = pcall(require("src.ui.Screens").push, g, "Gen2PartyMenu", {
            save = g.save, party = list, prompt = "choose",
            onChoose = function(index) finish(index) end,
            onCancel = function() finish(nil) end,
          })
          if not ok then done(false) end
        end)
        return slot or nil
      end,
      party = g.save.party or {},
      pokemon = g.data and g.data.pokemon or {},
      name = function(m) return Mon.displayName(m) end,
      egg = function(m) return Breeding.isEgg(m) end,
      store = deps.store(),
      day = day(),
      rule = rule(),
      rivalNames = rivalNames(),
      rivalIn = inFinal,
      rivalKey = who,
      rivalBefore = who and (Install.LINES[who] or Install.KRIS).before or nil,
      fought = function() Cup.fought(deps.store(), who, isRetired) end,
      rentals = rentals,
      fight = function(n, ruleNow, mons, shared, final)
        if n == 1 and h.writeSave then pcall(h.writeSave) end
        return fight(vm, w, n, ruleNow, mons, shared, final, who)
      end,
      give = function(bp) return deps.Points.give(deps.store(), bp) end,
      goldCap = goldCap,
    })
    return nil
  end)

  -- The debug tab's: the week's rule picked (nil: the calendar's), the
  -- rival forced in or out (nil: every other week).
  local debug = {
    rule = rule,
    setRule = function(r) debugRule = r end,
    debugRule = function() return debugRule end,
    rivalIn = rivalIn,
    rivalKey = rivalKey,
    setRival = function(v) debugRival = v end,
    debugRival = function() return debugRival end,
    clearEntry = function()
      local r = Cup.record(deps.store())
      r.week = nil
      Cup.save(deps.store(), r)
    end,
  }

  return {
    Cup = Cup, Steward = Steward, day = day, open = open,
    record = function() return Cup.record(deps.store()) end,
    saveRecord = function(r) Cup.save(deps.store(), r) end,
    rule = rule, Teams = Teams, debug = debug, inverse = Install.inverse,
  }
end

return Install
