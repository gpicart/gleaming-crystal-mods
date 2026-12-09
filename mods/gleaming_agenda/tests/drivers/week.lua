-- Gleaming Agenda PR 1 in the real game: Crystal from the player's own ROM,
-- the mod loaded by gen1recomp's loader.
--
--   DRIVER_MODS="gleaming_ui gleaming_agenda" \
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_agenda/tests/drivers/week.lua
--
-- Checks: the mod loaded and exports the registry; for each weekly thing of
-- src/Crystal.lua, the script where Crystal decides it (a map's callback or
-- coordinate event), walked for each weekday at the entry's time of day,
-- shows its person (or sends its VAR_WEEKDAY test the right way) on exactly
-- the entry's weekdays; every map, event flag, engine flag and item the
-- module names is one Crystal has; the Today and You rows come out of the
-- real save once its flags are set.  No screen yet, so no screenshots.
local U = require("tests.drivers.util")

return function(game)
  local fails, checks = 0, 0
  local function ok(cond, fmt, ...)
    checks = checks + 1
    if not cond then fails = fails + 1 end
    print("[agenda] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print(("[agenda] %s (%d checks)"):format(fails == 0 and "PASS all claims" or (fails .. " claims failed"), checks))
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_agenda
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.error and (": " .. tostring(entry.error)) or "")
  local ex = loader and loader.exports and loader.exports.gleaming_agenda
  if not ok(ex and ex.API == 1 and ex.add and ex.Crystal, "the registry is exported") then return finish() end
  local Crystal = ex.Crystal
  local data = game.data
  local maps = data.gen2Maps
  maps = maps.maps or maps
  local S = data.gen2Scripts
  S = S.scripts or S
  local constants = data.gen2Constants
  local eventIds, engineIds = ex.Context.ids(constants.eventFlagOrder), ex.Context.ids(constants.engineFlagOrder)

  -- ------------------------------------------------ the weekdays, from the scripts
  local PERIOD_BIT = { morn = 1, day = 2, nite = 4 }
  local VAR_WEEKDAY = 11
  -- Walks a script for one weekday: which objects end up shown, and whether
  -- a VAR_WEEKDAY test sent it elsewhere ("jump") or it went through ("stay").
  local function walk(key, weekday, bit, assumed)
    local shown, ever, var, fromWeekday = {}, {}, nil, false
    local cond = false
    local branch
    local steps = 0
    local function run(k, depth)
      local ops = S[k]
      if type(ops) ~= "table" or depth > 8 then return "end" end
      local i = 1
      while i <= #ops do
        steps = steps + 1
        if steps > 2000 then return "end" end
        local op = ops[i]
        local name = op.op
        local target
        if name == "readvar" then
          var = op.var == VAR_WEEKDAY and weekday or -1
          fromWeekday = op.var == VAR_WEEKDAY
          if fromWeekday and branch == nil then branch = "stay" end
        elseif name == "ifequal" or name == "ifnotequal" then
          local yes = (var == op.value)
          if name == "ifnotequal" then yes = not yes end
          if yes then
            target = op.script
            if fromWeekday then branch = "jump" end
          end
        elseif name == "checkevent" then cond = assumed[op.event] == true
        elseif name == "checkflag" then cond = assumed["engine:" .. tostring(op.flag)] == true
        elseif name == "checktime" then
          local want = op.args and op.args[1] or 0
          cond = math.floor(want / bit) % 2 == 1
        elseif name == "iftrue" then if cond then target = op.script end
        elseif name == "iffalse" then if not cond then target = op.script end
        elseif name == "appear" then
          local n = op.args and op.args[1] or op.object
          shown[n], ever[n] = true, true
        elseif name == "disappear" then shown[op.object or (op.args and op.args[1])] = false
        elseif name == "sjump" then target = op.script
        elseif name == "scall" then run(op.script, depth + 1)
        elseif name == "end" or name == "endcallback" or name == "return" or name == "endall" then return "end"
        end
        if target then return run(target, depth + 1) end
        i = i + 1
      end
      return "end"
    end
    run(key, 0)
    return shown, branch, ever
  end

  local function startOf(check)
    local m = maps[check.map]
    if not m then return nil end
    if type(check.from) == "table" then
      local c = (m.coordEvents or {})[check.from.coord]
      return c and c.scriptKey
    end
    local want = check.from == "newmap" and "MAPCALLBACK_NEWMAP" or "MAPCALLBACK_OBJECTS"
    for _, cb in ipairs(m.callbacks or {}) do if cb.callback == want then return cb.scriptKey end end
    return nil
  end

  for _, e in ipairs(Crystal.WEEK) do
    local check = e.check
    local key = startOf(check)
    if ok(key ~= nil, "%s: %s's script found", e.id, check.map) then
      local assumed = {}
      for _, name in ipairs(check.assume or {}) do
        if eventIds[name] then assumed[eventIds[name]] = true end
        if engineIds[name] then assumed["engine:" .. engineIds[name]] = true end
        ok(eventIds[name] ~= nil or engineIds[name] ~= nil, "%s: %s is Crystal's", e.id, name)
      end
      local bit = PERIOD_BIT[check.period or e.period or "day"]
      local got = {}
      for weekday = 0, 6 do
        local shown, branch, ever = walk(key, weekday, bit, assumed)
        -- A coordinate event's scene shows its people and sends them off
        -- again: there, being shown at all is what counts.
        if type(check.from) == "table" then shown = ever end
        local yes
        if check.appear then yes = shown[check.appear] == true else yes = branch == check.branch end
        if yes then got[#got + 1] = weekday end
      end
      local want = {}
      for _, d in ipairs(e.days) do want[#want + 1] = d end
      table.sort(want)
      ok(table.concat(got, ",") == table.concat(want, ","), "%s: the game's weekdays %s, the agenda's %s",
        e.id, table.concat(got, ","), table.concat(want, ","))
      if e.period then
        -- At another time of day the person is not there.
        local other = e.period == "morn" and PERIOD_BIT.day or PERIOD_BIT.morn
        local shown, _, ever = walk(key, e.days[1], other, assumed)
        if type(check.from) == "table" then shown = ever end
        ok(shown[check.appear] ~= true, "%s: not there out of its period", e.id)
      end
    end
  end

  -- ------------------------------------------------ the names are Crystal's
  local fh = io.open(os.getenv("GLEAMING_MODS_ROOT") .. "/mods/gleaming_agenda/src/Crystal.lua")
  local source = fh and fh:read("*a") or ""
  if fh then fh:close() end
  local names = {}
  for n in source:gmatch('"(EVENT_[%u%d_]*[%u%d])"') do names[n] = "event" end
  for n in source:gmatch('"(ENGINE_[%u%d_]+)"') do names[n] = "engine" end
  for _, who in ipairs({ "MONICA_OF_MONDAY", "TUSCANY_OF_TUESDAY", "WESLEY_OF_WEDNESDAY", "ARTHUR_OF_THURSDAY",
      "FRIEDA_OF_FRIDAY", "SANTOS_OF_SATURDAY", "SUNNY_OF_SUNDAY" }) do
    names["EVENT_MET_" .. who] = "event"
  end
  local n = 0
  for name, kind in pairs(names) do
    n = n + 1
    local ids = kind == "event" and eventIds or engineIds
    ok(ids[name] ~= nil, "%s is one of Crystal's", name)
  end
  ok(n >= 25, "the module's flags checked (%d)", n)
  local mapNames = { KURTS_HOUSE = true, ROUTE_34 = true, RADIO_TOWER_1F = true, RADIO_TOWER_2F = true,
    GOLDENROD_DEPT_STORE_ROOF = true, ROUTE_32 = true, ROUTE_12 = true }
  for _, e in ipairs(Crystal.WEEK) do mapNames[e.map] = true end
  for m in pairs(mapNames) do ok(maps[m] ~= nil, "%s is a map of Crystal's", m) end
  ok(data.items and data.items.S_S_TICKET ~= nil, "the S.S. Ticket is an item")
  for _, sp in ipairs({ "QWILFISH", "REMORAID", "DUNSPARCE", "YANMA" }) do
    ok(data.pokemon[sp] ~= nil, "%s is a species", sp)
  end

  -- ------------------------------------------------ the rows from the real save
  local save = game.save
  local function setFlag(name) save.engineFlags = save.engineFlags or {} save.engineFlags[engineIds[name]] = true end
  setFlag("ENGINE_JOEY_READY_FOR_REMATCH")
  setFlag("ENGINE_BEVERLY_HAS_NUGGET")
  setFlag("ENGINE_GOLDENROD_DEPT_STORE_SALE_IS_ON")
  save.dayCare = save.dayCare or {}
  save.dayCare.hasEgg = true
  local function text(rows)
    local out = {}
    for i, r in ipairs(rows) do
      out[i] = r.title .. (r.detail and (": " .. r.detail) or "")
        .. (r.names and (": " .. table.concat(r.names, ", ")) or "")
    end
    return table.concat(out, " | ")
  end
  local you = ex.rows("you")
  print("[agenda]   You: " .. text(you))
  ok(text(you):find("Rematch: Joey", 1, true) ~= nil, "Joey's rematch on You")
  ok(text(you):find("Beverly (Nugget)", 1, true) ~= nil, "Beverly's Nugget on You")
  ok(text(you):find("Day-Care", 1, true) ~= nil, "the Day-Care's Egg on You")
  local today = ex.rows("today")
  print("[agenda]   Today: " .. text(today))
  ok(text(today):find("Sale: Dept. Store roof", 1, true) ~= nil, "the sale on Today")
  for d = 0, 6 do
    local lines = {}
    for i, l in ipairs(ex.week(d)) do lines[i] = l.title end
    print(("[agenda]   week %d: %s"):format(d, table.concat(lines, ", ")))
  end
  local ctx = ex.context()
  ok(ctx.place("NATIONAL_PARK") == "National Park", "Crystal's landmark name, mixed case (%s)",
    tostring(ctx.place("NATIONAL_PARK")))
  ok(ctx.place("UNION_CAVE_B2F") == "Union Cave", "a cave floor's landmark (%s)", tostring(ctx.place("UNION_CAVE_B2F")))
  ok(type(ctx.day) == "number" and ctx.weekday >= 0 and ctx.weekday <= 6, "today's number and weekday (%s, %s)",
    tostring(ctx.day), tostring(ctx.weekday))
  finish()
end
