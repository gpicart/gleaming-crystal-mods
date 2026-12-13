-- Gleaming Daily PR 6 in the real game: the Champion's challenger.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_daily/tests/drivers/challenger.lua
--
-- Checks: every written move is one Crystal allows at level 70 (Gleaming
-- Difficulty's Legal, when installed), every item and ability slot is
-- there; no challenger before Red is beaten; after it, one waits in the
-- Indigo Plateau's Pokemon Center; a loss is no whiteout (the player stays,
-- the party is healed, the streak stays 0, no NUGGET) and it is gone for
-- the day; the next day another one, a win pays a NUGGET and makes the
-- streak 1.
local U = require("tests.drivers.util")
local Runtime = require("src.mods.Runtime")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  os.execute(("mkdir -p %q"):format(out))
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[challenger] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    local verdict = fails == 0 and "PASS all claims" or (fails .. " claims failed")
    print("[challenger] " .. verdict .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local exports = loader and loader.exports and loader.exports.gleaming_daily
  if not ok(exports ~= nil and game.save ~= nil, "the mod and a save are there") then return finish() end
  local world, data, save = game.world, game.data, game.save
  local C = exports.Challenger
  local Teams = C.Teams

  -- The written sets against Crystal's records.
  local okL, Legal = pcall(require, "mods.gleaming_difficulty.src.Legal")
  local ab = loader.exports.gleaming_abilities
  local bad, checked = {}, 0
  for sp, set in pairs(Teams.SETS) do
    if not data.pokemon[sp] then bad[#bad + 1] = sp end
    if not data.items[set.item] then bad[#bad + 1] = sp .. "/" .. set.item end
    if ab and ab.list then
      local list = ab.list(sp)
      if not (list and list[set.slot]) then bad[#bad + 1] = ("%s slot %d"):format(sp, set.slot) end
    end
    for _, mv in ipairs(set.moves) do
      checked = checked + 1
      if not data.moves[mv] then
        bad[#bad + 1] = mv
      elseif okL and not Legal.how(data.pokemon, sp, Teams.LEVEL, mv) then
        bad[#bad + 1] = ("%s Lv%d %s"):format(sp, Teams.LEVEL, mv)
      end
    end
  end
  for _, list in ipairs(Teams.TEAMS) do
    for _, team in ipairs(list) do
      local row = C.classRow(team[1])
      local there = row and data.trainers.classes[row.class] and data.gen2Sprites[row.sprite]
      if not there then bad[#bad + 1] = team[1] end
    end
  end
  ok(#bad == 0, "every class, sprite, species, item%s and move is Crystal's%s (%d moves): %s",
    ab and ", ability slot" or "", okL and ", every move legal at 70" or "", checked, table.concat(bad, "; "))

  local Mon = require("src.battle.gen2.Mon")
  local function freshParty()
    local lead = Mon.new(data, "TYPHLOSION", 60, {})
    Mon.stampOT(save, lead)
    lead.hp = lead.maxHp
    save.party = { lead }
    return lead
  end
  freshParty()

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
    world:warpToMapId(map, x or 3, y or 6, facing or "down")
    settle()
  end
  local function npcOf()
    for _, n in ipairs(world.npcs or {}) do
      if n.def and n.def.gleamingDaily == "challenger" then return n end
    end
    return nil
  end

  ok(exports.challenger() == nil and not exports.redBeaten(), "no challenger before Red is beaten")
  Runtime.emit("battle.ended", { battle = { trainer = { classId = "RED" } }, result = "win" })
  local c = exports.challenger()
  if not ok(c ~= nil and exports.redBeaten(), "Red beaten: a challenger today: %s", c and ("%s %s (%d,%d), tier %d")
      :format(c.classRow.class, c.name, c.x, c.y, c.tier) or "none") then return finish() end
  ok(c.tier == 1 and c.streak == 0, "no streak: tier 1")

  -- One fight, driven to its end; `win` decides who faints.
  local function fight(cc, win, shot)
    goTo(cc.map, cc.x, cc.y + 1, "up")
    local npc = npcOf()
    ok(npc ~= nil and npc.cellX == cc.x and npc.cellY == cc.y, "it stands on its cell in the Center")
    if shot then U.still(game, out .. "/challenger-center.png") end
    local pl = world.player
    pl.cellX, pl.cellY, pl.px, pl.py, pl.facing = cc.x, cc.y + 1, cc.x * 16, (cc.y + 1) * 16, "up"
    U.wait(4)
    U.tap(game, "a")
    U.wait(70)
    if shot then U.still(game, out .. "/challenger-text.png") end
    local screen
    for _ = 1, 900 do
      local top = game.stack:top()
      if top and top.battle then screen = top break end
      U.tap(game, "a")
      U.wait(3)
    end
    if not ok(screen ~= nil, "talking to it starts a battle") then return nil end
    local b = screen.battle
    local party = b and b.enemyParty or {}
    local want = Teams.rows(cc.team)
    local names, same = {}, #party == 6
    for i, mon in ipairs(party) do
      names[#names + 1] = ("%s %d %s"):format(mon.species, mon.level, tostring(mon.item))
      if mon.level ~= 70 or not want[i] or mon.species ~= want[i].species then same = false end
    end
    ok(same, "its six written Pokemon at 70: %s", table.concat(names, ", "))
    for _ = 1, 300 do
      if screen.phase == "menu" then break end
      U.tap(game, "a")
      U.wait(2)
    end
    U.wait(30)
    if shot then U.still(game, out .. "/challenger-battle.png") end
    if not win then
      for _, mon in ipairs(b.party or save.party) do mon.hp = 1 end
    end
    for _ = 1, 4000 do
      local top = game.stack:top()
      if not (top and top.battle) then break end
      if win then
        for _, mon in ipairs(b.enemyParty or {}) do if (mon.hp or 0) > 1 then mon.hp = 1 end end
        if b.enemy and (b.enemy.hp or 0) > 1 then b.enemy.hp = 1 end
      end
      if top.phase == "menu" and top.submit then
        local first = b.player and b.player.moves and b.player.moves[1]
        pcall(top.submit, top, { kind = "move", move = first and first.id, index = 1 })
      end
      U.tap(game, "a")
      U.wait(2)
    end
    for _ = 1, 600 do
      if not game.stack:top() and world:acceptsMenuInput() then break end
      U.tap(game, "a")
      U.wait(3)
    end
    settle()
    return true
  end

  local nuggets = save.inventory.NUGGET or 0
  if not fight(c, false, true) then return finish() end
  local here = world.map and world.map.id
  ok(here == C.MAP, "a loss is no whiteout: still in the Center (%s)", tostring(here))
  local lead = save.party[1]
  ok(lead and lead.hp == lead.maxHp, "the party healed (%s/%s)", tostring(lead and lead.hp),
    tostring(lead and lead.maxHp))
  local r = exports.challengerRecord()
  ok(r.streak == 0, "the streak stays 0 (%s)", tostring(r.streak))
  ok((save.inventory.NUGGET or 0) == nuggets, "no NUGGET for a loss")
  ok(exports.challenger() and exports.challenger().done, "fought: done for the day")
  ok(npcOf() == nil, "gone from the Center")

  -- The next day.
  local realDate = os.date
  rawset(os, "date", function(f, t)
    if f == "*t" and t == nil then t = os.time() + 86400 end
    return realDate(f, t)
  end)
  exports.check("driver")
  local c2 = exports.challenger()
  local who = c2 and (c2.classRow.class .. " " .. c2.name) or "none"
  if not ok(c2 ~= nil and not c2.done, "the next day another one: %s", who) then
    rawset(os, "date", realDate)
    return finish()
  end
  local money = save.money or (save.player and save.player.money) or 0
  local fr = game.mods.exports.gleaming_frontier
  local bp0 = fr and fr.count() or 0
  if fight(c2, true, false) then
    r = exports.challengerRecord()
    ok(r.streak == 1 and r.best == 1, "a win: streak 1, best 1 (%s/%s)", tostring(r.streak), tostring(r.best))
    ok((save.inventory.NUGGET or 0) == nuggets + 1, "a NUGGET in the bag (%s)", tostring(save.inventory.NUGGET))
    local now = save.money or (save.player and save.player.money) or 0
    ok(now > money, "the class's money paid (%s -> %s)", tostring(money), tostring(now))
    if fr then
      ok(fr.count() == bp0 + exports.Challenger.bp(1), "Gleaming Frontier: 3 BP (%d -> %d)", bp0, fr.count())
    end
    lead = save.party[1]
    ok(lead and lead.hp == lead.maxHp, "the party healed after a win too")
    ok(npcOf() == nil, "gone after the win")
    U.still(game, out .. "/challenger-after.png")
  end
  rawset(os, "date", realDate)
  finish()
end
