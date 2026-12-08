-- Gleaming Scaling's rows in the debug menu (gleaming_debug, a development
-- tool; docs/dev/ai-scaling-difficulty-plan.md, gleaming_scaling PR 4).
-- Only used when that mod is installed: main.lua asks
-- `mod.find("gleaming_debug")` when the game is ready and hands its exports
-- here.  Nothing here runs in a game without it.
--
-- The rows sit on the Mods page, in the Scaling tab, under the mod's three
-- options (the debug menu lists those itself):
--
--   Reference        the level teams follow now: the party's, and the
--                    party and boxes' in brackets
--   Preview a team   Bosses and Trainers, each class with the levels its
--                    team goes up now; a team shows Crystal's Pokemon next
--                    to the ones the battle would bring, the bag as it
--                    would be, and "Fight"
--   Wild here        the map's grass (morning, day, night) and water slots,
--                    Crystal's next to WILD SCALING's, even with it off;
--                    A fights the slot as WILD SCALING would roll it
--
-- The battles are the debug menu's own: the party and the bag come back
-- after them.
local Debug = {}

Debug.ID = "gleaming_scaling"
Debug.TITLE = "Scaling"
Debug.TABS = { "Bosses", "Trainers" }
Debug.WILD_TABS = { { "Morn", "MORN" }, { "Day", "DAY" }, { "Nite", "NITE" }, { "Water", "water" } }

-- ------------------------------------------------------------ pure

-- "ROUTE_29" -> "Route 29", "LT_SURGE" -> "Lt Surge".
function Debug.pretty(text)
  text = tostring(text or "?"):gsub("<PK><MN>", "PKMN"):gsub("_", " ")
  return (text:gsub("[^%s]+", function(w)
    if not w:match("%a") then return w end
    local out = w:sub(1, 1):upper() .. w:sub(2):lower()
    return (out:gsub("([%.%-])(%l)", function(sep, c) return sep .. c:upper() end))
  end))
end

local function speciesName(data, id)
  local def = data and data.pokemon and data.pokemon[id]
  local name = type(def) == "table" and def.name
  if type(name) ~= "string" or name == "" then name = id end
  return Debug.pretty(name)
end
Debug.speciesName = speciesName

-- "Pidgeotto  32".
function Debug.monText(data, mon)
  return ("%s  %d"):format(speciesName(data, mon.species), tonumber(mon.level) or 0)
end

-- "Leader Falkner": the class, and the trainer's name when every battle of
-- the class is the same person and the name is not the class's.
function Debug.classLabel(id, class, members)
  if id == "RIVAL1" or id == "RIVAL2" then return "Rival " .. id:sub(-1) end
  local className = Debug.pretty(class.name or id)
  local first = members[1].name
  for _, m in ipairs(members) do
    if m.name ~= first then return className end
  end
  return first ~= className and (className .. " " .. first) or className
end

