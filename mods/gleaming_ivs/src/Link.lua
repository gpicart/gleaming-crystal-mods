-- Links and trades (docs/dev/ivs-plan.md, pull request 5).
--
-- What leaves.  A Pokemon on IVs travels as Crystal's DVs worth about the
-- same stats (its "shadow"), so a game without the mod reads it as a normal
-- Pokemon:
--
--   * a shiny leaves with one of Crystal's shiny DV patterns, so it arrives
--     shiny anywhere; a Pokemon that is not shiny never leaves with one (its
--     top bits alone can make the pattern);
--   * its gender and Unown's letter are kept when Crystal's DVs can show
--     them beside the shiny (a shiny Unown can only be a few letters; a shiny
--     female of a mostly male species does not exist in Crystal);
--   * beside the DVs, in the packet's `extra` (which gen1recomp carries and
--     keeps on the Pokemon, src/link/Protocol.lua), goes a record: the six
--     IVs, the marks, and the DVs that were sent.
--
-- What comes back.  A Pokemon that arrives with that record, and still has
-- the DVs the record says were sent, gets its IVs and marks back.  One whose
-- DVs changed on the way (the record is stale), or that arrives without a
-- record (a game without the mod), is converted like any other Pokemon on
-- Crystal's DVs (IV = DV x 2 + 1).  A shiny comes back shiny only when the
-- DVs that arrived are Crystal's shiny pattern, the rule the engine itself
-- keeps: a packet cannot claim a shiny its DVs do not show.
--
-- Link battles.  Both games build BOTH parties from the packets and must
-- work out the same stats, so a battle reads the shadow DVs with Crystal's
-- formula on both sides, with or without the mod on the other.  A Pokemon
-- the engine announces from a link (`pokemon.received`) is "borrowed": the
-- exports read it without converting it.  A trade's Pokemon stops being
-- borrowed when the trade completes (`trade.completed`), and is restored or
-- converted then.
--
-- NPC trades.  The Pokemon an NPC hands over comes with Crystal's DVs from
-- the trade's row: it is converted as soon as it joins the party, so its
-- stats, shiny and gender are Crystal's and kept from then on.
local Link = {}

Link.KEY = "gleaming_ivs"     -- the record's key in a Pokemon's `extra`
Link.VERSION = 1

local CRYSTAL_KEYS = { "attack", "defense", "speed", "special" }

local function int(v)
  v = tonumber(v)
  if not v or v ~= v then return nil end
  return math.floor(v)
end

-- Crystal's four DVs nearest to a Pokemon's IVs that show its shiny, and its
-- gender and Unown letter where Crystal can show them too.
--   ivs: the six IVs; shiny: true/false; gender: "male"/"female"/other;
--   letter: 1-26 or nil; def: the species (its genderRatio), or nil.
--   M: { vanillaShiny(dvs), vanillaGender(def, dvs), letterFromDVs(dvs) }
-- Returns { attack, defense, speed, special, hp }.
function Link.shadow(M, ivs, shiny, gender, letter, def)
  local target = {
    attack = math.floor(ivs.attack / 2),
    defense = math.floor(ivs.defense / 2),
    speed = math.floor(ivs.speed / 2),
    -- Crystal's one Special feeds both special stats
    special = math.floor((ivs.specialAttack + ivs.specialDefense) / 4),
  }
  shiny = shiny == true
  local wantGender = def ~= nil and (gender == "male" or gender == "female") and gender or nil

  local function fits(d, useGender, useLetter)
    if M.vanillaShiny(d) ~= shiny then return false end
    if useGender and wantGender and M.vanillaGender(def, d) ~= wantGender then return false end
    if useLetter and letter and M.letterFromDVs(d) ~= letter then return false end
    return true
  end

  local function finish(d)
    local out = { attack = d.attack, defense = d.defense, speed = d.speed, special = d.special }
    out.hp = (out.attack % 2) * 8 + (out.defense % 2) * 4 + (out.speed % 2) * 2 + out.special % 2
    return out
  end

  if fits(target, true, true) then return finish(target) end

  -- The nearest that fits, dropping first the gender (Unown has none) and
  -- then the letter when no set of DVs shows all of it.  The shiny is never
  -- dropped: some DVs always show it, and some always hide it.
  for _, rule in ipairs({ { true, true }, { false, true }, { true, false }, { false, false } }) do
    local best, score
    local d = {}
    for n = 0, 65535 do
      d.attack, d.defense = math.floor(n / 4096), math.floor(n / 256) % 16
      d.speed, d.special = math.floor(n / 16) % 16, n % 16
      if fits(d, rule[1], rule[2]) then
        local distance = 0
        for _, key in ipairs(CRYSTAL_KEYS) do distance = distance + math.abs(d[key] - target[key]) end
        if score == nil or distance < score then
          best, score = finish(d), distance
          if distance == 0 then break end
        end
      end
    end
    if best then return best end
  end
  return finish(target)
end

