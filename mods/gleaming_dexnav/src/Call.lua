-- The DexNav's call (DEXNAV CALL): A on a species' card starts a wild
-- battle with it, by what is in front of the player.
--
--   the land    on foot, the grass or the floor of the time now
--   the water   surfing
--   a rod       surfing or facing water, with the rod in the bag (the
--               card only lists the bag's rods)
--   Headbutt    facing a Headbutt tree, with a party Pokemon that knows
--               it or Gleaming Comforts' TREE MALLET in the bag; a rare tree (Crystal's GetTreeScore) calls only the
--               set's rare species, any other tree its common ones
--   Rock Smash  facing a breakable rock, with a party Pokemon that knows it
--
-- A species that does not come out at this hour on that way is refused.
-- The battle is the engine's own wild battle (World:startBattle, as a
-- walked encounter's) at a level of the row's range at the time now: with
-- WILD SCALING the raised level and species the card shows.  The tree and
-- the rock are not shaken or smashed: the call goes straight to the battle.
-- refusal() is pure; front() and start() read and change the game.
local Call = {}

-- Why a call is refused, as the card's button says it.
Call.REFUSALS = {
  page = "Can't call here!",
  hour = "Not this hour!",
  water = "Face the water!",
  tree = "Face a tree!",
  rock = "Face a rock!",
  headbutt = "Need Headbutt!",
  rocksmash = "Need Rock Smash!",
  nottree = "Not on this tree!",
  party = "No one can fight!",
  unown = "Won't come out!",
  nothing = "Nothing came.",
  antenna = "Need Antenna!",
}
Call.LABEL = "A Call"

-- Gleaming Comforts' `treeMallet(save)` when that mod is installed (set by
-- main.lua on game.ready): the mallet in the bag counts as HEADBUTT.
Call.treeTool = nil

-- Why a call of `row` on `way` is refused, or nil.  ctx: {
--   canFight     a party Pokemon that is not fainted (nor an egg)
--   surfing, facingWater, facingTree, facingRock
--   headbutt, rockSmash   a party Pokemon may use the move
--   treeList     "rare" or "common": the list the tree in front rolls
--   lists        { common = { [species] = true }, rare = ... } of the
--                map's tree set
--   nowShare     the species' share on this way at the time now
--   antenna      false while Gleaming Unlocks keeps the call back
-- }
function Call.refusal(way, row, ctx)
  if not (way and row) then return "nothing" end
  -- Gleaming Unlocks' NAV ANTENNA (false only while that mod keeps it back).
  if ctx.antenna == false then return "antenna" end
  if not ctx.canFight then return "party" end
  local kind = way.way
  if kind == "land" then
    if ctx.surfing then return "page" end
  elseif kind == "surf" then
    if not ctx.surfing then return "page" end
  elseif way.item then
    if not (ctx.surfing or ctx.facingWater) then return "water" end
  elseif kind == "headbutt" then
    if not ctx.facingTree then return "tree" end
    if not ctx.headbutt then return "headbutt" end
    local lists = ctx.lists or {}
    local list = lists[ctx.treeList or "common"]
    if list and not list[row.species] then return "nottree" end
  elseif kind == "rocksmash" then
    if not ctx.facingRock then return "rock" end
    if not ctx.rockSmash then return "rocksmash" end
  else
    return "page"
  end
  if (ctx.nowShare or 0) <= 0 then return "hour" end
  return nil
end

-- The button: { label, ok }.
function Call.button(why)
  if why then return { label = Call.REFUSALS[why] or Call.REFUSALS.nothing, ok = false } end
  return { label = Call.LABEL, ok = true }
end

-- A level of the row's range: random(n) answers 0..n-1.
function Call.level(row, random)
  local lo, hi = row.min or row.max or 1, row.max or row.min or 1
  if hi < lo then lo, hi = hi, lo end
  random = random or function(n) return math.random(n) - 1 end
  return lo + random(hi - lo + 1)
end

-- The species of a tree set's two lists: { common = {...}, rare = {...} }.
function Call.treeLists(set)
  local out = { common = {}, rare = {} }
  for _, which in ipairs({ "common", "rare" }) do
    for _, e in ipairs(type(set) == "table" and set[which] or {}) do
      if e.species then out[which][e.species] = true end
    end
  end
  return out
