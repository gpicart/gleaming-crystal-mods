-- The boss teams' driver (docs/dev/ai-scaling-difficulty-plan.md,
-- gleaming_difficulty PR 1), run by tools/boss_report.sh through
-- tools/driver.sh on the player's own Crystal ROM.
--
-- Every boss team of the game (the leaders, the Elite Four, the Champion,
-- Red, the rival, the Rocket executives), built as a battle builds it:
-- Crystal's roster through the `trainer.party` hook, so the installed
-- mods' changes count (gleaming_difficulty's spreads, gleaming_scaling's
-- levels).  One TSV row a Pokemon: species, level, item, moves, EVs, DVs,
-- stats, the moves no rule of Crystal gives it, and what is wrong with its
-- EVs.
--
-- Environment:
--   BOSS_OUT         the TSV (default /tmp/boss_report.tsv)
--   BOSS_DIFFICULTY  DIFFICULTY values to build, a comma list of normal,
--                    hard, ultra (default all three)
--   BOSS_BADGES      the player's badges for every team (default: guessed
--                    from the team's top level, as tools/ai_audit.lua does)
--   BOSS_ONLY        a Lua pattern on the class id
--   BOSS_ORDINARY    1: every ordinary trainer's team instead of the bosses'
--
-- With Gleaming Abilities installed each row also names the Pokemon's
-- ability and slot, and a written row on HARD or ULTRA must carry
-- src/teams/abilities.lua's ability, one of its species' own: else it fails.
local Trainers = require("src.world.gen2.Trainers")
local Runtime = require("src.mods.Runtime")

local BADGES_BY_LEVEL = { { 9, 0 }, { 16, 1 }, { 20, 2 }, { 25, 3 }, { 30, 4 }, { 33, 5 }, { 36, 6 },
  { 40, 7 }, { 47, 8 }, { 52, 10 }, { 58, 13 } }
local function badgesFor(level)
  for _, r in ipairs(BADGES_BY_LEVEL) do if level <= r[1] then return r[2] end end
  return 16
