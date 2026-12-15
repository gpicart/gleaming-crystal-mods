-- Cap and Laser as trainers (docs/dev/cap-laser-plan.md, pull request 1).
--
-- Two trainer classes of the engine's trainers registry, CAP and LASER,
-- shown as RIVAL.  Each holds its story battles as numbered members (member
-- n is battle n; src/CapLaserTeams.lua).  What Gleaming borrowed from
-- Polished is Crystal's here (decisions 1 and 2):
--
--   * the portrait: one of Crystal's own trainer pictures (menu_gfx's
--     battleHud.trainerPics, read from the player's ROM at import: nothing
--     of the ROM is in this mod), in Gleaming's colours: Cap's coat blue,
--     Laser's jacket purple;
--   * the songs: each has his own (src/CapSongs.lua, src/LaserSongs.lua,
--     written for this mod in Crystal's music format): a walk-up song, a
--     battle theme and a bigger one once his team is full.  Their scenes
--     together keep Mysticalman's walk-up song;
--   * the map sprites and their OW palettes, for the objects (pull request 2).
--
--   CapLaserTrainer.register(registry)   the two classes (at load)
--   CapLaserTrainer.ready(data, find)    at game.ready: Silver's AI bytes,
--                                        the songs, the portraits and their
--                                        colours, the boss marks
--   CapLaserTrainer.member(key, n)       { class, member, id, classId }
--   CapLaserTrainer.battleMusic(key, n)  the battle's song
--   CapLaserTrainer.encounterSong(key)   his walk-up song
--   CapLaserTrainer.dress(classId, memberId, party, ctx)
--                                        Gleaming's moves back when the
--                                        game has them, nicknames, EVs
local CapLaserTeams = require((...):gsub("CapLaserTrainer$", "CapLaserTeams"))
local CapSongs = require((...):gsub("CapLaserTrainer$", "CapSongs"))
local LaserSongs = require((...):gsub("CapLaserTrainer$", "LaserSongs"))

local CapLaserTrainer = {}

-- Past Kris's 240 and Chris's 241.
CapLaserTrainer.CLASSES = {
  CAP = { key = "cap", index = 242, name = "CAP" },
  LASER = { key = "laser", index = 243, name = "LASER" },
}
CapLaserTrainer.CLASS_OF = { cap = "CAP", laser = "LASER" }
CapLaserTrainer.CLASS_NAME = "RIVAL"
CapLaserTrainer.BASE_MONEY = 20

-- Crystal's pictures they wear (the class constants the extractor keys
-- them by), and the two colours of each (8-bit RGB, light then dark):
-- Gleaming's own, the skin kept and the coat or jacket recoloured.
CapLaserTrainer.PIC = { CAP = "COOLTRAINERM", LASER = "BOARDER" }
CapLaserTrainer.PALETTE = {
  CAP = { { 222, 165, 123 }, { 66, 115, 231 } },
  LASER = { { 230, 140, 115 }, { 132, 49, 181 } },
}
-- Crystal has no purple object palette: Laser's objects take PAL_NPC_PINK's
-- slot (no Rocker of Crystal's wears it, so the sprite's colour cache keeps
-- them apart) and the mod paints its middle colour purple
-- (CapLaserTrainer.objectColors).
CapLaserTrainer.SPRITE = {
  cap = { sprite = "SPRITE_COOLTRAINER_M", palette = "PAL_NPC_BLUE" },
  laser = { sprite = "SPRITE_ROCKER", palette = "PAL_NPC_PINK", dark = { 144, 64, 200 } },
}

CapLaserTrainer.ENCOUNTER_MUSIC = "Music_LookMysticalMan"
CapLaserTrainer.ENCOUNTER = { cap = CapSongs.ENCOUNTER, laser = LaserSongs.ENCOUNTER }
CapLaserTrainer.MUSIC = {
  cap = { battle = CapSongs.BATTLE, champion = CapSongs.CHAMPION, championFrom = 5 },
  laser = { battle = LaserSongs.BATTLE, champion = LaserSongs.CHAMPION, championFrom = 4 },
}
-- Crystal's songs in place of their own when the game does not have them
-- (CapLaserTrainer.missing, worked out at ready).
CapLaserTrainer.FALLBACK = {
  [CapSongs.ENCOUNTER] = CapLaserTrainer.ENCOUNTER_MUSIC,
  [CapSongs.BATTLE] = "Music_JohtoGymBattle",
  [CapSongs.CHAMPION] = "Music_ChampionBattle",
  [LaserSongs.ENCOUNTER] = CapLaserTrainer.ENCOUNTER_MUSIC,
  [LaserSongs.BATTLE] = "Music_KantoGymBattle",
  [LaserSongs.CHAMPION] = "Music_ChampionBattle",
}
CapLaserTrainer.missing = {}

