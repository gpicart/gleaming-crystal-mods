-- Gleaming Exp's rows in the debug menu (gleaming_debug, a development
-- tool; docs/dev/options-plan.md, gleaming_exp PR 3).  Only used when that
-- mod is installed: main.lua asks `mod.find("gleaming_debug")` when the
-- game is ready and hands its exports here.  Nothing here runs in a game
-- without it.
--
-- The rows sit on the Mods page, in the Exp tab, under the mod's three
-- options (the debug menu lists those itself):
--
--   Cap now        the cap and whose team sets it ("20  Whitney"), "Off"
--                  with the row OFF, "None" past Red
--   Red beaten     the mod's own record of Red's defeat; A flips it
--   Fight for EXP  a wild Pokemon of a chosen level: each party member
--                  with what it would be paid now (the lead fights, the
--                  rest by EXP SHARE, then EXP RATE and LEVEL CAP), and
--                  "Fight"; the party keeps what it earns
--   Candy Jar      the jar's counts ("5 5 5 5 5"); A gives the CANDY JAR
--                  when the bag has none and 5 of each size (never past 99)
--   Empty the jar  every count to 0 (the jar stays in the bag)
local Debug = {}

Debug.ID = "gleaming_exp"
Debug.TITLE = "Exp"
Debug.SPECIES = "RATTATA"
Debug.LEVEL = 10

-- ------------------------------------------------------------ pure

-- "LT_SURGE" -> "Lt Surge".
function Debug.pretty(text)
  text = tostring(text or "?"):gsub("_", " ")
  return (text:gsub("[^%s]+", function(w)
    if not w:match("%a") then return w end
    return w:sub(1, 1):upper() .. w:sub(2):lower()
  end))
end

local NAMES = { CHAMPION = "Lance", RED = "Red", BLUE = "Blue" }

-- "20  Whitney", "Off", "None".
function Debug.capText(on, leader)
  if not on then return "Off" end
  if not leader then return "None" end
  return ("%d  %s"):format(leader.level, NAMES[leader.class] or Debug.pretty(leader.class))
end

local function alive(mon)
  return type(mon) == "table" and (mon.hp or 0) > 0 and not mon.isEgg
end

-- What each Pokemon of `party` would be paid for a wild `def` at `level`
-- now, with the first live one fighting alone: a list, by party index, of
-- amounts (nil for a Pokemon not paid).  `env` = { Mon, Rate, Share,
-- LevelCap, rate, share, cap, toCap(mon, cap), playerId }.
function Debug.preview(party, def, level, env)
  local out = {}
  local lead
  for i, mon in ipairs(party or {}) do
    if alive(mon) then lead = i break end
  end
  if not lead or not def then return out end
  local mode = env.share
  local function gain(mon, count, halved)
    local traded = mon.traded == true or (mon.otId ~= nil and env.playerId ~= nil and mon.otId ~= env.playerId)
    return env.Mon.experienceGain(def, level, count, false,
      { halved = halved, traded = traded, luckyEgg = mon.item == "LUCKY_EGG" })
  end
  local function finish(mon, amount)
    amount = env.Rate.apply(amount, env.rate)
    if env.cap then amount = env.LevelCap.clamp(amount, mon, env.cap, env.toCap(mon, env.cap)) end
    return amount
  end
  if mode == "held" then
    local holders = {}
    for i, mon in ipairs(party) do
      if alive(mon) and mon.item == "EXP_SHARE" then holders[#holders + 1] = i end
    end
    local halved = #holders > 0
    out[lead] = finish(party[lead], gain(party[lead], 1, halved))
    for _, i in ipairs(holders) do
      out[i] = (out[i] or 0) + finish(party[i], gain(party[i], #holders, true))
    end
  else
    for i, mon in ipairs(party) do
      if alive(mon) then
        local amount = gain(mon, 1, false)
        if i ~= lead then amount = env.Share.cut(amount, env.Share.REST[mode]) end
        out[i] = finish(mon, amount)
      end
    end
  end
  return out
end

-- A preview row's value: "+40", "cap", or "-".
function Debug.paidText(mon, amount, cap, LevelCap)
  if cap and LevelCap.at(mon, cap) then return "cap" end
  if amount == nil then return "-" end
  return "+" .. amount
end

-- ------------------------------------------------------------ the page

-- Adds the Exp tab.  `api` is gleaming_debug's exports; `deps` comes from
-- main.lua.
function Debug.register(api, deps)
  local level = Debug.LEVEL

  local function speciesName(data, id)
    local def = data and data.pokemon and data.pokemon[id]
    return Debug.pretty(def and def.name or id)
  end

  local function openFight(ctx)
    local game = ctx.game
    return api.list({
      title = "Fight for EXP", hint = "A Pick   B Back",
      rows = function()
        local data = game.data
        local party = game.save and game.save.party or {}
        local cap = deps.cap()
        local paid = Debug.preview(party, data.pokemon[Debug.SPECIES], level, {
          Mon = deps.Mon, Rate = deps.Rate, Share = deps.Share, LevelCap = deps.LevelCap,
          rate = deps.rate(), share = deps.share(), cap = cap,
          toCap = function(mon, c) return deps.toCap(mon, c, data) end,
          playerId = game.save and game.save.player and game.save.player.id,
        })
        local rows = {
          { label = "Wild level", value = tostring(level), action = function()
            api.number({ title = "Wild level", label = speciesName(data, Debug.SPECIES), min = 2, max = 100,
              value = level, step = 1, big = 10, onSet = function(v) level = v end })
          end },
        }
        for i, mon in ipairs(party) do
          if not mon.isEgg then
            rows[#rows + 1] = { label = ("%s  %d"):format(speciesName(data, mon.species), mon.level or 0),
              value = Debug.paidText(mon, paid[i], cap, deps.LevelCap), dim = true }
          end
        end
        rows[#rows + 1] = { label = "Fight", value = ("%s %d"):format(speciesName(data, Debug.SPECIES), level),
          action = function(c)
            local ok, why = api.battle({ wild = { species = Debug.SPECIES, level = level }, keepParty = true })
            if not ok then c.say("Cannot fight: " .. tostring(why)) end
          end }
        return rows
      end,
    })
  end

  return api.addPage({
    id = Debug.ID,
    title = Debug.TITLE,
    rows = function(ctx)
      local data = ctx and ctx.game and ctx.game.data
      return {
        { label = "Cap now", value = function()
            return Debug.capText(deps.on(), deps.leader())
          end },
        { label = "Red beaten", value = function() return deps.redBeaten() and "Yes" or "No" end,
          action = function(c)
            deps.setRedBeaten(not deps.redBeaten())
            c.say(deps.redBeaten() and "Red beaten: no cap" or "Red not beaten")
          end },
        { label = "Fight for EXP", value = ("%s %d"):format(speciesName(data, Debug.SPECIES), level),
          action = openFight },
        { label = "Candy Jar", value = function() return table.concat(deps.counts(), " ") end,
          action = function(c)
            deps.giveJar()
            local list = deps.counts()
            for i = 1, #deps.Candy.SIZES do deps.Candy.add(list, i, 5) end
            deps.setCounts(list)
            c.say("Candy Jar: " .. table.concat(deps.counts(), " "))
          end },
        { label = "Empty the jar", action = function(c)
            deps.setCounts({})
            c.say("The jar is empty")
          end },
      }
    end,
  })
end

return Debug
