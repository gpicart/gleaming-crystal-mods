-- Gleaming Wild's rows in the debug menu (gleaming_debug, a development
-- tool).  Only used when that mod is installed: main.lua asks
-- `mod.find("gleaming_debug")` when the game is ready and hands its exports
-- here.  Nothing here runs in a game without it.
--
-- On the Mods page, in the Wild tab (under the WILD row the page draws
-- itself from the mod's option):
--
--   Last encounter   the version the last wild encounter rolled
--   Puzzles solved   the Ruins of Alph puzzles that owe a fossil; A solves
--                    the three
--   Fossils given    how many the scientist has given; A forgets them
--   Go to scientist  warps in front of him (research center)
--   <Legend> caught  one row per legend (src/Legends.lua): YES / NO, A
--                    flips it (Mewtwo and Mew also need Red beaten: the
--                    last row sets it)
local Debug = {}

Debug.ID = "gleaming_wild"
Debug.TITLE = "Wild"
Debug.VERSIONS = { CRYSTAL = "Crystal", GOLD = "Gold", SILVER = "Silver" }

-- "Gold" for the version key, "-" before any encounter.
function Debug.versionName(v)
  if v == nil then return "-" end
  return Debug.VERSIONS[tostring(v):upper()] or tostring(v)
end

-- The legends' rows from Legends' exports (`legends`: caught(key),
-- setCaught(key, on), setRedBeaten(on)) and their LIST.
function Debug.legendRows(legends, list)
  local rows = {}
  for _, l in ipairs(list) do
    local key = l.key or tostring(l.species):lower()
    local name = tostring(l.species):sub(1, 1) .. tostring(l.species):sub(2):lower()
    rows[#rows + 1] = { label = name .. " caught",
      value = function() return legends.caught(key) and "YES" or "NO" end,
      action = function(c)
        legends.setCaught(key, not legends.caught(key))
        if c and c.touch then c.touch() end
      end }
  end
  if legends.setRedBeaten then
    rows[#rows + 1] = { label = "Red beaten", value = "set",
      action = function(c)
        legends.setRedBeaten(true)
        if c and c.touch then c.touch() end
        if c and c.say then c.say("Red counts as beaten") end
      end }
  end
  return rows
end

-- `deps` = { Fossils, store() (the mod's save), last() (the last version),
-- solved(name), solve(name), legends() (extra rows or nil) }.
function Debug.register(api, deps)
  local Fossils = deps.Fossils

  local function solvedCount()
    local n = 0
    for _, row in ipairs(Fossils.LIST) do if deps.solved(row.puzzle) then n = n + 1 end end
    return n
  end
  local function givenCount()
    local n = 0
    for _, row in ipairs(Fossils.LIST) do if Fossils.given(deps.store(), row.species) then n = n + 1 end end
    return n
  end

  return api.addPage({
    id = Debug.ID,
    title = Debug.TITLE,
    rows = function()
      local rows = {
        { label = "Last encounter", value = function() return Debug.versionName(deps.last()) end, dim = true },
        { label = "Puzzles solved", value = function() return ("%d/3"):format(solvedCount()) end,
          action = function(c)
            for _, row in ipairs(Fossils.LIST) do deps.solve(row.puzzle) end
            if c and c.touch then c.touch() end
            if c and c.say then c.say("KABUTO, OMANYTE and AERODACTYL puzzles solved") end
          end },
        { label = "Fossils given", value = function() return ("%d/3"):format(givenCount()) end,
          action = function(c)
            local store = deps.store()
            for _, row in ipairs(Fossils.LIST) do store:set(Fossils.saveKey(row.species), nil) end
            store:set(Fossils.TOLD, nil)
            if c and c.touch then c.touch() end
            if c and c.say then c.say("Fossils and the call forgotten") end
          end },
        { label = "Go to scientist", value = "Alph",
          action = function(c)
            local game = c and c.game
            local world = game and game.world
            if not world then return c and c.say and c.say("No world") end
            c.touch()
            if game.stack and game.stack.clear then game.stack:clear() end
            world:warpToMapId(Fossils.MAP, Fossils.X, Fossils.Y + 1, "up")
          end },
      }
      local extra = deps.legends and deps.legends()
      for _, row in ipairs(extra or {}) do rows[#rows + 1] = row end
      return rows
    end,
  })
end

return Debug