end

-- ------------------------------------------------------------ the game

local function canFight(save)
  for _, mon in ipairs(save and save.party or {}) do
    if type(mon) == "table" and not mon.isEgg and not mon.egg and (mon.hp or 1) > 0 then return true end
  end
  return false
end

-- The tree and the rock in front (ctx: World:fieldContext's) into out.
local function trees(game, ctx, out)
  local Permissions = require("src.world.gen2.Permissions")
  local Encounter = require("src.battle.gen2.Encounter")
  local world, save = game.world, game.save
  local enc = game.data and game.data.gen2Encounters or world.encounters or {}
  local mapId = world.map.id
  local setName = Encounter.treeSet(enc, mapId)
  local set = setName and enc.treeSets and enc.treeSets[setName]
  if set and Permissions.isHeadbuttTree(ctx.facingColl) then
    out.facingTree = true
    local otId = save and save.player and save.player.id or 0
    local score = Encounter.treeScore(ctx.facingX, ctx.facingY, otId)
    out.treeList = score == Encounter.TREEMON_SCORE_RARE and "rare" or "common"
    out.lists = Call.treeLists(set)
  end
  local def = ctx.facingObject and ctx.facingObject.def
  out.facingRock = def ~= nil and def.movement == Call.SMASHABLE_ROCK and enc.rocks ~= nil
    and enc.rocks[mapId] ~= nil
end

-- SPRITEMOVEDATA_SMASHABLE_ROCK (constants/map_object_constants.asm).
Call.SMASHABLE_ROCK = 0x18

-- What is in front of the player, as refusal() reads it.
function Call.front(game)
  local world = game and game.world
  local out = { canFight = canFight(game and game.save) }
  if not (world and world.player and world.map and world.fieldContext) then return out end
  local okS, FieldMoves = pcall(require, "src.world.gen2.FieldMoves")
  if okS and FieldMoves.isSurfing then out.surfing = FieldMoves.isSurfing(world.playerState) == true end
  local ok, ctx = pcall(world.fieldContext, world)
  if not (ok and type(ctx) == "table") then return out end
  local Permissions = require("src.world.gen2.Permissions")
  out.facingWater = ctx.facingColl ~= nil and Permissions.surfable(ctx.facingColl) == "water"
  trees(game, ctx, out)
  if world.partyMoveUser then
    out.headbutt = world:partyMoveUser("HEADBUTT") ~= nil
    out.rockSmash = world:partyMoveUser("ROCK_SMASH") ~= nil
  end
  if not out.headbutt and Call.treeTool then
    local okT, held = pcall(Call.treeTool, game.save)
    out.headbutt = okT and held == true
  end
  return out
end

-- Pops the DexNav and START down to the overworld; answers it.
function Call.closeMenus(game)
  local stack = game and game.stack
  if not stack then return nil end
  for _ = 1, 8 do
    local top = stack:top()
    if not top or top == game.world or top.isOverworld then return top end
    stack:pop()
  end
  return stack:top()
end

-- The battle: true, or false and the reason.
function Call.start(game, species, level)
  local world = game and game.world
  local save = game and game.save
  if not (world and save and species) then return false, "nothing" end
  local Mon = require("src.battle.gen2.Mon")
  local opts = { wild = true }
  local okU, Unown = pcall(require, "src.core.gen2.Unown")
  if okU and Unown and species == Unown.SPECIES then
    local flags = world.unownUnlockFlags and world:unownUnlockFlags()
    if not (flags and Unown.anyUnlocked(flags)) then return false, "unown" end
    opts.dvs = Unown.wildDVs(flags, Mon.randomDVs)
  end
  local wild = Mon.new(game.data, species, level, opts)
  if not wild then return false, "nothing" end
  local ow = Call.closeMenus(game)
  save.pokedex = save.pokedex or { seen = {}, caught = {} }
  save.pokedex.seen = save.pokedex.seen or {}
  save.pokedex.seen[species] = true
  local target = (ow and ow.startBattle and ow) or world
  if target:startBattle({ wild = wild }) == false then return false, "nothing" end
  return true
end

return Call