end
-- Crystal moves on Gold and Silver (docs/dev/gold-silver-ai-plan.md): the
-- written teams keep them there (the owner's pick), so on Gold and Silver
-- they are listed apart and do not fail the report.  Crystal's move tutor
-- (Flamethrower, Thunderbolt, Ice Beam) for any Pokemon, and the moves
-- Crystal added to a line's lists that the written teams use.  Measured on Gold: no other
-- written move is illegal there.
local CRYSTAL_MOVES = {
  ANY = { FLAMETHROWER = true, THUNDERBOLT = true, ICE_BEAM = true },
  EKANS = { CRUNCH = true }, ARBOK = { CRUNCH = true },
  TEDDIURSA = { METAL_CLAW = true }, URSARING = { METAL_CLAW = true },
  MAGNEMITE = { TRI_ATTACK = true }, MAGNETON = { TRI_ATTACK = true },
}
local function crystalMove(species, move)
  if CRYSTAL_MOVES.ANY[move] then return true end
  local own = CRYSTAL_MOVES[species]
  return own ~= nil and own[move] == true
end

local EV_KEYS = { "hp", "attack", "defense", "speed", "specialAttack", "specialDefense" }

return function(game)
  local function say(fmt, ...) print("[boss_audit] " .. fmt:format(...)) end
  local data, save = game.data, game.save
  local loader = game.mods
  local exports = loader and loader.exports or {}
  local difficulty = exports.gleaming_difficulty
  if not difficulty then
    say("ERROR gleaming_difficulty is not installed")
    love.event.quit(1)
    return
  end
  local Difficulty, Legal, Teams = difficulty.Difficulty, difficulty.Legal, difficulty.Teams
  local installed = {}
  for id, entry in pairs(loader.mods or {}) do
    if type(entry) == "table" and entry.state == "loaded" then installed[#installed + 1] = id end
  end
  table.sort(installed)
  say("mods loaded: %s", table.concat(installed, ", "))

  local function setDifficulty(value)
    loader.modOptions = loader.modOptions or {}
    loader.modOptions.gleaming_difficulty = loader.modOptions.gleaming_difficulty or {}
    loader.modOptions.gleaming_difficulty.difficulty = value
    return difficulty.difficulty() == value
  end
  local Battle = require("src.battle.gen2.Battle")
  local function setBadges(n)
    local johto, kanto = {}, {}
    for i, name in ipairs(Battle.JOHTO_BADGE_ORDER) do if i <= n then johto[name] = true end end
    for i, name in ipairs(Battle.KANTO_BADGE_ORDER) do if i + 8 <= n then kanto[name] = true end end
    save.player.badges, save.player.kantoBadges = johto, kanto
  end
  local saved = { badges = save.player.badges, kanto = save.player.kantoBadges }

  local outPath = os.getenv("BOSS_OUT") or "/tmp/boss_report.tsv"
  local out = assert(io.open(outPath, "w"))
  local function row(t)
    for i = 1, #t do t[i] = tostring(t[i] == nil and "" or t[i]) end
    out:write(table.concat(t, "\t"), "\n")
  end
  row({ "difficulty", "badges", "class", "member", "slot", "species", "level", "item", "moves", "evs", "evTotal",
    "dvs", "stats", "illegal", "evProblem", "written", "overCap", "ability", "abilityProblem", "crystalMoves", "bag" })
  local ab = exports.gleaming_abilities
  local abilityProblems = 0

  local fixedBadges = tonumber(os.getenv("BOSS_BADGES") or "")
  -- BOSS_ORDINARY=1: the ordinary trainers instead (gleaming_difficulty PR 2).
  local ordinary = os.getenv("BOSS_ORDINARY") == "1"
  local only = os.getenv("BOSS_ONLY")
  if only == "" then only = nil end
  local levels = {}
  for l in (os.getenv("BOSS_DIFFICULTY") or "normal,hard,ultra"):gmatch("[^,%s]+") do levels[#levels + 1] = l end

  local ids = {}
  for classId in pairs(data.trainers.classes) do
    if Difficulty.isBoss(classId) == not ordinary and (not only or classId:find(only)) then ids[#ids + 1] = classId end
  end
  table.sort(ids)

  local ok, teams, mons, evProblems, illegal, ownIllegal = true, 0, 0, 0, 0, 0
  local GameVersion = require("src.core.GameVersion")
  local onCrystal = GameVersion.get() == "crystal"
  local crystalCount = 0
  for _, level in ipairs(levels) do
    if not setDifficulty(level) then
      say("ERROR DIFFICULTY %s did not take", level)
      ok = false
    else
      for _, classId in ipairs(ids) do
        local class = data.trainers.classes[classId]
        local members = {}
        for m in pairs(class.trainers or {}) do members[#members + 1] = m end
        table.sort(members, function(a, c) return tostring(a) < tostring(c) end)
        for _, m in ipairs(members) do
          local record = Trainers.lookup(data.trainers, class.index, m)
          if record then
            local top = 0
            for _, r in ipairs(record.roster or {}) do top = math.max(top, r.level or 0) end
            -- A written team's stage (src/Teams.lua): its badges and power cap.
            local stage = Teams and Teams.stage and Teams.stage(record.id)
            local badges = fixedBadges or (stage and stage.badges) or badgesFor(top)
            setBadges(badges)
            local party = Trainers.party(data, record)
            party = Runtime.call("trainer.party", function(_, _, p) return p end, classId, record.id, party) or party
            teams = teams + 1
            -- The bag the battle brings (src/Bag.lua, boss-bags plan PR 1).
            local bag = {}
            for i, id in ipairs(record.items or {}) do bag[i] = id end
            local Bag = difficulty.Bag
            if Bag and Difficulty.isBoss(classId) and not Difficulty.untouched(record.id) then
              Bag.fill(bag, { difficulty = level, badges = badges, top = Bag.topLevel(party),
                ownBag = Bag.OWN_BAG_CLASSES[classId] == true })
            end
            local bagText = table.concat(bag, ",")
            for slot, mon in ipairs(party) do
              mons = mons + 1
              local moves = {}
              for _, mv in ipairs(mon.moves or {}) do moves[#moves + 1] = mv.id end
              local evs, evTotal = {}, 0
              local statExp = mon.statExp or {}
              if statExp.special ~= nil then
                evs = { "statexp " .. (statExp.hp or 0) .. "/" .. (statExp.attack or 0) .. "/" .. (statExp.defense or 0)
                  .. "/" .. (statExp.speed or 0) .. "/" .. (statExp.special or 0) }
              else
                for _, k in ipairs(EV_KEYS) do
                  evs[#evs + 1] = tostring(statExp[k] or 0)
                  evTotal = evTotal + (statExp[k] or 0)
                end
              end
              local dvs = mon.dvs or {}
              local stats = mon.stats or {}
              local bad = Legal.illegal(data.pokemon, mon)
              -- On Gold and Silver, a written row's Crystal moves go apart.
              local crystalMoves = {}
              if not onCrystal and mon.gleamingTeamRow then
                local rest = {}
                for _, id in ipairs(bad) do
                  if crystalMove(mon.species, id) then
                    crystalMoves[#crystalMoves + 1] = id
                  else
                    rest[#rest + 1] = id
                  end
                end
                bad = rest
                crystalCount = crystalCount + #crystalMoves
              end
              local problem = Legal.evProblem(statExp)
              if problem then evProblems = evProblems + 1 end
              illegal = illegal + #bad
              -- A hand-written row (src/Teams.lua) must be legal: Crystal's own teams may not be.
              -- and under its stage's power cap.
              local over = {}
              if mon.gleamingTeamRow and stage then
                for _, id in ipairs(moves) do
                  local def = data.moves[id]
                  if def and (def.power or 0) > stage.cap
                    and not (Teams.overCapAllowed and Teams.overCapAllowed(record.id, mon.species, id)) then
                    over[#over + 1] = id .. " " .. def.power
                  end
                end
              end
              if mon.gleamingTeamRow then ownIllegal = ownIllegal + #bad + #over end
              -- The ability (Gleaming Abilities): a written row's must be the table's.
              local abilityText, abilityProblem = "", ""
              if ab and ab.of then
                local id, abSlot = ab.of(mon)
                abilityText = tostring(id or "") .. "/" .. tostring(abSlot or "")
                local want = mon.gleamingTeamRow and level ~= "normal" and Teams.ABILITIES
                  and Teams.ABILITIES[mon.species]
                -- (a written Pokemon Gleaming Scaling evolved keeps the trainer rule)
                if mon.gleamingTeamRow and level ~= "normal" and not want
                    and mon.species == mon.gleamingTeamRow.species then
                  abilityProblem = "no ability written for " .. mon.species
                elseif want and id ~= want then
                  abilityProblem = "wants " .. want .. ", has " .. tostring(id)
                end
                if abilityProblem ~= "" then abilityProblems = abilityProblems + 1 end
              end
              local function slash(t, keys)
                local parts = {}
                for i, k in ipairs(keys) do parts[i] = tostring(t[k] or "") end
                return table.concat(parts, "/")
              end
              row({ level, badges, classId, record.id, slot, mon.species, mon.level, mon.item or "",
                table.concat(moves, ","), table.concat(evs, "/"), evTotal,
                slash(dvs, { "attack", "defense", "speed", "special" }),
                slash(stats, { "hp", "attack", "defense", "speed", "specialAttack", "specialDefense" }),
                table.concat(bad, ","), problem or "", mon.gleamingTeamRow and 1 or 0,
                table.concat(over, ","), abilityText, abilityProblem, table.concat(crystalMoves, ","), bagText })
            end
          end
        end
      end
      say("DIFFICULTY %s done: %d teams so far", level, teams)
    end
  end
  out:close()
  save.player.badges, save.player.kantoBadges = saved.badges, saved.kanto
  say("%d teams, %d Pokemon, %d illegal moves (%d illegal or over the cap in written teams), %d EV problems, "
    .. "%d ability problems%s", teams, mons, illegal, ownIllegal, evProblems, abilityProblems,
    ab and "" or " (Gleaming Abilities not installed)")
  if not onCrystal then
    say("%s: %d Crystal moves in written teams, kept on purpose", GameVersion.get(), crystalCount)
  end
  local pass = ok and evProblems == 0 and ownIllegal == 0 and abilityProblems == 0
  say(pass and "PASS" or "FAIL")
  love.event.quit(pass and 0 or 1)
end
