-- Gleaming Exp's Candy Jar in the real game (docs/dev/candy-plan.md,
-- pull request 1), on Crystal from the player's own ROM.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_exp" \
--     tools/driver.sh mods/gleaming_exp/tests/drivers/candy.lua
--
-- Checks: the CANDY JAR is a key item the bag can USE; a gift brings the
-- jar; USE opens Crystal's party menu, then the sizes with their counts
-- (cursor on the first the player has), the quantity box with the level
-- reached, YES/NO; five S candies take a Cyndaquil 12 to the level the
-- engine's curve says, the counts go down, the party menu says it grew;
-- a size with none says so; the quantity box's most stops at Lv 100;
-- LEVEL CAP ON refuses a Pokemon at the cap.  Screenshots in SHOT_DIR
-- (candy-*.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Runtime = require("src.mods.Runtime")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[candy] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[candy] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local function top() return game.stack:top() end
  local function tapWait(btn, n)
    U.tap(game, btn)
    U.wait(n or 8)
  end
  -- Taps `btn` until `want()` holds (a text box types out, then closes).
  local function tapUntil(btn, want, tries)
    for _ = 1, tries or 30 do
      if want() then return true end
      tapWait(btn, 10)
    end
    return want()
  end
  local function isList() return top() and top().labels ~= nil end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_exp
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.error and (": " .. tostring(entry.error)) or "")
  local data, save = game.data, game.save
  local x = loader.exports and loader.exports.gleaming_exp
  if not ok(x and data and save, "the game and the exports are there") then return finish() end

  local jar = data.items.CANDY_JAR
  ok(jar and jar.pocket == "KEY_ITEM" and jar.fieldMenu == "ITEMMENU_PARTY", "CANDY JAR: a key item used on the party")

  game.world:warpToMapId("NEW_BARK_TOWN", 6, 4, "down")
  U.wait(90)
  local base = #game.stack.states
  local fieldTop = top()
  local mon = Mon.new(data, "CYNDAQUIL", 12)
  Mon.stampOT(save, mon)
  save.party = { mon }
  local def = data.pokemon.CYNDAQUIL
  local growth = Mon.growthFor(data, def.growthRate)
  local exp0 = mon.experience

  save.inventory.CANDY_JAR = nil
  local _, lines = x.giveCandy("EXP_CANDY_S", 5)
  ok(x.hasJar(save) and lines[1]:find("CANDY JAR", 1, true) ~= nil, "a gift brings the jar: %s", tostring(lines[1]))
  x.giveCandy("EXP_CANDY_XL", 3)
  ok(x.count("EXP_CANDY_S") == 5 and x.count("EXP_CANDY_XL") == 3, "5 S and 3 XL in the jar")

  local function useJar()
    Runtime.call("item.use", function() error("the engine's dispatch ran for the jar") end,
      game, nil, "CANDY_JAR", nil, nil)
    U.wait(30)
  end

  -- 1. The party menu, then the sizes.
  useJar()
  ok(top() and top().showItemResult ~= nil, "USE opens Crystal's party menu")
  U.still(game, out .. "/candy-1-party.png")
  tapWait("a", 20)
  local list = top()
  ok(list and list.list and list.labels and #list.labels == 5, "the five sizes")
  ok(list and list.list and list.list.index == 2, "the cursor on S, the first size there is (%s)",
    tostring(list and list.list and list.list.index))
  ok(list and list.labels[2] == "CANDY S   ×5" and list.labels[1] == "CANDY XS  ×0", "with their counts")
  U.still(game, out .. "/candy-2-sizes.png")

  -- A size with none.
  tapWait("up", 8)
  tapWait("a", 60)
  U.wait(60)
  U.still(game, out .. "/candy-3-none.png")
  ok(tapUntil("a", isList), "after \"You don't have any.\": back to the sizes")

  -- 2. Five S.
  ok(top().list.index == 2, "the cursor back on S")
  tapWait("a", 20)
  local q = top()
  ok(q and q.max ~= nil, "the quantity box")
  ok(q and q.max == 5, "at most what the jar has: %s", tostring(q and q.max))
  for _ = 1, 4 do tapWait("up", 6) end
  ok(q and q.n == 5, "five chosen")
  local want = Mon.levelForExperience(growth, exp0 + 4000)
  local _, second = q.line(q.n)
  ok(second == ("Lv12 → Lv%d"):format(want), "the level reached: %s", tostring(second))
  U.still(game, out .. "/candy-4-how-many.png")
  tapWait("a", 20)
  -- The YES/NO box comes up once the question has typed out.
  local question = top()
  for _ = 1, 60 do
    if question and question.choicePushed then break end
    U.wait(5)
  end
  ok(question and question.choicePushed, "YES/NO under the question")
  U.wait(20)
  U.still(game, out .. "/candy-5-confirm.png")
  tapWait("a", 40)
  ok(mon.level == want, "five S: Lv12 -> Lv%d (%s)", want, tostring(mon.level))
  ok(mon.experience == exp0 + 4000, "4,000 points in")
  ok(x.count("EXP_CANDY_S") == 0, "the jar's S are spent")
  U.still(game, out .. "/candy-6-grew.png")
  -- Lv 19: Quick Attack, over four moves (A: forget the first).
  for _ = 1, 200 do
    if top() == fieldTop then break end
    local t = top()
    if os.getenv("CANDY_TRACE") then
      print("[candy] trace", t and (t.phase or t.screenId or (t.pages and "text") or "?"),
        t and t.canceled, mon.species)
    end
    tapWait("a", 30)
  end
  -- An evolution builds a new Pokemon in the party's slot.
  mon = save.party[1]
  local left = top()
  if left ~= fieldTop then
    local keys = {}
    for k in pairs(left) do keys[#keys + 1] = tostring(k) end
    print("[candy] left: " .. table.concat(keys, ","))
    U.still(game, out .. "/candy-left.png")
  end
  ok(left == fieldTop, "back to the field (%d states, %d at the start; %s)", #game.stack.states, base,
    left and tostring(left.text or left.name or left.prompt or "?"):gsub("\n", " ") or "-")
  local knows = false
  for _, m in ipairs(mon.moves) do if m.id == "QUICK_ATTACK" then knows = true end end
  if not (loader.mods.gleaming_moveset and loader.mods.gleaming_moveset.state == "loaded") then
    ok(knows, "Crystal's lists: Quick Attack at 19 was offered and learned")
  end
  ok(mon.species == "QUILAVA", "and it evolved at the end, as with a Rare Candy (%s)", tostring(mon.species))

  -- 3. XL: the most stops at Lv 100.
  useJar()
  tapWait("a", 20)
  list = top()
  ok(list and list.list and list.list.index == 5, "the cursor on XL now")
  tapWait("a", 20)
  q = top()
  local need = math.ceil((Mon.experienceForLevel(growth, 100) - mon.experience) / 30000)
  ok(q and q.max == math.min(3, need), "XL: at most %d (%s)", math.min(3, need), tostring(q and q.max))
  tapWait("b", 20)
  tapWait("b", 20)
  tapWait("b", 20)
  while #game.stack.states > base do game.stack:pop() end

  -- 4. LEVEL CAP ON with no badge: Falkner's 9, Cyndaquil is past it.
  loader.modOptions = loader.modOptions or {}
  loader.modOptions.gleaming_exp = loader.modOptions.gleaming_exp or {}
  loader.modOptions.gleaming_exp.levelCap = true
  ok(x.cap() ~= nil and x.cap() <= mon.level, "the cap is on (%s)", tostring(x.cap()))
  useJar()
  local menu = top()
  tapWait("a", 20)
  local said = menu and menu.itemResult and menu.itemResult.text or ""
  ok(said:find("cap", 1, true) ~= nil, "at the cap: refused with the cap's line (%s)", said:gsub("\n", " "))
  ok(top() == menu, "and the party menu stays")
  U.still(game, out .. "/candy-7-cap.png")
  loader.modOptions.gleaming_exp.levelCap = false
  while #game.stack.states > base do game.stack:pop() end

  finish()
end
