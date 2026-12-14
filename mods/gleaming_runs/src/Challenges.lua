-- The challenges (docs/dev/runs-plan.md, PR 3): Monotype, Solo, No Items
-- and Inverse, read from the save's rules (src/Rules.lua).  Gleaming
-- Crystal's rules (cart/runtime/challenge/Runs.lua), for the original
-- games:
--
--   * Monotype.  The starter is free.  After it, a wild Pokemon may be
--     caught only when its evolution line (any stage) has the TYPE; a ball
--     at another is refused, not spent and the turn not taken.  A gift, a
--     trade or a hatched Pokemon of another line goes to a box as soon as
--     the map is free ("<MON> went to the PC. MONOTYPE!"), and Bill's PC
--     refuses to WITHDRAW one.
--   * Solo.  The party's lead at the first battle is the solo.  In battle
--     only the solo may be sent out (the party list refuses the rest, and
--     Baton Pass, Whirlwind and Roar find nobody to bring in); the battle
--     is lost when it faints, whoever else stands; only the solo gets
--     experience.  Outside battle the party is free.  A solo released, or
--     left out of the party, makes the next battle's lead the solo.
--   * No Items.  In a trainer battle the bag's items are refused (held
--     items work).  HARDCORE counts as No Items too.
--   * Inverse.  Every battle but a link battle is fought on the inverse
--     chart: every x2 is x0.5, every x0.5 and x0 is x2.
--   * Hardcore (main.lua): No Items here, the Nuzlocke held on, BATTLE
--     STYLE held at SET and, with Gleaming Exp, LEVEL CAP held on until the
--     Nuzlocke ends.
--   A run that enters the Hall of Fame with its challenge on is marked in
--   `completed` ("Your MONOTYPE run is complete!").  A HARDCORE run whose
--   Nuzlocke ended is not; one that is complete marks both `hardcore` and
--   `nuzlocke`, with the HARDCORE line only.
--
-- The rules below read no engine module, so tests/challenges_test.lua runs
-- them alone; Challenges.install wires them into the game.
local Challenges = {}

Challenges.REFUSED_TYPE = "Only %s-type\nPOKéMON. MONOTYPE!"
Challenges.BOXED = "%s went to\nthe PC. MONOTYPE!"
Challenges.PC_REFUSED = "It is not\n%s-type."
Challenges.SOLO_REFUSED = "Only %s\nfights. SOLO!"
Challenges.NO_ITEMS = "No items in\ntrainer battles!"
Challenges.COMPLETED = "Your %s run\nis complete!"
Challenges.NAMES = { monotype = "MONOTYPE", solo = "SOLO", noItems = "NO ITEMS", hardcore = "HARDCORE",
  inverse = "INVERSE" }

-- ------------------------------------------------------------ identity

-- A Pokemon's identity across boxes, battles and evolutions, as the
-- engine compares them: its OT ID and its DVs.  nil for one without DVs.
function Challenges.id(mon)
  if type(mon) ~= "table" or type(mon.dvs) ~= "table" then return nil end
  local d = mon.dvs
  return ("%s:%d.%d.%d.%d"):format(tostring(mon.otId or 0), tonumber(d.attack) or 0, tonumber(d.defense) or 0,
    tonumber(d.speed) or 0, tonumber(d.special) or 0)
end

-- The index in `party` of the Pokemon whose identity is `id`, or nil.
function Challenges.find(party, id)
  if not id then return nil end
  for i, mon in ipairs(party or {}) do
    if Challenges.id(mon) == id then return i end
  end
  return nil
end

local function canFight(mon)
  return type(mon) == "table" and not mon.isEgg and (tonumber(mon.hp) or 0) > 0
end

-- ------------------------------------------------------------ Monotype

