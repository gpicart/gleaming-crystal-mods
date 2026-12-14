-- Gleaming House PR 10 (docs/dev/house-plan.md) in the real game: the
-- visitors and the guest book.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> \
--     DRIVER_MODS="gleaming_ui gleaming_house gleaming_rematch gleaming_rivals gleaming_frontier \\
--       gleaming_agenda gleaming_scaling" \
--     tools/driver.sh mods/gleaming_house/tests/drivers/guests.lua
--
-- Checks every item, sprite, event and class the visitors name against the
-- player's Crystal; the pool and the draw; Mom's gift visit; a leader's
-- battle lost (no white-out, healed) and another won (the first win's
-- decoration, Battle Points); Kris's gift and battle; Silver refused, then
-- fought; with Gleaming Rivals, Cap after his first battle (a gift, then a
-- battle with that team) and Laser after his last (a battle only, in his
-- purple); the guest book from the table.  Shots in SHOT_DIR (guests-*.png).
local U = require("tests.drivers.util")
local ChoiceBox = require("src.ui.ChoiceBox")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[guests] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[guests] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local function shot(what) U.still(game, ("%s/guests-%s.png"):format(out, what)) end

  U.wait(60)
  if not game.save then U.newGame(game) U.wait(60) end
  local all = game.mods and game.mods.exports or {}
  local ex = all.gleaming_house
  if not ok(ex and ex.guests and ex.Visitors, "the mod is loaded") then return finish() end
  local V, G, Room = ex.Visitors, ex.guests, ex.Room
  local world, data, save = game.world, game.data, game.save
  local events = world.events

  -- ---------------------------------------------------------- Crystal's
  local missing = {}
  local function item(name) if not (data.items and data.items[name]) then missing[#missing + 1] = name end end
  for _, tiers in pairs(V.GIFTS) do
    for _, t in ipairs(tiers) do
      for _, k in ipairs(t.kinds or {}) do item(k) end
      for _, r in ipairs(t.rows or {}) do item(r[1]) end
      if t.rare then item(t.rare[1]) end
    end
  end
  for _, tiers in pairs(V.RIVAL_GIFTS) do
    for _, t in ipairs(tiers) do for _, r in ipairs(t.rows) do item(r[1]) end end
  end
  for _, list in ipairs({ V.KURT_BALLS, V.APRICORNS, V.STONES }) do for _, k in ipairs(list) do item(k) end end
  for _, r in ipairs(V.OAK) do item(r.item) end
  item("RARE_CANDY")
  local FlagIds = require("src.core.gen2.FlagIds")
  local ids = FlagIds.events(data.gen2Constants)
  for _, p in ipairs(V.PEOPLE) do
    if p.event and not ids[p.event] then missing[#missing + 1] = p.event end
    if p.class and not data.trainers.classes[p.class] then missing[#missing + 1] = p.class end
    if not data.gen2Sprites[p.sprite] then missing[#missing + 1] = p.sprite end
  end
  for _, e in ipairs({ "EVENT_GOT_TOTODILE_FROM_ELM", "EVENT_GOT_CHIKORITA_FROM_ELM" }) do
    if not ids[e] then missing[#missing + 1] = e end
  end
  if not data.gen2Sprites.SPRITE_CHRIS then missing[#missing + 1] = "SPRITE_CHRIS" end
  ok(#missing == 0, "every item, event, class and sprite is Crystal's: %s", table.concat(missing, ", "))

  -- ---------------------------------------------------------- the pool
  local Mon = require("src.battle.gen2.Mon")
  local lead = Mon.new(data, "TYPHLOSION", 40, {})
  Mon.stampOT(save, lead)
  save.party = { lead }
  ex.setOwned(true)
  local pool = G.pool()
  ok(table.concat(pool, ",") == "mom,elm,oak", "a new house: family only (%s)", table.concat(pool, ","))
  events:set(ids.EVENT_CLEARED_SLOWPOKE_WELL, true)
  events:set(ids.EVENT_GOT_EEVEE, true)
  local EngineFlags = require("src.core.gen2.EngineFlags")
  world:setEngineFlag(EngineFlags.id("ENGINE_ZEPHYRBADGE"), true)
  pool = G.pool()
  local joined = table.concat(pool, ",")
  ok(joined:find("kurt,bill") ~= nil and (joined:find("falkner") ~= nil) == (all.gleaming_rematch ~= nil),
    "the well and Bill open Kurt and Bill; the badge Falkner with Gleaming Rematch (%s)", joined)

  -- ---------------------------------------------------------- talking
  local function idle() return not world:scriptRunning() and game.stack:top() == nil end
  local function settle()
    U.wait(40)
    for _ = 1, 600 do
      if idle() and world:acceptsMenuInput() then break end
      U.tap(game, "b")
      U.wait(2)
    end
    U.wait(30)
  end
  local function visitorNpc()
    for _, n in ipairs(world.npcs or {}) do
      if n.def and n.def.gleamingHouse == "visitor" then return n end
    end
    return nil
  end
  -- Today's visitor set to `key`, the room entered beside them.
  local function meet(key)
    G.setVisitor(key)
    world:warpToMapId(Room.ID, V.CELL.x + 1, V.CELL.y, "left")
    settle()
    local npc = visitorNpc()
    ok(npc ~= nil and npc.cellX == V.CELL.x and npc.cellY == V.CELL.y, "%s waits above the table", key)
    local pl = world.player
    pl.cellX, pl.cellY, pl.px, pl.py, pl.facing = V.CELL.x + 1, V.CELL.y, (V.CELL.x + 1) * 16, V.CELL.y * 16, "left"
    U.wait(4)
    return npc
  end
  -- Talks; `answer` "a" (YES) or "b" (NO) at the question; a battle is
  -- driven to `win` or a loss.  Answers whether a battle came.
  local function talk(answer, win, pic)
    U.tap(game, "a")
    U.wait(40)
    if pic then shot(pic) end
    local screen
    for _ = 1, 900 do
      local top = game.stack:top()
      if top and top.battle then screen = top break end
      if idle() then break end
      local yesno = top ~= nil and getmetatable(top) == ChoiceBox
      U.tap(game, (yesno and answer) or "a")
      U.wait(3)
    end
    if not screen then settle() return false end
    local b = screen.battle
    for _ = 1, 300 do
      if screen.phase == "menu" then break end
      U.tap(game, "a")
      U.wait(2)
    end
    U.wait(20)
    if pic then shot(pic .. "-battle") end
    if not win then for _, mon in ipairs(b.party or save.party) do mon.hp = 1 end end
    for _ = 1, 4000 do
      local top = game.stack:top()
      if not (top and top.battle) then break end
      if win then
        for _, mon in ipairs(b.enemyParty or {}) do if (mon.hp or 0) > 1 then mon.hp = 1 end end
        if b.enemy and (b.enemy.hp or 0) > 1 then b.enemy.hp = 1 end
        -- Ours never falls: a faster foe still gets its hits in.
        for _, mon in ipairs(b.party or save.party) do if mon.maxHp then mon.hp = mon.maxHp end end
        if b.player and b.player.maxHp then b.player.hp = b.player.maxHp end
      end
      if top.phase == "menu" and top.submit then
        -- The first move that hits.
        local pick, at = nil, 1
        for i, mv in ipairs(b.player and b.player.moves or {}) do
          local def = data.moves[mv.id or mv]
          if def and (def.power or 0) > 0 then pick, at = mv, i break end
        end
        pcall(top.submit, top, { kind = "move", move = pick and (pick.id or pick), index = at })
      end
      U.tap(game, "a")
      U.wait(2)
    end
    settle()
    return true, b
  end
  local function guest(key) return G.book()[key] or {} end

  -- Mom: a gift.
  local before = {}
  for _, k in ipairs(V.GIFTS.mom[1].kinds) do before[k] = save.inventory[k] or 0 end
  meet("mom")
  talk("a", nil, "mom")
  local got = 0
  for k, n in pairs(before) do got = got + ((save.inventory[k] or 0) - n) end
  ok(got == 3, "Mom brings 3 Berries (%d)", got)
  ok(guest("mom").visits == 1, "the book counts Mom's visit")
  ok(visitorNpc() == nil and G.waiting() == nil, "Mom has left")

  -- Whitney: a battle lost.
  world:setEngineFlag(EngineFlags.id("ENGINE_PLAINBADGE"), true)
  meet("whitney")
  local fought, b = talk("a", false, "whitney")
  ok(fought, "Whitney asks for a battle and fights")
  local top = 0
  for _, mon in ipairs(b and b.enemyParty or {}) do top = math.max(top, mon.level or 0) end
  -- Gleaming Scaling raises a boss to its own rule (the reference + 2).
  if all.gleaming_scaling then
    ok(top >= 40, "her team is at least the player's highest, Gleaming Scaling's rule on top (%d)", top)
  else
    ok(top == 40, "her team is raised to the player's highest (%d)", top)
  end
  ok(world.map and world.map.id == Room.ID, "a loss is no white-out: still in the room")
  ok(lead.hp == lead.maxHp, "the party healed (%s/%s)", tostring(lead.hp), tostring(lead.maxHp))
  ok(guest("whitney").losses == 1 and guest("whitney").visits == 1, "the book counts the loss")

  -- Falkner: a battle won, the first win's decoration.
  local fr = all.gleaming_frontier
  local bp = fr and fr.count and fr.count() or 0
  meet("falkner")
  ok(talk("a", true, "falkner"), "Falkner fights")
  ok(guest("falkner").wins == 1 and guest("falkner").firstWin, "the book counts the win")
  if fr and fr.count then ok(fr.count() == bp + V.BP, "the win pays %d BP", V.BP) end
  local Decorations = require("src.core.gen2.Decorations")
  local owned = 0
  for flag = 0, 42 do
    local id = Decorations.idForFlag(flag)
    if id and Decorations.owns(events, id) then owned = owned + 1 end
  end
  ok(owned >= 1, "the first win sent a decoration home (%d owned)", owned)

  -- Kris: a gift, then a battle.
  if all.gleaming_rivals then
    meet("kris")
    ok(talk("a", true, "kris"), "Kris gives a present and fights")
    ok(guest("kris").visits == 1 and guest("kris").wins == 1, "one visit, one win for Kris")
  end

  -- Cap: after his first battle, a friend (a gift, then a battle with
  -- that battle's team); Laser after his last: a battle only.
  local rivals = all.gleaming_rivals
  if rivals and rivals.houseGuest then
    local E = rivals.Encounters
    ok(not table.concat(G.pool(), ","):find("cap"), "Cap not before his first battle")
    events:set(E.wonFlag("cap", 1), true)
    ok(table.concat(G.pool(), ","):find("cap") ~= nil, "Cap after it (%s)", table.concat(G.pool(), ","))
    local bag = 0
    for _, t in ipairs(V.RIVAL_GIFTS.cap[1].rows) do bag = bag + (save.inventory[t[1]] or 0) end
    local npc = meet("cap")
    ok(npc and npc.def.sprite == "SPRITE_COOLTRAINER_M", "Cap's sprite")
    local capFought, cb = talk("a", true, "cap")
    ok(capFought, "Cap gives a gift and fights")
    local now = 0
    for _, t in ipairs(V.RIVAL_GIFTS.cap[1].rows) do now = now + (save.inventory[t[1]] or 0) end
    ok(now > bag, "his gift (%d -> %d)", bag, now)
    local team = rivals.CapLaserTeams.party("cap", 1)
    ok(cb and #(cb.enemyParty or {}) == #team, "his first battle's team (%d)", cb and #(cb.enemyParty or {}) or 0)
    ok(guest("cap").visits == 1 and guest("cap").wins == 1, "one visit, one win for Cap")
    local laser = rivals.Encounters.byKey("laser")
    for n = 1, #laser.battles do events:set(E.wonFlag("laser", n), true) end
    local lnpc = meet("laser")
    ok(lnpc and lnpc.def.gleamingRivalsWho == "laser", "Laser in his purple")
    local before2 = 0
    for _, v in pairs(save.inventory) do before2 = before2 + (tonumber(v) or 0) end
    local lf, lb = talk("a", true, "laser")
    ok(lf, "Laser asks for a battle")
    local after2 = 0
    for _, v in pairs(save.inventory) do after2 = after2 + (tonumber(v) or 0) end
    ok(after2 == before2, "no gift after the story (%d %d)", before2, after2)
    local lteam = rivals.CapLaserTeams.party("laser", #laser.battles)
    ok(lb and #(lb.enemyParty or {}) == #lteam, "his last team (%d)", lb and #(lb.enemyParty or {}) or 0)
    ok(guest("laser").wins == 1, "the book counts Laser")
    -- Laser's level 50s taught the lead new moves: a fresh one for Silver.
    lead = Mon.new(data, "TYPHLOSION", 40, {})
    Mon.stampOT(save, lead)
    save.party = { lead }
  end

  -- Silver: NO, then YES.
  meet("silver")
  ok(not talk("b", true, "silver"), "NO: no battle")
  ok(visitorNpc() ~= nil, "Silver stays for the day")
  if all.gleaming_agenda then
    local row
    for _, r in ipairs(all.gleaming_agenda.rows("you") or {}) do if r.title == "Visitor" then row = r end end
    ok(row and row.detail == "Silver wants a battle", "the AGENDA's YOU row: %s", row and row.detail or "none")
  end
  local pl = world.player
  pl.facing = "left"
  ok(talk("a", true), "asked again, Silver fights")
  ok(guest("silver").wins == 1, "the book counts it (%s/%s)", tostring(guest("silver").wins),
    tostring(guest("silver").losses))

  -- The guest book.
  world:warpToMapId(Room.ID, Room.TABLE[3].x, Room.TABLE[3].y + 1, "up")
  settle()
  -- The table's menu: DECORATE, GUEST BOOK, CANCEL.
  U.tap(game, "a")
  U.wait(30)
  U.tap(game, "down")
  U.wait(8)
  U.tap(game, "a")
  U.wait(40)
  local screen = game.stack:top()
  if all.gleaming_ui then
    ok(screen and screen.screenId == "GleamingHouseGuestBook", "the table opens the guest book")
  else
    ok(world:scriptRunning() and not (screen and screen.screenId == "GleamingHouseGuestBook"),
      "without Gleaming UI the table only says how many signed")
  end
  shot("book")
  U.tap(game, "b")
  settle()
  for _ = 1, 10 do if not world:scriptRunning() then break end U.tap(game, "b") U.wait(10) end
  finish()
end
