-- The weekly cup in the real game: the steward in the Indigo Plateau's
-- Pokemon Center from the Hall of Fame on, the week's rule, the entry
-- picked on the party screen and checked, RESULTS (pull request 1); the
-- three battles at level 50 on copies, INVERSE's chart, NO ITEMS, RENTAL,
-- the rival in the final, the prizes (pull request 2).
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> \
--   DRIVER_MODS="gleaming_frontier gleaming_ivs gleaming_rivals" \
--     tools/driver.sh mods/gleaming_frontier/tests/drivers/cup.lua
--
-- Without gleaming_ivs the cup pays 16 BP more instead of the GOLD CAP;
-- without gleaming_rivals the final is a Battle Tower trainer.
--
-- Shots in SHOT_DIR (cup-*.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")

return function(game)
  io.stdout:setvbuf("line")
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[cup] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function shot(name) U.still(game, ("%s/cup-%s.png"):format(out, name)) end
  local function tap(btn, n) U.tap(game, btn); U.wait(n or 20) end

  U.wait(60)
  local world, data = game.world, game.data
  local ex = game.mods and game.mods.exports and game.mods.exports.gleaming_frontier
  if not ok(ex and ex.Cup, "the mod's cup exports") then love.event.quit(1) return end
  local Cup, Steward = ex.Cup.Cup, ex.Cup.Steward

  -- The day: a week of each rule on demand.
  local monday = Cup.civilDays(2026, 12, 14)
  local function weekOf(rule)
    for i = 0, 4 do if Cup.rule(monday + 7 * i) == rule then return monday + 7 * i end end
  end
  local today = weekOf("LITTLE")
  Cup.today = function() return today end
  local last
  local scene = Steward.scene
  Steward.scene = function(env) last = { scene(env) }; return last[1], last[2] end

  local function new(species, level, item)
    local m = Mon.new(data, species, level, { item = item })
    Mon.stampOT(game.save, m)
    return m
  end
  game.save.party = { new("PICHU", 30), new("MAREEP", 30), new("FLAAFFY", 30), new("GEODUDE", 30),
    new("MAGNEMITE", 30) }

  local function enter(fresh)
    world:warpToMapId(Steward.MAP, Steward.X, Steward.Y + 1, "up")
    U.wait(150)
    if fresh then shot(fresh) end
  end
  local function steward()
    for _, npc in ipairs(world.npcs or {}) do
      if npc.def and npc.def.gleamingFrontier == "cup" then return npc end
    end
  end

  -- Before the Hall of Fame: no steward.
  game.save.hallOfFame = nil
  enter()
  ok(steward() == nil, "no steward before the Hall of Fame")
  game.save.hallOfFame = { entered = true, count = 1, teams = {} }
  enter("centro")
  ok(steward() ~= nil, "the steward after the Hall of Fame")

  -- Talk.  Steps: { "menu", n, shot } / { "pick", n, shot }: A through the
  -- text until the menu (the party screen) is up, then n rows down and A;
  -- { "text", shot }: A through until the box shows `shot`'s page (taken
  -- after `n` A presses, { "text", shot, n }).
  local function screen(kind)
    local t = game.stack and game.stack:top()
    if not t then return nil end
    if kind == "menu" and t.header and t.style then return t end
    if kind == "pick" and t.party and t.icons ~= nil then return t end
    if kind == "pick" and t.party and t.header == nil and t ~= game.overworld then return t end
  end
  local function untilScreen(kind)
    for _ = 1, 40 do
      if screen(kind) then return true end
      tap("a", 25)
    end
    return false
  end
  local function talk(steps)
    last = nil
    tap("a", 60)
    for _, step in ipairs(steps) do
      if step[1] == "text" then
        for _ = 1, step[3] or 0 do tap("a", 60) end
        U.wait(60)
        shot(step[2])
      else
        ok(untilScreen(step[1]), "the %s is up", step[1])
        U.wait(20)
        -- The party screen keeps its cursor: from the top each time.
        local t = screen(step[1])
        if step[1] == "pick" and t and t.index then t.index = 1 end
        for _ = 1, step[2] do tap("down", 8) end
        if step[3] then shot(step[3]) end
        tap("a", 40)
      end
    end
    for _ = 1, 40 do
      if last then break end
      tap("a", 25)
    end
    U.wait(30)
  end
  -- Flaaffy is refused (LITTLE).
  talk({ { "menu", 0 }, { "pick", 0 }, { "pick", 2 }, { "pick", 3 }, { "text", "rechazo", 1 } })
  ok(last and last[1] == "refused", "Flaaffy is refused (%s)", tostring(last and last[1]))
  ok(not Cup.entered(ex.Cup.record(), today), "a refused entry is not spent")
  -- RESULTS with a cup won.
  local r = ex.Cup.record()
  r.wins, r.byRule.LITTLE = 1, 1
  ex.Cup.saveRecord(r)
  talk({ { "menu", 1, "resultados-menu" }, { "text", "resultados", 1 } })
  ok(last and last[1] == "results", "RESULTS (%s)", tostring(last and last[1]))
  -- A MONOTYPE week's greeting.
  today = weekOf("MONOTYPE")
  talk({ { "text", "mono-saludo", 1 }, { "menu", 2 } })
  ok(last and last[1] == "later", "CANCEL (%s)", tostring(last and last[1]))

  -- ---------------------------------------------------------- the battles
  local cupEx = ex.Cup
  local debug = cupEx.debug
  local function idle()
    return not world:scriptRunning() and game.stack:top() == game.overworld
  end
  -- Talks to the steward and plays the cup through: ENTER, `picks` (slots
  -- of the list shown), each battle won or lost by `wins[n]`.  Answers
  -- what the battles saw.
  local function cup(picks, wins, tag)
    debug.clearEntry()
    last = nil
    local seen = { battles = {} }
    local p = 0
    local current
    tap("a", 30)
    for _ = 1, 40000 do
      local top = game.stack:top()
      local b = type(top) == "table" and rawget(top, "battle")
      if type(b) ~= "table" or type(b.enemy) ~= "table" then b = nil end
      if b and b ~= current then
        current = b
        local t = b.trainer or {}
        local rec = { classId = t.classId, foes = {}, mine = {}, win = wins[#seen.battles + 1] ~= false }
        for i, m in ipairs(b.enemyParty or {}) do rec.foes[i] = { m.species, m.level, m.item } end
        for i, m in ipairs(b.party or {}) do rec.mine[i] = { m.species, m.level, m.item } end
        local chart = game.data.type_chart and game.data.type_chart.matchups or {}
        for _, row in ipairs(chart) do
          if row.attacker == "FIRE" and row.defender == "GRASS" then rec.fireGrass = row.multiplier end
        end
        seen.battles[#seen.battles + 1] = rec
        if rec.win then
          for _, m in ipairs(b.enemyParty or {}) do m.moves = { { id = "SPLASH", pp = 40, maxPp = 40 } } end
        end
        U.wait(90)
        shot(tag .. "-batalla" .. #seen.battles)
      end
      local rec = seen.battles[#seen.battles]
      local live = world.battleActive and current or nil
      if live and rec then
        local mon = rec.win and live.enemy or live.player
        if type(mon) == "table" and (mon.hp or 0) > 1 then mon.hp = 1 end
        -- Losing, the bench is down already: the first faint ends it.
        if not rec.win then
          for _, own in ipairs(live.party or {}) do
            if type(own) == "table" and own ~= live.player then own.hp = 0 end
          end
        end
        if rec.win then
          for _, own in ipairs(live.party or {}) do
            if type(own) == "table" and own.maxHp then own.hp = own.maxHp end
          end
        end
      end
      local t = not world.battleActive and screen("pick")
      if t and not b then
        p = p + 1
        t.index = picks[p] or 1
        U.wait(10)
        tap("a", 30)
      elseif not world.battleActive and screen("menu") and not b then
        tap("a", 30)
      else
        if last and idle() then break end
        if b then
          U.tap(game, "left")
          U.tap(game, "up")
        end
        U.tap(game, (current and not b and world.battleActive) and "b" or "a")
        U.wait(3)
      end
    end
    U.wait(30)
    return seen
  end
  local function count(id)
    local v = game.save.inventory and game.save.inventory[id]
    return tonumber(v) or 0
  end
  local frontier = game.mods.exports.gleaming_frontier
  local ivs = game.mods.exports.gleaming_ivs
  local hasRivals = game.mods.exports.gleaming_rivals ~= nil

  -- LITTLE, won, the rival in the final.
  debug.setRule("LITTLE")
  debug.setRival(true)
  local before = {}
  for i, m in ipairs(game.save.party) do before[i] = { m.level, m.hp, m.experience } end
  local bp0 = frontier.count()
  local caps0 = ivs and count(ivs.GOLD_CAP) or 0
  local seen = cup({ 1, 2, 4 }, { true, true, true }, "little")
  ok(last and last[1] == "won", "LITTLE cup won (%s)", tostring(last and last[1]))
  ok(#seen.battles == 3, "three battles (%d)", #seen.battles)
  for n, rec in ipairs(seen.battles) do
    ok(#rec.foes == 3, "battle %d: three foes", n)
    for _, f in ipairs(rec.foes) do ok(f[2] == 50, "battle %d: %s at level 50 (%s)", n, f[1], tostring(f[2])) end
    for _, m in ipairs(rec.mine) do ok(m[2] == 50, "battle %d: my %s copied at 50", n, m[1]) end
    if n < 3 then
      local okL = true
      for _, f in ipairs(rec.foes) do okL = okL and Cup.little(game.data.pokemon, f[1]) end
      ok(okL, "battle %d: LITTLE foes", n)
    end
  end
  if hasRivals then
    ok(seen.battles[3].classId ~= seen.battles[1].classId and seen.battles[3].classId ~= nil,
      "the final is Kris's class (%s)", tostring(seen.battles[3].classId))
  end
  for i, m in ipairs(game.save.party) do
    ok(before[i][1] == m.level and before[i][3] == m.experience, "the party is untouched (%s)", m.species)
  end
  local paid = frontier.count() - bp0
  if ivs then
    ok(paid == Cup.BP_CUP, "8 BP for the cup (%d)", paid)
    ok(count(ivs.GOLD_CAP) == caps0 + 1, "a GOLD CAP (%d)", count(ivs.GOLD_CAP))
  else
    ok(paid == Cup.BP_CUP + Cup.BP_NO_CAP, "24 BP without Gleaming IVs (%d)", paid)
  end
  ok(cupEx.record().byRule.LITTLE >= 1, "a LITTLE cup counted")
  ok(Cup.entered(cupEx.record(), cupEx.day()), "the week's entry is spent")

  -- INVERSE, lost in the second battle: the chart turned around in battle.
  debug.setRule("INVERSE")
  debug.setRival(false)
  bp0 = frontier.count()
  seen = cup({ 1, 2, 4 }, { true, false }, "inverse")
  ok(last and last[1] == "lost", "INVERSE lost (%s)", tostring(last and last[1]))
  ok(#seen.battles == 2, "two battles (%d)", #seen.battles)
  ok(seen.battles[1].fireGrass == 5, "FIRE on GRASS not very effective in battle (%s)",
    tostring(seen.battles[1].fireGrass))
  local chartAfter
  for _, row in ipairs(game.data.type_chart.matchups) do
    if row.attacker == "FIRE" and row.defender == "GRASS" then chartAfter = row.multiplier end
  end
  ok(chartAfter == 20, "the chart back after the cup (%s)", tostring(chartAfter))
  ok(frontier.count() - bp0 == 2, "2 BP for one battle won (%d)", frontier.count() - bp0)

  -- NO ITEMS: nobody holds anything.
  game.save.party[1].item = "LEFTOVERS"
  debug.setRule("NO_ITEMS")
  seen = cup({ 1, 2, 4 }, { false }, "noitems")
  local held = 0
  for _, m in ipairs(seen.battles[1] and seen.battles[1].mine or {}) do if m[3] then held = held + 1 end end
  for _, f in ipairs(seen.battles[1] and seen.battles[1].foes or {}) do if f[3] then held = held + 1 end end
  ok(seen.battles[1] ~= nil and held == 0, "NO ITEMS: no items in battle (%d)", held)
  ok(game.save.party[1].item == "LEFTOVERS", "the party keeps its item")

  -- RENTAL: three of the six lent.
  debug.setRule("RENTAL")
  seen = cup({ 1, 2, 3 }, { false }, "rental")
  local mine = seen.battles[1] and seen.battles[1].mine or {}
  local fromParty = false
  for _, m in ipairs(mine) do
    for _, pm in ipairs(game.save.party) do if pm.species == m[1] then fromParty = true end end
  end
  ok(#mine == 3 and not fromParty, "RENTAL: three lent Pokemon, none of the party (%d)", #mine)

  -- Cap and Laser retired: Cap, then Laser in the rival weeks' finals.
  local rivals = game.mods.exports.gleaming_rivals
  if rivals and rivals.rivalBoss then
    local E = rivals.Encounters
    for _, key in ipairs({ "cap", "laser" }) do
      for n = 1, #E.byKey(key).battles do world.events:set(E.wonFlag(key, n), true) end
    end
    ok(rivals.retired(), "Cap and Laser retired")
    debug.setRule("LITTLE")
    debug.setRival(true)
    for _, want in ipairs({ "CAP", "LASER", "KRIS" }) do
      ok(debug.rivalKey():upper() == want, "the turn: %s (%s)", want, debug.rivalKey())
      seen = cup({ 1, 2, 4 }, { true, true, true }, "rival-" .. want:lower())
      local final = seen.battles[3]
      if want == "KRIS" then
        ok(final and (final.classId == "KRIS" or final.classId == "CHRIS"), "the final: Kris (%s)",
          tostring(final and final.classId))
      else
        ok(final and final.classId == want, "the final: %s (%s)", want, tostring(final and final.classId))
      end
    end
    local rec = cupEx.record()
    ok(rec.rivalWins.cap >= 1 and rec.rivalWins.laser >= 1, "finals won against Cap and Laser counted")
  end
  debug.setRule(nil)
  debug.setRival(nil)
  print("[cup] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")))
  love.event.quit(fails == 0 and 0 or 1)
end
