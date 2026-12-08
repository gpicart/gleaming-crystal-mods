-- The own animations in the real game (plan, PRs 14 to 16): Crystal from
-- the player's own ROM, both mods loaded by gen1recomp's loader.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_moveset/tests/drivers/anims.lua
--
-- Checks: every move of the wave points at its own script and every piece
-- it names is in the data; in a battle each one plays to its end from both
-- sides.  With ANIM_FRAMES set, every second frame of the player's side is
-- written to SHOT_DIR/<move>/ (the gifs gpicart reviews are made from
-- them, outside the repository).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local frames = os.getenv("ANIM_FRAMES") ~= nil and os.getenv("ANIM_FRAMES") ~= ""
  local only = os.getenv("ANIM_ONLY")
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[anims] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[anims] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local function waitFor(n, fn)
    for _ = 1, n do
      if fn() then return true end
      U.wait(1)
    end
    return fn() and true or false
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_moveset
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.failure and (": " .. tostring(entry.failure)) or "")
  local exports = loader and loader.exports and loader.exports.gleaming_moveset
  if not exports then return finish() end
  if not (game.save and game.world) then U.newGame(game) end
  local data, world = game.data, game.world
  local Anims = exports.Anims
  local anims = data.gen2BattleAnims

  -- The data.
  local bgNames = {}
  for _, name in ipairs((data.gen2Constants or data.constants or {}).battleBgEffectOrder or {}) do
    bgNames[name] = true
  end
  local ids = {}
  for _, id in ipairs(Anims.ORDER) do
    if not only or only:find(id, 1, true) then ids[#ids + 1] = id end
  end
  for _, id in ipairs(Anims.ORDER) do
    ok(anims.moves[id] == Anims.SCRIPT_PREFIX .. id, "%s plays its own script (%s)", id, tostring(anims.moves[id]))
    local _, lacking = Anims.compile(id, anims, data.audio.sfxOrder)
    ok(lacking == nil, "%s: every piece is in the data (%s)", id, tostring(lacking))
    local scripts = Anims.scriptsOf(id)
    local badBg
    for _, rows in pairs(scripts) do
      for _, row in ipairs(rows) do
        for _, arg in ipairs(row) do
          if type(arg) == "string" and arg:sub(1, 3) == "bg:" and next(bgNames)
              and not bgNames["BATTLE_BG_EFFECT_" .. arg:sub(4)] then badBg = arg end
        end
      end
    end
    ok(badBg == nil, "%s: every BG effect is Crystal's (%s)", id, tostring(badBg))
  end

  -- A battle: Mew against a Mew that only splashes.
  local lead = Mon.new(data, "MEW", 60)
  lead.moves = { { id = "WAVE_CRASH", pp = 10, maxPp = 10 } }
  lead.item = nil
  game.save.party = { lead }
  local foe = Mon.new(data, "MEW", 60, { wild = true })
  foe.moves = { { id = "SPLASH", pp = 40, maxPp = 40 } }
  foe.item = nil
  ok(world:startBattle({ wild = foe }), "a wild battle starts")
  local screen
  waitFor(600, function()
    local top = game.stack:top()
    if top and top.battle then screen = top return true end
  end)
  if not ok(screen ~= nil, "the battle screen is up") then return finish() end
  for _ = 1, 900 do
    if screen.phase == "menu" then break end
    U.tap(game, "a")
    U.wait(2)
  end
  ok(screen.phase == "menu", "the battle menu")

  -- Plays one animation; with `dir` every second frame is written there.
  local function play(id, side, param, dir, start)
    if not screen:animForMove(id, side, param) then return nil end
    local runner, n, shot = screen.anim, 0, start or 0
    while runner and screen.anim == runner and n < 2000 do
      if dir and n % 2 == 0 then
        shot = shot + 1
        U.still(game, ("%s/f%04d.png"):format(dir, shot))
      end
      U.wait(1)
      n = n + 1
    end
    screen.pendingAfterAnim = nil
    waitFor(600, function() return screen.anim == nil end)
    return n, shot
  end

  for _, id in ipairs(ids) do
    local dir = frames and (out .. "/" .. id:lower()) or nil
    if dir then os.execute('mkdir -p "' .. dir .. '"') end
    local params = id == "PHANTOM_FORCE" and { 1, 0 } or { 0 }
    local shot = 0
    for _, param in ipairs(params) do
      local n
      n, shot = play(id, "player", param, dir, shot)
      ok(n ~= nil and n > 8 and n < 2000, "%s (param %d): plays to its end from the player's side (%s frames)",
        id, param, tostring(n))
      if dir then for _ = 1, 4 do shot = shot + 1 U.still(game, ("%s/f%04d.png"):format(dir, shot)) end end
    end
    for _, param in ipairs(params) do
      local n = play(id, "enemy", param)
      ok(n ~= nil and n > 8 and n < 2000, "%s (param %d): plays to its end from the foe's side (%s frames)",
        id, param, tostring(n))
    end
  end
  return finish()
end
