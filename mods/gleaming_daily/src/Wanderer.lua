-- The wandering trainer: from the second badge, one trainer a day waits on
-- a route the player has walked (never the alpha's), standing outside the
-- grass on a free cell (src/Spots.lua).  Talk to fight; one fight a day,
-- won or lost.
--
--   * the trainer: a class of src/WandererTeams.lua with a name of the
--     mod's own;
--   * the team: the class's written team for the player's badges (tier
--     1-4), at the strongest beaten leader's ace + 2;
--   * the prize: Crystal's money for the class, and a small item.
--
-- Chosen from the day and the trainer ID like every daily event.
local Today = require((...):gsub("Wanderer$", "Today"))
local Teams = require((...):gsub("Wanderer$", "WandererTeams"))

local Wanderer = {}

Wanderer.SALT = "wanderer"
Wanderer.FROM_BADGES = 2
Wanderer.MEMBER = "GLEAMING_DAILY_WANDERER"
Wanderer.LEVEL_UP = 2
Wanderer.Teams = Teams

Wanderer.NAMES = {
  m = { "ARLO", "BRAM", "CYRIL", "DARIO", "EMIL", "FELIX", "GIDEON", "HUGO", "IVO", "JOEL" },
  f = { "ADA", "BEA", "CLEO", "DANA", "ELIN", "FAYE", "GWEN", "HANA", "INES", "JADE" },
}

-- 18 glyphs a line.
Wanderer.GREETINGS = {
  "I walk a new road\nevery day. Today\vit's this one!\fLet's battle!",
  "Strong trainers\npass this way.\fAre you one of\nthem? Let's see!",
  "I've been waiting\nfor a real fight.\fShow me yours!",
}
Wanderer.WIN = "Well fought! I'll\nfind another road\vtomorrow."
Wanderer.LOSS = "The road was\nmine today."
Wanderer.AFTER = "Take this too.\nYou earned it!"
-- Battle Points a win pays with Gleaming Frontier, on top of the rest.
Wanderer.BP = 3
Wanderer.PRIZES = { "PP_UP", "NUGGET", "RARE_CANDY", "MAX_REVIVE", "MAX_ETHER" }

-- { leader class, badge, position in wJohtoBadges / wKantoBadges }, as
-- gleaming_exp's src/LevelCap.lua reads them (Chuck's STORM is bit 6 and
-- Jasmine's MINERAL bit 5).
Wanderer.JOHTO = {
  { "FALKNER", "ZEPHYR", 1 }, { "BUGSY", "HIVE", 2 }, { "WHITNEY", "PLAIN", 3 }, { "MORTY", "FOG", 4 },
  { "CHUCK", "STORM", 6 }, { "JASMINE", "MINERAL", 5 }, { "PRYCE", "GLACIER", 7 }, { "CLAIR", "RISING", 8 },
}
Wanderer.KANTO = {
  { "BROCK", "BOULDER", 1 }, { "MISTY", "CASCADE", 2 }, { "LT_SURGE", "THUNDER", 3 }, { "ERIKA", "RAINBOW", 4 },
  { "JANINE", "SOUL", 5 }, { "SABRINA", "MARSH", 6 }, { "BLAINE", "VOLCANO", 7 }, { "BLUE", "EARTH", 8 },
}

-- The team's tier for a badge count (0 below FROM_BADGES).
function Wanderer.tier(badges)
  badges = tonumber(badges) or 0
  if badges >= 8 then return 4 end
  if badges >= 6 then return 3 end
  if badges >= 4 then return 2 end
  if badges >= Wanderer.FROM_BADGES then return 1 end
  return 0
end

-- The day's wanderer: { map, x, y, classRow, name, greeting, prize, day }
-- or nil.  `env`:
--   routes   the routes to choose from (Johto's, Kanto's after the HoF)
--   visited  fn(map) -> true when walked
--   avoid    the alpha's map, or nil
--   cells    fn(map) -> the map's free cells outside the grass
--   day, trainerId, items (the game's item records, for the prize)
function Wanderer.pick(env)
  local routes = {}
  for _, map in ipairs(env.routes or {}) do
    if map ~= env.avoid and env.visited(map) then routes[#routes + 1] = map end
  end
  if #routes == 0 then return nil end
  local day, tid = env.day, env.trainerId
  local start = Today.roll(#routes, day, tid, Wanderer.SALT, "route")
  for i = 0, #routes - 1 do
    local map = routes[(start + i) % #routes + 1]
    local cells = env.cells(map) or {}
    if #cells > 0 then
      local cell = Today.pick(cells, day, tid, Wanderer.SALT, "cell", map)
      local row = Today.pick(Teams.CLASSES, day, tid, Wanderer.SALT, "class")
      local prizes = {}
      for _, id in ipairs(Wanderer.PRIZES) do
        if type(env.items) ~= "table" or env.items[id] then prizes[#prizes + 1] = id end
      end
      return {
        map = map, x = cell.x, y = cell.y, classRow = row,
        name = Today.pick(Wanderer.NAMES[row.gender] or Wanderer.NAMES.m, day, tid, Wanderer.SALT, "name"),
        greeting = Today.roll(#Wanderer.GREETINGS, day, tid, Wanderer.SALT, "greeting") + 1,
        prize = Today.pick(prizes, day, tid, Wanderer.SALT, "prize"),
        day = day,
      }
    end
  end
  return nil
end

-- The battle level: the strongest beaten leader's ace + LEVEL_UP.  `aces`
-- = list of beaten leaders' ace levels.
function Wanderer.level(aces)
  local top = 0
  for _, level in ipairs(aces or {}) do top = math.max(top, tonumber(level) or 0) end
  if top == 0 then top = Teams.TIER_LEVEL[1] - Wanderer.LEVEL_UP end
  return math.min(100, top + Wanderer.LEVEL_UP)
end

-- The day's wanderer as the mod's save data keeps it (plain values: the
-- class by its id), and back.
function Wanderer.toSave(w, trainerId)
  return { map = w.map, x = w.x, y = w.y, class = w.classRow.class, name = w.name, greeting = w.greeting,
    prize = w.prize, day = w.day, trainerId = trainerId }
end
function Wanderer.fromSave(kept)
  for _, row in ipairs(Teams.CLASSES) do
    if row.class == kept.class then
      return { map = kept.map, x = kept.x, y = kept.y, classRow = row, name = kept.name,
        greeting = kept.greeting, prize = kept.prize, day = kept.day }
    end
  end
  return nil
end

-- HARD's training, Gleaming Difficulty's rule for its bosses (its
-- Difficulty table handed in: the share of the full spread by difficulty
-- and badges, the spread on the side the moves hit from, the DVs raised).
-- `env` = { base(species), categoryOf(id, def), moves, setEvs(mon, spread, first) }.
function Wanderer.train(party, Difficulty, difficulty, badges, env)
  local share = Difficulty.share(difficulty, badges)
  if share <= 0 then return 0 end
  local n = 0
  for _, mon in ipairs(party) do
    if type(mon) == "table" and not mon.isEgg then
      local base = env.base(mon.species) or {}
      local side = Difficulty.side(mon.moves, base, env.categoryOf, env.moves)
      local full, first = Difficulty.fullSpread(base, side)
      if mon.dvs then Difficulty.raiseDVs(mon.dvs, share) end
      mon.hp = nil
      env.setEvs(mon, Difficulty.atShare(full, share), first)
      n = n + 1
    end
  end
  return n
end

return Wanderer
