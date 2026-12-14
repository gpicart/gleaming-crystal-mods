-- FULL BOX NEXT with Gleaming Comforts' GIFTS TO PC in the real game: six in
-- the party and box 1 full, Bill's Eevee goes to box 2, which becomes the
-- current box.  With FULL BOX CRYSTAL, Comforts' refusal stays.  On Gold and
-- Silver too (VERSION=gold or silver): Bill's gift script is found by what it
-- gives and its flag by name.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_ui gleaming_box gleaming_comforts" \
--     tools/driver.sh mods/gleaming_box/tests/drivers/full_gifts.lua
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local TextBox = require("src.render.TextBox")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[box-gifts] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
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
    print("[box-gifts] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local comforts = loader.exports.gleaming_comforts
  if not ok(comforts and comforts.GiftsToPc and loader.exports.gleaming_box, "Box and Comforts loaded") then
    return finish()
  end
  loader.modOptions.gleaming_comforts = loader.modOptions.gleaming_comforts or {}
  loader.modOptions.gleaming_comforts.giftsToPc = true
  loader.modOptions.gleaming_box = loader.modOptions.gleaming_box or {}
  local save, data = game.save, game.data
  local function newMon(species, level)
    local mon = Mon.new(data, species, level)
    Mon.stampOT(save, mon)
    return mon
  end
  local function fill(n)
    local t = {}
    for i = 1, n do t[i] = newMon("PIDGEY", 3) end
    return t
  end
  local function idle()
    local w = game.world
    return not (w.vm and w.vm:running()) and game.stack:top() == nil and not w:busy()
  end
  -- Bill's gift: the script that gives a Lv 20 Eevee (Crystal's 15:4be4),
  -- and its flag.
  local eeveeDex = data.pokemon.EEVEE and data.pokemon.EEVEE.dex
  local billsEevee
  for key, body in pairs((game.world.vm and game.world.vm.scripts) or {}) do
    for _, step in ipairs(type(body) == "table" and body or {}) do
      if type(step) == "table" and step.op == "givepoke" and step.species == eeveeDex and step.level == 20
        and (not billsEevee or key < billsEevee) then
        billsEevee = key
      end
    end
  end
  local gotEevee
  for i, flag in ipairs(data.gen2Constants and data.gen2Constants.eventFlagOrder or {}) do
    if flag == "EVENT_GOT_EEVEE" then gotEevee = i - 1 end
  end
  if not ok(billsEevee and gotEevee, "Bill's Eevee script %s, flag %s", tostring(billsEevee), tostring(gotEevee)) then
    return finish()
  end
  game.world.events:set(gotEevee, false)
  game.world:warpToMapId("GOLDENROD_CITY", 10, 10, "down")
  U.wait(200)
  local function runGift(key, shotPath)
    local n = #texts
    game.world.queuedScript = key
    U.wait(10)
    for _ = 1, 160 do
      if shotPath and (texts[#texts] or ""):find("sent to BILL", 1, true) then
        U.wait(90)
        U.shot(game, shotPath)
        shotPath = nil
      end
      if idle() and #texts > n then break end
      local last = texts[#texts] or ""
      U.tap(game, (#texts > n and last:find("nickname", 1, true)) and "b" or "a")
      U.wait(15)
    end
    local t = {}
    for i = n + 1, #texts do t[#t + 1] = texts[i]:gsub("\n", " ") end
    return t
  end
  local function fullParty()
    save.party = {}
    for _ = 1, 6 do save.party[#save.party + 1] = newMon("RATTATA", 10) end
  end

  -- FULL BOX NEXT: box 1 full, Bill's Eevee to box 2.
  fullParty()
  save.boxes = { fill(20), {} }
  save.currentBox = 1
  loader.modOptions.gleaming_box.full = "next"
  local lines = runGift(billsEevee, out .. "/box-gifts-next.png")
  local two = save.boxes[2] or {}
  ok(two[1] and two[1].species == "EEVEE", "Bill's Eevee went to box 2 (%s)", tostring(two[1] and two[1].species))
  ok(save.currentBox == 2 and #save.boxes[1] == 20, "box 2 is current, box 1 kept its twenty")
  ok(#save.party == 6, "the party kept its six")
  ok(lines[#lines] and lines[#lines]:find("sent to BILL", 1, true), "Comforts' line")

  -- FULL BOX CRYSTAL: box 1 full, Comforts' refusal.
  game.world.events:set(gotEevee, false)
  fullParty()
  save.boxes = { fill(20), {} }
  save.currentBox = 1
  loader.modOptions.gleaming_box.full = "crystal"
  lines = runGift(billsEevee)
  ok(#(save.boxes[2] or {}) == 0 and save.currentBox == 1 and #save.boxes[1] == 20,
    "CRYSTAL: no gift, nothing moves (%s)", table.concat(lines, " | "))
  loader.modOptions.gleaming_box.full = "next"
  finish()
end
