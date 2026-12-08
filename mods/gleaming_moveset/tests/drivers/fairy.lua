-- The Fairy type in the real game (plan, PR 8): Crystal from the player's
-- own ROM, both mods loaded by gen1recomp's loader.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_moveset/tests/drivers/fairy.lua
--
-- Checks: the type, the species and the moves in the game's data; the
-- summary, its move screen and the battle's TYPE/ box print FAIRY; in a
-- battle Moonblast is super effective on Dragonite, Dragonite's
-- Dragonbreath does not affect Clefable, Spirit Break lowers special attack
-- and Draining Kiss gives back three quarters of the damage; the Pokedex SEARCH wheel finds the Fairy
-- species.  Screenshots in SHOT_DIR.
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Screens = require("src.ui.Screens")
local TypeChart = require("src.battle.TypeChart")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[fairy] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[fairy] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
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
  local entry = loader and loader.mods and loader.mods.gleaming_moveset
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.failure and (": " .. tostring(entry.failure)) or "")
  if not (entry and entry.state == "loaded") then return finish() end
  if not (game.save and game.world) then U.newGame(game) end
  local data, world = game.data, game.world

  -- The data.
  local fairy = data.type_chart.types.FAIRY
  ok(fairy and fairy.name == "FAIRY" and fairy.index == 28, "FAIRY is a type of the game")
  local function typesOf(id) local t = data.pokemon[id].types return t[1] .. "/" .. t[2] end
  ok(typesOf("CLEFABLE") == "FAIRY/FAIRY", "Clefable is Fairy (%s)", typesOf("CLEFABLE"))
  ok(typesOf("AZUMARILL") == "WATER/FAIRY", "Azumarill is Water/Fairy (%s)", typesOf("AZUMARILL"))
  ok(typesOf("MR__MIME") == "PSYCHIC_TYPE/FAIRY", "Mr. Mime is Psychic/Fairy (%s)", typesOf("MR__MIME"))
  ok(typesOf("DRAGONITE") == "DRAGON/FLYING", "Dragonite stays Dragon/Flying")
  ok(data.moves.CHARM.type == "FAIRY" and data.moves.SWEET_KISS.type == "FAIRY"
    and data.moves.MOONLIGHT.type == "FAIRY", "Charm, Sweet Kiss and Moonlight are Fairy")
  for _, id in ipairs({ "MOONBLAST", "PLAY_ROUGH", "DAZZLINGLEAM", "DISARM_VOICE", "DRAINING_KISS",
      "SPIRIT_BREAK", "PIXIE_SLAP" }) do
    local m = data.moves[id]
    ok(m and m.type == "FAIRY" and m.index > 251, "%s is a Fairy move of the game", id)
    local anims = data.gen2BattleAnims and data.gen2BattleAnims.moves
    ok(anims and anims[id] ~= nil, "%s has an animation", id)
  end
  ok(TypeChart.displayName("FAIRY", data) == "FAIRY", "the screens print FAIRY")

  -- The summary.
  local function mk(species, level, moves)
    local m = Mon.new(data, species, level)
    m.item = nil
    m.moves = {}
    for i, id in ipairs(moves) do m.moves[i] = { id = id, pp = 10, maxPp = 10 } end
    return m
  end
  local clef = mk("CLEFABLE", 50, { "MOONBLAST", "SPIRIT_BREAK", "DRAINING_KISS", "CHARM" })
  local azu = mk("AZUMARILL", 50, { "PLAY_ROUGH", "SURF", "DAZZLINGLEAM", "DISARM_VOICE" })
  game.save.party = { clef, azu }
  ok(clef.types[1] == "FAIRY", "a Clefable made by the game is Fairy")
  Screens.push(game, "Gen2SummaryMenu", { mon = azu })
  U.wait(30)
  ok(U.shot(game, out .. "/fairy-1-summary.png"), "shot fairy-1-summary.png")
  game.stack:pop()
  U.wait(10)
  Screens.push(game, "Gen2SummaryMenu", { mon = clef, moveScreen = true })
  U.wait(30)
  ok(U.shot(game, out .. "/fairy-2-move-screen.png"), "shot fairy-2-move-screen.png")
  game.stack:pop()
  U.wait(10)

  -- A battle against Dragonite.
  -- Level 70, so a critical Moonblast never knocks it out mid-check.
  local foe = Mon.new(data, "DRAGONITE", 70, { wild = true })
  foe.item = nil
  foe.moves = { { id = "DRAGONBREATH", pp = 20, maxPp = 20 } }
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
  U.tap(game, "a")
  waitFor(60, function() return screen.phase == "moves" end)
  U.wait(20)
  ok(screen.phase == "moves", "the move list")
  ok(U.shot(game, out .. "/fairy-3-move-box.png"), "shot fairy-3-move-box.png")
  U.tap(game, "b")
  U.wait(20)

  local battle = screen.battle
  local said = {}
  local emit = battle.emit
  battle.emit = function(b, ev)
    if ev and ev.text then said[#said + 1] = tostring(ev.text) end
    return emit(b, ev)
  end
  local function turn(slot, moveId)
    local before = { user = battle.player.hp, foe = battle.enemy.hp }
    said = {}
    screen:submit({ kind = "move", move = moveId, index = slot })
    for frame = 1, 3000 do
      if screen.phase == "menu" or battle.over then break end
      if frame % 6 == 0 then U.tap(game, "a") end
      U.wait(1)
    end
    return before, table.concat(said, " | ")
  end
  local function heal()
    battle.enemy.hp = battle.enemy.maxHp
    battle.player.hp = battle.player.maxHp
  end

  local before, text = turn(1, "MOONBLAST")
  local dealt = before.foe - battle.enemy.hp
  print("[fairy] Moonblast: " .. text)
  ok(dealt > 0 and text:find("super", 1, true) ~= nil, "Moonblast is super effective on Dragonite (%d)", dealt)
  ok(before.user == battle.player.hp or battle.player.hp == battle.player.maxHp,
    "Dragonbreath does not affect Clefable (%d -> %d)", before.user, battle.player.hp)
  ok(text:find("affect", 1, true) ~= nil, "\"doesn't affect\" is said")
  heal()

  local function spAtkStage() return battle.stages[battle:sideOf(battle.enemy)].specialAttack or 0 end
  local stageBefore = spAtkStage()
  text = select(2, turn(2, "SPIRIT_BREAK"))
  print("[fairy] Spirit Break: " .. text)
  ok(spAtkStage() == stageBefore - 1, "Spirit Break lowers Dragonite's special attack (%d -> %d)",
    stageBefore, spAtkStage())
  heal()

  battle.player.hp = math.floor(battle.player.maxHp / 2)
  local hpBefore, foeBefore = battle.player.hp, battle.enemy.hp
  battle.enemy.moves = { { id = "SPLASH", pp = 40, maxPp = 40 } }
  text = select(2, turn(3, "DRAINING_KISS"))
  print("[fairy] Draining Kiss: " .. text)
  local drained = foeBefore - battle.enemy.hp
  local want = math.min(math.max(1, math.floor(drained * 3 / 4)), battle.player.maxHp - hpBefore)
  ok(drained > 0 and battle.player.hp - hpBefore == want,
    "Draining Kiss gives back three quarters (%d dealt, %d -> %d, want +%d)", drained, hpBefore,
    battle.player.hp, want)
  battle.emit = emit

  battle.over, battle.outcome = true, "run"
  for _ = 1, 600 do
    local top = game.stack:top()
    if not (top and top.battle) then break end
    U.tap(game, "b")
    U.wait(2)
  end

  -- The Pokedex SEARCH wheel.
  game.save.pokedex = game.save.pokedex or { seen = {}, caught = {} }
  for _, species in ipairs({ "CLEFAIRY", "CLEFABLE", "MARILL", "AZUMARILL", "TOGEPI", "DRAGONITE" }) do
    game.save.pokedex.seen[species] = true
    game.save.pokedex.caught[species] = true
  end
  local dex = Screens.push(game, "Gen2PokedexMenu", {})
  U.wait(40)
  U.tap(game, "start")
  U.wait(20)
  ok(dex.view == "search", "the SEARCH screen")
  for _ = 1, 30 do
    if dex:searchTypeId(1) == "FAIRY" then break end
    U.tap(game, "left")
    U.wait(4)
  end
  ok(dex:searchTypeId(1) == "FAIRY", "the wheel reaches FAIRY")
  ok(dex:searchTypeName(1) == " FAIRY  ", "and prints it")
  ok(U.shot(game, out .. "/fairy-4-dex-search.png"), "shot fairy-4-dex-search.png")
  dex:beginSearch()
  U.wait(30)
  local found = {}
  for _, row in ipairs(dex.searchResults or {}) do found[#found + 1] = row.species end
  local list = table.concat(found, ",")
  ok(#found == 5 and not list:find("DRAGONITE"), "the search finds the five Fairy species seen (%s)", list)
  ok(U.shot(game, out .. "/fairy-5-dex-results.png"), "shot fairy-5-dex-results.png")
  finish()
end
