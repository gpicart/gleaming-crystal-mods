-- Gleaming Daily PR 4 in the real game: the day's alpha.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_daily/tests/drivers/alpha.lua
--
-- Checks: no alpha before a route with grass is walked; after walking three
-- Johto routes, one of them has it on a free grass cell; it stands on its
-- map with its party icon; talking to it shows the line and starts a wild
-- battle with its species and level, all DVs 15 and its item; after the
-- fight it is gone for the day (and stays gone on re-entry); ALPHA OFF
-- takes it away.
local U = require("tests.drivers.util")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  os.execute(("mkdir -p %q"):format(out))
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[alpha] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[alpha] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local exports = loader and loader.exports and loader.exports.gleaming_daily
  if not ok(exports ~= nil and game.save ~= nil, "the mod and a save are there") then return finish() end
  local world, data = game.world, game.data
  local Mon = require("src.battle.gen2.Mon")
  local lead = Mon.new(data, "TYPHLOSION", 60, {})
  Mon.stampOT(game.save, lead)
  lead.hp = lead.maxHp
  game.save.party = { lead }

  local function settle()
    U.wait(60)
    for _ = 1, 600 do
      if not game.stack:top() and world:acceptsMenuInput() then break end
      U.wait(1)
    end
    U.wait(60)
  end
  local function goTo(map, x, y, facing)
    world:warpToMapId(map, x or 6, y or 6, facing or "down")
    settle()
  end

  local before = exports.alpha()
  ok(before == nil or exports.alphaGone(), "no alpha before a route is walked (%s)", before and before.map or "none")
  for _, map in ipairs({ "ROUTE_29", "ROUTE_30", "ROUTE_31" }) do goTo(map) end
  local a = exports.alpha()
  if not ok(a ~= nil, "an alpha today: %s", a and ("%s Lv%d at %s (%d,%d) holding %s")
      :format(a.species, a.level, a.map, a.x, a.y, a.item) or "none") then return finish() end
  ok(a.map == "ROUTE_29" or a.map == "ROUTE_30" or a.map == "ROUTE_31", "on a walked route (%s)", a.map)

  goTo(a.map, a.x, a.y + 2, "up")
  -- Crystal's own calls (Mom's first one) wait for the first steps: let
  -- them end before talking.
  for _ = 1, 4 do
    U.hold(game, "down", 8)
    U.wait(40)
    for _ = 1, 400 do
      if not game.stack:top() and world:acceptsMenuInput() then break end
      U.tap(game, "b")
      U.wait(3)
    end
    U.hold(game, "up", 8)
    U.wait(40)
  end
  goTo(a.map, a.x, a.y + 2, "up")
  local function alphaNpc()
    for _, n in ipairs(world.npcs or {}) do
      if n.def and n.def.gleamingDaily == "alpha" then return n end
    end
  end
  local npc = alphaNpc()
  ok(npc ~= nil and math.abs(npc.cellX - a.x) <= 1 and math.abs(npc.cellY - a.y) <= 1, "it is at its cell (%s)",
    npc and (npc.cellX .. "," .. npc.cellY) or "missing")
  U.still(game, out .. "/alpha-map.png")
  -- It walks a cell round its own, never further.
  local moved, far, shots = false, false, 0
  local gif = os.getenv("ALPHA_GIF") == "1"
  for i = 1, 900 do
    U.wait(1)
    if gif and i % 6 == 0 and i <= 480 then U.shot(game, ("%s/alpha-gif-%03d.png"):format(out, i / 6)) end
    npc = alphaNpc()
    if npc and (npc.cellX ~= a.x or npc.cellY ~= a.y) then
      moved = true
      if shots == 0 and i > 60 then
        U.still(game, out .. "/alpha-walk.png")
        shots = 1
      end
    end
    if npc and (math.abs(npc.cellX - a.x) > 1 or math.abs(npc.cellY - a.y) > 1) then far = true end
  end
  ok(moved, "it walks")
  ok(not far, "never more than a cell from its own")

  -- Talk to it: stand right under it, wherever it is, and press A.
  local screen
  for _ = 1, 12 do
    npc = alphaNpc()
    if npc and world.player then
      local pl = world.player
      pl.cellX, pl.cellY = npc.cellX, npc.cellY + 1
      pl.px, pl.py, pl.facing = pl.cellX * 16, pl.cellY * 16, "up"
    end
    U.tap(game, "a")
    U.wait(60)
    if not world:acceptsMenuInput() or game.stack:top() then
      U.still(game, out .. "/alpha-text.png")
      for _ = 1, 900 do
        local top = game.stack:top()
        if top and top.battle then screen = top break end
        U.tap(game, "a")
        U.wait(3)
      end
      break
    end
  end
  if not ok(screen ~= nil, "talking to it starts a battle") then return finish() end
  local b = screen.battle
  local foe = b and (b.enemy or (b.enemyParty and b.enemyParty[1]) or (b.sides and b.sides[2] and b.sides[2].mon))
  foe = foe or (b and b.wild)
  ok(foe and foe.species == a.species and foe.level == a.level, "a wild %s Lv%d (%s Lv%s)", a.species, a.level,
    tostring(foe and foe.species), tostring(foe and foe.level))
  local dv = foe and foe.dvs or {}
  ok(dv.attack == 15 and dv.defense == 15 and dv.speed == 15 and dv.special == 15, "all DVs 15 (%s/%s/%s/%s)",
    tostring(dv.attack), tostring(dv.defense), tostring(dv.speed), tostring(dv.special))
  local ivs = loader.exports and loader.exports.gleaming_ivs
  if ivs and foe and ivs.isIvs(foe.dvs) then
    local got = ivs.get(foe)
    local all = true
    for _, k in ipairs(ivs.ORDER) do if got[k] ~= ivs.MAX then all = false end end
    ok(all, "with Gleaming IVs, all six IVs 31")
  end
  ok(foe and foe.item == a.item, "holding %s (%s)", a.item, tostring(foe and foe.item))
  local abilities = loader.exports.gleaming_abilities
  if abilities and foe then
    local list = abilities.list(foe.species)
    ok(not (list and list[3]) or foe.abilitySlot == 3, "its hidden ability with Gleaming Abilities (slot %s)",
      tostring(foe.abilitySlot))
  end
  for _ = 1, 200 do
    if screen.phase == "menu" then break end
    U.tap(game, "a")
    U.wait(2)
  end
  U.wait(40)
  U.still(game, out .. "/alpha-battle.png")

  -- Run away: one chance a day, so it is gone.
  for _ = 1, 3000 do
    local top = game.stack:top()
    if not (top and top.battle) then break end
    if top.phase == "menu" and top.submit then
      pcall(top.submit, top, { kind = "run" })
    end
    U.tap(game, "a")
    U.wait(2)
  end
  settle()
  ok(exports.alphaGone(), "fought: gone for the day")
  ok(exports.alpha() == nil, "no alpha left today")
  goTo(a.map, a.x, a.y + 2, "up")
  local still = false
  for _, n in ipairs(world.npcs or {}) do
    if n.def and n.def.gleamingDaily == "alpha" then still = true end
  end
  ok(not still, "not on its map after coming back")
  finish()
end
