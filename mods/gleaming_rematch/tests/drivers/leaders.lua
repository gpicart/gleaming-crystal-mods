-- Gleaming Rematch PR 2 in the real game: the leaders after Red, Crystal
-- from the player's own ROM, the mod loaded by gen1recomp's loader.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS=gleaming_rematch \
--     tools/driver.sh mods/gleaming_rematch/tests/drivers/leaders.lua
--
-- With DRIVER_MODS="gleaming_rematch gleaming_abilities" it also checks the
-- abilities (src/LeaderAbilities.lua) against Gleaming Abilities' lists and
-- Skarmory's in the battle.  With "... gleaming_difficulty gleaming_ai
-- gleaming_evs" and DIFFICULTY_LEVEL=hard, Falkner brings his HARD team.
--
-- Checks:
--   * the sixteen second teams against the player's own Crystal: every
--     species, item and move exists, and every move is one the Pokemon can
--     have (level, machine, tutor or egg, over its line; Gleaming
--     Difficulty's Legal), and every leader stands in their gym with the
--     sprite src/Leaders.lua looks for;
--   * in Violet Gym, before Red: Crystal's Falkner; Red beaten: his line,
--     the battle against his second team (won by a strong lead), money,
--     "Let's battle again tomorrow!"; talked to again: that line only.
-- Screenshots in SHOT_DIR (leaders-1-hello.png, leaders-2-battle.png,
-- leaders-3-tomorrow.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local TextBox = require("src.render.TextBox")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local root = os.getenv("GLEAMING_MODS_ROOT") or "."
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[leaders] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end

  local texts = {}
  local newBox = TextBox.new
  TextBox.new = function(g, text, ...)
    texts[#texts + 1] = tostring(text)
    return newBox(g, text, ...)
  end
  local function finish()
    TextBox.new = newBox
    print("[leaders] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local function since(n)
    local t = {}
    for i = n + 1, #texts do t[#t + 1] = texts[i]:gsub("[\n\v]", " ") end
    return t
  end
  local function has(list, pattern)
    for _, s in ipairs(list) do
      if s:find(pattern, 1, true) then return true end
    end
    return false
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_rematch
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.error and (": " .. tostring(entry.error)) or "")
  if not ok(game.world and game.world.map and game.data, "the Crystal world booted") then return finish() end
  local data, ex = game.data, loader.exports.gleaming_rematch
  local Leaders = ex.Leaders

  -- ------------------------------------------------------ the teams
  local Teams = dofile(root .. "/mods/gleaming_rematch/src/LeaderTeams.lua")
  local Hard = dofile(root .. "/mods/gleaming_rematch/src/LeaderTeamsHard.lua")
  local Legal = dofile(root .. "/mods/gleaming_difficulty/src/Legal.lua")
  local bad = 0
  for _, row in ipairs(Leaders.LIST) do
    local class, mapId, sprite = row[1], row[2], row[3]
    local c = data.trainers.classes[class]
    local ids = {}
    for _, t in ipairs(c and c.trainers or {}) do ids[t.id] = true end
    ok(ids[class .. Leaders.MEMBER_SUFFIX] and ids[class .. Leaders.HARD_SUFFIX],
      "%s: NORMAL's and HARD's second teams in the roster", class)
    local map = data.gen2Maps[mapId]
    local found = false
    for _, o in ipairs(map and map.objects or {}) do
      if o.sprite == sprite and not o.trainer then found = true end
    end
    ok(found, "%s stands in %s as %s", class, mapId, sprite)
    local both = {}
    for _, m in ipairs(Teams[class]) do both[#both + 1] = m end
    for _, m in ipairs(Hard[class]) do both[#both + 1] = m end
    for _, m in ipairs(both) do
      local problems = {}
      if not data.pokemon[m.species] then problems[#problems + 1] = "no species" end
      if not (data.items and data.items[m.item]) then problems[#problems + 1] = "no item " .. tostring(m.item) end
      for _, mv in ipairs(m.moves) do
        if not data.moves[mv] then
          problems[#problems + 1] = "no move " .. mv
        elseif not Legal.how(data.pokemon, m.species, m.level, mv) then
          problems[#problems + 1] = "illegal " .. mv
        end
      end
      if #problems > 0 then bad = bad + 1 end
      ok(#problems == 0, "%s: %s Lv%d %s @%s %s", class, m.species, m.level, table.concat(m.moves, "/"),
        tostring(m.item), table.concat(problems, ", "))
    end
  end
  ok(bad == 0, "every Pokemon of the 32 teams (NORMAL and HARD) is legal (%d not)", bad)

  -- With Gleaming Abilities: every ability is one of the species' own.
  local ab = loader.exports.gleaming_abilities
  if ab then
    local Abilities = dofile(root .. "/mods/gleaming_rematch/src/LeaderAbilities.lua")
    local wrong = {}
    for species, id in pairs(Abilities) do
      local found = false
      for _, a in ipairs(ab.list(species) or {}) do if a == id then found = true end end
      if not found then wrong[#wrong + 1] = species .. " " .. id end
    end
    ok(#wrong == 0, "every ability is the species' own (%s)", table.concat(wrong, ", "))
  end

  -- ------------------------------------------------------ Violet Gym
  local function idle()
    local w = game.world
    return not (w.vm and w.vm:running()) and game.stack:top() == nil and not w:busy()
  end
  -- DIFFICULTY_LEVEL=hard with Gleaming Difficulty installed: the HARD teams.
  local wanted = os.getenv("DIFFICULTY_LEVEL")
  if wanted and loader.mods.gleaming_difficulty then
    loader.modOptions = loader.modOptions or {}
    loader.modOptions.gleaming_difficulty = { difficulty = wanted }
    ok(ex.hard() == (wanted ~= "normal"), "DIFFICULTY %s: %s teams", wanted, ex.hard() and "HARD" or "NORMAL")
  end
  local function move(id, pp) return { id = id, pp = pp, maxPp = pp } end
  local lead = Mon.new(data, "MEWTWO", 100, { moves = { move("THUNDERBOLT", 60), move("PSYCHIC_M", 40) } })
  Mon.stampOT(game.save, lead)
  game.save.party = { lead }
  game.save.player = game.save.player or {}
  game.save.player.money = 10000

  local def = data.gen2Maps.VIOLET_GYM
  for _, obj in ipairs(def and def.objects or {}) do
    if obj.trainer and obj.trainer.event then game.world.events:set(obj.trainer.event, true) end
  end
  ex.setRedBeaten(false)
  game.world:warpToMapId("VIOLET_GYM", 5, 8, "up")
  U.wait(200)
  local falkner
  for _, npc in ipairs(game.world.npcs or {}) do
    if npc.def and npc.def.sprite == "SPRITE_FALKNER" then falkner = npc end
  end
  if not ok(falkner ~= nil, "Falkner stands in Violet Gym") then return finish() end

  local SIDES = { { 0, 1, "up" }, { -1, 0, "right" }, { 1, 0, "left" } }
  local function talk()
    for _, s in ipairs(SIDES) do
      local n = #texts
      game.world:warpToMapId("VIOLET_GYM", falkner.cellX + s[1], falkner.cellY + s[2], s[3])
      U.wait(120)
      U.tap(game, "a")
      U.wait(40)
      if #texts > n then return n end
    end
    return nil
  end
  local function through(n, stop)
    for _ = 1, 80 do
      if stop and has(since(n), stop) then return true end
      if idle() then return false end
      U.tap(game, "a")
      U.wait(15)
    end
    return false
  end

  -- Before Red.
  local n = talk()
  if not ok(n ~= nil, "the press reaches Falkner") then return finish() end
  -- (Crystal's own first battle, if the badge is not had yet: won by A.)
  for _ = 1, 900 do
    if idle() then break end
    U.tap(game, "a")
    U.wait(15)
  end
  ok(idle(), "the talk is over")
  ok(not has(since(n), "My birds flew far"), "before Red: Crystal's Falkner (%s)", tostring(since(n)[1]))
  U.wait(30)

  -- Red beaten.
  ex.setRedBeaten(true)
  ok(ex.leadersOpen(), "Red beaten: the rematches are open")
  n = talk()
  ok(n and has(since(n), "My birds flew far"), "his rematch line (%s)", tostring(n and since(n)[1]))
  U.wait(90)
  U.shot(game, out .. "/leaders-1-hello.png")
  local money = game.save.player.money or 0
  -- With Gleaming Frontier installed (DRIVER_MODS) the win pays 2 BP too.
  local fr = game.mods.exports.gleaming_frontier
  local bp0 = fr and fr.count() or 0
  local fought, shot, enemy = false, false, nil
  for _ = 1, 900 do
    local top = game.stack:top()
    if game.world.battleActive or (top and tostring(top.name or ""):find("Battle")) then
      fought = true
      local b = top and (top.battle or top)
      local e = b and b.enemyParty or (b and b.enemy and b.enemy.party)
      if e and not enemy then
        enemy = e
        if ab then
          local id = ab.of(e[1])
          ok(id == "STURDY", "Skarmory's ability is Sturdy (%s)", tostring(id))
        end
      end
      if not shot then U.wait(260) U.shot(game, out .. "/leaders-2-battle.png") shot = true end
    end
    if fought and has(since(n), "Let's battle again") then break end
    if fought and idle() then break end
    U.tap(game, "a")
    U.wait(15)
  end
  ok(fought, "a battle")
  if enemy then
    local names = {}
    for _, m in ipairs(enemy) do names[#names + 1] = (m.species or "?") .. " " .. tostring(m.level) end
    ok(#enemy == 6 and enemy[1].species == "SKARMORY", "against his second team (%s)", table.concat(names, ", "))
    local want = ex.hard() and Hard.FALKNER[1].moves or Teams.FALKNER[1].moves
    local got = {}
    for i, mv in ipairs(enemy[1].moves or {}) do got[i] = type(mv) == "table" and mv.id or mv end
    ok(table.concat(got, ",") == table.concat(want, ","), "%s team's Skarmory (%s)", ex.hard() and "HARD" or "NORMAL",
      table.concat(got, ","))
  end
  ok((game.save.player.money or 0) > money, "the battle paid (%d -> %d)", money, game.save.player.money or 0)
  ok(has(since(n), "Let's battle again"), "then: tomorrow")
  if fr then
    ok(fr.count() == bp0 + 2 and has(since(n), "2 BP"), "Gleaming Frontier: 2 BP (%d -> %d)", bp0, fr.count())
  end
  U.wait(90)
  U.shot(game, out .. "/leaders-3-tomorrow.png")
  through(n, nil)
  ok(ex.leaderDays().FALKNER == ex.today(), "today is marked (%s / %s)", tostring(ex.leaderDays().FALKNER),
    tostring(ex.today()))
  ok(game.world.map.id == "VIOLET_GYM", "still in Violet Gym (%s)", tostring(game.world.map.id))

  -- Again the same day.
  local before = game.save.player.money
  n = talk()
  local battled = false
  for _ = 1, 40 do
    if game.world.battleActive then battled = true end
    if idle() then break end
    U.tap(game, "a")
    U.wait(15)
  end
  ok(n and has(since(n), "Let's battle again") and not has(since(n), "My birds") and not battled
    and game.save.player.money == before, "the same day: the tomorrow line only (%s)",
    table.concat(n and since(n) or {}, " | "))
  return finish()
end
