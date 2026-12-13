-- The Battle Hall's and the Battle Arcade's sets checked against the game
-- (docs/dev/frontier-plan.md, decision 8), run by tools/driver.sh on the
-- player's own Crystal ROM:
--
--   DRIVER_MODS="gleaming_frontier" tools/driver.sh tools/frontier_sets.lua
--   DRIVER_MODS="gleaming_split gleaming_moveset gleaming_abilities gleaming_frontier" \
--     tools/driver.sh tools/frontier_sets.lua
--
-- Every set of src/annex/Sets.lua (with Gleaming Moveset's MOVESETS on
-- GLEAMING, src/annex/SetsMoveset.lua's moves in their place): a species of
-- the game that does not evolve; four different moves the species can have
-- at the Hall's lowest level (level-up of its line up to that level, TM, HM,
-- tutor, egg moves of its line); none of the banned moves; a held item of
-- the game that is not a luck item; 510 EVs at most, 252 a stat; with
-- Gleaming Abilities, an ability of the species' own.  Then how many sets
-- each type has in each tier.  Exit 0 when every set passes.
local LEVEL = 46
local BANNED = { GUILLOTINE = true, HORN_DRILL = true, FISSURE = true, DOUBLE_TEAM = true, RETURN = true,
  FRUSTRATION = true, HIDDEN_POWER = true, MINIMIZE = true, SAND_ATTACK = true, SMOKESCREEN = true,
  FLASH = true, KINESIS = true }
local LUCK = { BRIGHTPOWDER = true, FOCUS_BAND = true, QUICK_CLAW = true }
local EV_KEYS = { "hp", "attack", "defense", "speed", "specialAttack", "specialDefense" }

return function(game)
  local function say(fmt, ...) print("[frontier_sets] " .. fmt:format(...)) end
  local data = game.data
  local pokemon, moves, items = data.pokemon, data.moves, data.items
  local exports = game.mods and game.mods.exports or {}
  local frontier = exports.gleaming_frontier
  if not (frontier and frontier.Annex) then
    say("ERROR gleaming_frontier is not installed")
    love.event.quit(1)
    return
  end
  local Annex = frontier.Annex
  local abilities = exports.gleaming_abilities
  local moveset = exports.gleaming_moveset
  local movesetOn = Annex.movesetOn and Annex.movesetOn() or false
  say("abilities %s, moveset lists %s", abilities and "installed" or "not installed", movesetOn and "on" or "off")

  local parents = {}
  local evolves = {}
  for name, def in pairs(pokemon) do
    for _, row in ipairs(type(def) == "table" and def.evolutions or {}) do
      local into = row.into or row.species
      if into then
        evolves[name] = true
        parents[into] = parents[into] or {}
        table.insert(parents[into], name)
      end
    end
  end
  local function line(species)
    local out, seen = {}, {}
    local function walk(s)
      if seen[s] then return end
      seen[s] = true
      out[#out + 1] = s
      for _, p in ipairs(parents[s] or {}) do walk(p) end
    end
    walk(species)
    return out
  end
  local function has(list, move)
    for _, id in ipairs(list or {}) do if id == move then return true end end
    return false
  end
  local function legal(species, move)
    local ln = line(species)
    for _, s in ipairs(ln) do
      for _, row in ipairs(pokemon[s].levelMoves or {}) do
        if row.move == move and (row.level or 0) <= LEVEL then return true end
      end
      if has(pokemon[s].tmhm, move) or has(pokemon[s].tutorMoves, move) or has(pokemon[s].eggMoves, move) then
        return true
      end
    end
    return false
  end

  local fails, count = 0, 0
  local byType = {}
  for i, set in ipairs(Annex.sets()) do
    count = count + 1
    local why = {}
    local def = pokemon[set.species]
    if not def then
      why[#why + 1] = "no such species"
    else
      if evolves[set.species] then why[#why + 1] = "it evolves" end
      local seen = {}
      for _, m in ipairs(set.moves or {}) do
        if not moves[m] then why[#why + 1] = m .. " is no move"
        elseif not legal(set.species, m) then why[#why + 1] = m .. " is not legal" end
        if BANNED[m] then why[#why + 1] = m .. " is banned" end
        if seen[m] then why[#why + 1] = m .. " twice" end
        seen[m] = true
      end
      if #(set.moves or {}) ~= 4 then why[#why + 1] = "not four moves" end
      if not (set.item and items[set.item]) then why[#why + 1] = tostring(set.item) .. " is no item" end
      if LUCK[set.item] then why[#why + 1] = set.item .. " is a luck item" end
      local total = 0
      for _, k in ipairs(EV_KEYS) do
        local v = set.evs and set.evs[k] or 0
        total = total + v
        if v > 252 then why[#why + 1] = k .. " over 252" end
      end
      if total > 510 then why[#why + 1] = "EVs over 510" end
      if abilities and abilities.list and set.ability then
        local list = abilities.list(set.species) or {}
        if not has(list, set.ability) then
          why[#why + 1] = set.ability .. " is not its ability (" .. table.concat(list, ", ") .. ")"
        end
      end
      for _, t in ipairs(def.types or {}) do
        byType[t] = byType[t] or { [0] = 0, 0, 0, 0 }
        byType[t][set.tier] = byType[t][set.tier] + 1
      end
    end
    if #why > 0 then
      fails = fails + 1
      say("FAIL %d %s: %s", i, set.species, table.concat(why, "; "))
    end
  end
  local types = {}
  for t in pairs(byType) do types[#types + 1] = t end
  table.sort(types)
  for _, t in ipairs(types) do
    local c = byType[t]
    say("type %-13s tier0 %2d  tier1 %2d  tier2 %2d  tier3 %2d", t, c[0], c[1], c[2], c[3])
  end
  say("%d sets, %d failed", count, fails)
  love.event.quit(fails == 0 and 0 or 1)
end