-- species -> { type -> true } over its whole evolution line, from the
-- game's species table (`evolutions[].into`, `types`).
function Challenges.families(pokemon)
  local parent = {}
  for id, def in pairs(pokemon or {}) do
    if type(def) == "table" then
      for _, row in ipairs(def.evolutions or {}) do
        if type(row) == "table" and row.into and row.into ~= id then parent[row.into] = parent[row.into] or id end
      end
    end
  end
  local function root(id)
    local seen = {}
    while parent[id] and not seen[id] do
      seen[id] = true
      id = parent[id]
    end
    return id
  end
  local lines = {}
  for id, def in pairs(pokemon or {}) do
    if type(def) == "table" then
      local r = root(id)
      lines[r] = lines[r] or {}
      lines[r][#lines[r] + 1] = id
    end
  end
  local out = {}
  for _, members in pairs(lines) do
    local types = {}
    for _, id in ipairs(members) do
      for _, t in ipairs(pokemon[id].types or {}) do types[t] = true end
    end
    for _, id in ipairs(members) do out[id] = types end
  end
  return out
end

-- Whether `mon` (a Pokemon or a species) fits a Monotype run of type `t`.
function Challenges.fits(mon, t, families, pokemon)
  local species = type(mon) == "table" and mon.species or mon
  local line = families and families[species]
  if line and line[t] then return true end
  local def = pokemon and pokemon[species]
  for _, x in ipairs((type(mon) == "table" and mon.types) or (def and def.types) or {}) do
    if x == t then return true end
  end
  return false
end

-- Monotype's sweep: the party's Pokemon that must go to a box (indexes,
-- last first), never the starter (`starterId`), never an Egg, and never
-- the last Pokemon in the party that is not an Egg.
function Challenges.offType(party, t, families, pokemon, starterId)
  local out = {}
  local keep = 0
  for _, mon in ipairs(party or {}) do
    if type(mon) == "table" and not mon.isEgg then keep = keep + 1 end
  end
  for i = #(party or {}), 1, -1 do
    local mon = party[i]
    if type(mon) == "table" and not mon.isEgg and Challenges.id(mon) ~= starterId
        and not Challenges.fits(mon, t, families, pokemon) and keep > 1 then
      out[#out + 1] = i
      keep = keep - 1
    end
  end
  return out
end

-- ------------------------------------------------------------ Solo

-- Battle.firstHealthy for the player's party on a Solo run: the solo's
-- index when it can fight, nil when it cannot (the battle is lost), and
-- false when the solo is not in this party (the engine's own answer).
function Challenges.soloFirstHealthy(party, soloId)
  local at = Challenges.find(party, soloId)
  if not at then return false end
  return canFight(party[at]) and at or nil
end

-- The recipients of one experience pass on a Solo run: only the solo, and
-- `halved` kept only when the solo holds the EXP.SHARE itself (another
-- holder is paid nothing, so the solo is not halved for it).  nil when the
-- solo gets nothing from this pass.
function Challenges.soloPass(party, recipients, halved, soloId)
  local at = Challenges.find(party, soloId)
  if not at then return recipients, halved end
  for _, index in ipairs(recipients or {}) do
    if index == at then
      local mon = party[at]
      return { at }, halved and mon.item == "EXP_SHARE" or false
    end
  end
  return nil
end

-- ------------------------------------------------------------ Inverse

Challenges.INVERTED = { [20] = 5, [5] = 20, [0] = 20 }

-- The inverse chart's rows from the game's (multipliers x10: 0, 5, 20).
-- Foresight's rows are in `rows` too and turn to x2 like the rest, so
-- Normal and Fighting hit Ghost super effectively, identified or not.
function Challenges.inverseRows(rows)
  local out, seen = {}, {}
  for _, row in ipairs(rows or {}) do
    local key = tostring(row.attacker) .. ">" .. tostring(row.defender)
    local m = Challenges.INVERTED[row.multiplier]
    if m and not seen[key] then
      seen[key] = true
      out[#out + 1] = { attacker = row.attacker, defender = row.defender, multiplier = m }
    end
  end
  return out
end

-- The game's type chart with the inverse rows, every other field read
-- through (names, types, battleRules).
function Challenges.inverseChart(chart)
  local rows = Challenges.inverseRows(chart and chart.matchups)
  return setmetatable({ matchups = rows, foresightMatchups = {} }, { __index = chart or {} })
end

-- ------------------------------------------------------------ the wiring

-- ctx: { mod, Rules, Patch, rules() (the save's, normalized, or nil) }.
function Challenges.install(ctx)
  local mod, Patch, Rules = ctx.mod, ctx.Patch, ctx.Rules
  local function on(kind) return Rules.on(ctx.rules(), kind) end
  local game
  local families
  local pending, showing = {}, false

  local function store(key)
    local v = mod.save and mod.save:get(key)
    return type(v) == "table" and v or nil
  end
  local function monType()
    local r = ctx.rules()
    return r and r.type or "NORMAL"
  end
  local function speciesName(mon)
    local def = game and game.data and game.data.pokemon and game.data.pokemon[mon.species]
    return mon.nickname or (def and def.name) or tostring(mon.species)
  end
  local function familiesNow()
    if not families and game and game.data and game.data.pokemon then
      families = Challenges.families(game.data.pokemon)
    end
    return families
  end

  mod.events:on("game.ready", function(p)
    game = p and p.game or game
    families = nil
  end)
  mod.events:on("save.loaded", function() pending, showing = {}, false end)
  mod.events:on("save.created", function() pending, showing = {}, false end)

  -- -------------------------------------------------------- Monotype

  local function starterId()
    local m = store("monotype") or {}
    return m.starter
  end

  -- The first Pokemon ever in the party is the starter; then the off-type
  -- ones go to a box, the current one first.
  local function sweep()
    local save = game and game.save
    if not (save and on("monotype") and familiesNow()) then return end
    local party = save.party or {}
    if #party == 0 then return end
    local m = store("monotype") or {}
    if not m.starter then
      m.starter = Challenges.id(party[1])
      mod.save:set("monotype", m)
    end
    local list = Challenges.offType(party, monType(), families, game.data.pokemon, m.starter)
    if #list == 0 then return end
    local Boxes = require("src.core.gen2.Boxes")
    for _, i in ipairs(list) do
      local mon = party[i]
      local order = { save.currentBox or 1 }
      for b = 1, Boxes.NUM_BOXES do
        if b ~= order[1] then order[#order + 1] = b end
      end
      for _, b in ipairs(order) do
        if not Boxes.isFull(save, b) then
          if Boxes.deposit(save, i, b, game.data) then
            pending[#pending + 1] = Challenges.BOXED:format(speciesName(mon))
          end
          break
        end
      end
    end
  end

  -- Is the overworld free for a line (no script, no menu, no text)?
  local function settled()
    local world = game and game.world
    if not (world and world.map and world.showText) then return false end
    if game.stack and game.stack:top() and game.stack:top() ~= game.overworld then return false end
    if world.busy and world:busy() then return false end
    if world.queuedScript then return false end
    return true
  end

  -- Each logic step (`input.step`, which drivers' runs raise too).
  mod.hooks:wrap("input.step", function(nextFn, g, dt)
    local result = nextFn(g, dt)
    game = game or g
    if game and game.save and ctx.rules() and settled() then
      local ok, err = pcall(sweep)
      if not ok and mod.log then mod.log:info("monotype sweep: %s", tostring(err)) end
      if #pending > 0 and not showing then
        local line = table.remove(pending, 1)
        showing = true
        game.world:showText(line, function() showing = false end)
      end
    end
    return result
  end)

  -- Bill's PC: an off-type Pokemon stays in its box.
  local Boxes = require("src.core.gen2.Boxes")
  Patch.wrap(Boxes, "canWithdraw", "gleaming_runs.monotype", function(original, save, boxIndex, slot, ...)
    if game and save == game.save and on("monotype") and familiesNow() then
      local mon = Boxes.box(save, boxIndex)[slot]
      if mon and not mon.isEgg and Challenges.id(mon) ~= starterId()
          and not Challenges.fits(mon, monType(), families, game.data.pokemon) then
        return false, Challenges.PC_REFUSED:format(monType())
      end
    end
    return original(save, boxIndex, slot, ...)
  end)

  -- -------------------------------------------------------- the bag

  -- `screen` is the battle screen (BattleState) for a use in battle.
  mod.hooks:wrap("item.use", function(nextFn, g, screen, itemId, ...)
    local battle = type(screen) == "table" and screen.battle
    if battle and not screen.tutorial and not battle.linkBattle and screen.refuseMenu then
      if not battle.wild and on("noItems") then
        screen:refuseMenu(Challenges.NO_ITEMS)
        return
      end
      local data = (g and g.data) or (game and game.data) or {}
      local def = data.items and data.items[itemId]
      if battle.wild and def and def.pocket == "BALL" and on("monotype") and familiesNow()
          and not Challenges.fits(battle.enemy, monType(), families, data.pokemon) then
        screen:refuseMenu(Challenges.REFUSED_TYPE:format(monType()))
        return
      end
    end
    return nextFn(g, screen, itemId, ...)
  end)

  -- -------------------------------------------------------- Solo

  local Battle = require("src.battle.gen2.Battle")
  local BattleState = require("src.ui.gen2.BattleState")

  local function soloId() return mod.save and mod.save:get("solo") or nil end
  local function soloBattle(battle)
    return battle and not battle.linkBattle and not battle.inBattleTowerBattle and on("solo")
  end

  -- The battle's start (the screen's notice, which knows the catching
  -- tutorial and a link): the solo stays the solo while it is in the
  -- party; otherwise the lead becomes it.  Inverse gives the battle the
  -- inverse chart (both notices; the first one sets it).
  mod.events:on("battle.started", function(p)
    local screen = p and p.battle
    local battle = screen
    if type(screen) == "table" and type(screen.battle) == "table" then
      battle = screen.battle
      if soloBattle(battle) and not screen.tutorial and not screen.link and battle.player
          and not Challenges.find(battle.party, soloId()) then
        mod.save:set("solo", Challenges.id(battle.player))
      end
    end
    if type(battle) ~= "table" then return end
    if on("inverse") and battle.data and not battle.gleamingRunsInverse then
      local data = battle.data
      local chart = Challenges.inverseChart(data.type_chart)
      battle.gleamingRunsInverse = true
      battle.data = setmetatable({}, { __index = function(_, k)
        if k == "type_chart" and not battle.linkBattle then return chart end
        return data[k]
      end, __newindex = data })
    end
  end)

  Patch.wrap(Battle, "firstHealthy", "gleaming_runs.solo", function(original, party, ...)
    if game and game.save and on("solo") then
      local answer = Challenges.soloFirstHealthy(party, soloId())
      if answer ~= false then return answer end
    end
    return original(party, ...)
  end)

  Patch.wrap(Battle, "giveExperiencePass", "gleaming_runs.solo",
    function(original, self, loser, def, recipients, count, halved, ...)
      if soloBattle(self) then
        local only, half = Challenges.soloPass(self.party, recipients, halved, soloId())
        if not only then return end
        return original(self, loser, def, only, count, half, ...)
      end
      return original(self, loser, def, recipients, count, halved, ...)
    end)

  -- Baton Pass and Whirlwind / Roar look for a healthy Pokemon on the
  -- player's bench: on a Solo run there is none.
  local unpack = table.unpack or unpack  -- luacheck: ignore
  local function benchless(self, fn, ...)
    local at = Challenges.find(self.party, soloId())
    if not at then return fn(...) end
    local kept = {}
    for i, mon in ipairs(self.party) do
      if i ~= at then kept[i], mon.hp = mon.hp, 0 end
    end
    local results = { pcall(fn, ...) }
    for i, hp in pairs(kept) do self.party[i].hp = hp end
    if not results[1] then error(results[2], 0) end
    return unpack(results, 2, table.maxn(results))
  end
  -- The handlers live in the effect records (Battle.moveEffectRecordFor:
  -- the loader's merged table first, the module's own after), each wrapped
  -- once, at the first battle.
  local SWITCHERS = {
    EFFECT_BATON_PASS = function(self, attacker) return attacker == self.player end,
    EFFECT_FORCE_SWITCH = function(self, _, defender) return defender == self.player end,
  }
  local function wrapSwitchers(data)
    for effect, mine in pairs(SWITCHERS) do
      for _, records in ipairs({ data and data.gen2MoveEffects or {}, Battle.MOVE_EFFECT_RECORDS }) do
        local record = records[effect]
        if type(record) == "table" and type(record.run) == "function" then
          Patch.wrap(record, "run", "gleaming_runs.solo", function(original, self, ...)
            if soloBattle(self) and mine(self, ...) then return benchless(self, original, self, ...) end
            return original(self, ...)
          end)
        end
      end
    end
  end
  mod.events:on("battle.started", function(p)
    local battle = p and p.battle
    if type(battle) == "table" and type(battle.battle) == "table" then battle = battle.battle end
    if type(battle) == "table" then pcall(wrapSwitchers, battle.data) end
  end)

  -- The party list in battle refuses every Pokemon but the solo.
  Patch.wrap(BattleState, "openParty", "gleaming_runs.solo", function(original, self, forced, ...)
    local opened = original(self, forced, ...)
    local list = self.game and self.game.stack and self.game.stack:top()
    if opened and type(list) == "table" and list.onChoose and soloBattle(self.battle) and not self.link then
      local choose = list.onChoose
      list.onChoose = function(index, mon, ...)
        local party = (self.battle and self.battle.party) or (self.save and self.save.party) or {}
        local at = Challenges.find(party, soloId())
        if at and mon ~= party[at] and not (type(mon) == "table" and mon.isEgg) and list.refuse then
          return list:refuse(Challenges.SOLO_REFUSED:format(speciesName(party[at])))
        end
        return choose(index, mon, ...)
      end
    end
    return opened
  end)

  -- -------------------------------------------------------- the HoF

  mod.events:on("map.entered", function()
    local r = ctx.rules()
    if not (r and r.challenge and r.challenge ~= "off" and game and game.save) then return end
    local okH, HallOfFame = pcall(require, "src.core.gen2.HallOfFame")
    if not (okH and HallOfFame.hasEntered(game.save)) then return end
    local done = mod.save:get("completed")
    done = type(done) == "table" and done or {}
    if done[r.challenge] then return end
    -- HARDCORE is a Nuzlocke too: a run whose Nuzlocke ended is not one.
    if r.challenge == "hardcore" and ctx.nuzlockeEnded and ctx.nuzlockeEnded() then return end
    done[r.challenge] = true
    mod.save:set("completed", done)
    pending[#pending + 1] = Challenges.COMPLETED:format(Challenges.NAMES[r.challenge] or r.challenge)
  end)

  return {
    sweep = sweep,
    families = familiesNow,
    pending = function() return pending end,
  }
end

return Challenges
