-- Gleaming Split's rows in the debug menu (gleaming_debug, a development
-- tool; docs/dev/debug-plan.md, pull request 4).  Only used when that mod
-- is installed: main.lua asks `mod.find("gleaming_debug")` and hands its
-- exports here.  Nothing here runs in a game without it.
--
-- The rows sit on the Mods page, in the Split tab, under the SPLIT switch
-- the page already shows:
--
--   Move categories   every move by its category: the ones the split
--                     changes from Crystal's rule first, then physical,
--                     special and status (a tab each)
--   Physical wall     a wild Steelix, Blissey, Wobbuffet at the lead's
--   Special wall      level, knowing one move: Splash for the walls (to
--   Counter           compare a physical and a special hit), Counter or
--   Mirror Coat       Mirror Coat alone (to see which hits they answer)
--
-- The battles are the debug menu's own: the party and the bag come back
-- after them.
local Debug = {}

Debug.ID = "gleaming_split"
Debug.TITLE = "Split"
Debug.LEVEL = 50 -- with no party to read a level from

Debug.TESTS = {
  { label = "Physical wall", species = "STEELIX", moves = { "SPLASH" } },
  { label = "Special wall", species = "BLISSEY", moves = { "SPLASH" } },
  { label = "Counter", species = "WOBBUFFET", moves = { "COUNTER" } },
  { label = "Mirror Coat", species = "WOBBUFFET", moves = { "MIRROR_COAT" } },
}

Debug.TABS = { "Changed", "Physical", "Special", "Status" }
Debug.SHORT = { physical = "Phys", special = "Spec", status = "" }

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

local function moveName(def, id)
  local name = type(def) == "table" and def.name
  if type(name) ~= "string" or name == "" then name = id end
  return Debug.pretty(name)
end

-- Every move the game has, with its category now and by Crystal's rule:
-- { id, name, type, category, crystal }, by name.  Struggle and the ROM's
-- empty slot are left out.
function Debug.moves(data, Categories)
  local moves = data and data.moves or {}
  local types = data and data.type_chart and data.type_chart.types
  local out = {}
  for id, def in pairs(moves) do
    if type(def) == "table" and id ~= "NO_MOVE" and id ~= "STRUGGLE" then
      local category = Categories.of(id, def.type, types)
      if category then
        out[#out + 1] = { id = id, name = moveName(def, id), type = def.type, category = category,
          crystal = category ~= "status" and Categories.byType(def.type, types) or "status" }
      end
    end
  end
  table.sort(out, function(a, b)
    if a.name ~= b.name then return a.name < b.name end
    return a.id < b.id
  end)
  return out
end

-- The moves of a tab: 1 the changed ones, 2-4 a category.
function Debug.tabMoves(all, tab)
  local want = ({ nil, "physical", "special", "status" })[tab]
  local out = {}
  for _, m in ipairs(all) do
    if tab == 1 then
      if m.category ~= m.crystal then out[#out + 1] = m end
    elseif m.category == want then
      out[#out + 1] = m
    end
  end
  return out
end

function Debug.changedCount(all)
  return #Debug.tabMoves(all, 1)
end

-- What a move's row says on the right: "Ghost  Spec".
function Debug.moveText(m)
  local short = Debug.SHORT[m.category] or ""
  local kind = Debug.pretty(m.type)
  return short ~= "" and (kind .. "  " .. short) or kind
end

-- The level of the test battles: the first party member's.
function Debug.level(save)
  local lead = save and save.party and save.party[1]
  return lead and tonumber(lead.level) or Debug.LEVEL
end

-- ------------------------------------------------------------ the page

-- Adds the Split tab.  `api` is gleaming_debug's exports.
function Debug.register(api, Categories)
  local function openCategories(ctx)
    local all = Debug.moves(ctx.game and ctx.game.data, Categories)
    return api.list({
      title = "Categories",
      tabs = Debug.TABS,
      hint = "SEL Tab   B Back",
      empty = "No move",
      rows = function(tab)
        local rows = {}
        for _, m in ipairs(Debug.tabMoves(all, tab or 1)) do
          rows[#rows + 1] = { label = m.name, value = Debug.moveText(m) }
        end
        return rows
      end,
    })
  end

  local function fight(ctx, test)
    local game = ctx.game
    local ok, why = api.battle({
      wild = { species = test.species, level = Debug.level(game and game.save), moves = test.moves },
    })
    if not ok then ctx.say("Cannot fight: " .. tostring(why)) end
    return ok
  end

  return api.addPage({
    id = Debug.ID,
    title = Debug.TITLE,
    rows = function(ctx)
      local data = ctx and ctx.game and ctx.game.data
      local rows = {
        { label = "Move categories",
          value = function() return Debug.changedCount(Debug.moves(data, Categories)) .. " changed" end,
          action = openCategories },
      }
      for _, test in ipairs(Debug.TESTS) do
        rows[#rows + 1] = {
          label = test.label,
          value = function()
            local def = data and data.pokemon and data.pokemon[test.species]
            return moveName(def, test.species)
          end,
          action = function(c) return fight(c, test) end,
        }
      end
      return rows
    end,
  })
end

return Debug
