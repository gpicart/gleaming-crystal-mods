-- Where the new TMs and the five new tutors are (docs/dev/moveset-plan.md,
-- PR 13; places chosen by gpicart on 2026-12-08 from in-game pictures).
--
--   * SHOPS: rows added to Crystal's marts, by the mart's number in the
--     game's own list (the town whose leader is of the move's type, and
--     Goldenrod's TM floor for the support moves and the fangs), each from
--     the badge of the town's leader.  The rows go after Crystal's own, at
--     the item's price (src/TmItems.lua); a mart's own rows are never
--     written here, only read from the game.
--   * BALLS: TM balls of the mod's on Crystal's maps, copies of one of
--     Crystal's own item balls with the mod's TM in them.  Each hides by its
--     own event flag once picked up, as Crystal's do.
--   * GIFTS: a person who hands a TM over once, with lines of the mod's.
--   * TUTORS: a person who teaches a new tutor move for free, any number
--     of times; reaching the town is the only condition.  They wear the
--     tutors' sprite (src/TutorSprite.lua).
--
-- A TM is used up when it is taught (Crystal's rule), so the TMs of
-- the balls and the gifts are also sold at Celadon's TM floor (ALSO_SOLD),
-- later in the story: none of them is a one-time TM.
--
-- Every cell is a free floor cell reached from the map's warps (driver
-- tests/drivers/places.lua checks it on the real maps).
--
-- The mod's event flags start at FIRST_EVENT, past Crystal's 2048: they
-- live in the same save as Crystal's, which keeps them sparse.
local Places = {}

