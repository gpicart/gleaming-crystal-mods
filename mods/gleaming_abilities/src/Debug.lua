-- Gleaming Abilities' rows in the debug menu (gleaming_debug, a development
-- tool; docs/dev/abilities-plan.md, pull request 10).  Only used when that
-- mod is installed: main.lua asks `mod.find("gleaming_debug")` when the
-- game is ready and hands its exports here.  Nothing here runs in a game
-- without it.
--
-- The party editor's Pokemon page gets an "Ability" row after "Shiny": the
-- ability now, A opens the species' three slots (the hidden one marked,
-- the ones whose rule is still to come in grey) and A writes the picked
-- one.
--
-- On the Mods page, in the Abilities tab:
--
--   Lead's ability   the same three slots for the party's first Pokemon
--   Fight an ability every ability some species has, A-M and N-Z; A fights
--                    the first species that has it (wild, at the lead's
--                    level, in that slot), the party kept as it ends
--   Coded            how many of the 132 abilities have their rule
local Debug = {}

Debug.ID = "gleaming_abilities"
Debug.TITLE = "Abilities"
Debug.AFTER = "Shiny"
Debug.SLOTS = { "Slot 1", "Slot 2", "Hidden" }
Debug.GREY = { 120, 128, 144 }
Debug.GREEN = { 48, 184, 72 }

-- ------------------------------------------------------------ pure

-- "Pikachu" from "PIKACHU", "Mr. Mime" from "MR__MIME"-like ids.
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

-- The three rows of a species' slots: { slot, id, label (the name), value
-- ("Slot 1", "Slot 2", "Hidden"), works }.  A species with one ordinary
-- ability shows it twice (both slots hold it); one with no hidden ability
-- has two rows.  `A` is the mod's exports.
function Debug.slotRows(A, species)
  local list = A.list(species)
  local out = {}
  if not list then return out end
  for slot = 1, 3 do
    local id = list[slot]
    if id then
      out[#out + 1] = { slot = slot, id = id, label = A.name(id) or id, value = Debug.SLOTS[slot],
        works = A.works(id) }
    end
  end
  return out
end

-- Every ability some species has, each with the first species (national
-- order: `speciesIds` comes sorted) and the slot it is in:
-- { id, name, species, slot }, sorted by name.  `half` 1 keeps names A-M,
-- 2 N-Z, nil all.
function Debug.abilityRows(A, speciesIds, half)
  local first = {}
  for _, sp in ipairs(speciesIds) do
    local list = A.list(sp)
    for slot = 1, 3 do
      local id = list and list[slot]
      if id and not first[id] then first[id] = { species = sp, slot = slot } end
    end
  end
  local out = {}
  for id, at in pairs(first) do
    local name = A.name(id) or id
    local letter = name:sub(1, 1):upper()
    if not half or (half == 1) == (letter <= "M") then
      out[#out + 1] = { id = id, name = name, species = at.species, slot = at.slot }
    end
  end
  table.sort(out, function(a, b) return a.name < b.name end)
  return out
end

-- "103/132".
function Debug.codedText(A, ids)
  local n = 0
  for _, id in ipairs(ids) do if A.works(id) then n = n + 1 end end
  return ("%d/%d"):format(n, #ids)
end

-- The party's first Pokemon that is not an Egg, or nil.
function Debug.lead(party)
  for _, mon in ipairs(party or {}) do
    if not mon.isEgg then return mon end
  end
  return nil
end

-- ------------------------------------------------------------ the pages

-- `api` is gleaming_debug's exports; `A` the mod's own; `deps` = { ids (the
-- 132 ability ids in the table's order), species (the 251 species ids) }.
function Debug.register(api, A, deps)
  local function slotLabel(mon)
    local id = A.of(mon)
    if not id then return "-" end
    local _, slot = A.of(mon)
    return (A.name(id) or id) .. (slot == 3 and " (H)" or "")
  end

  -- The slots page for `mon`.
  local function openSlots(mon, ctx)
    local rows = Debug.slotRows(A, mon.species)
    if #rows == 0 then return ctx and ctx.say and ctx.say("No abilities for this species") end
    return api.list({
      title = "Ability", hint = "A Pick   B Back",
      rows = function()
        local _, now = A.of(mon)
        local out = {}
        for _, r in ipairs(rows) do
          local colour
          if r.slot == now then colour = Debug.GREEN elseif not r.works then colour = Debug.GREY end
          out[#out + 1] = { label = r.label, value = r.value, colour = colour, slot = r.slot, id = r.id }
        end
        return out
      end,
      onPick = function(row, pctx)
        pctx.touch()
        if A.setSlot(mon, row.slot) then
          pctx.close()
        else
          pctx.say("Cannot write that slot")
        end
      end,
    })
  end

  if api.monRow then
    api.monRow({ after = Debug.AFTER, label = "Ability",
      value = function(mon) return slotLabel(mon) end,
      action = function(mon, ctx) return openSlots(mon, ctx) end })
  end

  local function openFight(ctx)
    api.list({
      title = "Fight an ability", tabs = { "A-M", "N-Z" }, hint = "A Fight   SEL Tab   B Back",
      rows = function(tab)
        local out = {}
        for _, r in ipairs(Debug.abilityRows(A, deps.species, tab or 1)) do
          out[#out + 1] = { label = r.name, value = Debug.speciesName(ctx.game.data, r.species),
            colour = not A.works(r.id) and Debug.GREY or nil, species = r.species, slot = r.slot }
        end
        return out
      end,
      onPick = function(row, pctx)
        local lead = Debug.lead(pctx.game.save.party)
        local level = lead and lead.level or 20
        local okB, why = api.battle({ wild = { species = row.species, level = level,
          edit = function(mon) A.setSlot(mon, row.slot) end }, keepParty = true })
        if not okB then pctx.say("Cannot fight: " .. tostring(why)) end
      end,
    })
  end

  return api.addPage({
    id = Debug.ID,
    title = Debug.TITLE,
    rows = function(ctx)
      local lead = ctx and ctx.game and ctx.game.save and Debug.lead(ctx.game.save.party)
      return {
        { label = "Lead's ability", value = lead and slotLabel(lead) or "-", action = function(c)
            if not lead then return c.say("No Pokemon") end
            openSlots(lead, c)
          end },
        { label = "Fight an ability", value = "Lv " .. tostring(lead and lead.level or 20), action = openFight },
        { label = "Coded", value = Debug.codedText(A, deps.ids) },
      }
    end,
  })
end

return Debug
