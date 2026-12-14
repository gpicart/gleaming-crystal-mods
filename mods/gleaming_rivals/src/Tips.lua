-- Cap's and Laser's tips on the phone (docs/dev/cap-laser-plan.md, pull
-- request 5): Gleaming Crystal's cart/runtime/Tips.lua and
-- rivals/TipLines.lua, for the Gleaming mods that are installed (the
-- owner's list of 2026-12-14: Gleaming's own tips that have a mod, and two
-- new ones, the TM RADAR for Cap and the SHARP AI for Laser; Cap's mint tea
-- came back with Gleaming Natures).
--
--   * a tip exists only with its mods installed; it OPENS with the story
--     (badges, the house, the Hall of Fame, a place) and is FOUND once the
--     player uses the thing on their own (an option set, an upgrade bought,
--     a place visited): a tip found is marked told and never said;
--   * his PENDING tip is his first open tip not told, in the order the tips
--     opened (two together in the list's order);
--   * calling him, or his call, tells it: a greeting (three each way, in
--     turn), then the tip, once.
--
-- The record (the mod's save, "tips"): { seq = n, opened = { key = n },
-- told = { key = true }, turn = { "cap:in" = n } }.  Pure: `e` (the env)
-- answers the facts, each a function.
local Tips = {}

Tips.WIDTH = 18

-- The greetings: `in`, he calls; `out`, the player calls him.
Tips.GREETINGS = {
  cap = {
    ["in"] = { "CAP here! Got a minute, {PLAYER}?", "Hey! CAP here.", "{PLAYER}? CAP. I found something." },
    out = { "CAP here! Perfect timing.", "Oh, it's you! I have a tip ready.", "CAP! Listen, this one's good." },
  },
  laser = {
    ["in"] = { "It's LASER. Don't get used to this.", "LASER. Listen up, I'll say it once.",
      "It's me. LASER. Quick one." },
    out = { "What? …Fine. One thing.", "You again. OK, since you called.", "LASER. Make it fast. Oh, right." },
  },
}

-- " / " starts a new box.
Tips.LINES = {
  -- Cap
  effect = "My secret? I know what hits hard. / Turn on EFFECTIVENESS in the MODS menu. Every move gets a mark!",
  sort = "Messy PACK? Press START in it. / Sort by name or quantity!",
  select = "Battle trick: on the menu, SELECT uses your last item again. / A ball, a potion. No digging!",
  tea = "The FLOWER SHOP lady in GOLDENROD brews mint tea. / " ..
    "It changes a POKéMON's nature. Half my strategy is right there!",
  radar = "Missing TMs? USE your TM RADAR. / It says where each one is!",
  dummy = "I test my moves on a DUMMY. / Ask NORA in GOLDENROD for one for your basement! / " ..
    "It shows the damage of every hit!",
  tms = "Missing a TM? Your basement can sell them all! / Ask NORA for the TM COUNTER.",
  tutor = "NORA sells a TUTOR MASTER. Free tutor moves and egg moves, any time!",
  shop = "Shopping takes too long. Get the CATALOGUE clerk for your basement! / " ..
    "He sells what the marts sell, at home!",
  trainer = "CHAMPION now, huh? NORA has a TRAINER for your basement. / EVs and IVs, set at home!",
  -- Laser
  rematch = "Beat a trainer? Fight them again. / Turn on REMATCH in the MODS menu. More battles. Good.",
  hard = "Too easy for you? It is for me. / Set DIFFICULTY to HARD. Then we'll talk.",
  sharp = "Trainers too soft? Set the AI to SHARP. / They'll actually think. Finally.",
  trial = "A sailor at OLIVINE's port sails to TRIAL ISLE. / Ten floors of fights. My kind of place.",
  arcade = "TRIAL ISLE has a second building. / The BATTLE ARCADE: a roulette before each fight. Chaos. / " ..
    "I love it.",
}

-- Laser's three of the AGENDA's calls (Gleaming Agenda; Kris says them
-- until his number is held), by the call's id.
Tips.LASER_CALLS = {
  ["gleaming_daily.call_wanderer"] = "LASER. There's a trainer wandering JOHTO. / Strong, too. A new route " ..
    "every day. Your AGENDA says where. Go.",
  ["gleaming_rockets.call"] = "You kicked TEAM ROCKET out? Hmph. / Some squads still rob places. " ..
    "The AGENDA says where. / Go crush them.",
  ["gleaming_rematch.call"] = "You beat RED? I'm next. Watch. / Meanwhile, the GYM LEADERS want rematches. / " ..
    "Check your AGENDA.",
}

local function badges(n) return function(e) return e.badges() >= n end end
local function house(n) return function(e) return e.house() and e.badges() >= (n or 0) end end
local function upgrade(key) return function(e) return e.upgrade(key) end end
local function never() return false end

-- whose, which mods it needs, when it opens, when the player found it.
Tips.LIST = {
  { key = "effect", who = "cap", mods = { "gleaming_comforts" }, opens = badges(1),
    found = function(e) return e.effectiveness() end },
  { key = "sort", who = "cap", mods = { "gleaming_menus" }, opens = badges(1), found = never },
  { key = "select", who = "cap", mods = { "gleaming_comforts" }, opens = badges(2),
    found = function(e) return not e.lastItem() end },
  -- Gleaming's: once the player has been to Goldenrod (a save past
  -- Whitney counts), found once a cup is poured.
  { key = "tea", who = "cap", mods = { "gleaming_natures" },
    opens = function(e) return e.visited("GOLDENROD_CITY") or e.badges() >= 3 end,
    found = function(e) return e.tea() end },
  { key = "radar", who = "cap", mods = { "gleaming_unlocks" }, opens = function(e) return e.radar() end,
    found = never },
  { key = "dummy", who = "cap", mods = { "gleaming_house" }, opens = house(3), found = upgrade("dummy") },
  { key = "tms", who = "cap", mods = { "gleaming_house" }, opens = house(4), found = upgrade("tms") },
  { key = "tutor", who = "cap", mods = { "gleaming_house", "gleaming_moveset" }, opens = house(4),
    found = upgrade("tutor") },
  { key = "shop", who = "cap", mods = { "gleaming_house" }, opens = house(6), found = upgrade("shop") },
  { key = "trainer", who = "cap", mods = { "gleaming_house", { "gleaming_evs", "gleaming_ivs" } },
    opens = function(e) return e.hof() and e.house() end, found = upgrade("trainer") },
  { key = "rematch", who = "laser", mods = { "gleaming_rematch" }, opens = badges(1),
    found = function(e) return e.rematch() end },
  { key = "hard", who = "laser", mods = { "gleaming_difficulty" }, opens = badges(2),
    found = function(e) return e.hard() end },
  { key = "sharp", who = "laser", mods = { "gleaming_ai" }, opens = badges(3),
    found = function(e) return e.sharp() end },
  { key = "trial", who = "laser", mods = { "gleaming_frontier" }, opens = badges(4),
    found = function(e) return e.visited("GLEAMING_TRIAL_ISLE") end },
  { key = "arcade", who = "laser", mods = { "gleaming_frontier" },
    opens = function(e) return e.visited("GLEAMING_TRIAL_ISLE") end,
    found = function(e) return e.visited("GLEAMING_TRIAL_ISLE_HALL") end },
}