Places.FIRST_EVENT = 4096
Places.KEY = "gleaming_moveset:place:"
Places.TEACH = "gleaming_moveset:teach"
-- Crystal's standing-down movement and its OBJECTTYPE_ITEMBALL.
Places.STANDING_DOWN = 6
Places.ITEMBALL = 1
-- Crystal's event flags the Radio Tower producer reads: Team Rocket gone
-- from the tower (the director's own test), and the flag that hides the
-- Goldenrod people while Team Rocket holds it.
Places.EVENT_CLEARED_RADIO_TOWER = 33
Places.EVENT_GOLDENROD_CIVILIANS = 1743

-- Mart number -> the TMs added to it, by move.  `badge` = { region,
-- badge, position in wJohtoBadges / wKantoBadges }: the mart sells them
-- once the town's leader is beaten (gpicart, 2026-12-15), so a TM never
-- helps against the gym of its own town.  `johto` = the Johto badges
-- needed instead (the strong special moves, from all eight).  A row with
-- neither is always on sale.
local function johto(name, position) return { "johto", name, position } end
local function kanto(name, position) return { "kanto", name, position } end
Places.SHOPS = {
  { mart = 2, town = "VIOLET", badge = johto("ZEPHYR", 1), moves = { "AERIAL_ACE", "ACROBATICS" } },
  { mart = 3, town = "AZALEA", badge = johto("HIVE", 2), moves = { "FALSE_SWIPE" } },
  -- Goldenrod Dept. Store 5F: one row per shelf the floor shows.
  { mart = { 9, 10, 11, 12 }, town = "GOLDENROD", badge = johto("PLAIN", 3), moves = {
    "FIRE_FANG", "ICE_FANG", "THUNDER_FANG", "HONE_CLAWS", "CALM_MIND", "SWORDS_DANCE",
    "LIGHT_SCREEN", "REFLECT", "SAFEGUARD", "SUBSTITUTE", "THUNDER_WAVE", "BULLDOZE" } },
  -- The same floor with the eight Johto badges (a call tells the player,
  -- src/MartCalls.lua): too strong for a town mart earlier.
  { mart = { 9, 10, 11, 12 }, town = "GOLDENROD", johto = 8,
    moves = { "ICE_BEAM", "THUNDERBOLT", "FLAMETHROWER" } },
  { mart = 14, town = "ECRUTEAK", badge = johto("FOG", 4),
    moves = { "WILL_O_WISP", "FLAME_CHARGE" } },
  { mart = 13, town = "OLIVINE", badge = johto("MINERAL", 5),
    moves = { "WATER_PULSE", "FLASH_CANNON", "GYRO_BALL" } },
  -- Cianwood also takes Shadow Claw, too strong for Ecruteak (Gleaming
  -- Crystal's power rule, Places.POWER_CAP): from Chuck's badge the player
  -- has five.
  { mart = 4, town = "CIANWOOD", badge = johto("STORM", 6), moves = { "DRAIN_PUNCH", "BULK_UP", "SHADOW_CLAW" } },
  -- Mahogany's mart once Team Rocket's shop is gone (Crystal's second
  -- shelf there).
  { mart = 16, town = "MAHOGANY", badge = johto("GLACIER", 7), moves = { "HAIL" } },
  { mart = 17, town = "BLACKTHORN", badge = johto("RISING", 8),
    moves = { "DRAGON_CLAW", "DRAGON_PULSE", "ROOST" } },
  { mart = 18, town = "VIRIDIAN", badge = kanto("EARTH", 8), moves = { "U_TURN", "EXPLOSION" } },
  { mart = 19, town = "PEWTER", badge = kanto("BOULDER", 1), moves = { "ROCK_SLIDE", "STONE_EDGE" } },
  { mart = 20, town = "CERULEAN", badge = kanto("CASCADE", 2), moves = { "SCALD", "LIQUIDATION" } },
  { mart = 22, town = "VERMILION", badge = kanto("THUNDER", 3), moves = { "WILD_CHARGE", "VOLT_SWITCH" } },
  -- No gym: from Kanto (the eight Johto badges).
  { mart = 21, town = "LAVENDER", johto = 8, moves = { "DARK_PULSE" } },
  { mart = 25, town = "CELADON", badge = kanto("RAINBOW", 4), moves = { "ENERGY_BALL", "GIGA_IMPACT" } },
  { mart = 29, town = "FUCHSIA", badge = kanto("SOUL", 5), moves = { "POISON_JAB" } },
  -- Psycho Cut was a ball in the Ruins of Alph, too strong that early
  -- (gpicart, 2026-12-15).
  { mart = 30, town = "SAFFRON", badge = kanto("MARSH", 6),
    moves = { "DAZZLINGLEAM", "FOCUS_BLAST", "PSYCHO_CUT", "PLAY_ROUGH" } },
}
-- Gleaming Crystal's power rule (its Sets.powerCap, gpicart 2026-12-15):
-- below five Johto badges a TM or tutor move hits for 60 at most, below
-- eight for 80, from eight anything.  Each place gives its move only where
-- the player already has the badges for it (in Crystal's order), so nothing
-- has to be fetched later.  { below, most }.
Places.POWER_CAP = { { 5, 60 }, { 8, 80 } }
-- Moves gpicart kept where they are, a little over the rule (2026-12-15):
-- the fangs at Goldenrod, Triple Axel in the Ice Path, Foul Play at the
-- Radio Tower, Discharge at the lighthouse.
Places.KEPT = { FIRE_FANG = true, ICE_FANG = true, THUNDER_FANG = true, TRIPLE_AXEL = true,
  FOUL_PLAY = true, DISCHARGE = true }
-- A move whose listed power is not what it hits for.
Places.POWER = { GYRO_BALL = 80, DUAL_CHOP = 80, TRIPLE_AXEL = 100 }
-- The Johto badges the player has once a leader is beaten, in Crystal's
-- order (Chuck and Jasmine either way round: five or more).
Places.ORDER = { ZEPHYR = 1, HIVE = 2, PLAIN = 3, FOG = 4, STORM = 5, MINERAL = 5, GLACIER = 7, RISING = 8 }

function Places.powerCap(count)
  for _, cap in ipairs(Places.POWER_CAP) do
    if (count or 0) < cap[1] then return cap[2] end
  end
  return math.huge
end

-- The Johto badges the player has when `shop` first sells.
function Places.shopBadges(shop)
  if shop.johto then return shop.johto end
  if shop.badge and shop.badge[1] == "kanto" then return 8 end
  return shop.badge and Places.ORDER[shop.badge[2]] or 0
end

Places.JOHTO_BADGES = {
  johto("ZEPHYR", 1), johto("HIVE", 2), johto("PLAIN", 3), johto("FOG", 4),
  johto("MINERAL", 5), johto("STORM", 6), johto("GLACIER", 7), johto("RISING", 8),
}
-- Where the TMs of the balls and the gifts are sold too, always.
Places.ALSO_SOLD = 25

-- `slot`: the ball's own event flag (Places.ballFlag).  `badges`: the
-- Johto badges the player has on reaching the place in Crystal's order
-- (the power rule's test reads it).
Places.BALL_SLOTS = 6
Places.BALLS = {
  { slot = 1, move = "MUD_SHOT", map = "UNION_CAVE_1F", x = 9, y = 22, badges = 0 },
  { slot = 2, move = "SNARL", map = "ILEX_FOREST", x = 3, y = 15, badges = 1 },
  { slot = 5, move = "TRIPLE_AXEL", map = "ICE_PATH_1F", x = 34, y = 12, badges = 7 },
  -- Too strong for Azalea's mart (gpicart, 2026-12-15): on the way to the
  -- Lake of Rage, on Route 44 and in the Rocket Hideout.
  { slot = 3, move = "X_SCISSOR", map = "ROUTE_43", x = 12, y = 20, badges = 6 },
  { slot = 4, move = "LEECH_LIFE", map = "ROUTE_44", x = 24, y = 15, badges = 6 },
  { slot = 6, move = "VENOSHOCK", map = "TEAM_ROCKET_BASE_B1F", x = 2, y = 12, badges = 6 },
}

-- `needs`: a Crystal event flag the gift waits for; `hiddenBy`: the
-- person's own event flag (hidden while it is set).
Places.GIFTS = {
  { move = "DISCHARGE", who = "keeper", map = "OLIVINE_LIGHTHOUSE_6F", x = 10, y = 9,
    sprite = "SPRITE_SAILOR", badges = 4 },
  { move = "FOUL_PLAY", who = "producer", map = "RADIO_TOWER_1F", x = 2, y = 3,
    sprite = "SPRITE_GENTLEMAN", needs = Places.EVENT_CLEARED_RADIO_TOWER,
    hiddenBy = Places.EVENT_GOLDENROD_CIVILIANS, badges = 7 },
  { move = "PHANTOM_FORCE", who = "medium", map = "LAVENDER_TOWN", x = 2, y = 10,
    sprite = "SPRITE_GRANNY", badges = 8 },
}

-- Signal Beam and Draco Meteor stood in Azalea and Blackthorn, too early
-- for their power (gpicart, 2026-12-15).
Places.TUTORS = {
  { move = "SIGNAL_BEAM", map = "LAKE_OF_RAGE", x = 22, y = 31, badges = 6 },
  { move = "VACUUM_WAVE", map = "CIANWOOD_CITY", x = 13, y = 43, badges = 4 },
  { move = "DRACO_METEOR", map = "DRAGONS_DEN_B1F", x = 24, y = 5, badges = 8 },
  { move = "DUAL_CHOP", map = "BLACKTHORN_CITY", x = 25, y = 12, badges = 7 },
  { move = "LAVA_PLUME", map = "CINNABAR_ISLAND", x = 8, y = 12, badges = 8 },
  -- Polished Crystal's tutors (docs/dev/polished-tutors-plan.md, PR 2): at
  -- Polished's places where Crystal has them, else the owner's picks
  -- (2026-12-15).  Hyper Voice, Earth Power, Knock Off and Seed Bomb went
  -- later than Polished has them, for the power rule.
  { move = "PAY_DAY", map = "GOLDENROD_GAME_CORNER", x = 18, y = 13, badges = 3 },
  { move = "BATON_PASS", map = "GOLDENROD_PP_SPEECH_HOUSE", x = 6, y = 5, badges = 3 },
  { move = "CHARM", map = "ROUTE_35_NATIONAL_PARK_GATE", x = 6, y = 3, badges = 3 },
  { move = "TRICK", map = "BATTLE_TOWER_1F", x = 14, y = 7, badges = 4 },
  { move = "AGILITY", map = "MAHOGANY_MART_1F", x = 1, y = 1, badges = 4 },
  { move = "KNOCK_OFF", map = "ROUTE_44", x = 20, y = 14, badges = 7 },
  { move = "SEED_BOMB", map = "ROUTE_45", x = 5, y = 7, badges = 7 },
  { move = "HYPER_VOICE", map = "LAV_RADIO_TOWER_1F", x = 17, y = 6, badges = 8 },
  { move = "EARTH_POWER", map = "ROUTE_27", x = 28, y = 11, badges = 8 },
  { move = "SEISMIC_TOSS", map = "PEWTER_SNOOZE_SPEECH_HOUSE", x = 6, y = 5, badges = 8 },
  { move = "IRON_HEAD", map = "ROUTE_4", x = 8, y = 6, badges = 8 },
  { move = "AQUA_TAIL", map = "ROUTE_4", x = 11, y = 6, badges = 8 },
  { move = "COUNTER", map = "CELADON_DEPT_STORE_1F", x = 14, y = 5, badges = 8 },
  { move = "TRICK_ROOM", map = "ROUTE_16_GATE", x = 8, y = 2, badges = 8 },
  { move = "ZEN_HEADBUTT", map = "MR_PSYCHICS_HOUSE", x = 6, y = 5, badges = 8 },
  { move = "DOUBLE_EDGE", map = "SAFARI_ZONE_WARDENS_HOME", x = 8, y = 2, badges = 8 },
  { move = "SUCKER_PUNCH", map = "ROUTE_15", x = 14, y = 11, badges = 8 },
  { move = "BODY_SLAM", map = "ROUTE_1", x = 12, y = 17, badges = 8 },
}

-- The lines, in the game's text format: \n the second line, \v a scroll,
-- \f a new box.  The gifts' are Gleaming Crystal's own.
Places.TEXT = {
  producer = {
    before = "Team Rocket wants\nthis tower for a\vdirty trick.\f"
      .. "I'll save my best\ntrick for the one\vwho drives them\vout!",
    give = "You chased Team\nRocket out! You\vbeat them at their\vown game.\f"
      .. "This TM turns a\nfoe's own power\vagainst it. Take\vit!",
    after = "FOUL PLAY hits\nharder when the\vfoe's ATTACK is\vhigh. Fitting,\veh?",
  },
  keeper = {
    give = "I keep this light\nwith AMPHY.\fOne night it\nsparked so hard\vit charged this\vTM. Take it!",
    after = "DISCHARGE hits\nevery Pokémon\varound and can\vparalyze them.",
  },
  medium = {
    give = "The spirits here\nslip through the\vwalls at night…\fThis TM teaches\na Pokémon to\vvanish like them.",
    after = "PHANTOM FORCE\nhides for a turn,\vthen strikes\vthrough PROTECT.",
  },
  tutor = {
    ask = "I'm a move tutor.\fI can teach your\nPOKéMON the move\v%s.\fIt's free. Shall\nI teach it?",
    refused = "Come back any\ntime you like!",
    taught = "Use it well!",
  },
}

local function itemId(move) return "TM_" .. move end

-- Each ball's and gift's own event flag, in table order.
function Places.ballFlag(i) return Places.FIRST_EVENT + Places.BALLS[i].slot - 1 end
function Places.giftFlag(i) return Places.FIRST_EVENT + Places.BALL_SLOTS + i - 1 end

-- The TMs found somewhere (balls and gifts), in table order.
function Places.found()
  local out = {}
  for _, b in ipairs(Places.BALLS) do out[#out + 1] = b.move end
  for _, g in ipairs(Places.GIFTS) do out[#out + 1] = g.move end
  return out
end

-- Whether `shop` is on sale.  `has(region, name, position)` answers a
-- badge; nil = every shop (where a TM can be bought at all).
function Places.open(shop, has)
  if not has then return true end
  if shop.badge and not has(shop.badge[1], shop.badge[2], shop.badge[3]) then return false end
  if shop.johto and Places.johtoCount(has) < shop.johto then return false end
  return true
end

-- Mart number -> { move, ... } in the order the rows are added: the shops
-- open for `has` (Places.open), every shop without it.
function Places.shelves(has)
  local out = {}
  local function add(mart, move)
    out[mart] = out[mart] or {}
    for _, m in ipairs(out[mart]) do if m == move then return end end
    table.insert(out[mart], move)
  end
  for _, shop in ipairs(Places.SHOPS) do
    if Places.open(shop, has) then
      local marts = type(shop.mart) == "table" and shop.mart or { shop.mart }
      for _, mart in ipairs(marts) do
        for _, move in ipairs(shop.moves) do add(mart, move) end
      end
    end
  end
  for _, move in ipairs(Places.found()) do add(Places.ALSO_SOLD, move) end
  return out
end

-- A badge reader on a save (the engine keys a badge set by name or by
-- position, src/world/gen2/FieldMoves.lua hasBadge).
function Places.badges(save)
  local player = type(save) == "table" and save.player or {}
  return function(region, name, position)
    local set = region == "kanto" and player.kantoBadges or player.badges
    if type(set) ~= "table" then return false end
    return set[name] == true or set[name .. "BADGE"] == true or set[position] == true
  end
end

-- The Johto badges `has` answers (Places.badges), for Places.powerCap.
function Places.johtoCount(has)
  local n = 0
  for _, b in ipairs(Places.JOHTO_BADGES) do
    if has and has(b[1], b[2], b[3]) then n = n + 1 end
  end
  return n
end

-- What `move` hits for: Places.POWER's, else the game's data.
function Places.power(data, move)
  if Places.POWER[move] then return Places.POWER[move] end
  local def = data and data.moves and data.moves[move]
  return def and tonumber(def.power) or 0
end

-- Puts on Crystal's marts (`lists`, by mart number + 1) the mod's rows open
-- for `has`, and takes off the mod's rows that are not: run again whenever
-- the badges may have changed.  Only the mod's own TMs on the mod's marts
-- are touched; Crystal's rows stay as they are.
function Places.stock(lists, has)
  if type(lists) ~= "table" then return false end
  local all, open = Places.shelves(), Places.shelves(has)
  for mart, moves in pairs(all) do
    local list = lists[mart + 1]
    if type(list) == "table" then
      local ours = {}
      for _, move in ipairs(moves) do ours[itemId(move)] = true end
      for i = #list, 1, -1 do
        if ours[list[i]] then table.remove(list, i) end
      end
      for _, move in ipairs(open[mart] or {}) do list[#list + 1] = itemId(move) end
    end
  end
  return true
end

-- Where each TM and tutor move is: move -> { { kind, map|mart }, ... }.
function Places.sources()
  local out = {}
  local function add(move, row)
    out[move] = out[move] or {}
    table.insert(out[move], row)
  end
  for mart, moves in pairs(Places.shelves()) do
    for _, move in ipairs(moves) do add(move, { kind = "shop", mart = mart }) end
  end
  for _, b in ipairs(Places.BALLS) do add(b.move, { kind = "ball", map = b.map }) end
  for _, g in ipairs(Places.GIFTS) do add(g.move, { kind = "gift", map = g.map }) end
  for _, t in ipairs(Places.TUTORS) do add(t.move, { kind = "tutor", map = t.map }) end
  return out
end

-- ------------------------------------------------------------ content

local function key(...) return Places.KEY .. table.concat({ ... }, ":") end
Places.key = key

-- The texts and the scripts (map_scripts rows) of the gifts and the
-- tutors, as { texts = { key = text }, scripts = { key = rows } }.
-- `items` answers an item's index (the item balls and give rows name
-- items by number); `moveName` a move's name.
function Places.content(items, moveName)
  local texts, scripts = {}, {}
  local function text(k, body) texts[k] = body return k end
  local function close(rows)
    rows[#rows + 1] = { op = "waitbutton" }
    rows[#rows + 1] = { op = "closetext" }
    rows[#rows + 1] = { op = "end" }
    return rows
  end
  for i, g in ipairs(Places.GIFTS) do
    local t = Places.TEXT[g.who]
    local flag = Places.giftFlag(i)
    local afterKey = key(g.who, "after")
    scripts[afterKey] = close({ { op = "writetext", text = text(key(g.who, "after"), t.after) } })
    local fullKey = key(g.who, "full")
    scripts[fullKey] = { { op = "closetext" }, { op = "end" } }
    local rows = { { op = "faceplayer" }, { op = "opentext" } }
    if g.needs then
      local beforeKey = key(g.who, "before")
      scripts[beforeKey] = close({ { op = "writetext", text = text(key(g.who, "before"), t.before) } })
      rows[#rows + 1] = { op = "checkevent", event = g.needs }
      rows[#rows + 1] = { op = "iffalse", script = beforeKey }
    end
    rows[#rows + 1] = { op = "checkevent", event = flag }
    rows[#rows + 1] = { op = "iftrue", script = afterKey }
    rows[#rows + 1] = { op = "writetext", text = text(key(g.who, "give"), t.give) }
    rows[#rows + 1] = { op = "promptbutton" }
    rows[#rows + 1] = { op = "verbosegiveitem", item = items(itemId(g.move)), quantity = 1 }
    rows[#rows + 1] = { op = "iffalse", script = fullKey }
    rows[#rows + 1] = { op = "setevent", event = flag }
    rows[#rows + 1] = { op = "writetext", text = key(g.who, "after") }
    scripts[key(g.who)] = close(rows)
  end
  local t = Places.TEXT.tutor
  local refused = text(key("tutor", "refused"), t.refused)
  scripts[key("tutor", "refused")] = close({ { op = "writetext", text = refused } })
  scripts[key("tutor", "cancelled")] = close({ { op = "opentext" }, { op = "writetext", text = refused } })
  local taught = text(key("tutor", "taught"), t.taught)
  for _, tutor in ipairs(Places.TUTORS) do
    local ask = text(key("tutor", tutor.move, "ask"), t.ask:format(moveName(tutor.move)))
    scripts[key("tutor", tutor.move)] = close({
      { op = "faceplayer" },
      { op = "opentext" },
      { op = "writetext", text = ask },
      { op = "yesorno" },
      { op = "iffalse", script = key("tutor", "refused") },
      { op = "closetext" },
      { op = "modcommand", verb = Places.TEACH, args = { tutor.move } },
      { op = "iffalse", script = key("tutor", "cancelled") },
      { op = "opentext" },
      { op = "writetext", text = taught },
    })
  end
  return { texts = texts, scripts = scripts }
end

-- ------------------------------------------------------------ the maps

local function copy(t)
  local out = {}
  for k, v in pairs(t) do out[k] = type(v) == "table" and copy(v) or v end
  return out
end

-- One of Crystal's item balls, the template of the mod's.  Nil when no
-- map has one.
function Places.ballTemplate(maps)
  local ids = {}
  for id, def in pairs(maps or {}) do if type(def) == "table" then ids[#ids + 1] = id end end
  table.sort(ids)
  for _, id in ipairs(ids) do
    for _, o in ipairs(maps[id].objects or {}) do
      if o.type == Places.ITEMBALL and type(o.itemball) == "table" then return o end
    end
  end
end

local function nextIndex(def)
  local n = 0
  for _, o in ipairs(def.objects or {}) do
    if (o.index or 0) > n then n = o.index end
  end
  return n + 1
end

local function person(sprite, row, scriptKey, flag)
  return {
    type = 0, sprite = sprite, movement = Places.STANDING_DOWN,
    x = row.x, y = row.y, radius = { x = 0, y = 0 }, hours = { -1, -1 },
    palette = 0, sight = 0, eventFlag = flag or 0xFFFF, scriptKey = scriptKey,
  }
end

-- The objects of every place, as { map, object } rows (object without its
-- index).  `items` answers an item's index; `tutorSprite` the tutors'
-- sprite name.
function Places.objects(maps, items, tutorSprite)
  local out = {}
  local template = Places.ballTemplate(maps)
  for i, b in ipairs(Places.BALLS) do
    local o = template and copy(template) or {
      type = Places.ITEMBALL, sprite = "SPRITE_POKE_BALL", movement = 1,
      radius = { x = 0, y = 0 }, hours = { -1, -1 }, palette = 0, sight = 0,
    }
    o.x, o.y, o.eventFlag = b.x, b.y, Places.ballFlag(i)
    o.itemball = { item = items(itemId(b.move)), quantity = 1 }
    o.script, o.scriptKey, o.index = nil, nil, nil
    out[#out + 1] = { map = b.map, object = o, tag = "ball:" .. b.move }
  end
  for _, g in ipairs(Places.GIFTS) do
    out[#out + 1] = { map = g.map, object = person(g.sprite, g, key(g.who), g.hiddenBy),
      tag = "gift:" .. g.move }
  end
  for _, t in ipairs(Places.TUTORS) do
    out[#out + 1] = { map = t.map, object = person(tutorSprite, t, key("tutor", t.move)),
      tag = "tutor:" .. t.move }
  end
  return out
end

-- Puts the texts and scripts in the game's pools, the objects on its maps
-- and the rows on its marts.  Running it again adds nothing more (each
-- object carries its tag).  `moveName` answers a move's name; `has` the
-- badges (Places.badges; none without it).
function Places.apply(data, tutorSprite, moveName, has)
  local maps, marts, items = data and data.gen2Maps, data and data.gen2Marts, data and data.items
  if type(maps) ~= "table" or type(items) ~= "table" then return false end
  local function index(id) return items[id] and items[id].index end
  local content = Places.content(index, moveName)
  data.gen2Text = data.gen2Text or {}
  data.gen2Scripts = data.gen2Scripts or {}
  for k, v in pairs(content.texts) do data.gen2Text[k] = v end
  for k, v in pairs(content.scripts) do data.gen2Scripts[k] = v end
  for _, row in ipairs(Places.objects(maps, index, tutorSprite)) do
    local def = maps[row.map]
    if type(def) == "table" then
      def.objects = def.objects or {}
      local present = false
      for _, o in ipairs(def.objects) do
        if o.gleamingMoveset == row.tag then present = true break end
      end
      if not present then
        row.object.index = nextIndex(def)
        row.object.gleamingMoveset = row.tag
        table.insert(def.objects, row.object)
      end
    end
  end
  Places.stock(type(marts) == "table" and marts.lists, has or function() return false end)
  return true
end

return Places
