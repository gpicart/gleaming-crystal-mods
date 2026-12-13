-- New Pokemon on IVs, and the shiny, the gender and Unown's letter kept on
-- the Pokemon apart from them (docs/dev/ivs-plan.md, pull request 2).
--
--   * Mon.randomDVs, the roll every Pokemon built with no DVs given goes
--     through (wild, gift, Egg, a wild Unown's reroll), rolls six IVs and the
--     shiny, Crystal's 1 in 8192, apart from them.  A Pokemon built with DVs
--     given (a trainer's, the Battle Tower's, a scripted battle's) stays on
--     Crystal's DVs until the player owns it.
--   * The engine's own hooks answer from the marks: `shiny.roll` the shiny
--     mark, `gender.roll` the kept gender, rolled once from the species'
--     ratio and kept.
--   * Unown.letterFromDVs answers the kept letter.  A wild Unown's letter is
--     the one Crystal's reroll settles on among the unlocked letters, kept
--     from then on.
--   * Mon.new and Mon.syncIdentity keep the Pokemon's fields and its marks in
--     step: a Pokemon made shiny some other way (opts.shiny, another mod)
--     gets the mark.
--   * The cross-game box (Catalog.describe) shows the mark and the kept
--     gender instead of reading Crystal's DV patterns.
--   * Gift.giveEgg (an Egg whose species another mod changes) copies only
--     Crystal's four DVs: the whole table is carried over.
--
-- No public hook reaches Mon.randomDVs, Mon.new, Mon.syncIdentity,
-- Unown.letterFromDVs, Catalog.describe or Gift.giveEgg: they are wrapped
-- (permission engine_internals).
local Identity = {}

-- love.math.random when the game runs, math.random in a test.  Tests may set
-- Identity.random.
function Identity.random(a, b)
  if love and love.math and love.math.random then return love.math.random(a, b) end
  return math.random(a, b)
end
local function random(a, b) return Identity.random(a, b) end

-- The marks a Pokemon gets the first time the mod sees it on IVs without
-- them (a Pokemon converted from Crystal's DVs): what it shows today.  The
-- shiny from its own flag or Crystal's DV pattern, the gender it has, the
-- letter it has.
function Identity.stamp(e, mon, data)
  local dvs = mon.dvs
  if not e.Ivs.isIvs(dvs) or e.Ivs.hasMarks(dvs) then return false end
  e.Ivs.setShinyMark(dvs, mon.shiny == true or e.Mon.vanillaShiny(dvs))
  local def = data and data.pokemon and data.pokemon[mon.species]
  local ratio = def and def.genderRatio
  local gender = mon.gender
  if gender ~= "male" and gender ~= "female" and gender ~= "unknown" then
    gender = def and e.Mon.vanillaGender(def, dvs) or nil
  end
  if def then gender = e.Ivs.genderFor(ratio, gender) or gender end
  e.Ivs.setGenderMark(dvs, gender)
  if mon.species == e.Unown.SPECIES then
    e.Ivs.setLetterMark(dvs, mon.unownLetter or e.Unown.letterFromDVs(dvs))
  end
  return true
end

-- The fields of a Pokemon on marked IVs, after the engine wrote them.
local function syncFields(e, mon)
  local dvs = mon and mon.dvs
  if not e.Ivs.hasMarks(dvs) then return end
  -- Shiny: the mark wins; a Pokemon made shiny by something that only set
  -- its flag (the engine keeps the flag once true) gets the mark.
  if e.Ivs.shinyMark(dvs) then
    mon.shiny = true
  elseif mon.shiny == true then
    e.Ivs.setShinyMark(dvs, true)
  else
    mon.shiny = false
  end
  local gender = e.Ivs.genderMark(dvs)
  if gender then
    mon.gender = gender
  elseif mon.gender then
    e.Ivs.setGenderMark(dvs, mon.gender)
  end
  if mon.species == e.Unown.SPECIES then
    local letter = e.Ivs.letterMark(dvs) or e.Ivs.setLetterMark(dvs, mon.unownLetter)
    if letter then mon.unownLetter = letter end
  end
end

-- e: { Ivs, Mon, Unown, Patch, hooks, Catalog?, Gift?, dataOf }
function Identity.install(e)
  local Ivs, Mon, Unown, Patch = e.Ivs, e.Mon, e.Unown, e.Patch

  Patch.wrap(Mon, "randomDVs", "gleaming_ivs.randomDVs", function()
    local dvs = Ivs.pack(Ivs.roll(random))
    Ivs.setShinyMark(dvs, random(1, Ivs.SHINY_ODDS) == 1)
    return dvs
  end)

  -- Low priority: the mark is the answer the engine's own roll would give;
  -- a mod that wants another (Cute Charm, a shiny charm) wraps outside it,
  -- and Mon.new keeps what the chain answered.
  e.hooks:wrap("shiny.roll", function(nextFn, c)
    local mark = Ivs.shinyMark(c and c.dvs)
    if mark == nil then return nextFn() end
    return mark
  end, -100)

  e.hooks:wrap("gender.roll", function(nextFn, c)
    local dvs = c and c.dvs
    if not Ivs.hasMarks(dvs) then return nextFn() end
    local kept = Ivs.genderMark(dvs)
    -- A bare query with no species: the kept gender, decided nowhere else.
    if c.def == nil and c.ratio == nil then return kept or nextFn() end
    local gender = Ivs.genderFor(c.ratio, kept) or Ivs.rollGender(c.ratio, random)
    Ivs.setGenderMark(dvs, gender)
    return gender
  end, -100)

  Patch.wrap(Unown, "letterFromDVs", "gleaming_ivs.letter", function(original, dvs, ...)
    return Ivs.letterMark(dvs) or original(dvs, ...)
  end)

  Patch.wrap(Mon, "new", "gleaming_ivs.new", function(original, data, species, level, opts)
    local mon = original(data, species, level, opts)
    if mon then syncFields(e, mon) end
    return mon
  end)

  Patch.wrap(Mon, "syncIdentity", "gleaming_ivs.identity", function(original, mon, ...)
    local out = original(mon, ...)
    if type(mon) == "table" then syncFields(e, mon) end
    return out
  end)

  if e.Catalog then
    Patch.wrap(e.Catalog, "describe", "gleaming_ivs.box", function(original, version, mon, ...)
      local display = original(version, mon, ...)
      local dvs = type(mon) == "table" and mon.dvs
      if type(display) == "table" and Ivs.hasMarks(dvs) then
        display.shiny = Ivs.shinyMark(dvs)
        local g = Ivs.genderMark(dvs)
        if g and display.gender ~= nil then
          display.gender = g == "male" and "Male" or g == "female" and "Female" or "Genderless"
        end
      end
      return display
    end)
  end

  if e.Gift then
    Patch.wrap(e.Gift, "giveEgg", "gleaming_ivs.egg", function(original, data, ctx, save, egg, ...)
      local out = original(data, ctx, save, egg, ...)
      local old = type(egg) == "table" and egg.dvs
      if out ~= egg and type(out) == "table" and Ivs.isIvs(old) then
        -- Same IVs and shiny; the gender and letter are the new species'.
        local dvs = Ivs.pack(Ivs.unpack(old), {})
        local shiny = Ivs.shinyMark(old)
        if shiny == nil then shiny = egg.shiny == true or Mon.vanillaShiny(old) end
        Ivs.setShinyMark(dvs, shiny)
        out.dvs = dvs
        out.shiny = nil
        Mon.refreshStats(out, data)
        out.hp = 0
      end
      return out
    end)
  end
end

return Identity
