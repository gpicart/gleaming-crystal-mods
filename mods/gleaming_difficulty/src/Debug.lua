-- Gleaming Difficulty's rows in the debug menu (gleaming_debug, a
-- development tool; docs/dev/ai-scaling-difficulty-plan.md,
-- gleaming_difficulty PR 6).  Only used when that mod is installed: main.lua
-- asks `mod.find("gleaming_debug")` when the game is ready and hands its
-- exports here.  Nothing here runs in a game without it.
--
-- The rows sit on the Mods page, in the Difficulty tab, under the DIFFICULTY
-- option (the debug menu lists it itself):
--
--   Boss spread      the share of the full spread a boss gets now (thirds,
--                    by the player's badges and DIFFICULTY)
--   Boss moves       Crystal's written moves, or Gleaming Moveset's
--                    (src/teams/moveset.lua) when it is installed and on
--   Preview a boss   every boss class; a team shows each Pokemon as the
--                    battle would bring it now (level, held item, EV
--                    total, its four moves) and "Fight"
--
-- The battles are the debug menu's own: the party and the bag come back
-- after them.
local Debug = {}

Debug.ID = "gleaming_difficulty"
Debug.TITLE = "Difficulty"

-- ------------------------------------------------------------ pure

-- "LT_SURGE" -> "Lt Surge", "PSYCHIC_M" -> "Psychic".
function Debug.pretty(text)
  text = tostring(text or "?"):gsub("<PK><MN>", "PKMN"):gsub("_M$", ""):gsub("_", " ")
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

-- "2/3 (2 badges)", "Full", "None".
function Debug.shareText(share, badges)
  local text
  if not share or share <= 0 then text = "None"
  elseif share >= 3 then text = "Full"
  else text = share .. "/3" end
  if badges then text = text .. (" (%d badges)"):format(badges) end
  return text
end

local function isRival(id) return id == "RIVAL1" or id == "RIVAL2" end

-- A class's battles with a team: { { member, id, name } }.
local function membersOf(id, class)
  local out = {}
  for member, row in ipairs(class.trainers) do
    if type(row) == "table" and type(row.party) == "table" and #row.party > 0 then
      local name
      if isRival(id) or row.name == "?" then
        name = Debug.pretty(tostring(row.id or member):gsub("^RIVAL%d_", ""))
      else
        name = Debug.pretty(row.name)
      end
      out[#out + 1] = { member = member, id = row.id, name = name }
    end
  end
  return out
end

local function labelOf(id, class, members)
  if isRival(id) then return "Rival " .. id:sub(-1) end
  local label = Debug.pretty(class.name or id)
  if #members == 1 and members[1].name ~= label then label = label .. " " .. members[1].name end
  return label
end

-- The boss classes of the trainer table with a team, in the game's class
-- order: { { id, index, label, members = { { member, id, name } } } }.
function Debug.bosses(data, isBoss)
  local list = {}
  for id, class in pairs(data and data.trainers and data.trainers.classes or {}) do
    if type(class) == "table" and class.index and type(class.trainers) == "table" and isBoss(id) then
      list[#list + 1] = { id = id, class = class }
    end
  end
  table.sort(list, function(a, b)
    if a.class.index ~= b.class.index then return a.class.index < b.class.index end
    return a.id < b.id
  end)
  local out = {}
  for _, e in ipairs(list) do
    local members = membersOf(e.id, e.class)
    if #members > 0 then
      out[#out + 1] = { id = e.id, index = e.class.index, members = members, label = labelOf(e.id, e.class, members) }
    end
  end
  -- Crystal's two Rocket Executives read the same: M and F tell them apart.
  local count = {}
  for _, entry in ipairs(out) do count[entry.label] = (count[entry.label] or 0) + 1 end
  for _, entry in ipairs(out) do
    if count[entry.label] > 1 then entry.label = entry.label .. " " .. (entry.id:match("([MF])$") or entry.id) end
  end
  return out
end

local EV_KEYS = { "hp", "attack", "defense", "speed", "specialAttack", "specialDefense" }

-- A built team's rows: each Pokemon ("Miltank 20", its held item), its EV
-- total and its four moves under it.
function Debug.teamRows(data, party)
  local rows = {}
  for _, mon in ipairs(party or {}) do
    rows[#rows + 1] = { label = ("%s %d"):format(speciesName(data, mon.species), tonumber(mon.level) or 0),
      value = mon.item and Debug.pretty(mon.item) or "-" }
    local total = 0
    for _, key in ipairs(EV_KEYS) do total = total + (mon.statExp and mon.statExp[key] or 0) end
    for _, m in ipairs(mon.moves or {}) do
      rows[#rows + 1] = { label = "  " .. Debug.pretty(type(m) == "table" and m.id or m), value = "" }
    end
    rows[#rows + 1] = { label = "  EVs", value = tostring(total) }
  end
  return rows
end

-- A bag's items in one line ("Max Potion x2, Full Heal"), "-" for none.
function Debug.bagText(items)
  local order, count = {}, {}
  for _, id in ipairs(items or {}) do
    if not count[id] then order[#order + 1] = id; count[id] = 0 end
    count[id] = count[id] + 1
  end
  local out = {}
  for _, id in ipairs(order) do
    out[#out + 1] = Debug.pretty(id) .. (count[id] > 1 and (" x" .. count[id]) or "")
  end
  return #out > 0 and table.concat(out, ", ") or "-"
end

-- ------------------------------------------------------------ the page

-- Adds the Difficulty tab.  `api` is gleaming_debug's exports; deps =
-- { Trainers, Runtime, isBoss(classId), share() (thirds), badges(),
-- movesetOn(), bag(classId, memberId, party) (the battle's bag, optional) }.
function Debug.register(api, deps)
  -- The team the battle would bring, built as the battle builds it: the
  -- game's lookup, then every mod's `trainer.party` link.
  local function built(game, class, m)
    local record = game.world and game.world.trainerParty and game.world:trainerParty(class.index, m.member)
    if not record then return nil end
    local party = deps.Trainers.party(game.data, record)
    return deps.Runtime.call("trainer.party", function(_, _, p) return p end, class.id, record.id, party) or party,
      record.id
  end

  local function openTeam(class, m, ctx)
    local game = ctx.game
    local title = #class.members > 1 and (class.label .. " " .. m.name) or class.label
    return api.list({
      title = title,
      hint = "A Fight   B Back",
      empty = "No team",
      rows = function()
        local party, memberId = built(game, class, m)
        if not party then return {} end
        local rows = Debug.teamRows(game.data, party)
        if deps.bag then
          rows[#rows + 1] = { label = "Bag", value = Debug.bagText(deps.bag(class.id, memberId, party)) }
        end
        rows[#rows + 1] = { label = "Fight", value = Debug.shareText(deps.share()), fight = true }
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
        for _, m in ipairs(class.members) do rows[#rows + 1] = { label = m.name, value = "", m = m } end
        return rows
      end,
      onPick = function(row, pctx) openTeam(class, row.m, pctx) end,
    })
  end

  local function openBosses(ctx)
    local all = Debug.bosses(ctx.game.data, deps.isBoss)
    return api.list({
      title = "Preview a boss",
      hint = "A Open   B Back",
      rows = function()
        local rows = {}
        for _, class in ipairs(all) do
          rows[#rows + 1] = { label = class.label,
            value = #class.members > 1 and (#class.members .. " battles") or "", class = class }
        end
        return rows
      end,
      onPick = function(row, pctx)
        if #row.class.members == 1 then return openTeam(row.class, row.class.members[1], pctx) end
        return openMembers(row.class)
      end,
    })
  end

  return api.addPage({
    id = Debug.ID,
    title = Debug.TITLE,
    rows = function()
      return {
        { label = "Boss spread", value = function() return Debug.shareText(deps.share(), deps.badges()) end },
        { label = "Boss moves", value = function() return deps.movesetOn() and "Gleaming" or "Crystal" end },
        { label = "Preview a boss", value = "Teams", action = openBosses },
      }
    end,
  })
end

return Debug
