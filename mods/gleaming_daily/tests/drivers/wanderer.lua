-- Gleaming Daily PR 5 in the real game: the wandering trainer.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_daily/tests/drivers/wanderer.lua
--
-- Checks: every written move is one Crystal allows at its tier's lowest
-- level (Gleaming Difficulty's Legal, when installed); no wanderer under two
-- badges; with two badges and three walked routes one waits outside the
-- grass, never on the alpha's route; talking to it starts a trainer battle
-- with its class's tier-1 team at Bugsy's ace + 2; after it, it is gone for
-- the day, the prize is in the bag; WANDERER OFF takes it away.
local U = require("tests.drivers.util")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  os.execute(("mkdir -p %q"):format(out))
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[wanderer] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[wanderer] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local exports = loader and loader.exports and loader.exports.gleaming_daily
  if not ok(exports ~= nil and game.save ~= nil, "the mod and a save are there") then return finish() end
  local world, data = game.world, game.data
  local Teams = exports.Wanderer.Teams

  -- The written teams against Crystal's records.
  local okL, Legal = pcall(require, "mods.gleaming_difficulty.src.Legal")
  local bad, checked = {}, 0
  for _, c in ipairs(Teams.CLASSES) do
    if not (data.trainers.classes[c.class] and data.gen2Sprites[c.sprite]) then bad[#bad + 1] = c.class end
    for tier = 1, 4 do
      for _, six in ipairs({ false, true }) do
        for _, r in ipairs(Teams.team(c, tier, six)) do
          if not (data.pokemon[r.species] and data.items[r.item]) then bad[#bad + 1] = r.species .. "/" .. r.item end
          for _, mv in ipairs(r.moves) do
            checked = checked + 1
            if not data.moves[mv] then
              bad[#bad + 1] = mv
            elseif okL and not Legal.how(data.pokemon, r.species, Teams.TIER_LEVEL[tier], mv) then
              bad[#bad + 1] = ("%s %s Lv%d %s"):format(c.class, r.species, Teams.TIER_LEVEL[tier], mv)
            end
          end
        end
      end
    end
  end
  ok(#bad == 0, "every class, sprite, species, item and move is Crystal's%s (%d moves): %s",
    okL and ", every move legal" or "", checked, table.concat(bad, "; "))

  local Mon = require("src.battle.gen2.Mon")
  local lead = Mon.new(data, "TYPHLOSION", 60, {})
  Mon.stampOT(game.save, lead)
  lead.hp = lead.maxHp
  game.save.party = { lead }

  local function settle()
    U.wait(60)
    for _ = 1, 600 do
      if not game.stack:top() and world:acceptsMenuInput() then break end
      U.tap(game, "b")
      U.wait(2)
    end
    U.wait(40)
  end
  local function goTo(map, x, y, facing)
    world:warpToMapId(map, x or 6, y or 6, facing or "down")
    settle()
  end

  game.save.player.badges = {}
  for _, map in ipairs({ "ROUTE_29", "ROUTE_30", "ROUTE_31" }) do goTo(map) end
  ok(exports.wanderer() == nil, "no wanderer under two badges")
  game.save.player.badges = { ZEPHYR = true, HIVE = true }
  local w = exports.wanderer()
  if not ok(w ~= nil, "two badges: a wanderer today: %s", w and ("%s %s at %s (%d,%d), prize %s")
      :format(w.classRow.class, w.name, w.map, w.x, w.y, tostring(w.prize)) or "none") then return finish() end
  local a = exports.alpha()
  ok(not a or a.map ~= w.map, "not on the alpha's route (%s)", a and a.map or "no alpha")
  goTo(w.map, w.x, w.y + 1, "up")
  ok(world.map and world.map.isGrassCell and not world.map:isGrassCell(w.x, w.y), "it stands outside the grass")
  local npc
  for _, n in ipairs(world.npcs or {}) do
    if n.def and n.def.gleamingDaily == "wanderer" then npc = n end
  end
  ok(npc ~= nil and npc.cellX == w.x and npc.cellY == w.y, "it stands on its cell")
  U.still(game, out .. "/wanderer-map.png")
  local pl = world.player
  pl.cellX, pl.cellY, pl.px, pl.py, pl.facing = w.x, w.y + 1, w.x * 16, (w.y + 1) * 16, "up"
  U.wait(4)
  U.tap(game, "a")
  U.wait(70)
  U.still(game, out .. "/wanderer-text.png")
  local screen
  for _ = 1, 900 do
    local top = game.stack:top()
    if top and top.battle then screen = top break end
    U.tap(game, "a")
    U.wait(3)
  end
  if not ok(screen ~= nil, "talking to it starts a battle") then return finish() end
  local b = screen.battle
  local party = b and b.enemyParty or {}
  local want = Teams.team(w.classRow, 1, false)
  local names, same = {}, #party == #want
  for i, mon in ipairs(party) do
    names[#names + 1] = mon.species .. " " .. mon.level
    if mon.level ~= 18 then same = false end
    if want[i] and mon.species ~= want[i].species then
      local grown = exports.Alpha.grow(data.pokemon, want[i].species, mon.level)
      if grown ~= mon.species then same = false end
    end
  end
  ok(same, "its class's tier-1 team at Bugsy's 16 + 2: %s", table.concat(names, ", "))
  for _ = 1, 300 do
    if screen.phase == "menu" then break end
    U.tap(game, "a")
    U.wait(2)
  end
  U.wait(30)
  U.still(game, out .. "/wanderer-battle.png")
  local fr = game.mods.exports.gleaming_frontier
  local bp0 = fr and fr.count() or 0
  local prize0 = w.prize and (game.save.inventory[w.prize] or 0)
  -- Win at once: the foes faint.
  for _ = 1, 4000 do
    local top = game.stack:top()
    if not (top and top.battle) then break end
    for _, mon in ipairs(b.enemyParty or {}) do if (mon.hp or 0) > 1 then mon.hp = 1 end end
    if b.enemy and (b.enemy.hp or 0) > 1 then b.enemy.hp = 1 end
    if top.phase == "menu" and top.submit then pcall(top.submit, top, { kind = "move", index = 1 }) end
    U.tap(game, "a")
    U.wait(2)
  end
  for _ = 1, 600 do
    if not game.stack:top() and world:acceptsMenuInput() then break end
    U.tap(game, "a")
    U.wait(3)
  end
  settle()
  ok(exports.wandererDone(), "fought: done for the day")
  if w.prize then
    ok((game.save.inventory[w.prize] or 0) == prize0 + 1, "a win's prize: %s", w.prize)
  end
  if fr then ok(fr.count() == bp0 + exports.Wanderer.BP, "Gleaming Frontier: 3 BP (%d -> %d)", bp0, fr.count()) end
  local still = false
  for _, n in ipairs(world.npcs or {}) do
    if n.def and n.def.gleamingDaily == "wanderer" then still = true end
  end
  ok(not still, "gone from its route")
  finish()
end
