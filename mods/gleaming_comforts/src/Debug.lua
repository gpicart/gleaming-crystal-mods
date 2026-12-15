-- Gleaming Comforts' rows in the debug menu (gleaming_debug, a development
-- tool; docs/dev/options-plan.md, gleaming_comforts PR 8).  Only used when
-- that mod is installed: main.lua asks `mod.find("gleaming_debug")` when the
-- game is ready and hands its exports here.  Nothing here runs in a game
-- without it.
--
-- On the Mods page, in the Comforts tab, under the mod's rows (the debug
-- menu lists those itself):
--
--   Repel: 1 step left  the Repel's steps set to 1, a Repel put in the bag
--                       when it has none: the next step asks REPEL AGAIN's
--                       question
--   Autosave now        writes an autosave at once (AUTOSAVE's own write,
--                       so an unchanged game is not written twice); the
--                       value is how many are kept and the newest's time
--   Fight a boss        the 24 bosses RETRY BOSSES knows, each through the
--                       debug menu's own trainer battle; lose it to see
--                       "Try again?"
--   Fill the party      Rattata at level 5 until the party holds six
--   Gift a Pokemon      an Eevee at level 5 through Crystal's `givepoke`
--                       (World:givePoke), as a script's gift: with a full
--                       party and GIFTS TO PC on, it goes to the box (with
--                       it off, nothing is given: Crystal's scripts never
--                       give to a full party)
--   Give the HMs        the seven HMs and Rock Smash's TM, the machines
--                       FREE HMS reads in the bag
--   Next ball critical  the next ball thrown (CRITICAL CATCH on, not a
--                       Master Ball) is a critical capture; the value is
--                       the species caught and the factor they give
--   Tree Mallet         puts the TREE MALLET in the bag, or takes it out
--   Trade items         one of each TRADE EVOS item and a Rare Candy in the
--                       bag; the value says whether TRADE EVOS is on
--   Kadabra a level short  a Kadabra one level short of TRADE EVOS' level
--                       joins the party (the Rare Candy then evolves it)
--   Last item           what SELECT repeats in a battle (LAST ITEM)
--   Nurse list          whether QUICK HEAL's short list is in place
local Debug = {}

Debug.ID = "gleaming_comforts"
Debug.TITLE = "Comforts"
Debug.PARTY_SIZE = 6
Debug.FILLER = "RATTATA"
Debug.GIFT = "EEVEE"
Debug.LEVEL = 5
Debug.REPEL = "REPEL"

-- Crystal's trainer classes RETRY BOSSES asks "Try again?" for, in the
-- order the list shows them (Retry.BOSSES is a set).
Debug.BOSSES = {
  "FALKNER", "BUGSY", "WHITNEY", "MORTY", "CHUCK", "JASMINE", "PRYCE", "CLAIR",
  "WILL", "KOGA", "BRUNO", "KAREN", "CHAMPION",
  "BROCK", "MISTY", "LT_SURGE", "ERIKA", "JANINE", "SABRINA", "BLAINE", "BLUE",
  "RIVAL1", "RIVAL2", "RED",
}

-- The machines FREE HMS reads (its own FreeHms.ITEMS when it is there).
Debug.MACHINES = {
  "HM_CUT", "HM_FLY", "HM_SURF", "HM_STRENGTH", "HM_FLASH", "HM_WHIRLPOOL", "HM_WATERFALL",
  "TM_ROCK_SMASH",
}

-- ------------------------------------------------------------ pure

-- "ON 232 x2.5" / "off 40 x0.5": the forced ball and the caught species.
function Debug.criticalText(CC, save)
  if not CC then return "-" end
  local n = CC.caughtCount(save)
  return ("%s %d x%s"):format(CC.forceNext and "ON" or "off", n, tostring(CC.factor(n)))
end

-- "LT_SURGE" -> "Lt Surge".
function Debug.pretty(text)
  text = tostring(text or "?"):gsub("_", " ")
  return (text:gsub("[^%s]+", function(w)
    if not w:match("%a") then return w end
    return w:sub(1, 1):upper() .. w:sub(2):lower()
  end))
end

local NAMES = {
  CHAMPION = "Lance", RIVAL1 = "Rival 1", RIVAL2 = "Rival 2", LT_SURGE = "Lt. Surge",
}

function Debug.bossName(class)
  return NAMES[class] or Debug.pretty(class)
end

