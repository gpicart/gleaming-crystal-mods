-- The trainer card's model (docs/dev/card-plan.md, gleaming_card): what
-- the card shows, read off the save when the screen opens (and the clock
-- on every frame).  Pure: tested without LOVE.
--
--   Card.view(save, opts) -> the view src/CardView.lua draws:
--     name, id, money, dex (caught), hours, minutes, colon
--     bp       Battle Points with Gleaming Frontier, else nil
--     seed     the randomizer's seed with Gleaming Runs (RANDOMIZER on),
--              else nil
--     rank     { hof, badges, dex, completion }: the four stars
--     badges   { won, all, rows }: Johto's row of eight, and Kanto's once
--              one is won; a slot = { won, key, region, name, badge, leader,
--              town, gym, type, class, face (Johto), oam (Johto), rows and
--              inks (Kanto), head (Kanto) }
--     buttons  the keys of the buttons that have something to open
--
--     records  { list = { { key, label, met } }, met, all } with Gleaming
--              Records (its marks), else nil
--     stats    { counters, parts, total } with Gleaming Records, else nil
--
-- opts = { name (the player's default), frames (for the colon), records =
-- Gleaming Records' exports or nil, bp = Gleaming Frontier's count or nil, seed = Gleaming Runs' seed or nil }.
local base = (...):gsub("Card$", "")
local Badges = require(base .. "Badges")

local Card = {}

-- The Pokedex star: every Pokemon but Mew and Celebi, which Crystal only
-- gives through events (Gleaming Records' Pokedex mark is the same list).
Card.DEX_ALL = 251
Card.DEX_EVENT = { MEW = true, CELEBI = true, [151] = true, [251] = true }
Card.DEX_STAR = Card.DEX_ALL - 2
Card.BADGES_ALL = 16

-- Whether the save has badge `key` (the save keys them by name or by the
-- position in the engine's bit order, `bit`).
local function has(set, key, bit)
  set = set or {}
  return set[key] == true or (bit ~= nil and set[bit] == true)
end

-- The engine's bit order (FieldMoves.JOHTO_BADGES / KANTO_BADGES), for a
-- save keyed by position.
Card.JOHTO_BITS = { "ZEPHYR", "HIVE", "PLAIN", "FOG", "MINERAL", "STORM", "GLACIER", "RISING" }
Card.KANTO_BITS = { "BOULDER", "CASCADE", "THUNDER", "RAINBOW", "SOUL", "MARSH", "VOLCANO", "EARTH" }

local function bitOf(list, key)
  for i, k in ipairs(list) do if k == key then return i end end
  return nil
end

-- A row of slots from the badges' data and the save's set.
local function row(label, list, set, bits, region)
  local slots, won = {}, 0
  for i, b in ipairs(list) do
    local slot = { region = region, index = i, won = has(set, b.key, bitOf(bits, b.key)) }
    for k, v in pairs(b) do slot[k] = v end
    slot.badge = b.name .. " Badge"
    slot.gym = b.town .. " Gym"
    if slot.won then won = won + 1 end
    slots[i] = slot
  end
  return { label = label, won = won, slots = slots }
end

-- The Badges card's rows: Johto always, Kanto once one is won.  Also
-- returns the two rows' counts (Kanto's even when its row is hidden).
function Card.badgeRows(save)
  local player = (save or {}).player or {}
  local johto = row("Johto", Badges.JOHTO, player.badges, Card.JOHTO_BITS, "johto")
  local kanto = row("Kanto", Badges.KANTO, player.kantoBadges, Card.KANTO_BITS, "kanto")
  local rows = { johto }
  if kanto.won > 0 then rows[2] = kanto end
  return rows, johto.won, kanto.won
end

-- The badges won in Johto and in Kanto (the save keys them by name or by
-- position; only a true value counts).
function Card.badges(save)
  local _, johto, kanto = Card.badgeRows(save)
  return johto, kanto
end

-- Pokemon caught, and how many of them count for the star.
function Card.caught(save)
  local all, star = 0, 0
  for species, yes in pairs(((save or {}).pokedex or {}).caught or {}) do
    if yes then
      all = all + 1
      if not Card.DEX_EVENT[species] then star = star + 1 end
    end
  end
  return all, star
end

-- The Hall of Fame entered (the engine's HallOfFame.hasEntered, read
-- without creating the record).
function Card.hof(save)
  local record = (save or {}).hallOfFame
  if type(record) ~= "table" then return false end
  return (tonumber(record.count) or 0) > 0 or record.entered == true
end

-- An export of Gleaming Records called safely: its answer when it is a
-- table, else nil (no mod, no export, or a failure).
local function ask(records, name, ...)
  local fn = type(records) == "table" and records[name]
  if type(fn) ~= "function" then return nil end
  local ok, out = pcall(fn, ...)
  if ok and type(out) == "table" then return out end
  return nil
end

-- COMPLETION from Gleaming Records (`completion()` -> { rows = { { key,
-- label, have, all, done } }, total = 0..100 }), or nil without it.
function Card.completion(records)
  local c = ask(records, "completion")
  if not (c and tonumber(c.total)) then return nil end
  return c
end

-- The Records card: Gleaming Records' marks ({ key, label, met }), or nil.
function Card.records(records)
  local marks = ask(records, "marks")
  if not marks then return nil end
  local list, met = {}, 0
  for _, m in ipairs(marks) do
    local yes = m.met == true or m.done == true
    if yes then met = met + 1 end
    list[#list + 1] = { key = m.key, label = tostring(m.label or m.key or "?"), met = yes }
  end
  return { list = list, met = met, all = #list }
end

-- The Stats card: the counters ({ key, label, value }, each with its next
-- tier as "214/250" when it has one) and COMPLETION's parts, or nil.
function Card.stats(records, completion)
  local rows = ask(records, "rows")
  if not rows then return nil end
  local counters = {}
  for _, r in ipairs(rows) do
    local value = tostring(r.value or "-")
    local tier = r.key and ask(records, "tier", r.key)
    if tier and tonumber(tier.at) and value:match("^%d+$") then value = value .. "/" .. tier.at end
    counters[#counters + 1] = { key = r.key, label = tostring(r.label or r.key or "?"), value = value }
  end
  local parts = {}
  for _, r in ipairs((completion or {}).rows or {}) do
    local have, all = tonumber(r.have) or 0, tonumber(r.all) or 0
    parts[#parts + 1] = { key = r.key, label = tostring(r.label or r.key or "?"), done = have, all = all,
      full = r.done == true or (all > 0 and have >= all) }
  end
  return { counters = counters, parts = parts, total = completion and math.floor(tonumber(completion.total)) or nil }
end

function Card.view(save, opts)
  opts = opts or {}
  local player = (save or {}).player or {}
  local time = (save or {}).playTime or {}
  local rows, johto, kanto = Card.badgeRows(save)
  local caught, starCount = Card.caught(save)
  local completion = Card.completion(opts.records)
  local total = completion and tonumber(completion.total)
  local view = {
    name = player.name or opts.name or "",
    id = tonumber(player.id) or 0,
    money = tonumber(player.money) or 0,
    bp = tonumber(opts.bp),
    seed = tonumber(opts.seed),
    dex = caught,
    hours = tonumber(time.hours) or 0,
    minutes = tonumber(time.minutes) or 0,
    colon = math.floor((opts.frames or 0) / 32) % 2 == 0,
    rank = {
      hof = Card.hof(save),
      badges = johto + kanto >= Card.BADGES_ALL,
      dex = starCount >= Card.DEX_STAR,
      completion = total ~= nil and total >= 100,
    },
    -- Kanto's row shows once a Kanto badge is won: the count follows it.
    badges = { won = johto + kanto, all = kanto > 0 and 16 or 8, johto = johto, kanto = kanto,
      rows = rows },
    buttons = { "badges" },
    records = Card.records(opts.records),
    stats = Card.stats(opts.records, completion),
  }
  if view.records then view.buttons[#view.buttons + 1] = "records" end
  if view.stats then view.buttons[#view.buttons + 1] = "stats" end
  return view
end

return Card
