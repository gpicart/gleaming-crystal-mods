-- The trainer card's model (docs/dev/card-plan.md, gleaming_card): what
-- the card shows, read off the save when the screen opens (and the clock
-- on every frame).  Pure: tested without LOVE.
--
--   Card.view(save, opts) -> the view src/CardView.lua draws:
--     name, id, money, dex (caught), hours, minutes, colon
--     rank     { hof, badges, dex, completion }: the four stars
--     badges   { won, all, rows }: Johto's row of eight, and Kanto's once
--              one is won; a slot = { won, key, region, name, badge, leader,
--              town, gym, type, class, face (Johto), oam (Johto), rows and
--              inks (Kanto), head (Kanto) }
--     buttons  the keys of the buttons that have something to open
--
-- opts = { name (the player's default), frames (for the colon),
-- completion = function() -> Gleaming Records' completion() or nil }.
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

-- COMPLETION's total from Gleaming Records (`completion()` -> { total }),
-- or nil without it.
function Card.completion(fn)
  if type(fn) ~= "function" then return nil end
  local ok, c = pcall(fn)
  if not ok or type(c) ~= "table" then return nil end
  return tonumber(c.total)
end

function Card.view(save, opts)
  opts = opts or {}
  local player = (save or {}).player or {}
  local time = (save or {}).playTime or {}
  local rows, johto, kanto = Card.badgeRows(save)
  local caught, starCount = Card.caught(save)
  local total = Card.completion(opts.completion)
  local view = {
    name = player.name or opts.name or "",
    id = tonumber(player.id) or 0,
    money = tonumber(player.money) or 0,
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
  }
  return view
end

return Card