-- "Johto 3", "Elite 2", "Kanto 5", "" (the list's right column).
function Debug.bossGroup(index)
  if index <= 8 then return "Johto " .. index end
  if index <= 13 then return "League " .. (index - 8) end
  if index <= 21 then return "Kanto " .. (index - 13) end
  return ""
end

-- The bosses that are still bosses for RETRY BOSSES: `bosses` is its set
-- (Retry.BOSSES), or nil for every one of Debug.BOSSES.
function Debug.bossList(bosses)
  local out = {}
  for i, class in ipairs(Debug.BOSSES) do
    if not bosses or bosses[class] then
      out[#out + 1] = { class = class, label = Debug.bossName(class), value = Debug.bossGroup(i) }
    end
  end
  return out
end

-- "steps 12", "steps 0".
function Debug.repelText(save)
  return ("steps %d"):format(tonumber(save and save.repelSteps) or 0)
end

-- How many autosaves are kept and the newest's time: "2 kept  10:42",
-- "none".  `stamps` is Autosave's key -> stamp (false: empty).
function Debug.autosaveText(stamps, clock)
  clock = clock or function(t) return os.date("%H:%M", t) end
  local n, newest = 0, nil
  for _, stamp in pairs(stamps or {}) do
    if type(stamp) == "table" then
      n = n + 1
      local t = tonumber(stamp.time)
      if t and (not newest or t > newest) then newest = t end
    end
  end
  if n == 0 then return "none" end
  return ("%d kept  %s"):format(n, newest and clock(newest) or "?")
end

-- "party 4/6".
function Debug.partyText(save)
  local party = save and save.party or {}
  return ("party %d/%d"):format(#party, Debug.PARTY_SIZE)
end

-- "5 of 8": the machines the bag holds.
function Debug.machinesText(save, machines)
  local have = 0
  local inv = save and save.inventory or {}
  for _, id in ipairs(machines) do
    if (inv[id] or 0) > 0 then have = have + 1 end
  end
  return ("%d of %d"):format(have, #machines)
end

-- "Potion", "none".
function Debug.itemText(data, id)
  if not id then return "none" end
  local def = data and data.items and data.items[id]
  local name = type(def) == "table" and def.name or id
  return Debug.pretty(name)
end

-- ------------------------------------------------------------ the page

-- `deps` = { Mon, Bag, auto (the Autosave instance), autosaveNow(game),
-- lastBattleItem(), quickHealReady(), giftsToPc() (GIFTS TO PC there and
-- on), Retry (optional), FreeHms (optional) }.
function Debug.register(api, deps)
  local machines = Debug.MACHINES
  if deps.FreeHms and type(deps.FreeHms.ITEMS) == "table" then
    machines = {}
    for _, id in pairs(deps.FreeHms.ITEMS) do machines[#machines + 1] = id end
    table.sort(machines)
  end

  local function stamps(game)
    local auto = deps.auto
    if not auto then return nil end
    if not auto.stamps and auto.nextKey and game then pcall(auto.nextKey, auto, game) end
    return auto.stamps
  end

  local function repel(ctx)
    local game = ctx.game
    local save = game and game.save
    if not save then return ctx.say("No game") end
    ctx.touch()
    local inv = save.inventory or {}
    local hasOne = false
    for _, id in ipairs({ "REPEL", "SUPER_REPEL", "MAX_REPEL" }) do
      if (inv[id] or 0) > 0 then hasOne = true end
    end
    if not hasOne and deps.Bag then deps.Bag.add(save, Debug.REPEL, 1, game.data) end
    save.repelSteps = 1
    ctx.say("Repel: 1 step, walk one")
  end

  local function autosave(ctx)
    local game = ctx.game
    if not game then return ctx.say("No game") end
    local written = deps.autosaveNow(game)
    if written then
      local last = deps.auto and deps.auto.last
      local key = tostring(last and last.key or "?"):gsub("^autosave%-", "")
      ctx.say("Autosave written (slot " .. key:upper() .. ")")
    elseif deps.auto and not deps.auto:allowed(game) then
      ctx.say("Not here (row OFF or no-autosave map)")
    else
      ctx.say("Nothing changed since the last")
    end
  end

  local openBosses = function(ctx)
    return api.list({
      title = "Fight a boss", hint = "A Fight   B Back",
      rows = function()
        local rows = {}
        for _, b in ipairs(Debug.bossList(deps.Retry and deps.Retry.BOSSES)) do
          rows[#rows + 1] = { label = b.label, value = b.value, entry = b }
        end
        return rows
      end,
      onPick = function(row, pctx)
        pctx = pctx or ctx
        local ok, why = api.battle({ trainer = { class = row.entry.class, member = 1 }, keepParty = true })
        if not ok then pctx.say("Cannot fight: " .. tostring(why)) end
      end,
    })
  end

  local function fill(ctx)
    local game = ctx.game
    local save = game and game.save
    if not (save and game.data and deps.Mon) then return ctx.say("No game") end
    save.party = save.party or {}
    if #save.party >= Debug.PARTY_SIZE then return ctx.say("Party already full") end
    ctx.touch()
    local added = 0
    while #save.party < Debug.PARTY_SIZE do
      local mon = deps.Mon.new(game.data, Debug.FILLER, Debug.LEVEL)
      if not mon then break end
      if deps.Mon.stampOT then deps.Mon.stampOT(save, mon) end
      save.party[#save.party + 1] = mon
      added = added + 1
    end
    ctx.say(("%d Rattata added"):format(added))
  end

  local function gift(ctx)
    local game = ctx.game
    local world = game and game.world
    local save = game and game.save
    local def = game and game.data and game.data.pokemon and game.data.pokemon[Debug.GIFT]
    if not (world and world.givePoke and save and def) then return ctx.say("No world to give from") end
    local before = #(save.party or {})
    if before >= Debug.PARTY_SIZE and not (deps.giftsToPc and deps.giftsToPc()) then
      return ctx.say("Party full (GIFTS TO PC off)")
    end
    ctx.touch()
    local mon = world:givePoke(def.index, Debug.LEVEL, 0)
    if not mon then return ctx.say("Not given (party full, GIFTS TO PC off?)") end
    if #(save.party or {}) > before then
      ctx.say("Eevee Lv 5 joined the party")
    else
      ctx.say("Eevee Lv 5 sent to the PC")
    end
  end

  local function hms(ctx)
    local game = ctx.game
    local save = game and game.save
    if not (save and deps.Bag) then return ctx.say("No game") end
    ctx.touch()
    local added = 0
    for _, id in ipairs(machines) do
      if ((save.inventory or {})[id] or 0) == 0 and deps.Bag.add(save, id, 1, game.data) then added = added + 1 end
    end
    ctx.say(("%d machines added"):format(added))
  end

  local function critical(ctx)
    local CC = deps.CriticalCatch
    if not CC then return ctx.say("No CRITICAL CATCH") end
    CC.forceNext = not CC.forceNext or nil
    ctx.say(CC.forceNext and "The next ball is critical" or "Back to the roll")
  end

  local function mallet(ctx)
    local game = ctx.game
    local save = game and game.save
    local TM = deps.TreeMallet
    if not (save and TM and deps.Bag) then return ctx.say("No game") end
    ctx.touch()
    if TM.held(save) then
      pcall(deps.Bag.remove, save, TM.ID, 1, game.data)
      save.inventory[TM.ID] = nil
      return ctx.say("TREE MALLET taken out")
    end
    if deps.Bag.add(save, TM.ID, 1, game.data) then return ctx.say("TREE MALLET in the bag") end
    ctx.say("No room for it")
  end

  -- TRADE EVOS: one of each trade item, and a KADABRA a level short of the
  -- rule (a Rare Candy then evolves it).
  local function tradeItems(ctx)
    local game = ctx.game
    local save = game and game.save
    local TE = deps.TradeEvos
    if not (save and TE and deps.Bag) then return ctx.say("No game") end
    ctx.touch()
    local added = 0
    for _, id in ipairs(TE.ITEMS) do
      if deps.Bag.add(save, id, 1, game.data) then added = added + 1 end
    end
    if deps.Bag.add(save, "RARE_CANDY", 1, game.data) then added = added + 1 end
    ctx.say(("%d items added"):format(added))
  end

  local function shortKadabra(ctx)
    local game = ctx.game
    local save = game and game.save
    local TE = deps.TradeEvos
    if not (save and game.data and deps.Mon and TE) then return ctx.say("No game") end
    save.party = save.party or {}
    if #save.party >= Debug.PARTY_SIZE then return ctx.say("Party full") end
    local mon = deps.Mon.new(game.data, "KADABRA", TE.LEVEL - 1)
    if not mon then return ctx.say("No KADABRA") end
    if deps.Mon.stampOT then deps.Mon.stampOT(save, mon) end
    ctx.touch()
    save.party[#save.party + 1] = mon
    ctx.say(("Kadabra Lv %d joined the party"):format(TE.LEVEL - 1))
  end

  return api.addPage({
    id = Debug.ID,
    title = Debug.TITLE,
    rows = function(ctx)
      local game = ctx and ctx.game
      return {
        { label = "Repel: 1 step left", value = function() return Debug.repelText(game and game.save) end,
          action = repel },
        { label = "Autosave now", value = function() return Debug.autosaveText(stamps(game)) end,
          action = autosave },
        { label = "Fight a boss", value = tostring(#Debug.bossList(deps.Retry and deps.Retry.BOSSES)),
          action = openBosses },
        { label = "Fill the party", value = function() return Debug.partyText(game and game.save) end,
          action = fill },
        { label = "Gift a Pokemon", value = "Eevee 5", action = gift },
        { label = "Give the HMs", value = function() return Debug.machinesText(game and game.save, machines) end,
          action = hms },
        { label = "Next ball critical", value = function()
          return Debug.criticalText(deps.CriticalCatch, game and game.save)
        end, action = critical },
        { label = "Tree Mallet", value = function()
          return deps.TreeMallet and deps.TreeMallet.held(game and game.save) and "in bag" or "none"
        end, action = mallet },
        { label = "Trade items", value = function()
          return deps.tradeEvos and deps.tradeEvos() and "ON" or "off"
        end, action = tradeItems },
        { label = "Kadabra a level short", value = deps.TradeEvos and ("Lv " .. (deps.TradeEvos.LEVEL - 1)) or "-",
          action = shortKadabra },
        { label = "Last item", value = function()
          return Debug.itemText(game and game.data, deps.lastBattleItem())
        end, dim = true },
        { label = "Nurse list", value = function()
          return deps.quickHealReady() and "ready" or "missing"
        end, dim = true },
      }
    end,
  })
end

return Debug
