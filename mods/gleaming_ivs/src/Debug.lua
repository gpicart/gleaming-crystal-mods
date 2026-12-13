-- Gleaming IVs' rows in the debug menu (gleaming_debug, a development tool;
-- docs/dev/ivs-plan.md, PR 8).  Only used when that mod is installed:
-- main.lua asks `mod.find("gleaming_debug")` when the game is ready and
-- hands its exports here.  Nothing here runs in a game without it.
--
-- On the Mods page, in the IVs tab:
--
--   Party IVs      each Pokemon with its six IVs; A opens its page
--
-- A Pokemon's page: the six IVs (0 to 31), Hidden Power's type, the shiny
-- mark, the gender, All 31 and All 0.  The party editor's own rows, which
-- write Crystal's DVs, are given the mod's: "DVs" becomes "IVs" and opens
-- the same page, "Shiny" turns the mark on and off (the IVs stay), and a
-- "Gender" row follows it.
local Debug = {}

Debug.ID = "gleaming_ivs"
Debug.TITLE = "IVs"

-- The summary's order (HP, ATK, DEF, SPATK, SPDEF, SPEED), not Ivs.ORDER.
Debug.STATS = {
  { "hp", "HP" }, { "attack", "Attack" }, { "defense", "Defense" },
  { "specialAttack", "Sp. Atk" }, { "specialDefense", "Sp. Def" }, { "speed", "Speed" },
}

-- The genders A goes round, and how each is shown.
Debug.NEXT_GENDER = { male = "female", female = "male", unknown = "male" }
Debug.GENDER_TEXT = { male = "Male", female = "Female", unknown = "None" }

-- ------------------------------------------------------------ pure

function Debug.pretty(text)
  text = tostring(text or "?"):gsub("_", " ")
  return (text:gsub("[^%s]+", function(w)
    if not w:match("%a") then return w end
    return w:sub(1, 1):upper() .. w:sub(2):lower()
  end))
end

function Debug.speciesName(data, id)
  local def = data and data.pokemon and data.pokemon[id]
  local name = type(def) == "table" and def.name
  if type(name) ~= "string" or name == "" then name = id end
  return Debug.pretty(name)
end

-- "31/31/31/31/31/31", in the summary's order.
function Debug.ivsText(ivs)
  local parts = {}
  for i, s in ipairs(Debug.STATS) do parts[i] = tostring(ivs and ivs[s[1]] or 0) end
  return table.concat(parts, "/")
end

function Debug.genderText(gender)
  return Debug.GENDER_TEXT[gender] or "?"
end

-- Six IVs with one changed.
function Debug.setOne(ivs, key, value)
  local out = {}
  for _, s in ipairs(Debug.STATS) do out[s[1]] = ivs and ivs[s[1]] or 0 end
  out[key] = value
  return out
end

-- ------------------------------------------------------------ the pages

-- `deps` = the mod's exports (get, set, perfect, MAX, isShiny, setShiny,
-- gender, setGender, hiddenPower).
function Debug.register(api, deps)
  local function dataOf(ctx) return ctx and ctx.game and ctx.game.data end

  local function write(ctx, mon, ivs, note)
    ctx.touch()
    deps.set(mon, ivs, dataOf(ctx))
    ctx.say(note)
  end

  local function shinyRow(mon, ctx)
    local on = deps.isShiny(mon, dataOf(ctx))
    ctx.touch()
    deps.setShiny(mon, not on, dataOf(ctx))
    ctx.say("Shiny " .. (on and "off" or "on") .. ": the IVs stay")
  end

  local function genderRow(mon, ctx)
    local data = dataOf(ctx)
    local now = deps.gender(mon, data)
    local wanted = Debug.NEXT_GENDER[now] or "male"
    ctx.touch()
    local wrote = deps.setGender(mon, wanted, data)
    if wrote == wanted then
      ctx.say("Gender: " .. Debug.genderText(wrote))
    else
      ctx.say("Its species is only " .. Debug.genderText(wrote):lower())
    end
  end

  local function openMon(mon, ctx)
    local data = dataOf(ctx)
    return api.list({
      title = Debug.speciesName(data, mon.species) .. " IVs", hint = "A Change   B Back",
      rows = function()
        local ivs = deps.get(mon, data)
        local rows = {}
        for _, s in ipairs(Debug.STATS) do
          rows[#rows + 1] = { label = s[2], value = tostring(ivs[s[1]] or 0), action = function()
            api.number({ title = s[2] .. " IV", label = s[2], min = 0, max = deps.MAX,
              value = ivs[s[1]] or 0, step = 1, big = 10,
              onSet = function(v, nctx)
                write(nctx, mon, Debug.setOne(deps.get(mon, data), s[1], v), ("%s IV %d"):format(s[2], v))
              end })
          end }
        end
        local hpType, hpPower = deps.hiddenPower(mon)
        local hpText = hpType and (Debug.pretty(hpType) .. " " .. tostring(hpPower)) or "-"
        rows[#rows + 1] = { label = "Hidden Power", value = hpText, dim = true }
        rows[#rows + 1] = { label = "Shiny", value = deps.isShiny(mon, data) and "On" or "Off",
          action = function(c) shinyRow(mon, c) end }
        rows[#rows + 1] = { label = "Gender", value = Debug.genderText(deps.gender(mon, data)),
          action = function(c) genderRow(mon, c) end }
        rows[#rows + 1] = { label = "All 31", action = function(c)
          write(c, mon, deps.perfect(), "IVs all 31")
        end }
        rows[#rows + 1] = { label = "All 0", action = function(c)
          write(c, mon, {}, "IVs all 0")
        end }
        return rows
      end,
    })
  end

  local function openParty(ctx)
    local game = ctx.game
    return api.list({
      title = "Party IVs", hint = "A Edit   B Back", empty = "No party",
      rows = function()
        local rows = {}
        for _, mon in ipairs(game.save and game.save.party or {}) do
          if not mon.isEgg then
            rows[#rows + 1] = { label = ("%s  %d"):format(Debug.speciesName(game.data, mon.species), mon.level or 0),
              value = Debug.ivsText(deps.get(mon, game.data)),
              action = function(c) openMon(mon, c) end }
          end
        end
        return rows
      end,
    })
  end

  if api.monRow then
    api.monRow({ replaces = "DVs", label = "IVs",
      value = function(mon, ctx) return Debug.ivsText(deps.get(mon, dataOf(ctx))) end,
      action = function(mon, ctx) return openMon(mon, ctx) end })
    api.monRow({ replaces = "Shiny", label = "Shiny",
      value = function(mon, ctx) return deps.isShiny(mon, dataOf(ctx)) and "On" or "Off" end,
      action = shinyRow })
    api.monRow({ after = "Shiny", label = "Gender",
      value = function(mon, ctx) return Debug.genderText(deps.gender(mon, dataOf(ctx))) end,
      action = genderRow })
  end

  return api.addPage({
    id = Debug.ID,
    title = Debug.TITLE,
    rows = function(ctx)
      local party = ctx and ctx.game and ctx.game.save and ctx.game.save.party or {}
      return {
        { label = "Party IVs", value = #party .. " Pok\xc3\xa9mon", action = openParty },
      }
    end,
  })
end

return Debug
