-- Nora and the advisor in the game (docs/dev/house-plan.md, pull request
-- 3): the desk's blocks, the two of them in the store, their scripts.
-- The words and the talks are src/Agent.lua's, the rules src/Upgrades.lua's,
-- the desk src/Desk.lua's.
--
--   Nora.install(mod, deps)
--
-- deps: Patch, on() (the option HOUSE), owned(), setOwned(v), game() (the
-- game, once ready).
local base = (...):gsub("Nora$", "")
local Agent = require(base .. "Agent")
local Upgrades = require(base .. "Upgrades")
local Desk = require(base .. "Desk")
local ListBox = require(base .. "ListBox")

local Nora = {}

Nora.NORA_SCRIPT = "gleaming_house:nora"
Nora.ADVISOR_SCRIPT = "gleaming_house:advisor"
Nora.NORA_TALK = "gleaming_house:nora_talk"
Nora.ADVISOR_TALK = "gleaming_house:advisor_talk"
-- Gleaming's Lady (src/LadySprite.lua), Nora in purple and the advisor in
-- teal: the sprite carries its own palette, so the object's palette byte
-- is 0.  Both SPRITEMOVEDATA_STANDING_LEFT.
Nora.PEOPLE = {
  nora = { sprite = "SPRITE_GLEAMING_NORA", palette = 0, script = Nora.NORA_SCRIPT, at = Desk.NORA },
  advisor = { sprite = "SPRITE_GLEAMING_ADVISOR", palette = 0, script = Nora.ADVISOR_SCRIPT, at = Desk.ADVISOR },
}
Nora.STANDING_LEFT = 8

-- The badges won, Johto's and Kanto's (the save keys them by name or by
-- position: every true counts).
function Nora.badges(save)
  local player = type(save) == "table" and save.player or {}
  local n = 0
  for _, set in ipairs({ player.badges, player.kantoBadges }) do
    if type(set) == "table" then
      for _, v in pairs(set) do if v == true then n = n + 1 end end
    end
  end
  return n
end

-- The Hall of Fame entered.
function Nora.hof(save)
  local record = type(save) == "table" and save.hallOfFame
  if type(record) ~= "table" then return false end
  return (tonumber(record.count) or 0) > 0 or record.entered == true
end

-- The people into the store's objects (or out of them), as `here` says.
function Nora.placePeople(def, here)
  if type(def) ~= "table" then return end
  def.objects = def.objects or {}
  for i = #def.objects, 1, -1 do
    local o = def.objects[i]
    if type(o) == "table" and o.gleamingHouse then table.remove(def.objects, i) end
  end
  if not here then return end
  local n = 0
  for _, o in ipairs(def.objects) do n = math.max(n, o.index or 0) end
  for _, who in ipairs({ "advisor", "nora" }) do
    local p = Nora.PEOPLE[who]
    n = n + 1
    table.insert(def.objects, {
      index = n, type = 0, sprite = p.sprite, movement = Nora.STANDING_LEFT,
      x = p.at.x, y = p.at.y, radius = { x = 0, y = 0 }, hours = { -1, -1 },
      palette = p.palette, sight = 0, eventFlag = 0xFFFF, scriptKey = p.script,
      gleamingHouse = who,
    })
  end
end

-- Gleaming Comforts' CASUAL, when installed: whether it is on, and what
-- the player pays for n (half with it on).
local function comforts(mod)
  local m = mod.find and mod.find("gleaming_comforts")
  return m and m.exports or nil
end
function Nora.casual(mod)
  local c = comforts(mod)
  return c and c.casual and c.casual() == true or false
end
function Nora.pay(mod)
  local c = comforts(mod)
  if not (c and c.price) then return nil end
  return function(n) return c.price(n) end
end