local function song(name)
  if name and CapLaserTrainer.missing[name] then return CapLaserTrainer.FALLBACK[name] end
  return name
end

-- Rival `key`'s walk-up song.
function CapLaserTrainer.encounterSong(key)
  return song(CapLaserTrainer.ENCOUNTER[key]) or CapLaserTrainer.ENCOUNTER_MUSIC
end

-- Their walk-up songs into the game's song list: `playmusic` takes a number,
-- the song's place in data.audio.musicOrder, so each gets one past Crystal's.
-- A song the game does not have is marked missing.
local function placeSongs(data)
  local audio = data and data.audio
  local songs = audio and audio.songs
  local order = audio and audio.musicOrder
  CapLaserTrainer.missing = {}
  for name in pairs(CapLaserTrainer.FALLBACK) do
    if not (songs and songs[name]) then CapLaserTrainer.missing[name] = true end
  end
  for _, walkUp in ipairs({ CapSongs.ENCOUNTER, LaserSongs.ENCOUNTER }) do
    if type(order) ~= "table" then
      CapLaserTrainer.missing[walkUp] = true
    elseif not CapLaserTrainer.missing[walkUp] then
      local found = false
      for _, n in ipairs(order) do if n == walkUp then found = true break end end
      if not found then order[#order + 1] = walkUp end
    end
  end
end

-- Their first battles are never toughened (Gleaming's NO_TOUGHEN).
CapLaserTrainer.UNTOUCHED = { "CAP1", "LASER1" }

CapLaserTrainer.numbers = {}

function CapLaserTrainer.record(classId)
  local c = CapLaserTrainer.CLASSES[classId]
  local rows, numbers = CapLaserTeams.rows(c.key, c.name)
  CapLaserTrainer.numbers[classId] = numbers
  return {
    id = classId, name = CapLaserTrainer.CLASS_NAME, index = c.index,
    baseMoney = CapLaserTrainer.BASE_MONEY, trainers = rows,
  }
end

function CapLaserTrainer.register(registry)
  for classId in pairs(CapLaserTrainer.CLASSES) do
    registry:register(classId, CapLaserTrainer.record(classId))
  end
end

local function addOnce(list, value)
  if type(list) ~= "table" then return end
  for _, v in ipairs(list) do if v == value then return end end
  list[#list + 1] = value
end

-- Silver's AI bytes, the songs, the portrait and its colours.
local function dressClasses(data)
  local classes = data and data.trainers and data.trainers.classes
  local silver = classes and classes.RIVAL1
  local hud = data and data.gen2MenuGfx and data.gen2MenuGfx.battleHud
  local pics = hud and hud.trainerPics
  local pal = data and data.gen2Palettes and data.gen2Palettes.trainers
  for classId, c in pairs(CapLaserTrainer.CLASSES) do
    local rec = classes and classes[classId]
    if rec then
      rec.attributes = rec.attributes or (silver and silver.attributes)
      rec.items = rec.items or {}
      rec.encounterMusic = CapLaserTrainer.encounterSong(c.key)
      rec.battleTheme = rec.battleTheme or song(CapLaserTrainer.MUSIC[c.key].battle)
      rec.pic = rec.pic or (pics and pics[CapLaserTrainer.PIC[classId]])
    end
    if pal then pal[classId] = CapLaserTrainer.PALETTE[classId] end
  end
end

-- Bosses for Gleaming Scaling and Difficulty; the first battles never
-- toughened.
local function markBosses(find)
  local function exportsOf(id)
    local m = find and find(id)
    return m and m.exports
  end
  local scaling = exportsOf("gleaming_scaling")
  local S = scaling and scaling.Scaling
  local difficulty = exportsOf("gleaming_difficulty")
  local D = difficulty and difficulty.Difficulty
  for classId in pairs(CapLaserTrainer.CLASSES) do
    if S and S.BOSS_CLASSES then S.BOSS_CLASSES[classId] = true end
    if D and D.BOSS_CLASSES then D.BOSS_CLASSES[classId] = true end
    -- They bring their own bag per battle (CapLaserTeams `items`): on
    -- ULTRA Gleaming Difficulty adds one more of its heal, nothing else.
    if D and D.OWN_BAG_CLASSES then D.OWN_BAG_CLASSES[classId] = true end
  end
  for _, prefix in ipairs(CapLaserTrainer.UNTOUCHED) do
    if D then addOnce(D.UNTOUCHED_PREFIXES, prefix) end
  end
end

function CapLaserTrainer.ready(data, find)
  placeSongs(data)
  dressClasses(data)
  markBosses(find)
end

-- An object's colours ({ white, light, dark, black }, 8-bit RGB) for
-- rival `key`: the dark one his own when he has one.  Answers a new list,
-- or `colors` itself.
function CapLaserTrainer.objectColors(key, colors)
  local look = CapLaserTrainer.SPRITE[key]
  if not (look and look.dark and type(colors) == "table" and colors[3]) then return colors end
  local out = {}
  for i, c in ipairs(colors) do out[i] = c end
  out[3] = { look.dark[1], look.dark[2], look.dark[3] }
  return out
end

function CapLaserTrainer.member(key, n)
  local classId = CapLaserTrainer.CLASS_OF[key]
  if not classId then return nil end
  local numbers = CapLaserTrainer.numbers[classId]
  if not numbers then
    CapLaserTrainer.record(classId)
    numbers = CapLaserTrainer.numbers[classId]
  end
  local id = CapLaserTeams.memberId(key, n)
  if not numbers[id] then return nil end
  return { class = CapLaserTrainer.CLASSES[classId].index, member = numbers[id], id = id, classId = classId }
end

function CapLaserTrainer.battleMusic(key, n)
  local m = CapLaserTrainer.MUSIC[key]
  if not m then return nil end
  return song((n or 0) >= m.championFrom and m.champion or m.battle)
end

-- The battle number of a member id ("CAP3" -> "cap", 3).
function CapLaserTrainer.parse(classId, memberId)
  local c = CapLaserTrainer.CLASSES[classId]
  if not c then return nil end
  if type(memberId) == "number" then return c.key, memberId end
  local n = tostring(memberId or ""):match("^" .. CapLaserTeams.PREFIX[c.key] .. "(%d+)$")
  return c.key, tonumber(n)
end

-- The party as built from the registry's rows (Crystal's version), dressed:
--   ctx.moves          the game's move records (data.moves): when every
--                      written move is there (Gleaming Moveset), the
--                      Gleaming set replaces the Crystal one
--   ctx.setEvs(mon, evs)   Gleaming EVs' `set`, when installed
--   ctx.setNature(mon, name)   Gleaming Natures' `set`, when installed:
--                      the nature Gleaming writes on that row (the others
--                      are left without one: neutral, or Gleaming
--                      Difficulty's on HARD and ULTRA)
-- Each Pokemon also carries mon.gleamingTeamRow = { species, evs } for
-- Gleaming Difficulty's own-spread rule.  Matched by slot, so Gleaming
-- Scaling's evolutions keep their set.
function CapLaserTrainer.dress(classId, memberId, party, ctx)
  local key, n = CapLaserTrainer.parse(classId, memberId)
  local rows = key and n and CapLaserTeams.party(key, n)
  if not (rows and type(party) == "table") then return party end
  ctx = ctx or {}
  local names = CapLaserTeams.NICKNAMES[key]
  for i, mon in ipairs(party) do
    local row = rows[i]
    if type(mon) == "table" and row then
      local moves = ctx.moves
      local all = moves ~= nil
      for _, id in ipairs(row.gleamingMoves) do
        if not (moves and moves[id]) then all = false end
      end
      if all then
        local set = {}
        for slot, id in ipairs(row.gleamingMoves) do
          local pp = moves[id].pp or 0
          set[slot] = { id = id, pp = pp, maxPp = pp }
        end
        mon.moves = set
      end
      mon.nickname = names[mon.species] or mon.nickname
      if row.evs then
        mon.gleamingTeamRow = { species = mon.species, evs = row.evs }
        if ctx.setEvs then pcall(ctx.setEvs, mon, row.evs) end
      end
      if row.nature and ctx.setNature then pcall(ctx.setNature, mon, row.nature) end
    end
  end
  return party
end

return CapLaserTrainer