-- The classes of the trainer table with a team, in the game's class order,
-- split in bosses (Scaling.BOSS_CLASSES) and trainers: { bosses = {...},
-- trainers = {...} }, each entry { id, index, label, members = { { member
-- (the index in the class), id, name, party } } }.
function Debug.classes(data, Scaling)
  local list = {}
  for id, class in pairs(data and data.trainers and data.trainers.classes or {}) do
    if type(class) == "table" and class.index and type(class.trainers) == "table" then
      list[#list + 1] = { id = id, class = class }
    end
  end
  table.sort(list, function(a, b)
    if a.class.index ~= b.class.index then return a.class.index < b.class.index end
    return a.id < b.id
  end)
  local out = { bosses = {}, trainers = {} }
  for _, e in ipairs(list) do
    local entry = { id = e.id, index = e.class.index, members = {} }
    for member, row in ipairs(e.class.trainers) do
      if type(row) == "table" and type(row.party) == "table" and #row.party > 0 then
        local name = row.name
        if e.id == "RIVAL1" or e.id == "RIVAL2" or name == "?" then name = "Rival" end
        entry.members[#entry.members + 1] = { member = member, id = row.id, name = Debug.pretty(name),
          party = row.party }
      end
    end
    if #entry.members > 0 then
      entry.label = Debug.classLabel(e.id, e.class, entry.members)
      local into = Scaling.isBoss(e.id) and out.bosses or out.trainers
      into[#into + 1] = entry
    end
  end
  Debug.tellApart(out)
  return out
end

-- Two classes that read the same (Crystal's two Rocket Executives, its
-- two grunts): the end of the id tells them apart, "Rocket Executive M".
function Debug.tellApart(out)
  local count = {}
  for _, key in ipairs({ "bosses", "trainers" }) do
    for _, entry in ipairs(out[key]) do count[entry.label] = (count[entry.label] or 0) + 1 end
  end
  for _, key in ipairs({ "bosses", "trainers" }) do
    for _, entry in ipairs(out[key]) do
      if count[entry.label] > 1 then
        entry.label = entry.label .. " " .. (entry.id:match("[^_]([MF])$") or entry.id:match("(%d+)$") or entry.id)
      end
    end
  end
end

-- How many levels a roster row's team goes up now: "+23", or "-".
function Debug.raiseText(Scaling, classId, member, mode, reference)
  if Scaling.noRaise(member.id) then return "-" end
  local raise = Scaling.raiseOf(mode, Scaling.isBoss(classId), reference, member.party)
  return raise > 0 and ("+" .. raise) or "-"
end

-- A team's preview rows: each Pokemon of Crystal's next to the battle's,
-- then each bag item.  `before`/`after` are parties, `bagBefore`/`bagAfter`
-- lists of item ids.
function Debug.teamRows(data, before, after, bagBefore, bagAfter)
  local rows = {}
  for i, mon in ipairs(before or {}) do
    local now = after and after[i] or mon
    rows[#rows + 1] = { label = Debug.monText(data, mon), value = Debug.monText(data, now) }
  end
  for i, id in ipairs(bagBefore or {}) do
    rows[#rows + 1] = { label = "Bag: " .. Debug.pretty(id), value = Debug.pretty(bagAfter and bagAfter[i] or id) }
  end
  return rows
end

-- The slots of a wild tab as WILD SCALING rolls them: { index, before =
-- { species, level }, after = { species, level } }, or {} for a map with no
-- such table.  `env` = { reference, pokemon, mapId }.
function Debug.wildSlots(Scaling, tables, mapId, tabKey, env)
  local terrain = tabKey == "water" and "water" or "grass"
  local slots = Scaling.rolledSlots(tables, mapId, terrain, tabKey ~= "water" and tabKey or nil)
  if terrain == "grass" and slots then
    -- rolledSlots falls back to DAY; a tab shows only its own time.
    local entry = tables.grass[mapId]
    slots = entry.slots[tabKey]
  end
  local out = {}
  if type(slots) ~= "table" then return out end
  local top = Scaling.highest(slots)
  for i, cell in ipairs(slots) do
    if type(cell) == "table" and cell.species then
      local roll = { species = cell.species, level = cell.level }
      Scaling.raiseRoll(roll, top, not Scaling.isRareSlot(terrain, i), env)
      out[#out + 1] = { index = i, before = { species = cell.species, level = cell.level }, after = roll }
    end
  end
  return out
end

-- ------------------------------------------------------------ the page

-- Adds the Scaling tab.  `api` is gleaming_debug's exports; deps =
-- { Scaling, Trainers, Runtime, reference(scaleFrom), mode(), scaleFrom() }.
function Debug.register(api, deps)
  local Scaling = deps.Scaling

  -- The team the battle would bring, built as the battle builds it: the
  -- game's lookup, then every mod's `trainer.party` link.
  local function preview(game, class, m)
    local record = game.world and game.world.trainerParty and game.world:trainerParty(class.index, m.member)
    if not record then return nil end
    local before = deps.Trainers.party(game.data, record)
    local after = deps.Trainers.party(game.data, record)
    after = deps.Runtime.call("trainer.party", function(_, _, p) return p end, class.id, record.id, after) or after
    local bag = {}
    for i, id in ipairs(record.items or {}) do bag[i] = id end
    local lifted = {}
    for i, id in ipairs(bag) do lifted[i] = id end
    Scaling.liftBag(lifted, after)
    return before, after, bag, lifted
  end

  local function openTeam(class, m, ctx)
    local game = ctx.game
    local title = #class.members > 1 and (class.label .. " " .. m.name) or class.label
    return api.list({
      title = title,
      hint = "A Fight   B Back",
      empty = "No team",
      rows = function()
        local before, after, bag, lifted = preview(game, class, m)
        if not before then return {} end
        local rows = Debug.teamRows(game.data, before, after, bag, lifted)
        rows[#rows + 1] = { label = "Fight",
          value = ("%s  ref %d"):format(tostring(deps.mode()):upper(), deps.reference(deps.scaleFrom())),
          fight = true }
        return rows
      end,
      onPick = function(row, pctx)
        if not row.fight then return end
        local ok, why = api.battle({ trainer = { class = class.id, member = m.member } })
        if not ok then pctx.say("Cannot fight: " .. tostring(why)) end
      end,
    })
  end

  local function openMembers(class)
    return api.list({
      title = class.label,
      hint = "A Open   B Back",
      rows = function()
        local rows = {}
        local mode, ref = deps.mode(), deps.reference(deps.scaleFrom())
        for _, m in ipairs(class.members) do
          rows[#rows + 1] = { label = m.name, value = Debug.raiseText(Scaling, class.id, m, mode, ref), m = m }
        end
        return rows
      end,
      onPick = function(row, pctx) openTeam(class, row.m, pctx) end,
    })
  end

  local function openClasses(ctx)
    local game = ctx.game
    local all = Debug.classes(game.data, Scaling)
    return api.list({
      title = "Preview a team",
      tabs = Debug.TABS,
      hint = "A Open   SEL Tab   B Back",
      rows = function(tab)
        local rows = {}
        local mode, ref = deps.mode(), deps.reference(deps.scaleFrom())
        for _, class in ipairs((tab or 1) == 1 and all.bosses or all.trainers) do
          local value = #class.members == 1 and Debug.raiseText(Scaling, class.id, class.members[1], mode, ref)
            or (#class.members .. " battles")
          rows[#rows + 1] = { label = class.label, value = value, class = class }
        end
        return rows
      end,
      onPick = function(row, pctx)
        if #row.class.members == 1 then return openTeam(row.class, row.class.members[1], pctx) end
        return openMembers(row.class)
      end,
    })
  end

  local function openWild(ctx)
    local game = ctx.game
    local mapId = game.world and game.world.map and game.world.map.id
    local labels = {}
    for i, t in ipairs(Debug.WILD_TABS) do labels[i] = t[1] end
    return api.list({
      title = Debug.pretty(mapId or "?"),
      tabs = labels,
      hint = "A Fight   SEL Tab   B Back",
      empty = "No table here",
      rows = function(tab)
        local key = Debug.WILD_TABS[tab or 1][2]
        local env = { reference = deps.reference(deps.scaleFrom()), pokemon = game.data.pokemon, mapId = mapId }
        local rows = {}
        for _, s in ipairs(Debug.wildSlots(Scaling, game.world and game.world.encounters, mapId, key, env)) do
          rows[#rows + 1] = { label = s.index .. "  " .. Debug.monText(game.data, s.before),
            value = Debug.monText(game.data, s.after), slot = s }
        end
        return rows
      end,
      onPick = function(row, pctx)
        local ok, why = api.battle({ wild = { species = row.slot.after.species, level = row.slot.after.level } })
        if not ok then pctx.say("Cannot fight: " .. tostring(why)) end
      end,
    })
  end

  return api.addPage({
    id = Debug.ID,
    title = Debug.TITLE,
    rows = function(ctx)
      local game = ctx and ctx.game
      local mapId = game and game.world and game.world.map and game.world.map.id
      return {
        { label = "Reference",
          value = function()
            return ("%d  (box %d)"):format(deps.reference(Scaling.PARTY), deps.reference(Scaling.BOXES))
          end },
        { label = "Preview a team", value = "Bosses, trainers", action = openClasses },
        { label = "Wild here", value = Debug.pretty(mapId or "-"), action = openWild },
      }
    end,
  })
end

return Debug
