-- Gleaming Comforts' TREE MALLET in the real game, from the player's own
-- ROM.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_comforts/tests/drivers/tree_mallet.lua
--
-- With a party that knows no HEADBUTT:
--   * Ilex Forest's Headbutt man gives the TREE MALLET, then his own talk
--     (Crystal's TM02) follows (tree-mallet-1-given.png);
--   * talked to again, only his own talk: no second mallet
--     (tree-mallet-1b-again.png);
--   * facing a Headbutt tree, A asks the mallet's question
--     (tree-mallet-2-ask.png) and YES reads "<player> swung the TREE
--     MALLET!", then Crystal's tree: a battle or "Nope! Nothing...";
--   * without the mallet the same tree asks nothing (Crystal);
--   * with Gleaming DexNav installed, its tree call no longer says it
--     needs HEADBUTT.
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local TextBox = require("src.render.TextBox")
local FieldMoves = require("src.world.gen2.FieldMoves")
local Permissions = require("src.world.gen2.Permissions")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[mallet] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[mallet] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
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
      if s:find(pattern, 1, true) then return true end
    end
    return false
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_comforts
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.error and (": " .. tostring(entry.error)) or "")
  local world, data, save = game.world, game.data, game.save
  if not ok(world and world.map and data, "the Crystal world booted") then return finish() end
  local exports = loader.exports.gleaming_comforts
  ok(data.items.TREE_MALLET ~= nil and data.items.TREE_MALLET.pocket == "KEY_ITEM",
    "TREE_MALLET is an item of the game, in KEY ITEMS")

  local mon = Mon.new(data, "CHIKORITA", 30)
  Mon.stampOT(save, mon)
  mon.moves = { { id = "TACKLE", pp = 35 }, { id = "GROWL", pp = 40 } }
  mon.hp = mon.maxHp
  save.party = { mon }
  save.inventory = save.inventory or {}
  save.inventory.TREE_MALLET = nil
  local p = world.player

  local function settle(limit, onText)
    for _ = 1, limit or 60 do
      local idle = not (world.vm and world.vm:running()) and game.stack:top() == game.overworld
      if idle and not world:busy() then break end
      if onText then onText() end
      U.tap(game, "a")
      U.wait(12)
    end
    U.wait(20)
  end
  local function press(mapId, x, y, dir)
    world:warpToMapId(mapId, x, y, dir)
    U.wait(200)
    if p.facing ~= dir then
      U.tap(game, dir)
      U.wait(20)
    end
    local n = #texts
    U.tap(game, "a")
    U.wait(40)
    return n
  end

  -- ------------------------------------------------------------- the man
  world:warpToMapId("ILEX_FOREST", 4, 4, "down")
  U.wait(200)
  local man
  for _, o in ipairs(data.gen2Maps.ILEX_FOREST.objects or {}) do
    if o.sprite == "SPRITE_ROCKER" then man = o end
  end
  if not ok(man and man.scriptKey == exports.TreeMallet.SCRIPT, "the Headbutt man points at the mod's script") then
    return finish()
  end
  local tmBefore = save.inventory.TM_HEADBUTT or 0
  local n = press("ILEX_FOREST", man.x, man.y + 1, "up")
  local shot = false
  settle(80, function()
    if not shot and has(since(n), "Swing") then
      U.wait(30)
      U.shot(game, out .. "/tree-mallet-1-given.png")
      shot = true
    end
  end)
  local lines = since(n)
  ok(save.inventory.TREE_MALLET == 1, "the mallet is in the bag")
  ok(has(lines, "TREE MALLET"), "with Crystal's received line: %s", table.concat(lines, " | "))
  ok((save.inventory.TM_HEADBUTT or 0) > tmBefore or has(lines, "HEADBUTT"),
    "then his own talk (TM02): %s", table.concat(lines, " | "))
  world:warpToMapId("ILEX_FOREST", 4, 4, "down")
  U.wait(100)
  n = press("ILEX_FOREST", man.x, man.y + 1, "up")
  U.wait(60)
  U.shot(game, out .. "/tree-mallet-1b-again.png")
  settle(60)
  ok(save.inventory.TREE_MALLET == 1 and not has(since(n), "Swing it"),
    "again: his own talk only (%s)", table.concat(since(n), " | "))

  -- ------------------------------------------------------------- the tree
  local DIRS = { up = { 0, -1 }, down = { 0, 1 }, left = { -1, 0 }, right = { 1, 0 } }
  local function find()
    local map = world.map
    for y = 1, map.heightCells - 2 do
      for x = 1, map.widthCells - 2 do
        if map:isWalkable(x, y) and not Permissions.isWater(map:cellCollision(x, y)) then
          for dir, d in pairs(DIRS) do
            if Permissions.isHeadbuttTree(map:cellCollision(x + d[1], y + d[2]))
                and not FieldMoves.directionBlocked(map:cellCollision(x, y), dir) then
              return x, y, dir
            end
          end
        end
      end
    end
  end
  local tx, ty, tdir = find()
  if not ok(tx ~= nil, "a Headbutt tree in Ilex Forest (%s,%s %s)", tostring(tx), tostring(ty), tostring(tdir)) then
    return finish()
  end
  local battles = 0
  local start = world.startBattle
  world.startBattle = function(...) battles = battles + 1 return start(...) end

  n = press("ILEX_FOREST", tx, ty, tdir)
  U.wait(40)
  ok(has(since(n), "Swing the TREE MALLET"), "A asks the mallet's question: %s", table.concat(since(n), " | "))
  U.shot(game, out .. "/tree-mallet-2-ask.png")
  local swung = false
  settle(80, function()
    if not swung and has(since(n), "swung the") then
      U.wait(20)
      U.shot(game, out .. "/tree-mallet-3-swung.png")
      swung = true
    end
  end)
  lines = since(n)
  local name = save.player and save.player.name or "?"
  ok(has(lines, name .. " swung the TREE MALLET!"), "YES: %s swung it (%s)", name, table.concat(lines, " | "))
  ok(battles == 1 or has(lines, "Nothing"), "then Crystal's tree: a battle (%d) or nothing", battles)
  for _ = 1, 600 do
    if game.stack:top() == game.overworld and not world:busy() then break end
    U.tap(game, "b")
    U.wait(6)
  end

  save.inventory.TREE_MALLET = nil
  n = press("ILEX_FOREST", tx, ty, tdir)
  settle(20)
  ok(#since(n) == 0, "no mallet, nobody knows HEADBUTT: Crystal asks nothing (%s)", table.concat(since(n), " | "))
  save.inventory.TREE_MALLET = 1

  -- ------------------------------------------------------------- DexNav
  local dexnav = loader.exports.gleaming_dexnav
  if dexnav and dexnav.Call then
    world:warpToMapId("ILEX_FOREST", tx, ty, tdir)
    U.wait(200)
    local front = dexnav.Call.front(game)
    ok(front.facingTree == true and front.headbutt == true, "DexNav's call: facing the tree, the mallet counts")
    save.inventory.TREE_MALLET = nil
    front = dexnav.Call.front(game)
    ok(front.headbutt == false, "without it: Need Headbutt!")
    save.inventory.TREE_MALLET = 1
  end
  return finish()
end
