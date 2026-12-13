-- Gleaming Moveset's rows in the debug menu (gleaming_debug, a development
-- tool; docs/dev/debug-plan.md, pull request 4).  Only used when that mod
-- is installed: main.lua asks `mod.find("gleaming_debug")` when the game is
-- ready and hands its exports here.  Nothing here runs in a game without it.
--
-- The rows sit on the Mods page, in the Moveset tab, under MOVESETS:
--
--   Teach a new move   the mod's new moves (src/Moves.lua), in three tabs
--                      by letter; A on one lists every slot of every party
--                      member, A on a slot puts the move there
--   Give the new TMs   TM51 to TM105 (src/Machines.lua), one each
--   Mechanic tests     a wild battle per new mechanic, at the lead's level,
--                      the wild Pokemon knowing the move to watch
--   Egg-move tutor     a warp in front of the egg-move tutor, in the
--                      Day-Care's house on Route 34 (src/EggTutor.lua)
--
-- The battles are the debug menu's own: the party and the bag come back
-- after them.  Every change backs the save up first (ctx.touch).
local Debug = {}

Debug.ID = "gleaming_moveset"
Debug.TITLE = "Moveset"
Debug.LEVEL = 50 -- with no party to read a level from
Debug.MAX_MOVES = 4

Debug.TABS = { { "A-F", "A", "F" }, { "G-P", "G", "P" }, { "Q-Z", "Q", "Z" } }
Debug.SHORT = { physical = "Phys", special = "Spec", status = "" }

-- The wild Pokemon of each test, and the moves it knows.
Debug.TESTS = {
  { label = "Fairy type", species = "CLEFABLE", moves = { "MOONBLAST", "PLAY_ROUGH", "DAZZLINGLEAM" } },
  { label = "Hail", species = "JYNX", moves = { "HAIL", "BLIZZARD" } },
  { label = "Toxic Spikes", species = "QWILFISH", moves = { "TOXIC_SPIKES" } },
  { label = "Trick Room", species = "SLOWBRO", moves = { "TRICK_ROOM", "PSYCHIC_M" } },
  { label = "Knock Off", species = "SNEASEL", moves = { "KNOCK_OFF" } },
  { label = "Trick", species = "ALAKAZAM", moves = { "TRICK" } },
  { label = "Bug Bite", species = "HERACROSS", moves = { "BUG_BITE" } },
  { label = "Sucker Punch", species = "MURKROW", moves = { "SUCKER_PUNCH" } },
  { label = "Draining Kiss", species = "CLEFAIRY", moves = { "DRAINING_KISS" } },
  { label = "Shell Smash", species = "CLOYSTER", moves = { "SHELL_SMASH", "ICE_FANG" } },
  { label = "Will-O-Wisp, Hex", species = "GENGAR", moves = { "WILL_O_WISP", "HEX" } },
  { label = "Hurricane", species = "PIDGEOT", moves = { "HURRICANE" } },
}

-- ------------------------------------------------------------ pure

-- "MIRROR COAT" -> "Mirror Coat", "PSYCHIC_TYPE" -> "Psychic".
function Debug.pretty(text)
  text = tostring(text or "?"):gsub("_TYPE$", ""):gsub("_", " ")
  return (text:gsub("[^%s]+", function(w)
    if not w:match("%a") then return w end
    local out = w:sub(1, 1):upper() .. w:sub(2):lower()
    return (out:gsub("([%.%-])(%l)", function(sep, c) return sep .. c:upper() end))
  end))
end

local function nameOf(def, id)
  local name = type(def) == "table" and def.name
  if type(name) ~= "string" or name == "" then name = id end
  return Debug.pretty(name)
end

function Debug.moveName(data, id)
  if not id then return "-" end
  return nameOf(data and data.moves and data.moves[id] or nil, id)
end

