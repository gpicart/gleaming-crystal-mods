-- Is a move one a Pokemon can have in Crystal?  (docs/dev/
-- ai-scaling-difficulty-plan.md, gleaming_difficulty: "Legal".)
--
-- Read from the game's own records as gen1recomp imports them (with
-- gleaming_moveset installed, the lists it put there):
--   * a level-up move of the species or of any stage before it, at the
--     Pokemon's level or below;
--   * a TM, HM or move tutor move of the species or of a stage before it;
--   * an egg move of any stage of its line (Pichu's for a Raichu).
-- Answers how a move is had ("level", "machine", "tutor", "egg") or nil.
local Legal = {}

-- Every species that evolves into another, built once a species table.
local fromCache = setmetatable({}, { __mode = "k" })
local function parents(pokemon, species)
  local index = fromCache[pokemon]
  if not index then
    index = {}
    for name, def in pairs(pokemon) do
      for _, row in ipairs(type(def) == "table" and def.evolutions or {}) do
        local into = row.into or row.species
        if into and into ~= name then
          index[into] = index[into] or {}
          table.insert(index[into], name)
        end
      end
    end
    fromCache[pokemon] = index
  end
  return index[species] or {}
end

-- The species and every stage before it.
function Legal.line(pokemon, species)
  local out, seen = {}, {}
  local function walk(s, depth)
    if seen[s] or depth > 4 then return end
    seen[s] = true
    out[#out + 1] = s
    for _, p in ipairs(parents(pokemon, s)) do walk(p, depth + 1) end
  end
  walk(species, 0)
  return out
end

local function has(list, move)
  for _, id in ipairs(type(list) == "table" and list or {}) do
    if id == move then return true end
  end
  return false
end

function Legal.how(pokemon, species, level, move)
  if type(pokemon) ~= "table" or not pokemon[species] then return nil end
  local line = Legal.line(pokemon, species)
  for _, s in ipairs(line) do
    for _, row in ipairs(pokemon[s].levelMoves or {}) do
      if row.move == move and (row.level or 0) <= (level or 100) then return "level" end
    end
  end
  for _, s in ipairs(line) do
    if has(pokemon[s].tmhm, move) then return "machine" end
    if has(pokemon[s].tutorMoves, move) then return "tutor" end
  end
  for _, s in ipairs(line) do
    if has(pokemon[s].eggMoves, move) then return "egg" end
  end
  return nil
end

-- The moves of a Pokemon no rule gives it, as a list.
function Legal.illegal(pokemon, mon)
  local out = {}
  for _, m in ipairs(type(mon) == "table" and mon.moves or {}) do
    local id = type(m) == "table" and m.id or m
    if id and not Legal.how(pokemon, mon.species, mon.level, id) then out[#out + 1] = id end
  end
  return out
end

-- The EV checks: 510 in all, 252 a stat.  Answers nil or what is wrong.
function Legal.evProblem(evs)
  if type(evs) ~= "table" then return nil end
  if evs.special ~= nil then return nil end -- Crystal's stat experience
  local total = 0
  for _, key in ipairs({ "hp", "attack", "defense", "speed", "specialAttack", "specialDefense" }) do
    local v = evs[key] or 0
    if v > 252 then return key .. " " .. v .. " > 252" end
    total = total + v
  end
  if total > 510 then return "total " .. total .. " > 510" end
  return nil
end

return Legal
