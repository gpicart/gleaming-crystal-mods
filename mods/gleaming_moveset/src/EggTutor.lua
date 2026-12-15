-- The egg-move tutor (docs/dev/helpers-plan.md, gleaming_moveset PR 2): a
-- person in the Day-Care's house on Route 34, by the PC (the owner's pick
-- from the picture), teaches a party Pokemon one of its line's egg moves
-- for ¥3,000 a move (Gleaming Comforts' price: half with CASUAL).
--
-- The moves are the `eggMoves` of the line's first stage in the game's data
-- (what MOVESETS put there: Gleaming's egg lists, or Crystal's), minus the
-- ones the Pokemon knows, and the ones too strong for the player's Johto
-- badges (Gleaming Crystal's power rule, Places.powerCap, as the mod's TMs
-- and tutors: 60 at most below five, 80 below eight; gpicart 2026-12-15):
-- they show up as the badges come.  B on the move list goes back to the party; the
-- money is taken only when a move is learned.
--
-- The same flow is exported (`eggTutor`): Gleaming House's Tutor Master
-- runs it free as its EGG MOVE row.
local here = (...):gsub("EggTutor$", "")
local EggLists = require(here .. "EggLists")
local ListBox = require(here .. "ListBox")
local Places = require(here .. "Places")

local EggTutor = {}

EggTutor.PRICE = 3000
EggTutor.TALK = "gleaming_moveset:egg_tutor"
EggTutor.MAP = "DAY_CARE"
EggTutor.X, EggTutor.Y = 7, 4
EggTutor.STANDING_DOWN = 6
EggTutor.TAG = "egg_tutor"
EggTutor.SCRIPT = "gleaming_moveset:egg_tutor"

EggTutor.TEXT = {
  hello = "I remember every\nmove a POKéMON\vcan learn as an\vEGG.\fI'll teach one\nfor ¥{PRICE}.",
  which = "Which POKéMON?",
  egg = "An EGG can't\nlearn moves yet!",
  none = "{NAME} has no\nEGG moves left\vto learn.",
  strong = "{NAME}'s other\nEGG moves are too\vstrong for now.\fWin more BADGES\nand I'll teach\vthem!",
  more = "Stronger moves\nneed more BADGES.",
  move = "Which move?",
  confirm = "Teach {MOVE}\nfor ¥{PRICE}?",
  poor = "You don't have\nenough money.",
  taught = "Use it well!",
  bye = "Come back any\ntime you like!",
}

-- "¥3,000"'s digits.
function EggTutor.thousands(n)
  local s = tostring(math.floor(n))
  return (s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end

-- A line with {PRICE}, {NAME} and {MOVE} filled in.
function EggTutor.line(key, fill)
  local text = EggTutor.TEXT[key] or key
  for k, v in pairs(fill or {}) do text = text:gsub("{" .. k .. "}", (tostring(v):gsub("%%", "%%%%"))) end
  return text
end

-- The egg moves `mon` can be taught: its line's first stage's `eggMoves`,
-- in that list's order, each once, without the ones it knows or the game
-- lacks.  An Egg gets none.  `cap`: the most power a move may have (nil:
-- any); second value, how many were left out for it.
function EggTutor.movesFor(data, mon, cap)
  if type(mon) ~= "table" or mon.isEgg or mon.egg then return {}, 0 end
  local pokemon = data and data.pokemon
  if type(pokemon) ~= "table" then return {}, 0 end
  local first = EggLists.firstStage(pokemon, mon.species)
  local def = pokemon[first]
  local known = {}
  for _, m in ipairs(mon.moves or {}) do
    local id = type(m) == "table" and m.id or m
    if id then known[id] = true end
  end
  local out, held = {}, 0
  for _, move in ipairs((type(def) == "table" and def.eggMoves) or {}) do
    if not known[move] and data.moves and data.moves[move] then
      known[move] = true
      if cap and Places.power(data, move) > cap then
        held = held + 1
      else
        out[#out + 1] = move
      end
    end
  end
  return out, held
end

-- ------------------------------------------------------------ the map

-- The script: the mod command between opentext and closetext.
function EggTutor.script()
  return {
    { op = "faceplayer" },
    { op = "opentext" },
    { op = "modcommand", verb = EggTutor.TALK, args = {} },
    { op = "closetext" },
    { op = "end" },
  }
end

-- Puts the tutor (in the tutors' sprite `sprite`) on the Day-Care's house
-- and its script in the game's pool; a second run adds nothing.
function EggTutor.apply(data, sprite)
  local maps = data and data.gen2Maps
  local def = type(maps) == "table" and maps[EggTutor.MAP]
  if type(def) ~= "table" then return false end
  data.gen2Scripts = data.gen2Scripts or {}
  data.gen2Scripts[EggTutor.SCRIPT] = EggTutor.script()
  def.objects = def.objects or {}
  local n = 0
  for _, o in ipairs(def.objects) do
    if o.gleamingMoveset == EggTutor.TAG then return true end
    if (o.index or 0) > n then n = o.index end
  end
  table.insert(def.objects, {
    type = 0, sprite = sprite, movement = EggTutor.STANDING_DOWN,
    x = EggTutor.X, y = EggTutor.Y, radius = { x = 0, y = 0 }, hours = { -1, -1 },
    palette = 0, sight = 0, eventFlag = 0xFFFF, scriptKey = EggTutor.SCRIPT,
    index = n + 1, gleamingMoveset = EggTutor.TAG,
  })
  return true
end

-- ------------------------------------------------------------ the talk

-- The power cap `deps.cap()` answers now, nil for none.
function EggTutor.capOf(deps)
  local cap = deps.cap and deps.cap() or nil
  if cap == math.huge then return nil end
  return cap
end

-- The flow from a script's mod command, inside an open text box.
--   deps: game, S (the engine's Specials.shared), price(n) (n as the player
--         pays it now), cap() (the most power a move may have now; nil or
--         no cap(): any)
--   opts: price (0: free, no hello and no question), hello (false: skip it)
-- Answers the move taught, or nil.
function EggTutor.run(deps, vm, opts)
  opts = opts or {}
  local g, S = deps.game, deps.S
  if not (vm and g and S) then return nil end
  local data = g.data or {}
  local cap = EggTutor.capOf(deps)
  local base = opts.price == nil and EggTutor.PRICE or opts.price
  local price = base > 0 and deps.price and deps.price(base) or base
  local player = g.save and g.save.player
  local function money() return player and tonumber(player.money) or 0 end
  local function moveName(move)
    local def = data.moves and data.moves[move]
    return def and def.name or move
  end

  -- The move chosen for `mon`: nil on B (back to the party), false to stop.
  local function choose(mon)
    local moves, held = EggTutor.movesFor(data, mon, cap)
    if #moves == 0 then
      local def = data.pokemon and data.pokemon[mon.species]
      vm:showRaw(EggTutor.line(held > 0 and "strong" or "none",
        { NAME = mon.nickname or (def and def.name) or mon.species }))
      return nil
    end
    local labels = {}
    for i, move in ipairs(moves) do labels[i] = moveName(move) end
    local move = moves[ListBox.ask(g, S, vm, EggTutor.TEXT.move, labels, { money = price > 0 and money or nil })]
    if not move or price == 0 then return move end
    S.showRawHeld(vm, EggTutor.line("confirm", { MOVE = moveName(move), PRICE = EggTutor.thousands(price) }))
    if not coroutine.yield({ kind = "yesorno" }) then return nil end
    if money() < price then
      vm:showRaw(EggTutor.TEXT.poor)
      return false
    end
    return move
  end

  if opts.hello ~= false and price > 0 then
    vm:showRaw(EggTutor.line("hello", { PRICE = EggTutor.thousands(price) }))
    if cap then vm:showRaw(EggTutor.TEXT.more) end
  end
  while true do
    vm:showRaw(EggTutor.TEXT.which)
    local _, mon = S.selectMon(vm, "choose")
    if not mon then break end
    if mon.isEgg or mon.egg then
      vm:showRaw(EggTutor.TEXT.egg)
    else
      local move = choose(mon)
      if move == false then break end
      if move and S.block(vm, function(done)
        g:learnMoveOn(mon, move, function(ok) done(ok and true or false) end)
      end) then
        if price > 0 and player then player.money = math.max(0, money() - price) end
        vm:showRaw(EggTutor.TEXT.taught)
        return move
      end
    end
  end
  vm:showRaw(EggTutor.TEXT.bye)
  return nil
end

return EggTutor
