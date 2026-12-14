-- Gleaming Comforts PR 3 in the real game: RETRY BOSSES and GIFTS TO PC,
-- Crystal from the player's own ROM, the mod loaded by gen1recomp's loader.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS=gleaming_comforts \
--     tools/driver.sh mods/gleaming_comforts/tests/drivers/retry_gifts.lua
--
-- Checks, with the buttons:
--   * RETRY BOSSES: Falkner beats a one-HP party.  ON: "Try again?" after
--     the fade; YES puts the player back in front of him with the party's
--     HP, the money and the bag as they were and Falkner unbeaten; NO is
--     Crystal's whiteout (Pokemon Center, half the money).  OFF: no question.
--   * GIFTS TO PC: with six in the party, Bill's Eevee (givepoke), the
--     Togepi Egg (giveegg) and the Odd Egg (GiveOddEgg, Crystal's only) go
--     to the current box with the game's line; with the box full or the row
--     OFF, the game's "no room" answer.
--
-- VERSION=gold or silver runs it on Gold or Silver: the gift scripts are
-- found by what they give (Bill's Eevee, the Togepi Egg) and their flags by
-- name, so the same checks hold there; the Odd Egg is Crystal's only.
-- Screenshots in SHOT_DIR (retry-1-question.png, gifts-1-line.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local TextBox = require("src.render.TextBox")
local Boxes = require("src.core.gen2.Boxes")
local GameVersion = require("src.core.GameVersion")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[retry-gifts] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[retry-gifts] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed"))
      .. " -- shots in " .. out)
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
    for i = n + 1, #texts do t[#t + 1] = texts[i]:gsub("\n", " ") end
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
  local entry = loader and loader.mods and loader.mods.gleaming_comforts
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.error and (": " .. tostring(entry.error)) or "")
  if not ok(game.world and game.world.map and game.data, "the Crystal world booted") then return finish() end
  local data = game.data
  local function setOption(key, value)
    loader.modOptions.gleaming_comforts = loader.modOptions.gleaming_comforts or {}
    loader.modOptions.gleaming_comforts[key] = value
  end
  local function idle()
    local w = game.world
    return not (w.vm and w.vm:running()) and game.stack:top() == nil and not w:busy()
  end
  local function settle(limit)
    for _ = 1, limit or 80 do
      if idle() then break end
      U.tap(game, "a")
      U.wait(12)
    end
    U.wait(30)
  end
  local function newMon(species, level)
    local mon = Mon.new(data, species, level)
    Mon.stampOT(game.save, mon)
    return mon
  end

  -- ----------------------------------------------------------- RETRY BOSSES
  local function toFalkner()
    local world = game.world
    world:warpToMapId("VIOLET_GYM", 5, 3, "up")
    U.wait(200)
    world = game.world
    for _, npc in ipairs(world.npcs or {}) do
      local sprite = npc.def and tostring(npc.def.sprite or "")
      if sprite:find("FALKNER") then
        world:warpToMapId("VIOLET_GYM", npc.cellX, npc.cellY + 1, "up")
        U.wait(200)
        return game.world, npc
      end
    end
    return world, nil
  end

  -- Talks to Falkner and loses: A through his lines and every battle turn,
  -- until the question or the overworld.
  local function loseToFalkner(stopAtQuestion)
    local n = #texts
    U.tap(game, "a")
    for _ = 1, 400 do
      if stopAtQuestion and has(since(n), "Try again?") then return n, true end
      if not stopAtQuestion and #since(n) > 0 and idle() and not game.world.battleActive then break end
      U.tap(game, "a")
      U.wait(15)
    end
    return n, has(since(n), "Try again?")
  end

  local save = game.save
  local lead = newMon("CHIKORITA", 5)
  lead.hp = 1
  save.party = { lead }
  save.player = save.player or {}
  save.player.money = 3000
  save.inventory = save.inventory or {}
  save.inventory.POTION = 4
  setOption("retryBosses", true)

  local world, falkner = toFalkner()
  ok(falkner ~= nil, "Falkner stands in the Violet Gym")
  if not falkner then TextBox.new = newBox return finish() end
  local beforeX, beforeY = world.player.cellX, world.player.cellY
  U.wait(30)
  local _, asked = loseToFalkner(true)
  ok(asked, "ON: a loss to Falkner asks \"Try again?\"")
  U.wait(60)
  U.shot(game, out .. "/retry-1-question.png")
  U.tap(game, "a")   -- YES
  U.wait(240)
  world, save = game.world, game.save
  ok(world.map.id == "VIOLET_GYM" and world.player.cellX == beforeX and world.player.cellY == beforeY,
    "YES: back in front of him (%s %d,%d)", tostring(world.map.id), world.player.cellX, world.player.cellY)
  ok(save.party[1] and save.party[1].hp == 1, "the party as it was (HP %s)",
    tostring(save.party[1] and save.party[1].hp))
  ok(save.player.money == 3000 and save.inventory.POTION == 4, "nothing paid (money %s, POTION %s)",
    tostring(save.player.money), tostring(save.inventory.POTION))
  ok(idle(), "and the world is idle")

  -- Again, NO: Crystal's whiteout.
  U.wait(30)
  local _, asked2 = loseToFalkner(true)
  ok(asked2, "a second loss asks again")
  U.wait(30)
  U.tap(game, "down")
  U.wait(10)
  U.tap(game, "a")   -- NO
  U.wait(60)
  settle(120)
  world, save = game.world, game.save
  ok(world.map.id ~= "VIOLET_GYM", "NO: Crystal's whiteout (%s)", tostring(world.map.id))
  ok(save.player.money == 1500, "half the money paid (%s)", tostring(save.player.money))

  -- OFF: no question.
  setOption("retryBosses", false)
  save.party[1].hp = 1
  toFalkner()
  local n3 = loseToFalkner(false)
  settle(120)
  ok(not has(since(n3), "Try again?") and game.world.map.id ~= "VIOLET_GYM",
    "OFF: no question, Crystal's whiteout (%s)", tostring(game.world.map.id))

  -- ------------------------------------------------------------ GIFTS TO PC
  save = game.save
  game.world:warpToMapId("GOLDENROD_CITY", 10, 10, "down")
  U.wait(200)
  local function fullParty()
    save.party = {}
    for _ = 1, 6 do save.party[#save.party + 1] = newMon("RATTATA", 10) end
  end
  local function runGift(key, shotPath)
    local n = #texts
    local function shootLine()
      if shotPath and (texts[#texts] or ""):find("sent to BILL", 1, true) then
        U.wait(90)
        U.shot(game, shotPath)
        shotPath = nil
      end
    end
    game.world.queuedScript = key
    U.wait(10)
    for _ = 1, 120 do
      shootLine()
      if idle() and #since(n) > 0 then break end
      -- B at the nickname question: NO, the species' name stays.
      local last = texts[#texts] or ""
      U.tap(game, (#texts > n and last:find("nickname", 1, true)) and "b" or "a")
      U.wait(15)
    end
    U.wait(60)
    -- The line comes once the script has ended.
    for _ = 1, 20 do
      shootLine()
      if idle() then break end
      U.tap(game, "a")
      U.wait(15)
    end
    return since(n)
  end
  -- The gift scripts, found by what they give: the script that gives a Lv 20
  -- Eevee (Bill's) and the one that gives a Togepi Egg (Elm's aide); the
  -- first key in order when there are two.
  local scripts = (game.world.vm and game.world.vm.scripts) or {}
  local function dexOf(name)
    local def = data.pokemon and data.pokemon[name]
    return def and def.dex
  end
  local function findScript(match)
    local keys = {}
    for key, body in pairs(scripts) do
      if type(body) == "table" then
        for _, step in ipairs(body) do
          if type(step) == "table" and match(step) then keys[#keys + 1] = key break end
        end
      end
    end
    table.sort(keys)
    return keys[1]
  end
  local eeveeDex, togepiDex = dexOf("EEVEE"), dexOf("TOGEPI")
  local EEVEE_GIFT = findScript(function(step)
    return step.op == "givepoke" and step.species == eeveeDex and step.level == 20
  end)
  local TOGEPI_EGG = findScript(function(step)
    return step.op == "giveegg" and type(step.args) == "table" and step.args[1] == togepiDex
  end)
  local version = GameVersion.get and GameVersion.get() or "crystal"
  ok(EEVEE_GIFT ~= nil and TOGEPI_EGG ~= nil, "the gift scripts (%s): Bill's Eevee %s, the Togepi Egg %s",
    version, tostring(EEVEE_GIFT), tostring(TOGEPI_EGG))
  local function eventIndex(name)
    for i, flag in ipairs(data.gen2Constants and data.gen2Constants.eventFlagOrder or {}) do
      if flag == name then return i - 1 end
    end
  end
  local GOT_EEVEE = eventIndex("EVENT_GOT_EEVEE")
  local GOT_TOGEPI = eventIndex("EVENT_GOT_TOGEPI_EGG_FROM_ELMS_AIDE")

  local exports = loader.exports.gleaming_comforts
  ok(exports and exports.GiftsToPc, "the GIFTS TO PC rules are exported")
  setOption("giftsToPc", true)

  -- Bill's Eevee (15:4be4): YES, then NO to the nickname.
  fullParty()
  save.currentBox = 1
  save.boxes = save.boxes or {}
  save.boxes[1] = {}
  local function clearEvent(id) if id then game.world.events:set(id, false) end end
  clearEvent(GOT_EEVEE)
  local lines = runGift(EEVEE_GIFT, out .. "/gifts-1-line.png")
  local box = Boxes.box(save, 1)
  ok(#save.party == 6 and box[1] and box[1].species == "EEVEE", "Bill's Eevee with six in the party: to BOX 1 (%s)",
    tostring(box[1] and box[1].species))
  ok(lines[#lines] == "EEVEE was sent to BILL's PC.", "with the game's line, last: %s", tostring(lines[#lines]))
  ok(box[1] and box[1].hp == box[1].maxHp, "boxed whole, as a catch is")

  -- The Togepi Egg (Crystal's 1a:54cc).
  clearEvent(GOT_TOGEPI)
  lines = runGift(TOGEPI_EGG)
  ok(box[1] and box[1].isEgg and box[1].species == "TOGEPI", "the Togepi Egg: to the box (%s)",
    tostring(box[1] and box[1].species))
  ok(has(lines, "EGG was") or has(lines, "sent to BILL's PC"), "with the line: %s", table.concat(lines, " | "))

  -- The Odd Egg (18:6f8f): Crystal's only.
  if version == "crystal" then
    save.inventory.EGG_TICKET = 1
    local before = #box
    runGift("18:6f8f")
    ok(#box == before + 1 and box[1].isEgg, "the Odd Egg: to the box (%d -> %d)", before, #box)
  else
    print("[retry-gifts] SKIP the Odd Egg: Crystal's only, not on " .. version)
  end

  -- The box full: Crystal's answer.
  for _ = #box + 1, Boxes.MONS_PER_BOX do box[#box + 1] = newMon("PIDGEY", 3) end
  clearEvent(GOT_EEVEE)
  lines = runGift(EEVEE_GIFT)
  ok(#box == Boxes.MONS_PER_BOX and #save.party == 6 and not has(lines, "sent to BILL's PC")
    and not has(lines, "received EEVEE"),
    "BOX 1 full: no gift, Crystal's refusal: %s", table.concat(lines, " | "))

  -- OFF: Crystal's answer with room in the box.
  save.boxes[1] = {}
  box = Boxes.box(save, 1)
  setOption("giftsToPc", false)
  clearEvent(GOT_EEVEE)
  lines = runGift(EEVEE_GIFT)
  ok(#box == 0 and #save.party == 6 and not has(lines, "received EEVEE"), "OFF: no gift with six in the party: %s",
    table.concat(lines, " | "))

  TextBox.new = newBox
  finish()
end