Tips.BY_KEY = {}
for _, tip in ipairs(Tips.LIST) do Tips.BY_KEY[tip.key] = tip end

-- ------------------------------------------------------------ the text

-- A word's width in glyphs: {PLAYER} as 7, an accented letter or the
-- ellipsis as one.
function Tips.width(text)
  local n = 0
  local rest = tostring(text or ""):gsub("{PLAYER}", function()
    n = n + 7
    return ""
  end)
  for _ in rest:gmatch("[%z\1-\127\194-\244][\128-\191]*") do n = n + 1 end
  return n
end

-- " / "-separated boxes into the text engine's form: each box in lines of
-- WIDTH, the first break \n, the next ones \v, boxes joined by \f.
function Tips.format(text)
  local boxes = {}
  for box in (tostring(text or "") .. " / "):gmatch("(.-)%s+/%s+") do
    local lines, line, width = {}, nil, 0
    for word in box:gmatch("%S+") do
      local w = Tips.width(word)
      if line and width + 1 + w <= Tips.WIDTH then
        line, width = line .. " " .. word, width + 1 + w
      else
        if line then lines[#lines + 1] = line end
        line, width = word, w
      end
    end
    if line then lines[#lines + 1] = line end
    if #lines > 0 then
      local out = lines[1]
      for i = 2, #lines do out = out .. (i == 2 and "\n" or "\v") .. lines[i] end
      boxes[#boxes + 1] = out
    end
  end
  return table.concat(boxes, "\f")
end

-- ------------------------------------------------------------ the record

function Tips.record(rec)
  rec = type(rec) == "table" and rec or {}
  rec.seq = tonumber(rec.seq) or 0
  for _, f in ipairs({ "opened", "told", "turn" }) do
    if type(rec[f]) ~= "table" then rec[f] = {} end
  end
  return rec
end

-- The tip is there: its mods installed (`e.installed(id)`; a list inside
-- the list is any one of them).
function Tips.exists(tip, e)
  for _, m in ipairs(tip.mods or {}) do
    if type(m) == "table" then
      local any = false
      for _, id in ipairs(m) do if e.installed(id) then any = true end end
      if not any then return false end
    elseif not e.installed(m) then
      return false
    end
  end
  return true
end

local function safe(fn, e)
  local ok, v = pcall(fn, e)
  return ok and v and true or false
end

-- The tips that opened since, in the list's order, and the ones found,
-- told silently.  Answers the record.
function Tips.refresh(rec, e)
  rec = Tips.record(rec)
  for _, tip in ipairs(Tips.LIST) do
    if Tips.exists(tip, e) and not rec.told[tip.key] then
      if safe(tip.found, e) then
        rec.told[tip.key] = true
      elseif not rec.opened[tip.key] and safe(tip.opens, e) then
        rec.seq = rec.seq + 1
        rec.opened[tip.key] = rec.seq
      end
    end
  end
  return rec
end

-- `who`'s first opened tip not told, or nil.
function Tips.pending(rec, who, e)
  rec = Tips.record(rec)
  local best, bestSeq
  for _, tip in ipairs(Tips.LIST) do
    local seq = rec.opened[tip.key]
    if tip.who == who and seq and not rec.told[tip.key] and (not e or Tips.exists(tip, e))
        and (not bestSeq or seq < bestSeq) then
      best, bestSeq = tip, seq
    end
  end
  return best
end

-- Tells `who`'s pending tip `way` ("in" or "out"): the greeting and the
-- tip's text, formatted; marks it told and turns the greetings.  nil when
-- nothing is pending.
function Tips.tell(rec, who, way, e)
  rec = Tips.record(rec)
  local tip = Tips.pending(rec, who, e)
  if not tip then return nil end
  local list = Tips.GREETINGS[who][way]
  local turn = rec.turn[who .. ":" .. way] or 0
  local greet = list[turn % #list + 1]
  rec.turn[who .. ":" .. way] = turn + 1
  rec.told[tip.key] = true
  return Tips.format(greet), Tips.format(Tips.LINES[tip.key]), tip.key
end

-- Laser's lines for an AGENDA call, as the AGENDA writes a call's lines
-- (one box each).
function Tips.laserCall(id)
  local text = Tips.LASER_CALLS[id]
  if not text then return nil end
  local out = {}
  for box in (Tips.format(text) .. "\f"):gmatch("(.-)\f") do out[#out + 1] = box end
  return out
end

return Tips
