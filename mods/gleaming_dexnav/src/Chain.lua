-- The DexNav's chain (DEXNAV CHAIN): beating or catching the same species
-- in a row makes the next one of it better.
--
--   * a wild battle against the chain's species that ends with a catch or a
--     knock-out adds one; the same against another species starts a new
--     chain of that species at 1.  Any wild battle counts, not only the
--     DexNav's calls;
--   * running away, the wild Pokemon fleeing, a loss or a draw ends it, and
--     so does entering another map;
--   * the next wild Pokemon of the chained species, when its battle starts:
--       from 5    one DV at 15 (Attack, Defense, Speed or Special),
--       from 10   two,
--       from 20   three, and one of its egg moves in place of its fourth
--                 move (one it does not know),
--     and 1 + count / 10 tries at a shiny (at most 8) instead of one.  In
--     Crystal a shiny is its DVs (Defense, Speed and Special 10): a shiny
--     keeps them, and only its Attack can go to 15.  With Gleaming Shiny
--     each extra try also takes SHINY ODDS' roll.
--
-- With Gleaming IVs the Pokemon is on IVs: the steps raise IVs to 31 (any
-- of the six), a shiny is the mod's mark (its IVs stay), and Unown takes
-- part too, its letter being kept apart.
--
-- Gleaming's hidden ability step has no meaning in Crystal and is left
-- out.  The chain is { species, count, map } in the mod's save data.
-- Everything here is pure but install(), which main.lua calls.
local Chain = {}

Chain.MAX_COUNT = 999
Chain.MAX_SHINY_TRIES = 8
Chain.MAX_DV = 15
Chain.SHINY_DV = 10
Chain.SHINY_ATTACK = { 2, 3, 6, 7, 10, 11, 14, 15 }
Chain.CRYSTAL_ODDS = 8192
Chain.DVS = { "attack", "defense", "speed", "special" }
Chain.STEPS = {
  { from = 20, perfect = 3, eggMove = true },
  { from = 10, perfect = 2 },
  { from = 5, perfect = 1 },
}
-- The card's pills: the rewards and the count that lights each.  A pill
-- with `n` names how many DVs (IVs with Gleaming IVs) go up.
Chain.PILLS = {
  { n = 1, from = 5 }, { n = 2, from = 10 },
  { n = 3, from = 20 }, { label = "Egg", from = 20 },
}

-- A chain worth showing: { species, count >= 1 }, or nil.
function Chain.valid(chain)
  if type(chain) == "table" and chain.species and (tonumber(chain.count) or 0) > 0 then return chain end
  return nil
end

-- The chain after a wild battle's end.  result: the battle's outcome
-- ("win" a knock-out, "caught", "run", "fled", "lose", "draw").
function Chain.afterBattle(chain, species, result, map)
  chain = Chain.valid(chain)
  if not species then return chain end
  if result ~= "win" and result ~= "caught" then return nil end
  if chain and chain.species == species then
    return { species = species, count = math.min(Chain.MAX_COUNT, chain.count + 1), map = map or chain.map }
  end
  return { species = species, count = 1, map = map }
end

-- The chain after entering `map`: another map ends it.
function Chain.afterMap(chain, map)
  chain = Chain.valid(chain)
  if chain and chain.map ~= nil and map ~= nil and chain.map ~= map then return nil end
  return chain
end

-- What a count gives: { perfect, eggMove, shinyTries }.
function Chain.bonuses(count)
  count = tonumber(count) or 0
  local out = { perfect = 0, eggMove = false,
    shinyTries = math.min(Chain.MAX_SHINY_TRIES, 1 + math.floor(count / 10)) }
  for _, step in ipairs(Chain.STEPS) do
    if count >= step.from then
      out.perfect, out.eggMove = step.perfect, step.eggMove or false
      break
    end
  end
  return out
end

-- Whether Crystal's DVs make a shiny.
function Chain.isShiny(dvs)
  if type(dvs) ~= "table" or dvs.defense ~= Chain.SHINY_DV or dvs.speed ~= Chain.SHINY_DV
    or dvs.special ~= Chain.SHINY_DV then return false end
  for _, a in ipairs(Chain.SHINY_ATTACK) do if dvs.attack == a then return true end end
  return false
