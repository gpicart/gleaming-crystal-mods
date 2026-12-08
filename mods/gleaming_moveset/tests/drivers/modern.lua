-- Gleaming Moveset in the real game, plan PR 3: the modern moves Gleaming's
-- lists take for granted, on Crystal from the player's own ROM.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_moveset/tests/drivers/modern.lua
--
-- Checks: every move of the PR is in the game above index 251, plays the
-- animation of the Crystal move it borrows (to its end) and is the split's
-- category; the high critical-hit table has the three; then, in a wild
-- battle, what each kind of move does through the engine's own battle code:
-- priority, two to five hits, draining, healing, a stat drop, recharge.
-- (Phantom Force is PR 2's, checked by its own driver.)
-- Screenshots in SHOT_DIR.
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Screens = require("src.ui.Screens")

local PR3 = {
  "AERIAL_ACE", "AIR_SLASH", "AQUA_JET", "AQUA_TAIL", "ASTONISH", "AURA_SPHERE",
  "BRAVE_BIRD", "BUG_BUZZ", "BULLDOZE", "BULLET_PUNCH", "DARK_PULSE", "DRAGON_CLAW",
  "DRAGON_PULSE", "DRAIN_PUNCH", "EARTH_POWER", "ENERGY_BALL", "EXTRASENSORY",
  "FLASH_CANNON", "FOCUS_BLAST", "GIGA_IMPACT", "GUNK_SHOT", "HYPER_VOICE", "ICE_SHARD",
  "ICICLE_CRASH", "ICICLE_SPEAR", "IRON_HEAD", "NIGHT_SLASH", "POISON_JAB",
  "POWER_GEM", "POWER_WHIP", "ROCK_BLAST", "ROOST", "SCALD", "SEED_BOMB", "SHADOW_CLAW",
  "STONE_EDGE", "WATER_PULSE", "WILD_CHARGE", "X_SCISSOR", "ZEN_HEADBUTT",
}

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[modern] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[modern] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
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
  local exports = loader and loader.exports and loader.exports.gleaming_moveset
  local split = loader and loader.exports and loader.exports.gleaming_split
  if not ok(exports and split, "both mods loaded") then return finish() end
  local Moves = exports.Moves
  local data, world = game.data, game.world
  local anims = data.gen2BattleAnims and data.gen2BattleAnims.moves or {}

  local missing = {}
  for _, id in ipairs(PR3) do
    local m, got = Moves.LIST[id], data.moves[id]
    if not (got and got.index > 251 and got.effect == m.effect and got.power == m.power
        and anims[id] ~= nil and anims[id] == anims[m.borrowAnim]
        and split.categoryOf(id, got.type, data.type_chart.types) == m.category) then
      missing[#missing + 1] = id
    end
  end
  ok(#missing == 0, "all %d moves: in the game, borrowed animation, split category (wrong: %s)",
    #PR3, table.concat(missing, " "))
  local crit = data.type_chart.battleRules.highCriticalMoves
  ok(crit.NIGHT_SLASH and crit.SHADOW_CLAW and crit.STONE_EDGE and crit.SLASH and not crit.AERIAL_ACE,
    "high critical-hit table: Night Slash, Shadow Claw, Stone Edge (and Crystal's Slash)")

  -- A wild battle: the player's Gengar against a Snorlax that only splashes.
  local lead = Mon.new(data, "GENGAR", 60)
  lead.moves = {
    { id = "SHADOW_CLAW", pp = 15, maxPp = 15 }, { id = "DRAIN_PUNCH", pp = 10, maxPp = 10 },
    { id = "AQUA_JET", pp = 20, maxPp = 20 }, { id = "ICICLE_SPEAR", pp = 30, maxPp = 30 },
  }
  lead.item = nil
  game.save.party = { lead }
  local foe = Mon.new(data, "SNORLAX", 70, { wild = true })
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
  U.tap(game, "a")
  waitFor(60, function() return screen.phase == "moves" end)
  U.wait(20)
  ok(U.shot(game, out .. "/1-move-box.png"), "shot 1-move-box.png")
  U.tap(game, "b")
  U.wait(20)

  -- Every animation plays to its end.
  local stills = { DARK_PULSE = true, ICICLE_SPEAR = true, AURA_SPHERE = true, STONE_EDGE = true }
  local short = {}
  for _, id in ipairs(PR3) do
    local started = screen:animForMove(id, "player", 0)
    local runner, frames = screen.anim, 0
    while started and runner and screen.anim == runner and frames < 1500 do
      U.wait(1)
      frames = frames + 1
      if frames == 24 and stills[id] then U.still(game, out .. "/anim-" .. id:lower() .. ".png") end
    end
    screen.pendingAfterAnim = nil
    waitFor(600, function() return screen.anim == nil end)
    if not (started and frames > 4 and frames < 1500) then short[#short + 1] = id .. "=" .. frames end
  end
  ok(#short == 0, "all %d animations play to their end (not: %s)", #PR3, table.concat(short, " "))

  local battle = screen.battle
  local user, target = battle.player, battle.enemy
  local said = {}
  local emit = battle.emit
  battle.emit = function(b, ev)
    if ev and ev.text then said[#said + 1] = tostring(ev.text) end
    return emit(b, ev)
  end
  local function use(moveId, attacker, defender)
    said = {}
    battle:useMove(attacker or user, defender or target, moveId)
    return table.concat(said, " | ")
  end

  -- Priority comes off the effect, as Quick Attack's.
  ok(battle:movePriority("AQUA_JET") == 1 and battle:movePriority("BULLET_PUNCH") == 1
    and battle:movePriority("ICE_SHARD") == 1 and battle:movePriority("AQUA_TAIL") == 0,
    "Aqua Jet, Bullet Punch and Ice Shard go first; Aqua Tail does not")

  -- Two to five hits.
  local hits = {}
  for _ = 1, 6 do
    local text = use("ICICLE_SPEAR")
    local n = tonumber(text:match("(%d) times")) or tonumber(text:match("(%d)%s*time"))
    if n then hits[#hits + 1] = n end
    target.hp = target.maxHp
  end
  local okHits = #hits > 0
  for _, n in ipairs(hits) do okHits = okHits and n >= 2 and n <= 5 end
  ok(okHits, "Icicle Spear hits 2 to 5 times (%s)", table.concat(hits, ","))

  -- Drain Punch heals half of what it dealt.
  user.hp = math.floor(user.maxHp / 3)
  local before, foeBefore = user.hp, target.hp
  for _ = 1, 3 do
    use("DRAIN_PUNCH")
    if target.hp < foeBefore then break end
  end
  local dealt = foeBefore - target.hp
  ok(dealt > 0 and user.hp - before == math.max(1, math.floor(dealt / 2)),
    "Drain Punch: %d dealt, %d healed", dealt, user.hp - before)
  target.hp = target.maxHp

  -- Roost heals half the user's max HP (Recover's effect).
  user.hp = 1
  use("ROOST")
  ok(user.hp == 1 + math.floor(user.maxHp / 2), "Roost heals half (%d/%d)", user.hp, user.maxHp)
  user.hp = user.maxHp

  -- Bulldoze lowers Speed one stage.
  local stages = battle.stages[battle:sideOf(target)]
  local speedBefore = stages.speed or 0
  for _ = 1, 3 do
    use("BULLDOZE")
    if (stages.speed or 0) < speedBefore then break end
  end
  ok((stages.speed or 0) == speedBefore - 1, "Bulldoze lowers Speed (%d -> %d)", speedBefore, stages.speed or 0)
  target.hp = target.maxHp

  -- Giga Impact makes the user recharge.
  for _ = 1, 4 do
    use("GIGA_IMPACT")
    if battle:volatile(user).recharge then break end
  end
  ok(battle:volatile(user).recharge == true, "Giga Impact: the user must recharge")
  battle:volatile(user).recharge = nil
  target.hp = target.maxHp

  battle.emit = emit

  -- Leave the battle.
  battle.over, battle.outcome = true, "run"
  for _ = 1, 600 do
    local top = game.stack:top()
    if not (top and top.battle) then break end
    U.tap(game, "b")
    U.wait(2)
  end

  -- The summary's move screen, with the descriptions.
  local summary = Screens.push(game, "Gen2SummaryMenu", { mon = lead, moveScreen = true })
  U.wait(30)
  ok(summary ~= nil, "the summary's move screen opens")
  ok(U.shot(game, out .. "/3-summary.png"), "shot 3-summary.png")
  game.stack:pop()
  finish()
end
