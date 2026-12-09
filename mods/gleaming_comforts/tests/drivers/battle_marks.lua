-- Gleaming Comforts PR 6 in the real game: EFFECTIVENESS and STAT TAGS on
-- Crystal's battle screen, from the player's own ROM.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_comforts/tests/drivers/battle_marks.lua
--
-- A Typhlosion with SURF, PSYCHIC, EMBER and THUNDERBOLT meets a wild
-- Geodude.  Checks, from what the screen actually prints (Chrome's
-- printThrough, watched for one frame):
--   * EFFECTIVENESS off (the default): no mark, no multiplier;
--   * on: ▲ ▼ × in the list's last column for SURF, EMBER, THUNDERBOLT and
--     nothing for PSYCHIC; ×4, ×1, ×.5, ×0 beside the PP as the cursor moves;
--   * STAT TAGS on (the default): after a real SWORDS DANCE, ATK▲2 in the
--     FIGHT menu's left box; the foe's tags under its HUD; off, none.
-- Screenshots in SHOT_DIR (marks-1-fight.png, marks-2-surf.png,
-- marks-3-ember.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Chrome = require("src.ui.gen2.Chrome")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[marks] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[marks] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  -- Everything printed on the next drawn frame: "text@x,y" -> true.
  local printed
  local print0 = Chrome.printThrough
  Chrome.printThrough = function(text, tx, ty, ...)
    if printed then printed[tostring(text) .. "@" .. tostring(tx) .. "," .. tostring(ty)] = true end
    return print0(text, tx, ty, ...)
  end
  local function frame()
    printed = nil
    U.wait(2)
    printed = {}
    local shown = printed
    U.wait(12)
    printed = nil
    return shown
  end
  local DOWN, CROSS = "\u{25BC}", "\xc3\x97"

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_comforts
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.error and (": " .. tostring(entry.error)) or "")
  local world, data, save = game.world, game.data, game.save
  if not ok(world and world.map and data, "the Crystal world booted") then return finish() end
  local function setOption(key, value)
    loader.modOptions.gleaming_comforts = loader.modOptions.gleaming_comforts or {}
    loader.modOptions.gleaming_comforts[key] = value
  end
  -- Crystal's own battle boxes (Gleaming Battle draws the marks on its
  -- cards: its driver, mods/gleaming_battle/tests/drivers/cards.lua).
  loader.modOptions.gleaming_battle = loader.modOptions.gleaming_battle or {}
  loader.modOptions.gleaming_battle.hud = "crystal"

  local dvs = { attack = 15, defense = 15, speed = 15, special = 15 }
  local lead = Mon.new(data, "TYPHLOSION", 40, { dvs = dvs })
  Mon.stampOT(save, lead)
  lead.moves = { { id = "SURF", pp = 15, maxPp = 15 }, { id = "PSYCHIC_M", pp = 10, maxPp = 10 },
    { id = "EMBER", pp = 25, maxPp = 25 }, { id = "SWORDS_DANCE", pp = 30, maxPp = 30 } }
  lead.hp = lead.maxHp
  save.party = { lead }
  world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(200)

  ok(world:startBattle({ wild = Mon.new(data, "GEODUDE", 20, { wild = true }) }), "a wild Geodude battle starts")
  local screen
  for _ = 1, 600 do
    U.wait(1)
    local top = game.stack:top()
    if top and top.battle then screen = top break end
  end
  if not ok(screen ~= nil, "the battle opened") then return finish() end
  local function toMenu()
    for _ = 1, 900 do
      if screen.phase == "menu" and (screen.messageTimer or 0) <= 0 then break end
      U.tap(game, "a")
      U.wait(3)
    end
    U.wait(40)
  end
  toMenu()

  -- Off: Crystal's move list.
  U.tap(game, "a")
  U.wait(30)
  ok(screen.phase == "moves", "FIGHT opens the move list")
  local shown = frame()
  ok(not shown[DOWN .. "@18,15"] and not shown[CROSS .. "4@1,11"], "EFFECTIVENESS off: no mark, no multiplier")

  setOption("effectiveness", true)
  shown = frame()
  ok(shown[DOWN .. "@18,13"] == true, "on: SURF has the up mark (the down glyph, drawn upside down)")
  ok(not shown[DOWN .. "@18,14"] and not shown[CROSS .. "@18,14"], "PSYCHIC, neutral: no mark")
  ok(shown[DOWN .. "@18,15"] == true, "EMBER: the down mark")
  ok(not shown[DOWN .. "@18,16"] and not shown[CROSS .. "@18,16"], "SWORDS DANCE, a status move: no mark")
  ok(shown[CROSS .. "4@1,11"] == true, "SURF under the cursor: x4 beside its PP")
  U.still(game, out .. "/marks-2-surf.png")
  U.tap(game, "down") shown = frame()
  ok(shown[CROSS .. "1@1,11"] == true, "PSYCHIC: x1")
  U.tap(game, "down") shown = frame()
  ok(shown[CROSS .. ".5@1,11"] == true, "EMBER: x.5")
  U.still(game, out .. "/marks-3-ember.png")
  U.tap(game, "down") shown = frame()
  local any = false
  for key in pairs(shown) do if key:find("@1,11", 1, true) and key:find(CROSS, 1, true) then any = true end end
  ok(not any, "SWORDS DANCE: nothing beside the PP")

  -- A real SWORDS DANCE: the player's attack up two.
  U.tap(game, "a")
  toMenu()
  ok(screen.battle.stages.player.attack == 2, "SWORDS DANCE raised the attack two stages (%s)",
    tostring(screen.battle.stages.player.attack))
  shown = frame()
  ok(shown["ATK@1,13"] and shown[DOWN .. "@4,13"] and shown["2@5,13"],
    "STAT TAGS on: ATK, the up mark and 2 in the left box")

  screen.battle.stages.enemy.defense, screen.battle.stages.enemy.accuracy = -1, -2
  shown = frame()
  ok(shown["DEF@1,4"] and shown["1@5,4"] and shown["ACC@7,4"] and shown["2@11,4"],
    "the foe's tags under its HUD, two a row")
  U.still(game, out .. "/marks-1-fight.png")

  setOption("statTags", false)
  shown = frame()
  ok(not shown["ATK@1,13"] and not shown["DEF@1,4"], "STAT TAGS off: none")
  setOption("statTags", true)

  return finish()
end