function Nora.install(mod, deps)
  local Patch = deps.Patch
  local function game() return deps.game() end
  local function save() return game() and game().save end
  local function installed(id)
    local found = mod.find and mod.find(id)
    return found ~= nil and found ~= false
  end
  local function badges() return Nora.badges(save()) end
  local function progress()
    return { badges = badges(), hof = Nora.hof(save()), installed = installed }
  end
  local function here() return Upgrades.noraHere(deps.on(), mod.save, badges()) end

  -- ---------------------------------------------------------- the store
  -- Before the store is built: the desk's blocks in the tileset (once),
  -- the desk or the floor, the two of them in or out.
  local function prepare(world, mapId)
    if mapId ~= Desk.MAP then return end
    local data = game() and game().data
    local def = data and data.gen2Maps and data.gen2Maps[Desk.MAP]
    local tilesets = (world and world.tilesets) or (data and data.gen2Tilesets)
    local ids = Desk.register(tilesets and tilesets[Desk.TILESET])
    if not (def and ids) then return end
    local yes = here()
    if Desk.paint(def, ids, yes) > 0 and world.dropMapImages then world:dropMapImages(Desk.MAP) end
    Nora.placePeople(def, yes)
    data.gen2Scripts = data.gen2Scripts or {}
    data.gen2Scripts[Nora.NORA_SCRIPT] = {
      { op = "faceplayer" }, { op = "opentext" },
      { op = "modcommand", verb = Nora.NORA_TALK, args = {} },
      { op = "closetext" }, { op = "end" },
    }
    data.gen2Scripts[Nora.ADVISOR_SCRIPT] = {
      { op = "faceplayer" }, { op = "opentext" },
      { op = "modcommand", verb = Nora.ADVISOR_TALK, args = {} },
      { op = "closetext" }, { op = "end" },
    }
  end
  Nora.prepare = prepare

  local okW, World = pcall(require, "src.world.gen2.World")
  if okW and type(World) == "table" then
    Patch.wrap(World, "setMap", "gleaming_house.nora", function(original, self, mapId, ...)
      if game() and self == game().world then
        local ok, err = pcall(prepare, self, mapId)
        if not ok and mod.log then mod.log:warn("nora: %s", tostring(err)) end
      end
      return original(self, mapId, ...)
    end)
  end

  -- ---------------------------------------------------------- the talks
  local function S() return require("src.script.gen2.Specials").shared end

  local function yesNo(vm, text)
    S().showRawHeld(vm, text)
    return coroutine.yield({ kind = "yesorno" }) and true or false
  end

  local function money()
    local w = game() and game().world
    return w and w:money(0) or 0
  end

  -- The question in the text box, the list over it (src/ListBox.lua).
  local function menu(vm, text, labels, showMoney)
    return ListBox.ask(game(), S(), vm, text, labels, { money = showMoney and money or nil })
  end

  local function decos()
    local w = game() and game().world
    local okD, D = pcall(require, "src.core.gen2.Decorations")
    if not (w and w.events and okD and D) then return nil end
    return {
      owns = function(id) return D.owns(w.events, id) end,
      give = function(id) D.give(w.events, id) end,
    }
  end
  local function env(vm)
    return {
      store = mod.save,
      badges = badges,
      progress = progress,
      installed = installed,
      money = money,
      spend = function(n)
        local w = game() and game().world
        if w then w:setMoney(0, math.max(0, w:money(0) - n)) end
      end,
      cheap = mod.options:get("cheap") == true,
      -- Gleaming Comforts' CASUAL: the house given, prices halved.
      casual = Nora.casual(mod),
      pay = Nora.pay(mod),
      furniture = true,
      -- Crystal's decorations she sells too (src/Catalogue.lua DECOS): the
      -- bedroom's flags in the game's events.
      decos = decos(),
      yesNo = function(text) return yesNo(vm, text) end,
      menu = function(text, labels) return menu(vm, text, labels, true) end,
      setOwned = function() deps.setOwned(true) end,
      -- Her number (pull request 11): src/NoraPhone.lua, set by main.lua.
      number = function(again) if Nora.phone then Nora.phone(vm, again) end end,
      sfx = function(name)
        local w = game() and game().world
        if w and w.playSfxNamed then pcall(w.playSfxNamed, w, name) end
      end,
    }
  end

  Nora.state = Nora.state or {}
  mod.commands:register(Nora.NORA_TALK, function(ctx)
    local vm = ctx and ctx.vm
    if not vm then return nil end
    Nora.state.nora = Agent.nora(vm, env(vm))
    return nil
  end)
  mod.commands:register(Nora.ADVISOR_TALK, function(ctx)
    local vm = ctx and ctx.vm
    if not vm then return nil end
    local e = env(vm)
    e.menu = function(text, labels) return menu(vm, text, labels, false) end
    Nora.state.advisor, Nora.state.seen = Agent.advisor(vm, e)
    return nil
  end)

  return { here = here, progress = progress, badges = badges, prepare = prepare }
end

return Nora
