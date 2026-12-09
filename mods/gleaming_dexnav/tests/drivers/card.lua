-- Gleaming DexNav PR 3 in the real game: the species card.  Crystal from
-- the player's own ROM, gleaming_ui and gleaming_dexnav (and
-- gleaming_scaling for the "Scaled from" line).
--
--   DRIVER_MODS="gleaming_ui gleaming_dexnav gleaming_scaling" \
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_dexnav/tests/drivers/card.lua
--
-- Checks: A on the area opens the picked species' card, which draws; its
-- name, types and three times of day on Route 29's grass; RIGHT goes to the
-- next species; B goes back to the area with the cursor on it; Headbutt's
-- card has one "All" row; a never seen species shows "?????"; with WILD
-- SCALING on and a strong party a raised species says where it came from.
-- Shots in SHOT_DIR (dexnav-card-<n>-<name>.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[card] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[card] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local n = 0
  local function shot(name)
    n = n + 1
    U.wait(20)
    U.shot(game, ("%s/dexnav-card-%d-%s.png"):format(out, n, name))
  end

  U.wait(60)
  local loader = game.mods
  local ex = loader and loader.exports.gleaming_dexnav
  local world, data, save = game.world, game.data, game.save
  if not ok(ex and ex.open and world and data, "the Crystal world booted with the mod") then return finish() end

  local function mk(sp, lv)
    local m = Mon.new(data, sp, lv)
    Mon.stampOT(save, m)
    m.hp = m.maxHp
    return m
  end
  save.party = { mk("QUILAVA", 18) }
  save.pokedex = { seen = { PIDGEY = true, SENTRET = true, RATTATA = true, SPINARAK = true, LEDYBA = true,
    HOOTHOOT = true, EXEGGCUTE = true, PIDGEOTTO = true, FURRET = true, RATICATE = true },
    caught = { PIDGEY = true, SENTRET = true } }
  world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(200)
  local overworld = game.stack:top()
  local _, cards0 = ex.drawn()

  local area = ex.open(game, "ROUTE_29")
  U.wait(20)
  local row = area:picked()
  U.tap(game, "a")
  U.wait(30)
  local card = game.stack:top()
  if not ok(card and card.screenId == "GleamingDexNavCard", "A opens the card (%s)",
    tostring(card and card.screenId)) then shot("not-open"); return finish() end
  local _, cards1 = ex.drawn()
  ok(cards1 > cards0, "it draws (%d frames)", cards1 - cards0)
  local st = card:state()
  ok(st.row == row, "on the picked species (%s)", tostring(row and row.species))
  ok(#st.types >= 1, "%d type(s)", #st.types)
  ok(#st.where == 3, "Route 29's grass: three times of day")
  local any = 0
  for _, w in ipairs(st.where) do any = any + (w.share or 0) end
  ok(any > 0, "it lives there at some time")
  shot("route29")
  U.tap(game, "right")
  U.wait(10)
  ok(card.index == 2, "RIGHT: the next species (%s)", tostring(card:row().species))
  shot("route29-next")
  U.tap(game, "b")
  U.wait(20)
  ok(game.stack:top() == area and area.cursor.cell == 2, "B back to the area, on the card's species")

  -- An unseen one: the area's cells, the first never seen.
  local unseenAt
  for li, line in ipairs(area.lines) do
    for ci, r in ipairs(line.cells) do
      if not unseenAt and not (r.seen or r.caught) then unseenAt = { li, ci } end
    end
  end
  if unseenAt then
    area.cursor = { line = unseenAt[1], cell = unseenAt[2], scroll = 0 }
    local c2 = area:openCard()
    U.wait(20)
    local names = {}
    for _, d in ipairs(c2:view()) do if d.call == "text" then names[#names + 1] = d.text end end
    ok(table.concat(names, " "):find("?????", 1, true), "never seen: ?????")
    shot("unseen")
    c2:close()
  else
    ok(true, "every species here seen (no unseen card to check)")
  end
  area:close()

  -- Headbutt: Ilex Forest has trees.
  local ilex = ex.open(game, "ILEX_FOREST")
  U.wait(10)
  local headbutt
  for li, line in ipairs(ilex.lines) do
    if line.first and line.way.way == "headbutt" then headbutt = li break end
  end
  if ok(headbutt ~= nil, "Ilex Forest: a Headbutt line") then
    ilex.cursor = { line = headbutt, cell = 1, scroll = math.max(0, headbutt - 4) }
    local c3 = ilex:openCard()
    U.wait(20)
    local w = c3:state().where
    ok(#w == 1 and w[1].label == "All", "Headbutt: one All row")
    shot("headbutt")
    c3:close()
  end
  ilex:close()

  -- WILD SCALING: a strong party raises Route 29's grass.
  local scaling = loader.exports.gleaming_scaling
  if scaling then
    loader.modOptions = loader.modOptions or {}
    loader.modOptions.gleaming_scaling = loader.modOptions.gleaming_scaling or {}
    loader.modOptions.gleaming_scaling.wildScaling = true
    save.party = { mk("TYPHLOSION", 50), mk("PIDGEOT", 50), mk("FERALIGATR", 50) }
    local raised = ex.open(game, "ROUTE_29")
    U.wait(10)
    local found
    for li, line in ipairs(raised.lines) do
      for ci, r in ipairs(line.cells) do
        if not found and (r.seen or r.caught) and ex.CardView.scaledFrom(r) then found = { li, ci } end
      end
    end
    if found then
      raised.cursor = { line = found[1], cell = found[2], scroll = 0 }
      local c4 = raised:openCard()
      U.wait(20)
      ok(c4:state().scaledFrom ~= nil, "a raised species says where from (%s)", tostring(c4:state().scaledFrom))
      shot("scaled")
      c4:close()
    else
      ok(false, "WILD SCALING at 50: a seen species raised on Route 29")
    end
    raised:close()
    loader.modOptions.gleaming_scaling.wildScaling = false
  end
  U.wait(10)
  ok(game.stack:top() == overworld, "back to the overworld")
  finish()
end