-- The new moves: { id, name, type, category }, by name.
function Debug.newMoves(Moves)
  local out = {}
  for _, id in ipairs(Moves.ORDER) do
    local def = Moves.LIST[id]
    out[#out + 1] = { id = id, name = nameOf(def, id), type = def.type, category = def.category }
  end
  table.sort(out, function(a, b) return a.name < b.name end)
  return out
end

-- The moves of a tab (by the first letter of their name).
function Debug.tabMoves(all, tab)
  local t = Debug.TABS[tab] or Debug.TABS[1]
  local out = {}
  for _, m in ipairs(all) do
    local first = m.name:sub(1, 1):upper()
    if first >= t[2] and first <= t[3] then out[#out + 1] = m end
  end
  return out
end

-- What a move's row says on the right: "Fairy  Spec", "Psychic".
function Debug.moveText(m)
  local short = Debug.SHORT[m.category] or ""
  local kind = Debug.pretty(m.type)
  return short ~= "" and (kind .. "  " .. short) or kind
end

-- Every slot of every party member: { mon, index, slot, move (id or nil) };
-- a member with fewer than four moves has one empty slot after them.
function Debug.slots(save)
  local out = {}
  for i, mon in ipairs(save and save.party or {}) do
    local moves = mon.moves or {}
    local last = math.min(#moves + 1, Debug.MAX_MOVES)
    for slot = 1, last do
      out[#out + 1] = { mon = mon, index = i, slot = slot, move = moves[slot] and moves[slot].id or nil }
    end
  end
  return out
end

-- Puts move `id` in `slot` with full PP.  A move the Pokemon knows in
-- another slot is refused.  Answers whether it changed, and why not.
function Debug.teach(mon, slot, id, moves)
  mon.moves = mon.moves or {}
  for i, m in ipairs(mon.moves) do
    if i ~= slot and m.id == id then return false, "already known" end
  end
  if slot > #mon.moves + 1 or slot > Debug.MAX_MOVES then return false, "no such slot" end
  local pp = moves and moves[id] and moves[id].pp or 0
  mon.moves[slot] = { id = id, pp = pp, maxPp = pp }
  return true
end

-- The new TMs' item ids, TM51 first.
function Debug.tmIds(Machines, TmItems)
  local out = {}
  for i, move in ipairs(Machines.NEW) do out[i] = TmItems.itemId(move) end
  return out
end

-- Gives every new TM the bag lacks, one each.  Answers how many.
function Debug.giveTms(save, data, Bag, ids)
  local n = 0
  for _, id in ipairs(ids) do
    local have = save.inventory and save.inventory[id] or 0
    if have == 0 and data.items and data.items[id] and Bag.add(save, id, 1, data) then n = n + 1 end
  end
  return n
end

-- The level of the test battles: the first party member's.
function Debug.level(save)
  local lead = save and save.party and save.party[1]
  return lead and tonumber(lead.level) or Debug.LEVEL
end

-- ------------------------------------------------------------ the page

-- Adds the Moveset tab.  `api` is gleaming_debug's exports; deps =
-- { Moves, Machines, TmItems, Bag, EggTutor }.
function Debug.register(api, deps)
  local all = Debug.newMoves(deps.Moves)
  local tmIds = Debug.tmIds(deps.Machines, deps.TmItems)

  local function openSlots(move, ctx)
    local game = ctx.game
    return api.list({
      title = move.name,
      hint = "A Put here   B Back",
      empty = "No party",
      rows = function()
        local rows = {}
        for _, s in ipairs(Debug.slots(game.save)) do
          rows[#rows + 1] = {
            label = ("%s  %d"):format(nameOf(game.data.pokemon[s.mon.species], s.mon.species), s.slot),
            value = Debug.moveName(game.data, s.move),
            slot = s,
          }
        end
        return rows
      end,
      onPick = function(row, pctx)
        local s = row.slot
        pctx.touch()
        local ok, why = Debug.teach(s.mon, s.slot, move.id, game.data.moves)
        pctx.say(ok and (move.name .. " taught") or ("Cannot: " .. tostring(why)))
      end,
    })
  end

  local function openTeach()
    local labels = {}
    for i, t in ipairs(Debug.TABS) do labels[i] = t[1] end
    return api.list({
      title = "New moves",
      tabs = labels,
      hint = "A Teach   SEL Tab   B Back",
      rows = function(tab)
        local rows = {}
        for _, m in ipairs(Debug.tabMoves(all, tab or 1)) do
          rows[#rows + 1] = { label = m.name, value = Debug.moveText(m), move = m }
        end
        return rows
      end,
      onPick = function(row, ctx) openSlots(row.move, ctx) end,
    })
  end

  local function openTests(ctx)
    local game = ctx.game
    return api.list({
      title = "Mechanic tests",
      hint = "A Fight   B Back",
      rows = function()
        local rows = {}
        for _, test in ipairs(Debug.TESTS) do
          rows[#rows + 1] = { label = test.label,
            value = nameOf(game.data.pokemon and game.data.pokemon[test.species], test.species), test = test }
        end
        return rows
      end,
      onPick = function(row, pctx)
        local test = row.test
        local ok, why = api.battle({
          wild = { species = test.species, level = Debug.level(game.save), moves = test.moves },
        })
        if not ok then pctx.say("Cannot fight: " .. tostring(why)) end
      end,
    })
  end

  return api.addPage({
    id = Debug.ID,
    title = Debug.TITLE,
    rows = {
      { label = "Teach a new move", value = #all .. " moves", action = openTeach },
      { label = "Give the new TMs",
        value = ("TM%d-TM%d"):format(deps.Machines.FIRST, deps.Machines.FIRST + #tmIds - 1),
        action = function(ctx)
          local game = ctx.game
          ctx.touch()
          local n = Debug.giveTms(game.save, game.data, deps.Bag, tmIds)
          ctx.say(n > 0 and (n .. " TMs added") or "The bag has them all")
        end },
      { label = "Mechanic tests", value = #Debug.TESTS .. " battles", action = openTests },
      deps.EggTutor and { label = "Egg-move tutor", value = "Route 34", action = function(ctx)
        local game = ctx.game
        local world = game and game.world
        if not world then return ctx.say("No world") end
        ctx.touch()
        if game.stack and game.stack.clear then game.stack:clear() end
        local okF, FieldMoves = pcall(require, "src.world.gen2.FieldMoves")
        if okF and world.applyPlayerState and FieldMoves.PLAYER_NORMAL then
          world:applyPlayerState(FieldMoves.PLAYER_NORMAL)
        end
        local t = deps.EggTutor
        world:warpToMapId(t.MAP, t.X, t.Y + 1, "up")
      end } or nil,
    },
  })
end

return Debug
