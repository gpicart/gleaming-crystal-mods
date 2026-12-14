-- Gleaming Celebi, PR 1: Crystal's GS Ball event in the real game, from the
-- player's own ROM.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_celebi/tests/drivers/gsball.lua
--
-- Stepping onto the door mat of Goldenrod's Pokemon Center, on the way out
-- (Crystal's two coord events):
--   * before the Hall of Fame: nothing (Crystal);
--   * after it, with CELEBI EVENT off: nothing;
--   * after it, with CELEBI EVENT on: the receptionist calls the player over
--     and gives the GS Ball (gsball-1-receptionist.png, gsball-2-given.png);
--   * heading out again: no second ball.
-- Then Crystal's own event, untouched by the mod:
--   * Kurt takes the ball (gsball-3-kurt.png) and is still checking it the
--     same day;
--   * the next day he says the forest is restless and goes out; outside his
--     house he hands the ball back (gsball-4-azalea.png);
--   * at the Ilex Forest shrine the ball is placed and the battle with
--     Celebi, level 30, starts (gsball-5-shrine.png, gsball-6-battle.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local TextBox = require("src.render.TextBox")
local HallOfFame = require("src.core.gen2.HallOfFame")
local Apricorns = require("src.core.gen2.Apricorns")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[celebi] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[celebi] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  local texts = {}
  local newBox = TextBox.new
  TextBox.new = function(g, text, ...)
    texts[#texts + 1] = tostring(text)
    return newBox(g, text, ...)
  end
  local function since(n)
    local t = {}
    for i = n + 1, #texts do t[#t + 1] = (texts[i]:gsub("[\n\v\f]", " ")) end
    return t
  end
  local function has(list, pattern)
    for _, s in ipairs(list) do
      if s:lower():find(pattern:lower(), 1, true) then return true end
    end
    return false
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_celebi
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.error and (": " .. tostring(entry.error)) or "")
  local world, data, save = game.world, game.data, game.save
  if not ok(world and world.map and data, "the Crystal world booted") then return finish() end
  local exports = loader.exports.gleaming_celebi
  local function setOption(value)
    loader.modOptions = loader.modOptions or {}
    loader.modOptions.gleaming_celebi = loader.modOptions.gleaming_celebi or {}
    loader.modOptions.gleaming_celebi.celebi = value
  end

  local mon = Mon.new(data, "TYPHLOSION", 60)
  Mon.stampOT(save, mon)
  mon.hp = mon.maxHp
  save.party = { mon }
  save.inventory = save.inventory or {}
  save.inventory.GS_BALL = nil
  local p = world.player

  local battles = {}
  local start = world.startBattle
  world.startBattle = function(self, opts, ...)
    battles[#battles + 1] = opts or {}
    return start(self, opts, ...)
  end

  local function idle()
    return not (world.vm and world.vm:running()) and game.stack:top() == game.overworld and not world:busy()
  end
  local function settle(limit, onText)
    for _ = 1, limit or 60 do
      if idle() then break end
      if onText then onText() end
      U.tap(game, "a")
      U.wait(12)
    end
    U.wait(20)
  end

  -- Crystal's scene runs on the two door mats (coord events at the door):
  -- the receptionist calls the player back as they head out.
  local mat
  for _, w in ipairs(data.gen2Maps.GOLDENROD_POKECENTER_1F.warps or {}) do
    if w.destMap == "GOLDENROD_CITY" then mat = mat or w end
  end
  if not ok(mat ~= nil, "Goldenrod's Pokemon Center has its door") then return finish() end
  local function walkOut(shotName)
    world:warpToMapId("GOLDENROD_POKECENTER_1F", mat.x, mat.y - 1, "down")
    U.wait(200)
    local n = #texts
    U.tap(game, "down")
    U.wait(60)
    local shot = false
    settle(120, function()
      if shotName and not shot and #since(n) > 0 then
        U.wait(20)
        U.shot(game, out .. "/" .. shotName)
        shot = true
      end
    end)
    return n, world.map and world.map.id
  end

  -- ------------------------------------------------------------ before the HoF
  local hof = HallOfFame.record(save)
  hof.entered, hof.count = false, 0
  local n = walkOut()
  ok(p.cellX == mat.x and p.cellY == mat.y, "stepped onto the door mat (%s,%s)", tostring(p.cellX), tostring(p.cellY))
  ok(not save.inventory.GS_BALL, "before the Hall of Fame: no GS Ball (%s)", table.concat(since(n), " | "))
  ok(exports.gsBallOpen() == false, "gsBallOpen() is false before the Hall of Fame")

  -- ------------------------------------------------------------ option off
  hof.entered, hof.count = true, 1
  setOption(false)
  n = walkOut()
  ok(not save.inventory.GS_BALL, "CELEBI EVENT off: no GS Ball (%s)", table.concat(since(n), " | "))
  setOption(true)

  -- ------------------------------------------------------------ the ball
  ok(exports.gsBallOpen() == true, "gsBallOpen() is true after the Hall of Fame")
  n = walkOut("gsball-1-receptionist.png")
  local lines = since(n)
  ok((save.inventory.GS_BALL or 0) == 1, "the receptionist gave the GS Ball")
  ok(has(lines, "GS BALL"), "with Crystal's own lines: %s", table.concat(lines, " | "))
  U.shot(game, out .. "/gsball-2-given.png")
  n = walkOut()
  ok((save.inventory.GS_BALL or 0) == 1, "heading out again: no second ball (%s)", table.concat(since(n), " | "))

  -- ------------------------------------------------------------ Kurt
  -- The story as it stands after the Hall of Fame: the well cleared and
  -- Kurt's Lure Ball given, so Kurt is home and answers about the ball.
  local ok2, ids = pcall(require("src.core.gen2.FlagIds").events, data.gen2Constants)
  ids = ok2 and ids or {}
  for _, name in ipairs({ "EVENT_CLEARED_SLOWPOKE_WELL", "EVENT_KURT_GAVE_YOU_LURE_BALL" }) do
    if ok(ids[name] ~= nil, "%s is one of Crystal's events", name) then world.events:set(ids[name], true) end
  end
  local function liveKurt()
    for _, npc in ipairs(world.npcs or {}) do
      if npc.def and npc.def.sprite == "SPRITE_KURT" and npc.visible ~= false and not npc.hidden then return npc end
    end
  end
  local function talkKurt(shotName)
    world:warpToMapId("KURTS_HOUSE", 3, 6, "up")
    U.wait(200)
    local kurt = liveKurt()
    if not kurt then return { "(no Kurt in the house)" } end
    local kx, ky = kurt.cellX or kurt.def.x, kurt.cellY or kurt.def.y
    world:warpToMapId("KURTS_HOUSE", kx, ky + 1, "up")
    U.wait(200)
    if p.facing ~= "up" then U.tap(game, "up") U.wait(20) end
    local m = #texts
    U.tap(game, "a")
    U.wait(40)
    if shotName then U.shot(game, out .. "/" .. shotName) end
    settle(80)
    return since(m)
  end
  lines = talkKurt("gsball-3-kurt.png")
  ok(not save.inventory.GS_BALL or save.inventory.GS_BALL == 0,
    "Kurt took the GS Ball (%s)", table.concat(lines, " | "))
  lines = talkKurt()
  ok(not save.inventory.GS_BALL or save.inventory.GS_BALL == 0, "the same day he is still checking it (%s)",
    table.concat(lines, " | "))

  -- The next day.
  Apricorns.dailyReset(save)
  lines = talkKurt()
  print("[celebi] Kurt, next day: " .. table.concat(lines, " | "))
  -- Out of the house: Crystal's Azalea scene by his door.
  local home
  for _, w in ipairs(data.gen2Maps.AZALEA_TOWN.warps or {}) do
    if w.destMap == "KURTS_HOUSE" then home = home or w end
  end
  world:warpToMapId("AZALEA_TOWN", home.x, home.y, "down")
  U.wait(200)
  n = #texts
  U.hold(game, "down", 10)
  U.wait(120)
  local shotAz = false
  settle(120, function()
    if not shotAz and #since(n) > 0 then
      U.wait(20)
      U.shot(game, out .. "/gsball-4-azalea.png")
      shotAz = true
    end
  end)
  lines = since(n)
  ok((save.inventory.GS_BALL or 0) == 1, "outside his house Kurt handed the ball back (%s)", table.concat(lines, " | "))

  -- ------------------------------------------------------------ the shrine
  local shrine
  for _, b in ipairs(data.gen2Maps.ILEX_FOREST.bgEvents or {}) do
    if b.kind == 1 then shrine = b end
  end
  if not ok(shrine ~= nil, "the Ilex Forest shrine") then return finish() end
  world:warpToMapId("ILEX_FOREST", shrine.x, shrine.y + 1, "up")
  U.wait(200)
  if p.facing ~= "up" then U.tap(game, "up") U.wait(20) end
  n = #texts
  local before = #battles
  U.tap(game, "a")
  U.wait(40)
  U.shot(game, out .. "/gsball-5-shrine.png")
  for _ = 1, 200 do
    if #battles > before then break end
    U.tap(game, "a")
    U.wait(12)
  end
  lines = since(n)
  local b = battles[#battles]
  local wild = b and (b.wild or b.mon or b.enemy) or {}
  local species = wild.species or wild.id or (b and b.species)
  local level = wild.level or (b and b.level)
  ok(#battles > before, "the shrine started a battle (%s)", table.concat(lines, " | "))
  if b then
    local keys = {}
    for k, v in pairs(b) do keys[#keys + 1] = k .. "=" .. tostring(v) end
    print("[celebi] battle opts: " .. table.concat(keys, " "))
  end
  U.wait(240)
  U.shot(game, out .. "/gsball-6-battle.png")
  local battle = game.battle or (game.stack:top() and game.stack:top().battle)
  local enemy = battle and (battle.enemyMon or (battle.enemy and battle.enemy.mon))
  species = species or (enemy and enemy.species)
  level = level or (enemy and enemy.level)
  ok(tostring(species):upper():find("CELEBI") ~= nil, "against Celebi (%s)", tostring(species))
  ok(tonumber(level) == 30, "level 30 (%s)", tostring(level))
  ok(not save.inventory.GS_BALL or save.inventory.GS_BALL == 0, "the ball was placed in the shrine")
  local store = exports.store and exports.store()
  ok(store ~= nil and store:get("placed") == true, "the mod heard the ball placed (the trip's gate, PR 3)")
  return finish()
end
