-- Test battles in the debug menu (docs/dev/debug-plan.md, pull request 3),
-- and "Copy a trainer's team" on the party's page.
--
-- The root's row "Battle" opens three tabs:
--
--   Bosses     the gym leaders, the Elite Four, the Champion, the rival,
--              the Rocket executives, Red and the few named trainers
--              (Battle.BOSSES: the original Crystal marks no class as a
--              boss, so the list is typed here), in the game's class order
--   Trainers   every other class with a team
--   Wild       species, level, moves (the level-up ones unless chosen),
--              shiny, then "Fight"
--
-- A class with one battle fights at once; one with more opens its battles.
--
-- A trainer's battle is built as a script's `startbattle` builds it
-- (World:startScriptedBattle): the record from World:trainerParty, the
-- team from Trainers.party, so another mod's `trainer.party` link gives the
-- team the game would.  Its type is BATTLETYPE_CANLOSE: a loss does not
-- black out, the player stays where they stood.
--
-- What the battle leaves, win or lose:
--   * the same       the money, Mom's savings and what she bought, every
--                    event flag (so the trainer's)
--   * the party      with "Party after: As before" (the default) the party,
--                    its HP, PP, experience and held items, and the bag, as
--                    before; a Pokemon caught in a wild battle is kept.
--                    "Keeps changes" leaves them as the battle did.
--
-- "Copy a trainer's team": the same two tabs of classes, then a battle; the
-- party becomes that team as the battle would build it now, healed, with
-- the player as its trainer.
local Battle = {}

Battle.ORDER = 50
Battle.TABS = { "Bosses", "Trainers", "Wild" }
Battle.BATTLETYPE_CANLOSE = 1
Battle.MAX_PARTY = 6
Battle.MAX_MOVES = 4

-- The classes the Bosses tab holds (the trainers' class ids of Crystal).
Battle.BOSSES = {}
for _, id in ipairs({
  "FALKNER", "BUGSY", "WHITNEY", "MORTY", "CHUCK", "JASMINE", "PRYCE", "CLAIR",
  "BROCK", "MISTY", "LT_SURGE", "ERIKA", "JANINE", "SABRINA", "BLAINE", "BLUE",
  "WILL", "KOGA", "BRUNO", "KAREN", "CHAMPION", "RIVAL1", "RIVAL2",
  "EXECUTIVEM", "EXECUTIVEF", "RED", "CAL", "MYSTICALMAN",
}) do Battle.BOSSES[id] = true end

-- The save's tables a battle may change and the debug battle puts back.
Battle.SAVE_KEYS = { "mom", "pcItems", "decorations" }

Battle.state = {
  tab = 1, keepParty = false,
  wild = { species = "PIKACHU", level = 50, shiny = false, moves = nil },
}

local function deepCopy(v, seen)
  if type(v) ~= "table" then return v end
  seen = seen or {}
  if seen[v] then return seen[v] end
  local out = {}
  seen[v] = out
  for k, x in pairs(v) do out[deepCopy(k, seen)] = deepCopy(x, seen) end
  return setmetatable(out, getmetatable(v))
end
Battle.deepCopy = deepCopy

-- `src`'s fields back on `dst`, the same table (whoever holds it sees them).
local function restoreInto(dst, src)
  for k in pairs(dst) do dst[k] = nil end
  for k, v in pairs(src) do dst[k] = deepCopy(v) end
  return dst
end

-- ------------------------------------------------------------ the lists (pure)

-- A class or trainer name as the menu prints it: the ROM's capitals in
-- mixed case, the glyphs the small font lacks spelled out.
function Battle.cleanName(text, Names)
  text = tostring(text or "?")
  text = text:gsub("<PK><MN>", "PKMN"):gsub("\xe2\x99\x82", " M"):gsub("\xe2\x99\x80", " F")
  return Names.pretty(text)
end

-- A trainer's own name: the rival's rows say "?", the game prints the name
-- the player gave him.
function Battle.trainerName(classId, name, save, Names)
  if classId == "RIVAL1" or classId == "RIVAL2" or name == "?" then
    -- Before the player names him the game calls him "???".
    local rival = type(save) == "table" and type(save.rival) == "table" and save.rival.name
    if type(rival) == "string" and rival ~= "" and not rival:find("?", 1, true) then return Names.pretty(rival) end
    return "Rival"
  end
  return Battle.cleanName(name, Names)
end

-- The classes with their battles, split in bosses and trainers: { bosses =
-- { { id, index, label, rows = { { member, name, count, top } } } },
-- trainers = {...} }, each in the game's class order.  Classes with no
-- team are left out.
-- One class's entry: { id, index, rows, label }, or nil with no team.
local function classEntry(id, class, save, Names)
  local entry = { id = id, index = class.index, rows = {} }
  for member, row in ipairs(class.trainers) do
    local top, count = 0, 0
    for _, mon in ipairs(type(row) == "table" and row.party or {}) do
      count = count + 1
      top = math.max(top, tonumber(mon.level) or 0)
    end
    if count > 0 then
      entry.rows[#entry.rows + 1] = { member = member, count = count, top = top,
        name = Battle.trainerName(id, type(row) == "table" and row.name, save, Names) }
    end
  end
  if #entry.rows == 0 then return nil end
  -- "Leader Falkner", "Rocket Grunt": the class, and the trainer's name when
  -- every battle of the class is the same person.
  local first = entry.rows[1].name
  local same = true
  for _, r in ipairs(entry.rows) do if r.name ~= first then same = false end end
  local className = Battle.cleanName(class.name or id, Names)
  entry.label = same and (className .. " " .. first) or className
  if id == "RIVAL1" or id == "RIVAL2" then entry.label = first == "Rival" and first or ("Rival " .. first) end
  return entry
end

-- Two classes that read the same ("Rocket Grunt" twice, the rival's two
-- classes): the end of the id tells them apart (M, F, 1, 2).
local function tellApart(out)
  local count, seen = {}, {}
  for _, key in ipairs({ "bosses", "trainers" }) do
    for _, entry in ipairs(out[key]) do count[entry.label] = (count[entry.label] or 0) + 1 end
  end
  for _, key in ipairs({ "bosses", "trainers" }) do
    for _, entry in ipairs(out[key]) do
      if count[entry.label] > 1 then
        seen[entry.label] = (seen[entry.label] or 0) + 1
        local tail = entry.id:match("[^_]([MF])$") or entry.id:match("(%d+)$")
        entry.label = entry.label .. " " .. (tail or tostring(seen[entry.label]))
      end
    end
  end
end

function Battle.classes(trainerData, save, Names)
  local list = {}
  for id, class in pairs(type(trainerData) == "table" and trainerData.classes or {}) do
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
    local entry = classEntry(e.id, e.class, save, Names)
    if entry then
      local into = Battle.BOSSES[e.id] and out.bosses or out.trainers
      into[#into + 1] = entry
    end
  end
  tellApart(out)
  return out
end

-- "Lv 19, 4 mons".
function Battle.teamText(row)
  return ("Lv %d, %d %s"):format(row.top, row.count, row.count == 1 and "mon" or "mons")
end

-- Whether the party can fight: someone with HP left.
function Battle.canFight(save)
  for _, mon in ipairs((type(save) == "table" and save.party) or {}) do
    if (tonumber(mon.hp) or 0) > 0 and not mon.isEgg then return true end
  end
  return false
end

-- ------------------------------------------------------------ building a battle

-- The battle's trainer, as `startbattle` builds it.  `world` answers
-- trainerParty (World:trainerParty); `Trainers` is the engine's module.
function Battle.trainerOpts(world, data, save, classIndex, member, Trainers, Names)
  local record = world and world.trainerParty and world:trainerParty(classIndex, member)
  if not record then return nil, "no such trainer" end
  local party = Trainers.party(data, record)
  if #party == 0 then return nil, "no team" end
  local name = record.name
  local display = name
  if record.className and record.className ~= "" then display = record.className .. " " .. (name or "") end
  if record.classId == "RIVAL1" or record.classId == "RIVAL2" then
    display = (save and save.rival and save.rival.name) or "???"
    name = display
  end
  return {
    battleType = Battle.BATTLETYPE_CANLOSE,
    trainer = {
      class = record.class, classId = record.classId, memberId = record.id,
      name = display, trainerName = name, className = record.className,
      party = party, baseMoney = record.baseMoney, attributes = record.attributes, items = record.items,
    },
    label = Battle.cleanName(display, Names),
  }
end

-- Crystal's shininess is the DVs: Defense, Speed and Special 10, Attack
-- with its 2 bit set.
function Battle.shinyDvs(dvs, on)
  dvs = dvs or { attack = 10, defense = 10, speed = 10, special = 10 }
  if on then
    dvs.defense, dvs.speed, dvs.special = 10, 10, 10
    if not (dvs.attack and dvs.attack % 4 >= 2) then dvs.attack = 10 end
  elseif dvs.defense == 10 and dvs.speed == 10 and dvs.special == 10 and dvs.attack and dvs.attack % 4 >= 2 then
    dvs.speed = 11
  end
  return dvs
end

-- The wild Pokemon: species, level, its moves (ids, or nil for the ones it
-- knows at that level), shiny or not.
function Battle.wildMon(data, w, Mon)
  local def = data.pokemon and data.pokemon[w.species]
  if not def then return nil, "no such species" end
  local moves
  if w.moves and #w.moves > 0 then
    moves = {}
    for _, id in ipairs(w.moves) do
      local m = data.moves and data.moves[id]
      if m then moves[#moves + 1] = { id = id, pp = m.pp or 0, maxPp = m.pp or 0 } end
    end
  end
  local dvs = Battle.shinyDvs(Mon.randomDVs(), w.shiny)
  -- opts.shiny too: with Gleaming IVs the shiny is a mark the DVs do not
  -- decide, and the engine's opts.shiny reaches it.
  local mon = Mon.new(data, w.species, w.level, { wild = true, moves = moves, dvs = dvs, shiny = w.shiny or nil })
  if not mon then return nil, "cannot build " .. tostring(w.species) end
  return mon
end

-- ------------------------------------------------------------ the world as it was

-- What the battle may change and must not: { money, keys, events, party,
-- bag }.  `world.events` answers serialize/restore.
function Battle.snapshot(save, world, keepParty)
  local snap = { keys = {} }
  if type(save) ~= "table" then return snap end
  snap.money = save.player and save.player.money
  for _, key in ipairs(Battle.SAVE_KEYS) do snap.keys[key] = { value = deepCopy(save[key]) } end
  if world and world.events and world.events.serialize then snap.events = world.events:serialize() end
  if not keepParty then
    snap.party = {}
    for i, mon in ipairs(save.party or {}) do snap.party[i] = { ref = mon, copy = deepCopy(mon) } end
    if type(save.inventory) == "table" then snap.bag = deepCopy(save.inventory) end
  end
  return snap
end

function Battle.restore(save, world, snap)
  if type(save) ~= "table" or type(snap) ~= "table" then return end
  if save.player and snap.money ~= nil then save.player.money = snap.money end
  for key, held in pairs(snap.keys or {}) do save[key] = deepCopy(held.value) end
  if snap.events and world and world.events and world.events.restore then world.events:restore(snap.events) end
  if snap.party then
    -- The party's own tables, as they were, in their order; a Pokemon that
    -- joined (a catch) stays after them.
    local was, party = {}, {}
    for i, held in ipairs(snap.party) do
      party[i] = restoreInto(held.ref, held.copy)
      was[held.ref] = true
    end
    for _, mon in ipairs(save.party or {}) do
      if not was[mon] then party[#party + 1] = mon end
    end
    save.party = save.party or {}
    for k in pairs(save.party) do save.party[k] = nil end
    for i, mon in ipairs(party) do save.party[i] = mon end
  end
  if snap.bag and type(save.inventory) == "table" then restoreInto(save.inventory, snap.bag) end
end

-- Starts a battle from `opts` ({ wild = mon } or { trainer = ... }) with
-- the world put back after it.  `onOver(outcome)` runs after the restore.
-- Answers true, or false and why.
function Battle.run(game, opts, keepParty, onOver)
  local save, world = game.save, game.world
  if not (world and world.startBattle) then return false, "no world to fight in" end
  if not Battle.canFight(save) then return false, "the party cannot fight (heal it)" end
  local snap = Battle.snapshot(save, world, keepParty)
  Battle.lastResult = nil
  if game.stack and game.stack.clear then game.stack:clear() end
  local battleOpts = { wild = opts.wild, trainer = opts.trainer, battleType = Battle.BATTLETYPE_CANLOSE }
  local started = world:startBattle(battleOpts, function(outcome)
    Battle.restore(save, world, snap)
    Battle.lastResult = outcome or "lose"
    if Battle.log then Battle.log("battle over (%s), the world as before", Battle.lastResult) end
    if onOver then pcall(onOver, Battle.lastResult) end
  end)
  if not started then
    Battle.restore(save, world, snap)
    return false, "the battle did not start"
  end
  return true
end

-- ------------------------------------------------------------ copying a team

-- The team of a trainer's battle as the game builds it now (Trainers.party,
-- then the battle's own `trainer.party` link through BattleCore.new).
-- Answers the battle's enemy party, or nil and why.
function Battle.battleTeam(game, classIndex, member, deps)
  local data, save = game.data, game.save
  local opts, why = Battle.trainerOpts(game.world, data, save, classIndex, member, deps.Trainers, deps.Names)
  if not opts then return nil, why end
  local mine = {}
  for i, mon in ipairs(save.party or {}) do mine[i] = deepCopy(mon) end
  local ok, b = pcall(deps.BattleCore.new, { data = data, party = mine, save = save, trainer = opts.trainer,
    battleType = Battle.BATTLETYPE_CANLOSE })
  if not (ok and type(b) == "table" and type(b.enemyParty) == "table") then return nil, tostring(b) end
  return b.enemyParty
end

-- A trainer's Pokemon as a party Pokemon: a copy without what the battle
-- put on it, healed, the player's.
Battle.BATTLE_FIELDS = { "stages", "volatile", "battleStats", "substitute", "disabled", "lastMove",
  "confused", "toxicCount", "transformed", "participated" }

function Battle.asPartyMon(mon, save, data, Mon)
  local out = deepCopy(mon)
  for _, key in ipairs(Battle.BATTLE_FIELDS) do out[key] = nil end
  out.status = nil
  Mon.refreshStats(out, data)
  out.hp = out.maxHp or out.hp
  Mon.restoreAllPp(out, data)
  out.ot, out.otName, out.otId = nil, nil, nil
  Mon.stampOT(save, out)
  return out
end

-- The party becomes the trainer's team.  Answers the new party or nil, why.
function Battle.copyTeam(game, classIndex, member, deps)
  local team, why = Battle.battleTeam(game, classIndex, member, deps)
  if not team then return nil, why end
  local party = {}
  for i = 1, math.min(#team, Battle.MAX_PARTY) do
    party[i] = Battle.asPartyMon(team[i], game.save, game.data, deps.Mon)
  end
  if #party == 0 then return nil, "an empty team" end
  game.save.party = party
  return party
end

-- ------------------------------------------------------------ the API's battle

-- The API's `battle{ wild = { species, level, moves, shiny, edit } }` or
-- `battle{ trainer = { class = <id or index>, member = n } }`, with
-- `keepParty` and `onOver(outcome)`.  Answers true, or nil and why.
function Battle.fromApi(game, opts, deps)
  opts = opts or {}
  local data = game.data
  if opts.wild then
    local w = opts.wild
    local mon, why = Battle.wildMon(data, { species = w.species, level = tonumber(w.level) or 5,
      moves = w.moves, shiny = w.shiny }, deps.Mon)
    if not mon then return nil, why end
    -- `edit(mon)`: the asking mod's own change to the Pokemon before the
    -- battle (gleaming_abilities writes its slot).
    if type(w.edit) == "function" then w.edit(mon) end
    local ok, err = Battle.run(game, { wild = mon }, opts.keepParty, opts.onOver)
    if not ok then return nil, err end
    return true
  end
  if opts.trainer then
    local class = opts.trainer.class
    if type(class) == "string" then
      local def = data.trainers and data.trainers.classes and data.trainers.classes[class]
      class = def and def.index
    end
    if type(class) ~= "number" then return nil, "no such trainer class" end
    local t, why = Battle.trainerOpts(game.world, data, game.save, class, tonumber(opts.trainer.member) or 1,
      deps.Trainers, deps.Names)
    if not t then return nil, why end
    local ok, err = Battle.run(game, t, opts.keepParty, opts.onOver)
    if not ok then return nil, err end
    return true
  end
  return nil, "battle needs wild = {...} or trainer = {...}"
end

-- ------------------------------------------------------------ the pages

function Battle.register(api, deps)
  local Names, List = deps.Names, deps.List
  local Party = deps.Party
  local state = Battle.state

  local function fail(ctx, why)
    ctx.say("Cannot fight: " .. tostring(why), List.COL.red)
  end

  local function fightTrainer(ctx, class, row)
    ctx.touch()
    local game = ctx.game
    local opts, why = Battle.trainerOpts(game.world, game.data, game.save, class.index, row.member,
      deps.Trainers, Names)
    if not opts then return fail(ctx, why) end
    if Battle.log then Battle.log("battle with %s (%s, member %d)", opts.label, class.id, row.member) end
    local ok, err = Battle.run(game, opts, state.keepParty)
    if not ok then fail(ctx, err) end
  end

  local function partyRow()
    return { label = "Party after", value = state.keepParty and "Keeps changes" or "As before",
      colour = not state.keepParty and List.COL.green or nil,
      action = function() state.keepParty = not state.keepParty end }
  end

  -- A class's battles; `pick(ctx, class, row)` runs on A.
  local function openClass(class, title, hint, pick)
    api.list({
      title = title, hint = hint,
      rows = function()
        local rows = {}
        for _, row in ipairs(class.rows) do
          rows[#rows + 1] = { label = ("%d %s"):format(row.member, row.name), value = Battle.teamText(row),
            action = function(ctx) pick(ctx, class, row) end }
        end
        return rows
      end,
    })
  end

  local function classRows(classes, hint, pick)
    local rows = {}
    for _, class in ipairs(classes) do
      local one = #class.rows == 1 and class.rows[1]
      rows[#rows + 1] = { label = class.label,
        value = one and Battle.teamText(one) or (#class.rows .. " battles"),
        action = function(ctx)
          if one then pick(ctx, class, one) else openClass(class, class.label, hint, pick) end
        end }
    end
    return rows
  end

  local function pickWildMoves(ctx)
    local data = ctx.game.data
    local w = state.wild
    api.list({
      title = "Moves", hint = "A Change   B Back",
      rows = function()
        local rows = {}
        local def = data.pokemon[w.species]
        local shown = w.moves
        if not shown then
          shown = {}
          for _, m in ipairs(deps.Mon.movesAtLevel(def, w.level, data.moves) or {}) do shown[#shown + 1] = m.id end
        end
        rows[1] = { label = "Level-up moves", value = w.moves and "reset" or "in use",
          colour = not w.moves and List.COL.green or nil,
          action = function() w.moves = nil end }
        for slot = 1, Battle.MAX_MOVES do
          local id = shown[slot]
          if id or slot == #shown + 1 then
            rows[#rows + 1] = { label = "Move " .. slot, value = id and Names.move(data, id) or "-",
              action = function()
                local pools = { Party.movePool(def, data.moves, Names), Party.allMoves(data.moves, Names) }
                api.list({
                  title = "Move " .. slot, tabs = { "Learns", "All" }, hint = "A Pick   SEL All   B Back",
                  rows = function(tab)
                    local out = {}
                    if id then out[1] = { label = "Remove", dim = true, remove = true } end
                    for _, mid in ipairs(pools[tab] or {}) do
                      out[#out + 1] = { id = mid, label = Names.move(data, mid) }
                    end
                    return out
                  end,
                  onPick = function(r, pctx)
                    local list = {}
                    for i, m in ipairs(shown) do list[i] = m end
                    if r.remove then table.remove(list, slot) else list[slot] = r.id end
                    w.moves = list
                    pctx.close()
                  end,
                })
              end }
          end
        end
        return rows
      end,
    })
  end

  local function wildRows(ctx)
    local data = ctx.game.data
    local w = state.wild
    if not (data.pokemon and data.pokemon[w.species]) then w.species, w.moves = next(data.pokemon or {}), nil end
    local name = Names.species(data, w.species)
    return {
      partyRow(),
      { label = "Species", value = name, action = function(c)
        Party.pickSpecies(api, deps, c, function(species, pctx)
          w.species, w.moves = species, nil
          pctx.close()
        end, "Species")
      end },
      { label = "Level", value = tostring(w.level), action = function()
        api.number({ title = "Level", label = "Level", min = 1, max = 100, value = w.level,
          onSet = function(v) w.level = v end })
      end },
      { label = "Moves", value = w.moves and (#w.moves .. " chosen") or "Level-up", action = pickWildMoves },
      { label = "Shiny", value = w.shiny and "Yes" or "No", colour = w.shiny and List.COL.gold or nil,
        action = function() w.shiny = not w.shiny end },
      { label = "Fight", value = ("%s Lv %d"):format(name, w.level), colour = List.COL.green,
        action = function(c)
          c.touch()
          local mon, why = Battle.wildMon(data, w, deps.Mon)
          if not mon then return fail(c, why) end
          if Battle.log then
            Battle.log("wild %s Lv %d%s", tostring(w.species), w.level, w.shiny and " (shiny)" or "")
          end
          local ok, err = Battle.run(c.game, { wild = mon }, state.keepParty)
          if not ok then fail(c, err) end
        end },
    }
  end

  local function open(ctx)
    local game = ctx.game
    local groups = Battle.classes(game.data and game.data.trainers, game.save, Names)
    api.list({
      title = "Battle", tabs = Battle.TABS, tab = state.tab, hint = "A Fight   SEL Tab   B Back",
      onTab = function(i) state.tab = i end,
      rows = function(tab, c)
        if tab == 1 then
          local rows = classRows(groups.bosses, "A Fight   B Back", fightTrainer)
          table.insert(rows, 1, partyRow())
          return rows
        elseif tab == 2 then
          local rows = classRows(groups.trainers, "A Fight   B Back", fightTrainer)
          table.insert(rows, 1, partyRow())
          return rows
        end
        return wildRows(c)
      end,
    })
  end

  -- "Copy a trainer's team" (the party's page calls it).
  function Battle.openCopy(ctx)
    local game = ctx.game
    local groups = Battle.classes(game.data and game.data.trainers, game.save, Names)
    local function copy(c, class, row)
      c.touch()
      local party, why = Battle.copyTeam(c.game, class.index, row.member, deps)
      if not party then return c.say("Cannot: " .. tostring(why), List.COL.red) end
      c.say(("The party is %s's team"):format(row.name))
    end
    api.list({
      title = "Copy a team", tabs = { "Bosses", "Trainers" }, hint = "A Copy   SEL Tab   B Back",
      rows = function(tab)
        return classRows(tab == 1 and groups.bosses or groups.trainers, "A Copy   B Back", copy)
      end,
    })
  end

  api.addRow({ order = Battle.ORDER, label = "Battle", value = "trainer or wild", action = open })
end

return Battle