end

-- Crystal's shiny DVs into `dvs` (random(n): 0..n-1).
function Chain.makeShiny(dvs, random)
  dvs.attack = Chain.SHINY_ATTACK[random(#Chain.SHINY_ATTACK) + 1]
  dvs.defense, dvs.speed, dvs.special = Chain.SHINY_DV, Chain.SHINY_DV, Chain.SHINY_DV
  return dvs
end

-- `perfect` DVs below 15 set to 15, picked at random; a shiny's only its
-- Attack.  Changes `dvs` in place; answers how many it raised.
function Chain.raiseDVs(dvs, perfect, random)
  local open = {}
  local shiny = Chain.isShiny(dvs)
  for _, key in ipairs(Chain.DVS) do
    if (tonumber(dvs[key]) or 0) < Chain.MAX_DV and (not shiny or key == "attack") then open[#open + 1] = key end
  end
  local n = 0
  for _ = 1, perfect or 0 do
    if #open == 0 then break end
    local i = random(#open) + 1
    dvs[open[i]] = Chain.MAX_DV
    table.remove(open, i)
    n = n + 1
  end
  return n
end

-- One of `eggMoves` the mon does not know, in place of its fourth move (or
-- after its last).  moves: the game's move records (pp).  Answers its id.
function Chain.addEggMove(mon, eggMoves, moves, random)
  local known = {}
  for _, m in ipairs(mon.moves or {}) do known[type(m) == "table" and m.id or m] = true end
  local open = {}
  for _, id in ipairs(eggMoves or {}) do
    if not known[id] and (moves == nil or moves[id] ~= nil) then open[#open + 1] = id end
  end
  if #open == 0 then return nil end
  local id = open[random(#open) + 1]
  local def = moves and moves[id]
  local pp = def and tonumber(def.pp) or 10
  mon.moves = mon.moves or {}
  mon.moves[math.min(#mon.moves + 1, 4)] = { id = id, pp = pp, maxPp = pp }
  return id
end

-- `perfect` IVs below 31 set to 31, picked at random among the six
-- (Gleaming IVs' exports `ivs`).  Answers how many it raised.
function Chain.raiseIVs(mon, perfect, random, ivs)
  local have = ivs.get(mon)
  local open = {}
  for _, key in ipairs(ivs.ORDER) do
    if (tonumber(have[key]) or 0) < ivs.MAX then open[#open + 1] = key end
  end
  local n = 0
  for _ = 1, perfect or 0 do
    if #open == 0 then break end
    local i = random(#open) + 1
    have[open[i]] = ivs.MAX
    table.remove(open, i)
    n = n + 1
  end
  if n > 0 then ivs.set(mon, have) end
  return n
end

-- The bonuses on a wild `mon` about to be fought.  ctx: { random (0..n-1),
-- extraShiny (fn(mon) -> true when another mod's roll made it shiny, or
-- nil), refresh (fn(mon): its stats again from its DVs), eggMoves, moves,
-- ivs (Gleaming IVs' exports, or nil) }.
-- Answers what it did: { shiny, raised, eggMove }.
function Chain.bless(mon, b, ctx)
  local done = { shiny = false, raised = 0 }
  if type(mon) ~= "table" or not b then return done end
  local random = ctx.random
  mon.dvs = mon.dvs or {}
  local dvs = mon.dvs
  local ivs = ctx.ivs
  local onIvs = type(ivs) == "table" and type(ivs.isIvs) == "function" and ivs.isIvs(dvs) == true
  local wasShiny
  if onIvs then wasShiny = ivs.isShiny(mon) else wasShiny = Chain.isShiny(dvs) end
  -- Unown's letter is its DVs: its shiny tries are left to the game (not on
  -- IVs, where the letter is kept apart).
  if not wasShiny and (onIvs or mon.species ~= "UNOWN") then
    for _ = 2, b.shinyTries do
      if random(Chain.CRYSTAL_ODDS) == 0 then
        if onIvs then ivs.setShiny(mon, true) else Chain.makeShiny(dvs, random) end
        done.shiny = true
        break
      end
      if ctx.extraShiny and ctx.extraShiny(mon) then
        done.shiny = true
        break
      end
    end
  end
  if onIvs then
    done.raised = Chain.raiseIVs(mon, b.perfect, random, ivs)
  elseif mon.species ~= "UNOWN" then
    done.raised = Chain.raiseDVs(dvs, b.perfect, random)
  end
  if done.shiny or done.raised > 0 then
    if onIvs then
      mon.shiny = ivs.isShiny(mon) or mon.shiny
    else
      mon.shiny = Chain.isShiny(dvs) or mon.shiny
    end
    if ctx.refresh then ctx.refresh(mon) end
  end
  if b.eggMove then done.eggMove = Chain.addEggMove(mon, ctx.eggMoves, ctx.moves, random) end
  return done
end

-- The card's row for a count: { text, pills = { { label, lit } } }.
-- `unit`: "IV" with Gleaming IVs, else "DV".
function Chain.row(count, unit)
  local pills = {}
  for i, p in ipairs(Chain.PILLS) do
    pills[i] = { label = p.label or (p.n .. " " .. (unit or "DV")), lit = count >= p.from }
  end
  return { text = "Chain x" .. tostring(count), pills = pills }
end

-- ------------------------------------------------------------ the game

-- The listeners.  deps: { on() (DEXNAV CHAIN), get(), set(chain), game(),
-- extraShiny (fn or nil), random (0..n-1), ivs (fn -> Gleaming IVs' exports
-- or nil) }.
function Chain.install(mod, deps)
  local Mon = require("src.battle.gen2.Mon")
  local Battle = require("src.battle.gen2.Battle")
  local SKIP = { [Battle.BATTLETYPE_TUTORIAL or -1] = true, [Battle.BATTLETYPE_FORCESHINY or -2] = true }
  local blessed = setmetatable({}, { __mode = "k" })
  local ended = setmetatable({}, { __mode = "k" })
  Chain.last = nil

  mod.events:on("battle.started", function(p)
    if not deps.on() or type(p) ~= "table" or p.kind ~= "wild" then return end
    local b = p.battle
    local mon = type(b) == "table" and b.enemy
    if type(mon) ~= "table" or blessed[mon] or SKIP[b.battleType] or b.roaming then return end
    blessed[mon] = true
    local chain = Chain.valid(deps.get())
    if not (chain and chain.species == mon.species) then return end
    local game = deps.game()
    local data = game and game.data or {}
    local def = data.pokemon and data.pokemon[mon.species]
    local full = mon.hp == nil or mon.maxHp == nil or mon.hp >= mon.maxHp
    Chain.last = Chain.bless(mon, Chain.bonuses(chain.count), {
      random = deps.random, extraShiny = deps.extraShiny, eggMoves = def and def.eggMoves, moves = data.moves,
      ivs = deps.ivs and deps.ivs(),
      refresh = function(m)
        m.dvs.hp = Mon.hpDV(m.dvs)
        Mon.refreshStats(m, data)
        if full then m.hp = m.maxHp end
      end,
    })
    Chain.last.species, Chain.last.count = mon.species, chain.count
  end)

  mod.events:on("battle.ended", function(p)
    local core = type(p) == "table" and p.battle
    if not (deps.on() and type(core) == "table" and core.wild) or ended[core] then return end
    ended[core] = true
    local game = deps.game()
    local map = game and game.world and game.world.map and game.world.map.id
    local enemy = core.enemy
    deps.set(Chain.afterBattle(deps.get(), enemy and enemy.species, p.result or core.outcome, map))
  end)

  mod.events:on("map.entered", function(p)
    local chain = Chain.valid(deps.get())
    if chain and Chain.afterMap(chain, p and p.mapId) == nil then deps.set(nil) end
  end)
end

return Chain
