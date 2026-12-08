-- LEVEL CAP for Pokemon Crystal (docs/dev/options-plan.md, gleaming_exp
-- PR 3).
--
-- With the row ON, a Pokemon at the cap gains no experience and a Rare
-- Candy is refused; experience that would carry a Pokemon past the cap
-- stops at the cap's first point.  The cap is the level of the strongest
-- Pokemon of the next leader to beat:
--
--   * Johto, in the gyms' order (Falkner, Bugsy, Whitney, Morty, Chuck,
--     Jasmine, Pryce, Clair): the first leader whose badge is missing;
--   * with the eight Johto badges and the Hall of Fame not entered yet:
--     the Champion (Lance);
--   * after the Hall of Fame: the lowest among the Kanto leaders whose
--     badge is missing;
--   * with the sixteen badges: Red; with Red beaten, no cap.
--
-- The strongest Pokemon is read from the team, never written here: `ace`
-- (handed in by main.lua) answers a class's level.  The Day-Care is not
-- capped: it never goes through the battle's experience.
local LevelCap = {}

LevelCap.MAX_LEVEL = 100

-- { class, badge, position in wJohtoBadges / wKantoBadges }.  Chuck's
-- STORM is bit 6 and Jasmine's MINERAL bit 5 (constants/engine_flags.asm),
-- not the order they are earned in.
LevelCap.JOHTO = {
  { "FALKNER", "ZEPHYR", 1 }, { "BUGSY", "HIVE", 2 }, { "WHITNEY", "PLAIN", 3 }, { "MORTY", "FOG", 4 },
  { "CHUCK", "STORM", 6 }, { "JASMINE", "MINERAL", 5 }, { "PRYCE", "GLACIER", 7 }, { "CLAIR", "RISING", 8 },
}
LevelCap.KANTO = {
  { "BROCK", "BOULDER", 1 }, { "MISTY", "CASCADE", 2 }, { "LT_SURGE", "THUNDER", 3 }, { "ERIKA", "RAINBOW", 4 },
  { "JANINE", "SOUL", 5 }, { "SABRINA", "MARSH", 6 }, { "BLAINE", "VOLCANO", 7 }, { "BLUE", "EARTH", 8 },
}
LevelCap.CHAMPION = "CHAMPION"
LevelCap.RED = "RED"

LevelCap.LABEL = "GleamingExpCapText"
LevelCap.TEXT = {
  [LevelCap.LABEL] = "{STRBUF} is at\nthe level cap!{PROMPT}",
}

-- A badge in a save's badge set, which the engine keys by name or by
-- position (src/world/gen2/FieldMoves.lua hasBadge).
local function has(set, name, position)
  if type(set) ~= "table" then return false end
  return set[name] == true or set[name .. "BADGE"] == true or set[position] == true
end
LevelCap.has = has

-- Whether the Hall of Fame has been entered (src/core/gen2/HallOfFame.lua
-- hasEntered, read without creating the record).
function LevelCap.hallOfFame(save)
  local record = type(save) == "table" and save.hallOfFame
  if type(record) ~= "table" then return false end
  return (tonumber(record.count) or 0) > 0 or record.entered == true
end

-- The leader that sets the cap now: { class, level }, or nil for no cap.
-- `env` = { ace = function(classId) -> level or nil, hallOfFame = bool,
-- redBeaten = bool }.
function LevelCap.next(save, env)
  if type(save) ~= "table" or type(env) ~= "table" then return nil end
  if env.redBeaten then return nil end
  local player = save.player or {}
  for _, row in ipairs(LevelCap.JOHTO) do
    if not has(player.badges, row[2], row[3]) then
      local level = env.ace(row[1])
      return level and { class = row[1], level = level } or nil
    end
  end
  if not env.hallOfFame then
    local level = env.ace(LevelCap.CHAMPION)
    return level and { class = LevelCap.CHAMPION, level = level } or nil
  end
  local best
  for _, row in ipairs(LevelCap.KANTO) do
    if not has(player.kantoBadges, row[2], row[3]) then
      local level = env.ace(row[1])
      if level and (not best or level < best.level) then best = { class = row[1], level = level } end
    end
  end
  if best then return best end
  local level = env.ace(LevelCap.RED)
  return level and { class = LevelCap.RED, level = level } or nil
end

-- The highest level of a party (a list of { level = } rows), or nil.
function LevelCap.highest(party)
  local best
  for _, mon in ipairs(type(party) == "table" and party or {}) do
    local level = type(mon) == "table" and tonumber(mon.level)
    if level and level <= LevelCap.MAX_LEVEL and (not best or level > best) then best = level end
  end
  return best
end

-- A class's strongest Pokemon as Crystal writes it: its first trainer's
-- party in the trainer data (data.trainers.classes[id].trainers[1]).
function LevelCap.crystalAce(data, classId)
  local classes = data and data.trainers and data.trainers.classes
  local class = type(classes) == "table" and classes[classId]
  local trainers = type(class) == "table" and class.trainers
  local first = type(trainers) == "table" and (trainers[1] or trainers["1"])
  return LevelCap.highest(type(first) == "table" and first.party)
end

-- Whether a Pokemon is at (or past) the cap.
function LevelCap.at(mon, cap)
  return cap ~= nil and type(mon) == "table" and (tonumber(mon.level) or 1) >= cap
end

-- The amount a Pokemon is paid with the cap: nothing at the cap, and no
-- more than what reaches the cap's first point under it.  `toCap` is the
-- experience the cap's level starts at.
function LevelCap.clamp(amount, mon, cap, toCap)
  amount = tonumber(amount)
  if not amount or not cap or type(mon) ~= "table" then return amount end
  if LevelCap.at(mon, cap) then return 0 end
  if not toCap then return amount end
  return math.max(0, math.min(amount, toCap - (tonumber(mon.experience) or 0)))
end

-- The OPTIONS row's value for ON: "ON  LV 20" when the cap is known now,
-- else "ON".
function LevelCap.onLabel(cap)
  if cap then return ("ON  LV %d"):format(cap) end
  return "ON"
end

-- The row's two choices; ON's label is read each time the row is drawn.
function LevelCap.choices(capNow)
  local on = setmetatable({ [2] = true }, {
    __index = function(_, key)
      if key == 1 then
        local ok, cap = pcall(capNow)
        return LevelCap.onLabel(ok and cap or nil)
      end
    end,
  })
  return { { "OFF", false }, on }
end

return LevelCap
