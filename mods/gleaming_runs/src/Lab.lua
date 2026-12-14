-- Elm's three balls (RANDOMIZER All, and ANY STARTER): the rows of the lab's
-- scripts that name a starter, rewritten in place with the originals kept.
--
-- Each ball is the script whose `givepoke` gives Chikorita, Cyndaquil or
-- Totodile.  In it: `pokepic` (species, object and its argument), `cry`
-- (id), `getmonname` (species), `givepoke` (species), the `setevent` that
-- marks which starter was taken (EVENT_GOT_<STARTER>_FROM_ELM: Silver's
-- team, and the mods that read it, follow it) and Elm's question ("So, you
-- like / CHIKORITA, the / grass POKéMON?"), whose name and type are swapped.
-- Gold, Silver and Crystal number a species as its Pokedex number, which
-- is the species table's `index`.
--
-- Nothing here reads the engine, so the tests run it alone.
local Lab = {}

Lab.STARTERS = { "CHIKORITA", "CYNDAQUIL", "TOTODILE" }

local NUMBERED = { pokepic = true, cry = true, getmonname = true, givepoke = true }

local function numberOf(pokemon, id)
  local def = pokemon and pokemon[id]
  return type(def) == "table" and def.index or nil
end

-- The rows of a script that hold number `n`, as { row, field } and
-- { row, "args" } for the argument list.
local function holders(list, n)
  local out = {}
  for _, row in ipairs(list) do
    if type(row) == "table" and NUMBERED[row.op] then
      for _, field in ipairs({ "species", "id", "object" }) do
        if row[field] == n then out[#out + 1] = { row = row, field = field } end
      end
      if type(row.args) == "table" and row.args[1] == n then out[#out + 1] = { row = row, args = true } end
    end
  end
  return out
end

-- The ball script of `list`: the starter its `givepoke` gives, or nil.
local function starterOf(list, byNumber)
  for _, row in ipairs(list) do
    if type(row) == "table" and row.op == "givepoke" and byNumber[row.species] then
      return byNumber[row.species]
    end
  end
  return nil
end

-- One ball: { starter, number, holders, event = { row, value }, ask = text
-- key }; Elm's question's original body goes into `texts`.
local function readBall(list, starter, n, text, texts)
  local ball = { starter = starter, number = n, holders = holders(list, n) }
  for _, row in ipairs(list) do
    if type(row) == "table" then
      if row.op == "setevent" and not ball.event and row.event ~= nil then
        ball.event = { row = row, value = row.event }
      elseif row.op == "writetext" and not ball.ask and type(text[row.text]) == "string"
          and text[row.text]:find(starter, 1, true) then
        ball.ask = row.text
        texts[row.text] = text[row.text]
      end
    end
  end
  return ball
end

-- One lab per game data, so every caller (the randomizer, ANY STARTER)
-- rewrites the same rows and keeps the same originals, whoever came first.
local cache = setmetatable({}, { __mode = "k" })

-- The lab from the game's data: { balls = { [starter] = ball }, texts = {} }
-- or nil when the scripts are not there.  The same `data` gives the same lab.
function Lab.collect(data)
  if type(data) == "table" and cache[data] ~= nil then return cache[data] or nil end
  local lab = Lab.read(data)
  if type(data) == "table" then cache[data] = lab or false end
  return lab
end

function Lab.read(data)
  local scripts = data and data.gen2Scripts
  local pokemon = data and data.pokemon
  if type(scripts) ~= "table" or type(pokemon) ~= "table" then return nil end
  local byNumber = {}
  for _, id in ipairs(Lab.STARTERS) do
    local n = numberOf(pokemon, id)
    if n then byNumber[n] = id end
  end
  local lab = { balls = {}, texts = {} }
  local text = data.gen2Text or {}
  for _, list in pairs(scripts) do
    local starter = type(list) == "table" and starterOf(list, byNumber)
    if starter and not lab.balls[starter] then
      lab.balls[starter] = readBall(list, starter, numberOf(pokemon, starter), text, lab.texts)
    end
  end
  if next(lab.balls) == nil then return nil end
  return lab
end

-- Elm's question with another Pokemon's name and type ("CHIKORITA, the /
-- grass POKéMON?" -> "PIKACHU, the / electric POKéMON?").
function Lab.ask(original, from, to, toType)
  local s = original:gsub(from, to, 1)
  if toType then
    s = s:gsub("(%l+)( POK)", function(_, rest) return toType:lower() .. rest end, 1)
  end
  return s
end

-- Elm's question in one ball: opts.ask, the swapped one, or the original.
local function askText(original, starter, to, pokemon, ask)
  if ask then return ask end
  if to == starter then return original end
  local def = pokemon[to]
  local name = type(def) == "table" and def.name or to
  local kind = type(def) == "table" and type(def.types) == "table" and def.types[1] or nil
  return Lab.ask(original, starter, name, kind)
end

-- The balls as `map` says ({ CHIKORITA = "PIKACHU", ... }; nil or a starter
-- missing: as the import gave them).  opts (ANY STARTER):
--   event  a starter's id: every ball sets that starter's event;
--   ask    a text body for Elm's question in every ball.
function Lab.apply(lab, map, data, opts)
  if not lab then return end
  opts = opts or {}
  local pokemon = data and data.pokemon or {}
  local text = data and data.gen2Text
  local eventTo = opts.event and lab.balls[opts.event] and lab.balls[opts.event].event
  for starter, ball in pairs(lab.balls) do
    local to = map and map[starter] or starter
    local n = numberOf(pokemon, to) or ball.number
    for _, h in ipairs(ball.holders) do
      if h.args then h.row.args[1] = n else h.row[h.field] = n end
    end
    if ball.event then
      ball.event.row.event = eventTo and eventTo.value or ball.event.value
    end
    if ball.ask and text then
      text[ball.ask] = askText(lab.texts[ball.ask], starter, to, pokemon, opts.ask)
    end
  end
end

return Lab
