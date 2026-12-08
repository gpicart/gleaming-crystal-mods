-- Gleaming AI's rows in the debug menu (gleaming_debug, a development
-- tool; docs/dev/ai-scaling-difficulty-plan.md, gleaming_ai PR 5).  Only
-- used when that mod is installed: main.lua asks `mod.find("gleaming_debug")`
-- when the game is ready and hands its exports here.  Nothing here runs in
-- a game without it.
--
-- The rows sit on the Mods page, in the AI tab, under the TRAINER AI
-- option (the debug menu lists it itself):
--
--   Last battle    every decision of the last trainer battle: the turn,
--                  the trainer's Pokemon, what it did and the rules that
--                  decided it (src/Log.lua)
--   What it did    the layers' counters since the game started, a tab per
--                  layer
--   Fight a boss   a leader, the Elite Four, the rival...: the battle is
--                  the debug menu's own, the party and the bag come back
--                  after it
local Debug = {}

Debug.ID = "gleaming_ai"
Debug.TITLE = "AI"
-- The counters' tabs: a title and the flat keys' prefixes it shows.
Debug.TABS = {
  { "Set aside", { "dismissed.", "stuckSwitches" } },
  { "Not now", { "notNow.", "finished" } },
  { "SHARP", { "sharp." } },
  { "Switch", { "held.", "replaced." } },
}
-- The game's bosses, in this order (as tools/ai_audit.lua counts them).
Debug.BOSSES = { "FALKNER", "BUGSY", "WHITNEY", "MORTY", "CHUCK", "JASMINE", "PRYCE", "CLAIR",
  "WILL", "KOGA", "BRUNO", "KAREN", "CHAMPION",
  "BROCK", "MISTY", "LT_SURGE", "ERIKA", "JANINE", "SABRINA", "BLAINE", "BLUE", "RED",
  "RIVAL1", "RIVAL2", "EXECUTIVEM", "EXECUTIVEF" }

-- ------------------------------------------------------------ pure

-- "THUNDERPUNCH" -> "Thunderpunch", "LT_SURGE" -> "Lt Surge".
function Debug.pretty(text)
  text = tostring(text or "?"):gsub("<PK><MN>", "PKMN"):gsub("_", " ")
  return (text:gsub("[^%s]+", function(w)
    if not w:match("%a") then return w end
    local out = w:sub(1, 1):upper() .. w:sub(2):lower()
    return (out:gsub("([%.%-])(%l)", function(sep, c) return sep .. c:upper() end))
  end))
end

local function nameIn(list, id)
  local def = list and list[id]
  local name = type(def) == "table" and def.name
  if type(name) ~= "string" or name == "" then name = id end
  return Debug.pretty(name)
end

-- One log entry as a row: { label = "T3 Pidgeotto: Gust", value =
-- "KO first" }.
function Debug.entryRow(data, e)
  local who = nameIn(data and data.pokemon, e.species)
  local what
  if e.kind == "move" then what = e.move and nameIn(data and data.moves, e.move) or "-"
  elseif e.kind == "switch" then what = "switch to " .. nameIn(data and data.pokemon, e.into)
  elseif e.kind == "item" then what = nameIn(data and data.items, e.item)
  elseif e.kind == "sent" then what = "sent in"
  else what = tostring(e.kind) end
  local why = e.why and #e.why > 0 and table.concat(e.why, ", ") or "Crystal"
  return { label = ("T%d %s: %s"):format(tonumber(e.turn) or 0, who, what), value = why }
end

-- The counters of a tab (1-4) above zero: { { label, value } }, by label.
function Debug.countRows(flat, tab, word)
  local prefixes = Debug.TABS[tab] and Debug.TABS[tab][2] or {}
  local rows = {}
  for key, n in pairs(flat or {}) do
    if n > 0 then
      for _, p in ipairs(prefixes) do
        if key:sub(1, #p) == p then
          rows[#rows + 1] = { label = word(key) or key, value = tostring(n) }
          break
        end
      end
    end
  end
  table.sort(rows, function(a, b) return a.label < b.label end)
  return rows
end

-- The bosses the game has: { { id, label, members = { { member, name } } } }.
function Debug.bosses(data)
  local classes = data and data.trainers and data.trainers.classes or {}
  local out = {}
  for _, id in ipairs(Debug.BOSSES) do
    local class = classes[id]
    if type(class) == "table" and type(class.trainers) == "table" then
      local members = {}
      for i, m in ipairs(class.trainers) do
        if type(m) == "table" and type(m.party) == "table" and #m.party > 0 then
          members[#members + 1] = { member = i, name = m.id or m.name or tostring(i) }
        end
      end
      if #members > 0 then
        local label = Debug.pretty(id)
        if id == "RIVAL1" or id == "RIVAL2" then label = "Rival " .. id:sub(-1)
        elseif id == "EXECUTIVEM" or id == "EXECUTIVEF" then label = "Executive " .. id:sub(-1) end
        out[#out + 1] = { id = id, label = label, members = members }
      end
    end
  end
  return out
end

-- ------------------------------------------------------------ the page

-- Adds the AI tab.  `api` is gleaming_debug's exports; `deps` = { Log,
-- stats (the layers' counters) }.
function Debug.register(api, deps)
  local Log = deps.Log

  local function openLog(ctx)
    local data = ctx.game and ctx.game.data
    return api.list({
      title = "Last battle",
      hint = "B Back",
      empty = "No trainer battle yet",
      rows = function()
        local rows = {}
        for _, e in ipairs(Log.entries()) do rows[#rows + 1] = Debug.entryRow(data, e) end
        return rows
      end,
    })
  end

  local function openCounts()
    local tabs = {}
    for i, t in ipairs(Debug.TABS) do tabs[i] = t[1] end
    return api.list({
      title = "What it did",
      tabs = tabs,
      hint = "SEL Tab   B Back",
      empty = "Nothing yet",
      rows = function(tab) return Debug.countRows(Log.flatten(deps.stats), tab or 1, Log.word) end,
    })
  end

  local function fight(ctx, class, m)
    local ok, why = api.battle({ trainer = { class = class.id, member = m.member } })
    if not ok then ctx.say("Cannot fight: " .. tostring(why)) end
    return ok
  end

  local function openBosses(ctx)
    local all = Debug.bosses(ctx.game and ctx.game.data)
    return api.list({
      title = "Fight a boss",
      hint = "A Fight   B Back",
      empty = "No boss",
      rows = function()
        local rows = {}
        for _, class in ipairs(all) do
          if #class.members == 1 then
            rows[#rows + 1] = { label = class.label, value = "Fight",
              action = function(c) return fight(c, class, class.members[1]) end }
          else
            rows[#rows + 1] = { label = class.label, value = #class.members .. " battles",
              action = function()
                return api.list({
                  title = class.label,
                  hint = "A Fight   B Back",
                  rows = function()
                    local out = {}
                    for _, m in ipairs(class.members) do
                      out[#out + 1] = { label = Debug.pretty(m.name), value = "Fight",
                        action = function(c) return fight(c, class, m) end }
                    end
                    return out
                  end,
                })
              end }
          end
        end
        return rows
      end,
    })
  end

  return api.addPage({
    id = Debug.ID,
    title = Debug.TITLE,
    rows = function()
      return {
        { label = "Last battle", value = function() return #Log.entries() .. " decisions" end, action = openLog },
        { label = "What it did", value = "since start", action = openCounts },
        { label = "Fight a boss", value = "leaders, rival...", action = openBosses },
      }
    end,
  })
end

return Debug
