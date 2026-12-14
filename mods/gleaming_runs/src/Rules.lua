-- The run rules a save is started with (docs/dev/runs-plan.md): what each
-- row offers, the defaults, the values one rule forces on another, and the
-- locks while another mod of the index does the same job.
--
-- A save's rules are a plain table, written once at New Game into the
-- mod's save bucket:
--   { nuzlocke = bool, challenge = "off"/"monotype"/"solo"/"noItems"/
--     "hardcore"/"inverse", type = "FIRE" (Monotype only),
--     randomizer = "off"/"wild"/"all", seed = 0-99999 (randomizer only),
--     starter = "classic"/"any", species = "PIKACHU" (Any only) }
-- Nothing here reads the engine, so the tests run it alone.
local Rules = {}

Rules.CHALLENGES = {
  { "OFF", "off" }, { "MONOTYPE", "monotype" }, { "SOLO", "solo" },
  { "NO ITEMS", "noItems" }, { "HARDCORE", "hardcore" }, { "INVERSE", "inverse" },
}

-- Gold, Silver and Crystal's 17 types, in their own order (no Fairy).
Rules.TYPES = {
  "NORMAL", "FIGHTING", "FLYING", "POISON", "GROUND", "ROCK", "BUG", "GHOST", "STEEL",
  "FIRE", "WATER", "GRASS", "ELECTRIC", "PSYCHIC", "ICE", "DRAGON", "DARK",
}

Rules.RANDOMIZERS = { { "OFF", "off" }, { "WILD", "wild" }, { "ALL", "all" } }

Rules.STARTERS = { { "CLASSIC", "classic" }, { "ANY", "any" } }

Rules.SEED_MAX = 99999

-- The other mods of the index that do the same job.  With one installed,
-- its rows stay Off here, so two mods never run the same rule.
Rules.OTHERS = {
  nuzlocke = { "nuzlocke" },          -- Stone696's Nuzlocke (also a randomizer)
  starter = { "starter_picker" },     -- inmento's Starter Picker
}

function Rules.defaults()
  return { nuzlocke = false, challenge = "off", type = Rules.TYPES[1], randomizer = "off", seed = nil,
    starter = "classic" }
end

local function valid(list, value)
  for _, entry in ipairs(list) do
    if entry[2] == value or entry == value then return true end
  end
  return false
end

-- The rules as they stand once every forced value is applied.  `locks` says
-- which rows another mod holds: { nuzlocke = "<mod id>", starter = "..." }.
-- A copy; `r` is not changed.
function Rules.normalize(r, locks)
  r, locks = r or {}, locks or {}
  local out = Rules.defaults()
  out.nuzlocke = r.nuzlocke == true
  if valid(Rules.CHALLENGES, r.challenge) then out.challenge = r.challenge end
  if valid(Rules.TYPES, r.type) then out.type = r.type end
  if valid(Rules.RANDOMIZERS, r.randomizer) then out.randomizer = r.randomizer end
  if valid(Rules.STARTERS, r.starter) then out.starter = r.starter end
  if type(r.species) == "string" and r.species ~= "" then out.species = r.species end
  local seed = tonumber(r.seed)
  if seed then out.seed = math.max(0, math.min(Rules.SEED_MAX, math.floor(seed))) end
  if locks.nuzlocke then
    out.nuzlocke, out.challenge, out.randomizer = false, "off", "off"
  end
  if locks.starter then out.starter = "classic" end
  -- Hardcore is the Nuzlocke and No Items, both held on.
  if out.challenge == "hardcore" then out.nuzlocke = true end
  -- RANDOMIZER All picks the starters too.
  if out.randomizer == "all" then out.starter = "classic" end
  if out.challenge ~= "monotype" then out.type = nil end
  if out.randomizer == "off" then out.seed = nil end
  if out.starter ~= "any" then out.species = nil end
  return out
end

-- Which row a rule forces, and why: "hardcore" holds NUZLOCKE, "all" holds
-- STARTER, a mod id holds its rows.  nil when the row is free.
function Rules.heldBy(r, locks, key)
  locks = locks or {}
  if key == "nuzlocke" or key == "challenge" or key == "randomizer" or key == "seed" or key == "type" then
    if locks.nuzlocke then return locks.nuzlocke end
  end
  if (key == "starter" or key == "species") and locks.starter then return locks.starter end
  if key == "nuzlocke" and r and r.challenge == "hardcore" then return "hardcore" end
  if key == "starter" and r and r.randomizer == "all" then return "all" end
  return nil
end

-- Whether rule `kind` is on: "nuzlocke", "monotype", "solo", "noItems",
-- "hardcore", "inverse", "randomizer", "anyStarter".  Hardcore counts as
-- the Nuzlocke and No Items too.
function Rules.on(r, kind)
  if type(r) ~= "table" then return false end
  if kind == "nuzlocke" then return r.nuzlocke == true end
  if kind == "randomizer" then return r.randomizer == "wild" or r.randomizer == "all" end
  if kind == "anyStarter" then return r.starter == "any" end
  if kind == "noItems" and r.challenge == "hardcore" then return true end
  return r.challenge == kind and kind ~= "off"
end

-- The next value of a list after `value`, `dir` (+1 or -1) steps on,
-- wrapping.  Entries are { label, value } pairs or plain values.
function Rules.step(list, value, dir)
  local at = 1
  for i, entry in ipairs(list) do
    local v = type(entry) == "table" and entry[2] or entry
    if v == value then at = i break end
  end
  local n = #list
  local i = ((at - 1 + (dir or 1)) % n) + 1
  local entry = list[i]
  return type(entry) == "table" and entry[2] or entry
end

-- A value's label in `list` ("noItems" -> "NO ITEMS").
function Rules.label(list, value)
  for _, entry in ipairs(list) do
    if type(entry) == "table" then
      if entry[2] == value then return entry[1] end
    elseif entry == value then
      return entry
    end
  end
  return tostring(value)
end

-- The seed as the row shows it: five digits.
function Rules.seedText(seed)
  return ("%05d"):format(tonumber(seed) or 0)
end

-- The seed with digit `at` (1 = leftmost of five) moved `dir`, wrapping 9 to 0.
function Rules.seedDigit(seed, at, dir)
  local digits = {}
  for ch in Rules.seedText(seed):gmatch("%d") do digits[#digits + 1] = tonumber(ch) end
  digits[at] = (digits[at] + dir) % 10
  return tonumber(table.concat(digits))
end

-- One line per rule that is on, for OPTIONS and the other mods.
function Rules.summary(r)
  local out = {}
  if not r then return out end
  if r.nuzlocke then out[#out + 1] = "NUZLOCKE" end
  if r.challenge and r.challenge ~= "off" then
    local text = Rules.label(Rules.CHALLENGES, r.challenge)
    if r.challenge == "monotype" and r.type then text = text .. " " .. r.type end
    out[#out + 1] = text
  end
  if Rules.on(r, "randomizer") then
    out[#out + 1] = Rules.label(Rules.RANDOMIZERS, r.randomizer) .. " " .. Rules.seedText(r.seed)
  end
  if r.starter == "any" then out[#out + 1] = "ANY STARTER" .. (r.species and (" " .. r.species) or "") end
  return out
end

return Rules
