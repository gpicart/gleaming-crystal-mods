-- Gleaming IVs: the caps and the Hyper Trainer in the real game
-- (docs/dev/casual-cup-shiny-plan.md, section 3, pull request 1).
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_ivs" \
--     tools/driver.sh mods/gleaming_ivs/tests/drivers/hyper_trainer.lua
--
-- Checks: BOTTLE CAP and GOLD CAP are items of the game; the Hyper Trainer
-- stands in Celadon Mansion 2F; with both caps he asks which, then the
-- Pokemon, then (BOTTLE CAP) the stat with its IVs, sets it to 31 and takes
-- one cap; GOLD CAP sets all six; a stat already at 31 takes nothing; no cap
-- at all ends the talk.  Screenshots in SHOT_DIR: hyper-1-room.png,
-- hyper-2-which-cap.png, hyper-3-stat.png, hyper-4-done.png,
-- hyper-5-gold-done.png.
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Bag = require("src.inventory.Bag")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[hyper] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[hyper] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local function shot(name) U.still(game, ("%s/%s.png"):format(out, name)) end

  U.wait(60)
  if not game.save then U.newGame(game) U.wait(60) end
  local loader = game.mods
  local ex = loader and loader.exports and loader.exports.gleaming_ivs
  local data, save, world = game.data, game.save, game.world
  if not ok(ex ~= nil and save ~= nil, "the mod and a save are there") then return finish() end
  local BOTTLE, GOLD = ex.BOTTLE_CAP, ex.GOLD_CAP
  ok(data.items[BOTTLE] and data.items[BOTTLE].name == "BOTTLE CAP", "BOTTLE CAP is an item")
  ok(data.items[GOLD] and data.items[GOLD].name == "GOLD CAP", "GOLD CAP is an item")

  local m = Mon.new(data, "TYPHLOSION", 46, {})
  Mon.stampOT(save, m)
  ex.set(m, { hp = 25, attack = 31, defense = 10, speed = 31, specialAttack = 30, specialDefense = 18 })
  m.hp = m.maxHp
  save.party = { m }
  local function count(id) return (save.inventory and save.inventory[id]) or 0 end
  Bag.remove(save, BOTTLE, count(BOTTLE), data)
  Bag.remove(save, GOLD, count(GOLD), data)
  Bag.add(save, BOTTLE, 2, data)
  Bag.add(save, GOLD, 1, data)
  ok(count(BOTTLE) == 2 and count(GOLD) == 1, "the bag holds 2 BOTTLE CAP and 1 GOLD CAP")

  local T = loader.mods.gleaming_ivs
  local NPC = { x = 4, y = 5 }
  world:warpToMapId("CELADON_MANSION_2F", NPC.x, NPC.y + 1, "up")
  U.wait(60)
  for _ = 1, 600 do
    if not game.stack:top() and world:acceptsMenuInput() then break end
    U.tap(game, "b")
    U.wait(2)
  end
  U.wait(240)
  local man
  for _, n in ipairs(world.npcs or {}) do
    if n.def and n.def.gleamingIvs == "hyper_trainer" then man = n end
  end
  ok(man ~= nil and man.cellX == NPC.x and man.cellY == NPC.y, "the Hyper Trainer stands in the meeting room")
  shot("hyper-1-room")

  local function isList(top) return top and top.labels and top.box and top.list end
  local function isParty(top) return top and top.party and top.prompt ~= nil end
  -- Taps A through text until `want(top)` or the talk ends.
  local function until_(want, limit)
    for _ = 1, limit or 400 do
      U.wait(3)
      local top = game.stack:top()
      if want(top) then U.wait(20) return top end
      if not top and world:acceptsMenuInput() then return nil end
      if not (isList(top) or isParty(top)) then U.tap(game, "a") end
    end
    return nil
  end
  local function talk()
    world.player.facing = "up"
    U.wait(4)
    U.tap(game, "a")
  end
  local function ended()
    for _ = 1, 600 do
      U.wait(3)
      if not game.stack:top() and world:acceptsMenuInput() then return true end
      U.tap(game, "a")
    end
    return false
  end
  local function last() return ex.hyperTrainer() end
  -- The words a text box holds, its pages flattened.
  local function textOf(top)
    local parts = {}
    local function walk(v)
      if type(v) == "string" then parts[#parts + 1] = v
      elseif type(v) == "table" then for _, x in ipairs(v) do walk(x) end end
    end
    walk(top and top.pages)
    return table.concat(parts, " ")
  end
  local function says(word) return function(top) return textOf(top):find(word, 1, true) ~= nil end end

  -- 1. BOTTLE CAP on DEFENSE.
  talk()
  if ok(until_(says("BOTTLE"), 100) ~= nil, "he says what he does") then
    U.wait(150)
    shot("hyper-1b-hello")
  end
  local list = until_(isList)
  if not ok(list ~= nil and list.labels[1] == "BOTTLE CAP" and list.labels[2] == "GOLD CAP",
    "with both caps he asks which") then return finish() end
  shot("hyper-2-which-cap")
  U.tap(game, "a")
  local party = until_(isParty)
  ok(party ~= nil, "then the party menu")
  U.tap(game, "a")
  list = until_(isList)
  ok(list ~= nil and #list.labels == 6 and list.labels[3]:match("^DEFENSE%s+10$"),
    "then the six stats with their IVs (%s)", list and list.labels[3] or "none")
  U.tap(game, "down") U.wait(6) U.tap(game, "down") U.wait(10)
  shot("hyper-3-stat")
  U.tap(game, "a")
  ok(until_(says("stronger"), 200) ~= nil, "he says it got stronger")
  U.wait(150)
  U.tap(game, "a")
  U.wait(150)
  shot("hyper-4-done")
  ok(ended(), "the talk ends")
  local ivs = ex.get(m)
  ok(ivs.defense == 31 and ivs.hp == 25, "DEFENSE is 31, HP stays 25 (%d, %d)", ivs.defense, ivs.hp)
  ok(count(BOTTLE) == 1 and count(GOLD) == 1, "one BOTTLE CAP taken (%d, %d)", count(BOTTLE), count(GOLD))
  ok(last() == "one:defense", "the talk says one:defense (%s)", tostring(last()))

  -- 2. GOLD CAP: all six.
  talk()
  until_(isList)
  U.tap(game, "down") U.wait(6)
  U.tap(game, "a")
  until_(isParty)
  U.tap(game, "a")
  until_(says("stronger"), 200)
  U.wait(150)
  shot("hyper-5-gold-done")
  ended()
  ivs = ex.get(m)
  local all = true
  for _, k in ipairs(ex.ORDER) do all = all and ivs[k] == 31 end
  ok(all, "GOLD CAP: all six are 31")
  ok(count(GOLD) == 0 and count(BOTTLE) == 1, "the GOLD CAP is taken (%d, %d)", count(GOLD), count(BOTTLE))
  ok(m.stats and m.maxHp and m.maxHp > 0, "the stats are worked out again (HP %s)", tostring(m.maxHp))

  -- 3. Only a BOTTLE CAP, on a stat already at 31: nothing is taken.
  talk()
  until_(isParty)
  U.tap(game, "a")
  until_(isList)
  U.tap(game, "a")
  ended()
  ok(last() == "maxed" and count(BOTTLE) == 1, "a stat at 31 takes nothing (%s, %d)", tostring(last()), count(BOTTLE))

  -- 4. No cap.
  Bag.remove(save, BOTTLE, count(BOTTLE), data)
  talk()
  ended()
  ok(last() == "none", "no cap: he sends you away (%s)", tostring(last()))
  ok(T ~= nil, "loader entry")
  finish()
end
