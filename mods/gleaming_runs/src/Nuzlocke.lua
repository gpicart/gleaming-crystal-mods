-- The Nuzlocke (docs/dev/runs-plan.md, PR 2): Gleaming Crystal's rules
-- (cart/runtime/Nuzlocke.lua there), for Gold, Silver and Crystal.
--
--   * One catch per map.  The first wild Pokemon met on a map (the Safari
--     Zone has none in these games) is the only one that may be caught
--     there; a ball thrown at any other is refused, not spent, and the turn
--     is not taken.  Static battles (the legendaries, the Red Gyarados,
--     Sudowoodo) are encounters like any wild battle; gifts, eggs and trades
--     are not.
--   * Dupes clause.  A first encounter whose evolution line is already
--     caught (the Pokedex's caught marks, by base form) does not count; the
--     next one does.
--   * Shiny clause.  A shiny may always be caught and does not count.
--   * Nicknames.  The naming screen opens for every caught, gift and hatched
--     Pokemon, the starter too, with no YES/NO question.
--   * Fainted is gone.  At the end of a battle every fainted party Pokemon
--     is released (its held item back to the bag) after a line naming it,
--     and goes to the memorial (`fallen`).  Not in the Battle Tower, on
--     Gleaming Frontier's Trial Isle maps nor in a link battle.
--   * The run ends on a loss with no healthy Pokemon left in the party and
--     none in the boxes: the party is kept and the game goes on as a normal
--     game.  A loss with one in the boxes releases the party and brings the
--     first boxed one to the party, so the game always has one.  The run is
--     complete when the Hall of Fame is entered.
--
-- The record is the mod's save bucket's `nuzlocke`:
--   { met = { [map] = species }, fallen = { { name, species, level, time } },
--     ended = time, completed = time }
-- The rules here take that table and the save; install() wires them to
-- the engine (see the seams below).  Nothing above install() reads the
-- engine, so the tests run it alone.
local Nuzlocke = {}

-- The lines: Crystal's text box, 18 letters a line.
Nuzlocke.REFUSED = "%s was\nthis area's catch!"
Nuzlocke.REFUSED_DUPE = "Its kind is\nalready caught!"
Nuzlocke.REFUSED_NONE = "Only the first\none may be caught!"
Nuzlocke.GONE = "%s\nis gone..."
Nuzlocke.JOINED = "%s left\nthe PC to help."
Nuzlocke.ENDED = "Your NUZLOCKE run\nhas ended."
Nuzlocke.COMPLETED = "Your NUZLOCKE run\nis complete!"

-- The frames a refusal stays in the battle's box.
Nuzlocke.REFUSAL_FRAMES = 48

-- Maps whose battles are their own: no encounter, no release.
Nuzlocke.EXCLUDED = {
  BATTLE_TOWER_1F = true, BATTLE_TOWER_BATTLE_ROOM = true, BATTLE_TOWER_ELEVATOR = true,
  BATTLE_TOWER_HALLWAY = true,
  TRADE_CENTER = true, COLOSSEUM = true, TIME_CAPSULE = true,
  MOBILE_TRADE_ROOM = true, MOBILE_BATTLE_ROOM = true,
}
-- Gleaming Frontier's maps (its Trial Isle, lobby, hall and rooms).
Nuzlocke.EXCLUDED_PREFIX = { "^GLEAMING_TRIAL_ISLE" }

-- ------------------------------------------------------------ the record

-- The record table inside `bucket` (a table, made when missing).
function Nuzlocke.record(rec)
  rec.met = type(rec.met) == "table" and rec.met or {}
  rec.fallen = type(rec.fallen) == "table" and rec.fallen or {}
  return rec
end

function Nuzlocke.excludedMap(mapId)
  if type(mapId) ~= "string" then return true end
  if Nuzlocke.EXCLUDED[mapId] then return true end
  for _, pattern in ipairs(Nuzlocke.EXCLUDED_PREFIX) do
    if mapId:find(pattern) then return true end
  end
  return false
end

local function isEgg(mon)
  return type(mon) == "table" and mon.isEgg == true
end

local function healthy(mon)
  return type(mon) == "table" and not isEgg(mon) and (tonumber(mon.hp) or 0) > 0
end

-- Whether a Pokemon of `species`'s evolution line is caught: `caught` is
-- the Pokedex's caught marks, `baseOf(species)` the line's first stage.
function Nuzlocke.owned(caught, species, baseOf)
  if type(caught) ~= "table" or species == nil then return false end
  local base = baseOf(species)
  for id, yes in pairs(caught) do
    if yes and (id == species or baseOf(id) == base) then return true end
  end
  return false
end

-- A wild encounter on `map`: "counts" (the map's, now taken), "shiny",
-- "dupe" or "taken" (the map already has its encounter).
function Nuzlocke.encounter(rec, map, species, shiny, owned)
  Nuzlocke.record(rec)
  if shiny then return "shiny" end
  if rec.met[map] ~= nil then return "taken" end
  if owned then return "dupe" end
  rec.met[map] = species
  return "counts"
end

function Nuzlocke.mayCatch(verdict)
  return verdict == nil or verdict == "counts" or verdict == "shiny"
end

-- The refusal's line: `firstName` is the name of the map's first Pokemon.
function Nuzlocke.refusal(verdict, firstName)
  if verdict == "dupe" then return Nuzlocke.REFUSED_DUPE end
  if firstName then return Nuzlocke.REFUSED:format(firstName) end
  return Nuzlocke.REFUSED_NONE
end

-- The fainted party Pokemon, taken out of the party and into the memorial.
-- ctx: name(mon), now, remove(save, slot) (the party slot, mail included),
-- toBag(item) (optional: a held item back to the bag).  Returns the
-- fallen, in party order.
function Nuzlocke.release(rec, save, ctx)
  Nuzlocke.record(rec)
  local party = save.party or {}
  local fallen = {}
  for i = #party, 1, -1 do
    local mon = party[i]
    if type(mon) == "table" and not isEgg(mon) and (tonumber(mon.hp) or 0) <= 0 then
      if ctx.remove then ctx.remove(save, i) else table.remove(party, i) end
      if mon.item and mon.item ~= 0 and ctx.toBag then pcall(ctx.toBag, mon.item) end
      table.insert(fallen, 1, { name = ctx.name(mon), species = mon.species, level = mon.level, time = ctx.now })
    end
  end
  for _, f in ipairs(fallen) do rec.fallen[#rec.fallen + 1] = f end
  return fallen
end

-- The first healthy, non-egg Pokemon in the boxes, in box order: box, slot.
-- A boxed Pokemon with no HP recorded counts as healthy.
function Nuzlocke.reserve(save)
  local boxes = type(save) == "table" and type(save.boxes) == "table" and save.boxes or {}
  local order = {}
  for b in pairs(boxes) do
    if type(b) == "number" then order[#order + 1] = b end
  end
  table.sort(order)
  for _, b in ipairs(order) do
    local box = boxes[b]
    if type(box) == "table" then
      for s, mon in ipairs(box) do
        if type(mon) == "table" and not isEgg(mon) and (mon.hp == nil or (tonumber(mon.hp) or 0) > 0) then
          return b, s
        end
      end
    end
  end
end

-- No healthy Pokemon in the party and none in the boxes.
function Nuzlocke.runOver(save)
  for _, mon in ipairs(save.party or {}) do
    if healthy(mon) then return false end
  end
  return Nuzlocke.reserve(save) == nil
end

-- A battle's end (`result` "win", "lose", "run", ...).  ctx as release's,
-- plus withdraw(save, box, slot) -> ok, mon.  Returns the lines to show.
function Nuzlocke.afterBattle(rec, save, result, ctx)
  Nuzlocke.record(rec)
  local lines = {}
  if result == "lose" and Nuzlocke.runOver(save) then
    rec.ended = ctx.now
    lines[1] = Nuzlocke.ENDED
    return lines
  end
  for _, f in ipairs(Nuzlocke.release(rec, save, ctx)) do
    lines[#lines + 1] = Nuzlocke.GONE:format(f.name)
  end
  -- No one left to fight (an empty party, or eggs only): a reserve.
  for _, mon in ipairs(save.party or {}) do
    if healthy(mon) then return lines end
  end
  local b, s = Nuzlocke.reserve(save)
  if b then
    local ok, mon = ctx.withdraw(save, b, s)
    if ok and mon then lines[#lines + 1] = Nuzlocke.JOINED:format(ctx.name(mon)) end
  end
  return lines
end

-- The Hall of Fame entered: true the first time (the run is complete).
function Nuzlocke.complete(rec, hallOfFame, now)
  if not hallOfFame or rec.completed or rec.ended then return false end
  rec.completed = now
  return true
end

-- ------------------------------------------------------------ the wiring
--
-- Seams (gen1recomp v0.4.7):
--   battle.started      the encounter's verdict, kept on the battle screen;
--   item.use            the refused ball (the hook runs for the battle's
--                       PACK; the Bug-Catching Contest's Park Ball too);
--   battle.ended        the releases, the reserve, the run's end;
--   map.entered         the completion (HallOfFame.hasEntered);
--   Patch.wrap          World:tickFrameClocks: the lines, once the
--                       overworld is settled;
--                       and the three nickname questions no hook skips:
--                       BattleState:askNickname (a catch; `catch.nickname`
--                       answers ask, skip or a name, and "open the naming
--                       screen without asking" is none of them),
--                       Specials.askNickname (givepoke, the starter, the
--                       contest) and World:askYesNo on the hatch's question.
--
-- deps: active() (the save's Nuzlocke on and not ended), record() (the
-- bucket's table), game(), Patch, log(fmt, ...).
function Nuzlocke.install(mod, deps)
  local Patch = deps.Patch
  local pending, showing = {}, false
  local function say(line) pending[#pending + 1] = line end

  local function data() local g = deps.game() return g and g.data or {} end
  local function speciesName(species)
    local def = data().pokemon and data().pokemon[species]
    return (def and def.name) or tostring(species)
  end
  local function monName(mon)
    if type(mon.nickname) == "string" and mon.nickname ~= "" then return mon.nickname end
    return speciesName(mon.species)
  end
  local function mapId()
    local g = deps.game()
    return g and g.world and g.world.map and g.world.map.id
  end

  local Breeding = require("src.core.gen2.Breeding")
  local function baseOf(species)
    local ok, base = pcall(Breeding.baseForm, data(), species)
    return ok and base or species
  end
  local function shiny(mon)
    if type(mon) ~= "table" then return false end
    if mon.shiny == true then return true end
    local ok, Mon = pcall(require, "src.battle.gen2.Mon")
    if not (ok and Mon.isShiny and mon.dvs) then return false end
    local ok2, yes = pcall(Mon.isShiny, mon.dvs, { species = mon.species, level = mon.level })
    return ok2 and yes == true
  end

  -- The encounter.
  mod.events:on("battle.started", function(p)
    local screen = p and p.battle
    if not (screen and p.kind == "wild" and not screen.tutorial and deps.active()) then return end
    local map = mapId()
    if Nuzlocke.excludedMap(map) then return end
    local enemy = screen.battle and screen.battle.enemy
    if not enemy then return end
    local g = deps.game()
    local save = g and g.save
    local caught = save and save.pokedex and save.pokedex.caught
    local rec = deps.record()
    screen.gleamingRunsVerdict = Nuzlocke.encounter(rec, map, enemy.species, shiny(enemy),
      Nuzlocke.owned(caught, enemy.species, baseOf))
    screen.gleamingRunsMap = map
    deps.log("encounter on %s: %s %s", map, tostring(enemy.species), screen.gleamingRunsVerdict)
  end)

  -- The ball refused: the line in the battle's box, nothing spent, no turn.
  mod.hooks:wrap("item.use", function(nextFn, g, screen, itemId, ...)
    local verdict = type(screen) == "table" and screen.gleamingRunsVerdict
    if verdict and screen.battle and screen.battle.wild and not Nuzlocke.mayCatch(verdict) and deps.active() then
      local items = data().items
      local def = items and items[itemId]
      if def and def.pocket == "BALL" then
        local first = deps.record().met[screen.gleamingRunsMap]
        screen.message = Nuzlocke.refusal(verdict, first ~= nil and speciesName(first) or nil)
        screen.messageTimer = Nuzlocke.REFUSAL_FRAMES
        screen.phase = "resolving"
        return
      end
    end
    return nextFn(g, screen, itemId, ...)
  end)

  -- The releases, the reserve, the end.
  mod.events:on("battle.ended", function(p)
    local screen = p and p.battle
    if not (screen and deps.active()) then return end
    if screen.link or screen.tutorial or (screen.battle and screen.battle.inBattleTowerBattle) then return end
    if Nuzlocke.excludedMap(mapId()) then return end
    local g = deps.game()
    local save = g and g.save
    if not save then return end
    local Boxes = require("src.core.gen2.Boxes")
    local Bag = require("src.inventory.Bag")
    local lines = Nuzlocke.afterBattle(deps.record(), save, p.result, {
      name = monName,
      now = os.time(),
      remove = function(s, slot) return Boxes.releaseFromParty(s, slot) end,
      withdraw = Boxes.withdraw,
      toBag = function(item) return Bag.add(save, item, 1, data()) end,
    })
    for _, line in ipairs(lines) do say(line) end
    if #lines > 0 then deps.log("after the battle (%s): %s", tostring(p.result), table.concat(lines, " / ")) end
  end)

  -- The Hall of Fame.
  mod.events:on("map.entered", function()
    if not deps.active() then return end
    local g = deps.game()
    local okH, HallOfFame = pcall(require, "src.core.gen2.HallOfFame")
    local hof = okH and HallOfFame.hasEntered and g and HallOfFame.hasEntered(g.save)
    if Nuzlocke.complete(deps.record(), hof, os.time()) then
      if deps.completed then deps.completed() end
      -- A HARDCORE run says its own line (src/Challenges.lua), once.
      if not (deps.quiet and deps.quiet()) then say(Nuzlocke.COMPLETED) end
    end
  end)

  local function reset() pending, showing = {}, false end
  mod.events:on("save.loaded", reset)
  mod.events:on("save.created", reset)
  mod.events:on("map.entered", function() showing = false end)

  -- One pending line each time the overworld is settled.
  local function settled(g)
    if type(g) ~= "table" or g.phase ~= "play" then return false end
    local world = g.world
    if not (world and world.map and world.player and world.showText) then return false end
    local stack = g.stack
    if stack and stack.top and g.overworld and stack:top() ~= g.overworld then return false end
    if world.battleActive or world.pendingWarp ~= nil then return false end
    if world.player.moving then return false end
    if world.acceptsMenuInput then return world:acceptsMenuInput() == true end
    return not (world.busy and world:busy())
  end
  -- World:tickFrameClocks runs every logic step whatever is on top (the
  -- `core.update` hook is skipped by scripted runs, so the drivers would
  -- never see a line).
  local World = require("src.world.gen2.World")
  Patch.wrap(World, "tickFrameClocks", "gleaming_runs.nuzlocke.lines", function(original, self, ...)
    local result = original(self, ...)
    local g = self.game
    if #pending > 0 and not showing and g and g.world == self and settled(g) then
      local line = table.remove(pending, 1)
      showing = true
      local ok, err = pcall(self.showText, self, line, function() showing = false end)
      if not ok then
        showing = false
        deps.log("a line was not shown: %s", tostring(err))
      end
    end
    return result
  end)

  -- Nicknames without the question.
  local BattleState = require("src.ui.gen2.BattleState")
  Patch.wrap(BattleState, "askNickname", "gleaming_runs.nuzlocke.catch", function(original, self, mon, ...)
    if mon and deps.active() then
      self.nicknameMon = mon
      return self:answerNickname(true)
    end
    return original(self, mon, ...)
  end)
  local Specials = require("src.script.gen2.Specials")
  Patch.wrap(Specials, "askNickname", "gleaming_runs.nuzlocke.gift", function(original, vm, mon, ...)
    local S = Specials.shared
    if not (mon and deps.active() and S and S.hooks and S.block) then return original(vm, mon, ...) end
    local h = S.hooks(vm)
    if not h.renameMon then return original(vm, mon, ...) end
    local name = S.block(vm, function(done) h.renameMon(mon, done, { blank = true }) end)
    if type(name) == "string" and name:gsub(" ", "") ~= "" then mon.nickname = name end
  end)
  Patch.wrap(World, "askYesNo", "gleaming_runs.nuzlocke.hatch", function(original, self, onChoose, ...)
    if onChoose and deps.active() and Nuzlocke.isHatchQuestion(self) then return onChoose(true) end
    return original(self, onChoose, ...)
  end)

  return { say = say, pending = function() return pending end }
end

-- Whether the world's last line is the hatch's nickname question
-- (_BreedAskNicknameText up to the name, as World:hatchEggs prints it).
function Nuzlocke.isHatchQuestion(world)
  local last = world and world.lastText
  if type(last) ~= "string" then return false end
  local ok, body = pcall(function()
    return require("src.core.gen2.CommonText").get(world.text, "_BreedAskNicknameText")
  end)
  local prefix = ok and type(body) == "string" and body:match("^(.-){STRBUF}")
  if not prefix or prefix == "" then return false end
  return last:sub(1, #prefix) == prefix
end

return Nuzlocke
