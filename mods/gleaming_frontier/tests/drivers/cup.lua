-- The weekly cup, pull request 1, in the real game: the steward in the
-- Indigo Plateau's Pokemon Center from the Hall of Fame on, the week's
-- rule, the entry picked on the party screen and checked, RESULTS.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_frontier" \
--     tools/driver.sh mods/gleaming_frontier/tests/drivers/cup.lua
--
-- Shots in SHOT_DIR (cup-*.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")

return function(game)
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
  -- LITTLE: greeting, rule, menu ENTER, three picks.
  talk({ { "text", "saludo" }, { "text", "regla", 2 }, { "menu", 0, "menu" }, { "pick", 0, "elegir" },
    { "pick", 1 }, { "pick", 3, "tercero" }, { "text", "fin", 1 } })
  ok(last and last[1] == "checked", "Pichu, Mareep, Geodude enter LITTLE (%s)", tostring(last and last[1]))
  -- Flaaffy is refused.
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
  print("[cup] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")))
  love.event.quit(fails == 0 and 0 or 1)
end
