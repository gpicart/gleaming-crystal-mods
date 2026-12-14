-- Giovanni as a trainer (docs/dev/celebi-plan.md, decision 7 and pull
-- request 4).
--
-- A trainer class of the engine's trainers registry, GIOVANNI, with one
-- member: the cave's battle.  Crystal has no picture of him: the battle
-- shows Crystal's Rocket executive's (menu_gfx's battleHud.trainerPics,
-- read from the player's ROM at import: nothing of the ROM is in this mod),
-- in the executive's colours.  Team Rocket's songs, Crystal's.
--
-- The team is HeartGold and SoulSilver's, from the 251: Nidoking 42,
-- Murkrow 43 (in place of Honchkrow), Nidoqueen 46, Kangaskhan 40.  HARD and
-- ULTRA (Gleaming Difficulty) get a set of their own and the abilities
-- (Gleaming Abilities); Gleaming Scaling raises him as any boss.
--
--   Giovanni.register(registry)   the class (at load)
--   Giovanni.ready(data, find)    at game.ready: the AI, songs, picture and
--                                 colours; boss for Scaling and Difficulty;
--                                 the HARD set and abilities lent
--   Giovanni.member()             { class, member, id, classId }
local Giovanni = {}

Giovanni.CLASS = "GIOVANNI"
-- Past Gleaming Rivals' 240 to 243.
Giovanni.INDEX = 244
Giovanni.NAME = "GIOVANNI"
Giovanni.MEMBER = "GIOVANNI1"
Giovanni.BASE_MONEY = 70
Giovanni.PIC = "EXECUTIVEM"
Giovanni.ENCOUNTER_MUSIC = "Music_LookRocket"
Giovanni.BATTLE_MUSIC = "Music_RocketBattle"

-- Crystal's moves, by Crystal's own categories (Ground, Normal, Poison
-- physical; Ice, Electric, Dark special).
local function mon(species, level, item, moves)
  return { species = species, level = level, item = item, moves = moves }
end
Giovanni.TEAM = {
  mon("NIDOKING", 42, "SOFT_SAND", { "EARTHQUAKE", "THRASH", "ICE_BEAM", "THUNDERBOLT" }),
  mon("MURKROW", 43, "BLACKGLASSES", { "FAINT_ATTACK", "WING_ATTACK", "PURSUIT", "NIGHT_SHADE" }),
  mon("NIDOQUEEN", 46, "LEFTOVERS", { "EARTHQUAKE", "BODY_SLAM", "ICE_BEAM", "THUNDERBOLT" }),
  mon("KANGASKHAN", 40, "PINK_BOW", { "BODY_SLAM", "DIZZY_PUNCH", "EARTHQUAKE", "BITE" }),
}
-- HARD and ULTRA: rows for Gleaming Difficulty's Teams (the level is the
-- battle's; the spread is Difficulty's rule).
Giovanni.HARD = {
  { species = "NIDOKING", item = "SOFT_SAND", moves = { "EARTHQUAKE", "SLUDGE_BOMB", "ICE_BEAM", "THUNDERBOLT" } },
  { species = "MURKROW", item = "BLACKGLASSES", moves = { "FAINT_ATTACK", "DRILL_PECK", "HAZE", "TOXIC" } },
  { species = "NIDOQUEEN", item = "LEFTOVERS", moves = { "EARTHQUAKE", "BODY_SLAM", "ICE_BEAM", "CURSE" } },
  { species = "KANGASKHAN", item = "PINK_BOW", moves = { "DOUBLE_EDGE", "EARTHQUAKE", "CURSE", "DIZZY_PUNCH" } },
}
-- Sheer Force with Thunderbolt and Ice Beam, Murkrow's Prankster as for
-- every boss, Scrappy so Normal moves reach Ghosts.
Giovanni.ABILITIES = {
  NIDOKING = "SHEER_FORCE", NIDOQUEEN = "SHEER_FORCE", MURKROW = "PRANKSTER", KANGASKHAN = "SCRAPPY",
}

function Giovanni.record()
  local party = {}
  for i, row in ipairs(Giovanni.TEAM) do
    party[i] = { species = row.species, level = row.level, item = row.item, moves = row.moves }
  end
  return {
    id = Giovanni.CLASS, name = Giovanni.NAME, index = Giovanni.INDEX, baseMoney = Giovanni.BASE_MONEY,
    trainers = { { id = Giovanni.MEMBER, name = Giovanni.NAME, index = 1,
      trainerType = "TRAINERTYPE_ITEM_MOVES", party = party } },
  }
end

function Giovanni.register(registry)
  registry:register(Giovanni.CLASS, Giovanni.record())
end

function Giovanni.member()
  return { class = Giovanni.INDEX, member = 1, id = Giovanni.MEMBER, classId = Giovanni.CLASS }
end

-- The executive's AI, picture and colours; the songs.
local function dress(data)
  local classes = data and data.trainers and data.trainers.classes
  local rec = classes and classes[Giovanni.CLASS]
  local exec = classes and classes[Giovanni.PIC]
  local hud = data and data.gen2MenuGfx and data.gen2MenuGfx.battleHud
  local pics = hud and hud.trainerPics
  if rec then
    rec.attributes = rec.attributes or (exec and exec.attributes)
    rec.items = rec.items or {}
    rec.encounterMusic = rec.encounterMusic or Giovanni.ENCOUNTER_MUSIC
    rec.battleTheme = rec.battleTheme or Giovanni.BATTLE_MUSIC
    rec.pic = rec.pic or (pics and pics[Giovanni.PIC])
  end
  local pal = data and data.gen2Palettes and data.gen2Palettes.trainers
  if pal and pal[Giovanni.CLASS] == nil then pal[Giovanni.CLASS] = pal[Giovanni.PIC] end
end

-- For Gleaming Difficulty's Teams.register: HARD's rows by member id.
function Giovanni.wave()
  return { [Giovanni.MEMBER] = Giovanni.HARD }
end

-- Answers what it lent: { boss = bool, hard = bool }.
function Giovanni.ready(data, find)
  dress(data)
  local function exportsOf(id)
    local m = find and find(id)
    return m and m.exports
  end
  local scaling = exportsOf("gleaming_scaling")
  local S = scaling and scaling.Scaling
  local difficulty = exportsOf("gleaming_difficulty")
  local D = difficulty and difficulty.Difficulty
  local Teams = difficulty and difficulty.Teams
  local out = { boss = false, hard = false }
  if S and S.BOSS_CLASSES then S.BOSS_CLASSES[Giovanni.CLASS] = true out.boss = true end
  if D and D.BOSS_CLASSES then D.BOSS_CLASSES[Giovanni.CLASS] = true out.boss = true end
  if Teams and Teams.register and not Giovanni.lent then
    Teams.register(Giovanni.wave())
    if type(Teams.ABILITIES) == "table" then
      for species, id in pairs(Giovanni.ABILITIES) do
        if Teams.ABILITIES[species] == nil then Teams.ABILITIES[species] = id end
      end
    end
    Giovanni.lent = true
  end
  out.hard = Giovanni.lent == true
  return out
end

return Giovanni
