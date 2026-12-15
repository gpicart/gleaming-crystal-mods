-- The basement's services in the game (docs/dev/house-plan.md, pull
-- request 8): the basement's map set as the upgrades bought say, and what
-- its record player, clerk and dummy do.
--
--   Services.install(mod, deps) -> { apply = fn(data), ... }
--
-- deps: Patch, game() (the game, once ready), Basement, Upgrades, Room,
-- roomWarp (the room's stairs' warp index).
--
-- The rules are the pure files': src/Songs.lua (the record player),
-- src/Shop.lua (the clerk's rows), src/Dummy.lua (the dummy).
local base = (...):gsub("Services$", "")
local Songs = require(base .. "Songs")
local Shop = require(base .. "Shop")
local Dummy = require(base .. "Dummy")
local ListBox = require(base .. "ListBox")

local Services = {}

Services.SHOP_TALK = "gleaming_house:shop_talk"
Services.DUMMY_TALK = "gleaming_house:dummy_talk"
-- Pull request 9's people (src/Counters.lua).
Services.TMS_TALK = "gleaming_house:tms_talk"
Services.TUTOR_TALK = "gleaming_house:tutor_talk"
Services.TRAINER_TALK = "gleaming_house:trainer_talk"

Services.TEXT = {
  radio = "The radio and the\nrecord player.",
  record = "What shall it\nplay?",
  playing = "Now playing:\n{SONG}",
  shopHello = "Welcome! What are\nyou looking for?",
  shopMore = "Anything else?",
  shopBye = "Come again!",
}

-- The scripts: each person a mod command between opentext and closetext.
function Services.scripts(Basement)
  local function talk(verb, face)
    local rows = {}
    if face then rows[#rows + 1] = { op = "faceplayer" } end
    rows[#rows + 1] = { op = "opentext" }
    rows[#rows + 1] = { op = "modcommand", verb = verb, args = {} }
    rows[#rows + 1] = { op = "closetext" }
    rows[#rows + 1] = { op = "end" }
    return rows
  end
  return {
    [Basement.SCRIPT_SHOP] = talk(Services.SHOP_TALK, true),
    [Basement.SCRIPT_DUMMY] = talk(Services.DUMMY_TALK, false),
    [Basement.SCRIPT_TMS] = talk(Services.TMS_TALK, true),
    [Basement.SCRIPT_TUTOR] = talk(Services.TUTOR_TALK, true),
    [Basement.SCRIPT_TRAINER] = talk(Services.TRAINER_TALK, true),
  }
end

-- The badges won, Johto's and Kanto's (the save keys them by name or by
-- position: every true counts), and the Hall of Fame.
local function badges(save)
  local player = type(save) == "table" and save.player or {}
  local n = 0
  for _, set in ipairs({ player.badges, player.kantoBadges }) do
    if type(set) == "table" then
      for _, v in pairs(set) do if v == true then n = n + 1 end end
    end
  end
  return n
end
Services.badges = badges
local function hof(save)
  local record = type(save) == "table" and save.hallOfFame
  if type(record) ~= "table" then return false end
  return (tonumber(record.count) or 0) > 0 or record.entered == true
end

function Services.install(mod, deps)
  local Basement, Upgrades, Room = deps.Basement, deps.Upgrades, deps.Room
  local Patch = deps.Patch
  local function game() return deps.game() end
  local function has(key) return Upgrades.has(mod.save, key) end
  local function S() return require("src.script.gen2.Specials").shared end
  local self = {}

  -- ---------------------------------------------------------- the map

  -- The Tutor Master wears gleaming_moveset's tutor sprite when it is drawn.
  Services.TUTOR_SPRITE = "SPRITE_GLEAMING_MOVE_TUTOR"
  function self.sprites()
    local g = game()
    local sprites = g and g.data and g.data.gen2Sprites
    if sprites and sprites[Services.TUTOR_SPRITE] then return { tutor = Services.TUTOR_SPRITE } end
    return nil
  end

  function self.apply(data)
    local def = data and data.gen2Maps and data.gen2Maps[Basement.ID]
    local before = def and def.blocks and table.concat(def.blocks, ",")
    local done = Basement.apply(data, { has = has, roomWarp = deps.roomWarp, scripts = Services.scripts(Basement),
      daycare = deps.daycare and deps.daycare() or nil, sprites = self.sprites() })
    local world = game() and game().world
    if done and before and table.concat(def.blocks, ",") ~= before and world and world.dropMapImages then
      pcall(world.dropMapImages, world, Basement.ID)
    end
    self.applySong(data)
    return done
  end

  -- ---------------------------------------------------------- the songs

  -- The house's three floors play it (Gleaming's), the Day-Care's too.
  local DayCareMap = require(base .. "DayCareMap")
  local function houseMaps() return { Room.ID, Basement.ID, DayCareMap.ID } end
  local function songList(data)
    local audio = data and data.audio or {}
    local songs = audio.songs
    if type(songs) == "table" and next(songs) == nil then songs = nil end
    return Songs.list(audio.musicOrder, songs)
  end
  local function chosen() return mod.save and mod.save:get(Songs.KEY) or nil end
  -- The house's maps play the song chosen (the record player bought), else
  -- the house's own.
  function self.applySong(data)
    local audio = data and data.audio
    if type(audio) ~= "table" then return false end
    local own = audio.mapSongs and audio.mapSongs[Room.LOOK_FROM] or nil
    local label = has("record") and chosen() or nil
    return Songs.apply(audio, houseMaps(), label, own)
  end

  function self.choose(label)
    if mod.save then mod.save:set(Songs.KEY, label) end
    local g = game()
    self.applySong(g and g.data)
    local w = g and g.world
    local here = w and w.map and w.map.id
    local inHouse = here == Room.ID or here == Basement.ID or here == DayCareMap.ID
    if w and w.playMapMusic and inHouse then pcall(w.playMapMusic, w) end
  end

  -- The room's radio once the RECORD PLAYER is bought: RADIO answers 1
  -- (the bedroom's radio script runs), RECORD PLAYER the song list.
  Services.RADIO_ROWS = { "RADIO", "RECORD PLAYER" }
  mod.commands:register(Room.RADIO_MENU, function(ctx)
    local vm = ctx and ctx.vm
    local g = game()
    if not (vm and g) then return nil end
    vm.scriptVar = 0
    local row = ListBox.ask(g, S(), vm, Services.TEXT.radio, Services.RADIO_ROWS)
    self.state.radio = row
    if row == 1 then
      vm.scriptVar = 1
      return nil
    end
    if row ~= 2 then return nil end
    local list = songList(g.data)
    local labels = {}
    for i, entry in ipairs(list) do labels[i] = entry.name end
    local pick = ListBox.ask(g, S(), vm, Services.TEXT.record, labels,
      { start = Songs.index(list, chosen()) })
    if pick >= 1 and list[pick] then
      self.choose(list[pick].label)
      vm:showRaw((Services.TEXT.playing:gsub("{SONG}", list[pick].name)))
    end
    self.state.record = pick
    return nil
  end)
  self.state = {}

  -- ---------------------------------------------------------- the clerk

  -- The mart opens on one row: Crystal's mart, its list the row's items,
  -- its prices the row's own where it has them (MartMenu.new wrapped).
  local okM, MartMenu = pcall(require, "src.ui.gen2.MartMenu")
  if okM and type(MartMenu) == "table" then
    Patch.wrap(MartMenu, "new", "gleaming_house.shop", function(original, g, opts, ...)
      local inst = original(g, opts, ...)
      local prices = type(opts) == "table" and opts.gleamingHousePrices
      if prices and inst and type(inst.entries) == "table" then
        -- CASUAL halves the house's own prices (Gleaming Crystal's
        -- "the rows the cart priced are half"); Crystal's stay.
        local pay = deps.pay and deps.pay() or nil
        for _, e in ipairs(inst.entries) do
          if prices[e.id] then e.price = pay and pay(prices[e.id]) or prices[e.id] end
        end
      end
      return inst
    end)
  end

  local function openMart(vm, row)
    local g = game()
    local w = g and g.world
    if not (g and g.stack and w) then return end
    S().block(vm, function(done)
      local Screens = require("src.ui.Screens")
      Screens.push(g, "Gen2MartMenu", {
        save = g.save, items = g.data and g.data.items,
        marts = { lists = { row.items } }, martType = 0, martId = 0, text = w.text,
        gleamingHousePrices = row.prices,
        onClose = function()
          g.stack:pop()
          done(true)
        end,
      })
    end)
  end

  self.openMart = openMart

  function self.clerkRows()
    local g = game()
    local data = g and g.data or {}
    local lists = data.gen2Marts and data.gen2Marts.lists
    local items = data.items or {}
    return Shop.clerkRows(lists, badges(g and g.save), hof(g and g.save), has("boutique"),
      function(id) return items[id] ~= nil end)
  end

  mod.commands:register(Services.SHOP_TALK, function(ctx)
    local vm = ctx and ctx.vm
    local g = game()
    if not (vm and g) then return nil end
    local rows = self.clerkRows()
    local labels = {}
    for i, row in ipairs(rows) do labels[i] = row.label end
    local text = Services.TEXT.shopHello
    self.state.shop = {}
    for _ = 1, 50 do
      local pick = ListBox.ask(g, S(), vm, text, labels)
      if pick < 1 or not rows[pick] then break end
      self.state.shop[#self.state.shop + 1] = rows[pick].label
      openMart(vm, rows[pick])
      text = Services.TEXT.shopMore
    end
    vm:showRaw(Services.TEXT.shopBye)
    return nil
  end)

  -- ---------------------------------------------------------- the dummy

  local okB, Battle = pcall(require, "src.battle.gen2.Battle")
  local okS, BattleState = pcall(require, "src.ui.gen2.BattleState")
  if okB and type(Battle) == "table" then
    Dummy.install(Patch, Battle, okS and BattleState or nil)
  end

  -- The battle against `species` at `level`: the save as it was after it.
  function self.fight(vm, species, level)
    local g = game()
    local w = g and g.world
    local Mon = require("src.battle.gen2.Mon")
    local mon = Mon.new(g.data, species, level, { dvs = Dummy.dvs() })
    if not (mon and w and w.startBattle) then return nil end
    mon.item = nil
    mon.gleamingHouseDummy = true
    local snap = Dummy.snapshot(g.save)
    local outcome = S().block(vm, function(done)
      if not w:startBattle({ wild = mon, battleType = Dummy.BATTLETYPE_CANLOSE },
        function(result) done(result or "run") end) then
        done("none")
      end
    end)
    Dummy.restore(g.save, snap)
    -- The basement's song again (a mod command's battle has no
    -- `reloadmapafterbattle` to play it); the dummy's battles can be lost
    -- without leaving the house.
    if outcome ~= "none" and w.playMapMusic then pcall(w.playMapMusic, w) end
    return outcome
  end

  mod.commands:register(Services.DUMMY_TALK, function(ctx)
    local vm = ctx and ctx.vm
    local g = game()
    if not (vm and g) then return nil end
    local s = S()
    local function say(text) vm:showRaw(text) end
    s.showRawHeld(vm, Dummy.TEXT.hello)
    if not coroutine.yield({ kind = "yesorno" }) then return nil end
    local pokemon = g.data and g.data.pokemon or {}
    local targets = Dummy.targets(g.save, pokemon)
    if #targets == 0 then say(Dummy.TEXT.none) return nil end
    local level = Dummy.level(g.save and g.save.party)
    local able = false
    for _, mon in ipairs(g.save and g.save.party or {}) do
      if not mon.isEgg and (mon.hp or 0) > 0 then able = true end
    end
    if not (level and able) then say(Dummy.TEXT.noParty) return nil end
    local labels = {}
    for i, id in ipairs(targets) do labels[i] = pokemon[id].name or id end
    local pick = ListBox.ask(g, s, vm, Dummy.TEXT.pick, labels)
    if pick < 1 then return nil end
    self.state.dummy = { species = targets[pick], level = level }
    self.state.dummy.outcome = self.fight(vm, targets[pick], level)
    say(Dummy.TEXT.done)
    return nil
  end)

  return self
end

return Services