-- e: { Ivs, Mon, Unown }.  The record a Pokemon on IVs travels with, and the
-- DVs it is sent with.  Nil for a Pokemon on Crystal's DVs.
function Link.outgoing(e, mon, def)
  local dvs = type(mon) == "table" and mon.dvs
  if not e.Ivs.isIvs(dvs) then return nil end
  local Ivs = e.Ivs
  local ivs = Ivs.unpack(dvs)
  local shiny = Ivs.shinyMark(dvs)
  if shiny == nil then shiny = mon.shiny == true end
  local gender = Ivs.genderMark(dvs) or mon.gender
  local letter
  if mon.species == e.Unown.SPECIES then letter = Ivs.letterMark(dvs) or mon.unownLetter end
  local sent = Link.shadow({
    vanillaShiny = e.Mon.vanillaShiny,
    vanillaGender = e.Mon.vanillaGender,
    letterFromDVs = e.Unown.letterFromDVs,
  }, ivs, shiny, gender, letter, def)
  local record = {
    v = Link.VERSION, ivs = ivs, shiny = shiny,
    gender = (gender == "male" or gender == "female" or gender == "unknown") and gender or nil,
    letter = letter,
    sent = { attack = sent.attack, defense = sent.defense, speed = sent.speed, special = sent.special },
  }
  return record, sent
end

-- Takes the record off a Pokemon that arrived with one, and gives it back its
-- IVs and marks when the record is the one sent with the DVs it has.  Returns
-- true when it restored.  The record is removed either way.
function Link.restore(e, mon, data)
  local extra = type(mon) == "table" and mon.extra
  if type(extra) ~= "table" or extra[Link.KEY] == nil then return false end
  local record = extra[Link.KEY]
  extra[Link.KEY] = nil
  if next(extra) == nil then mon.extra = nil end

  local Ivs, dvs = e.Ivs, mon.dvs
  if type(dvs) ~= "table" or Ivs.isIvs(dvs) then return false end
  if type(record) ~= "table" or type(record.ivs) ~= "table" or type(record.sent) ~= "table" then
    return false
  end
  for _, key in ipairs(CRYSTAL_KEYS) do
    if int(record.sent[key]) ~= int(dvs[key]) then return false end
  end

  local out = Ivs.pack(record.ivs, {})
  local shiny = record.shiny == true and e.Mon.vanillaShiny(dvs)
  Ivs.setShinyMark(out, shiny)
  local def = data and data.pokemon and data.pokemon[mon.species]
  -- The record's gender within what the species allows (it may have evolved
  -- on the way), else the one the DVs gave it on arrival.
  local function fit(g)
    if def then return Ivs.genderFor(def.genderRatio, g) end
    return (g == "male" or g == "female" or g == "unknown") and g or nil
  end
  local gender = fit(record.gender) or fit(mon.gender)
  Ivs.setGenderMark(out, gender)
  if mon.species == e.Unown.SPECIES then
    Ivs.setLetterMark(out, int(record.letter) or mon.unownLetter or e.Unown.letterFromDVs(dvs))
  end
  mon.dvs = out
  mon.shiny = shiny
  if gender then mon.gender = gender end
  if data and mon.stats ~= nil then e.Mon.refreshStats(mon, data) end
  return true
end

-- e: { Ivs, Mon, Unown, Patch, Saves, Protocol, NpcTrade?, events, dataOf }
function Link.install(e)
  local Ivs, Saves = e.Ivs, e.Saves

  -- What leaves: the shadow DVs, and the record beside them.  No public hook
  -- reaches the packet (permission engine_internals).
  e.Patch.wrap(e.Protocol, "packMon2", "gleaming_ivs.link", function(original, mon, ...)
    local packed = original(mon, ...)
    if type(packed) ~= "table" or type(mon) ~= "table" or not Ivs.isIvs(mon.dvs) then return packed end
    local data = e.dataOf()
    local def = data and data.pokemon and data.pokemon[mon.species]
    local record, sent = Link.outgoing(e, mon, def)
    packed.dvs = { attack = sent.attack, defense = sent.defense, speed = sent.speed, special = sent.special }
    packed.extra = type(packed.extra) == "table" and packed.extra or {}
    packed.extra[Link.KEY] = record
    return packed
  end)

  -- A Pokemon from a link is borrowed until a trade makes it the player's.
  e.events:on("pokemon.received", function(payload)
    local mon = payload and payload.mon
    if type(mon) == "table" then Saves.borrowed[mon] = true end
  end)
  e.events:on("trade.completed", function(payload)
    local mon = payload and payload.received
    if type(mon) ~= "table" then return end
    Saves.borrowed[mon] = nil
    Saves.convert(Ivs, e.Mon, mon, e.dataOf())
  end)

  -- NPC trades: the Pokemon handed over joins the party converted.
  if e.NpcTrade then
    e.Patch.wrap(e.NpcTrade, "perform", "gleaming_ivs.npctrade", function(original, data, ...)
      local given, received = original(data, ...)
      if type(received) == "table" then Saves.convert(Ivs, e.Mon, received, data or e.dataOf()) end
      return given, received
    end)
  end
end

return Link
