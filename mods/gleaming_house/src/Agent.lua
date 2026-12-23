-- Nora, the estate agent, and the house advisor beside her
-- (docs/dev/house-plan.md, "What the player sees" 1 and decision 3; pull
-- request 3).
--
-- Their words and their talks.  The talks take a `vm` (showRaw) and an
-- `env` of plain functions, so tests/agent_test.lua plays them without the
-- game; src/Nora.lua gives them the real ones.
local base = (...):gsub("Agent$", "")
local Upgrades = require(base .. "Upgrades")
local Catalogue = require(base .. "Catalogue")

local Agent = {}

-- A text of the plan's shape into the text box's: " / " a new line in the
-- same box, " // " a new box.  Two lines show at once: the second line of
-- each pair ends with a scroll (\v), the first with a new line (\n).
function Agent.lines(text)
  local boxes = {}
  for box in (text .. " // "):gmatch("(.-) // ") do
    local out = {}
    local n = 0
    for line in (box .. " / "):gmatch("(.-) / ") do
      n = n + 1
      if n > 1 then out[#out + 1] = (n % 2 == 0) and "\n" or "\v" end
      out[#out + 1] = line
    end
    boxes[#boxes + 1] = table.concat(out)
  end
  return table.concat(boxes, "\f")
end

-- The widest line a text box holds.
Agent.WIDTH = 18

-- {PRICE} is a price written ¥10,000; {WHAT} an upgrade's own words.
Agent.SOURCE = {
  -- The house.
  early = "Looking for a / home? Come back / once you've made / a name for / yourself.",
  ask = "I'm NORA, and I / sell houses! // There's a lovely / one in CHERRYGROVE / with a garden. // "
    .. "It's ¥{PRICE}. / Will you buy it?",
  poor = "Come back with / ¥{PRICE}.",
  no = "Come back any / time!",
  sold = "Here's the key! / The house is / yours. Enjoy it!",
  -- CASUAL (Gleaming Comforts): the house given, its trainer with it, as
  -- Gleaming Crystal's agent did.
  gift = "I'm NORA, and I / sell houses! // There's a lovely / one in CHERRYGROVE / with a garden. // "
    .. "It's on the house!",
  casualTrainer = "Oh, and with / CASUAL on, the / TRAINER comes with / the house. Free!",
  -- The upgrades.
  upgrades = "What shall we add / to your house?",
  confirm = "{WHAT}: / ¥{PRICE}. Shall I?",
  done = "Done and dusted! / Go take a look!",
  notYet = "No rush! The house / isn't going / anywhere.",
  poorUpgrade = "Come back with / ¥{PRICE}. // No money, no / mansion, I'm / afraid!",
  opens = "That opens up / something new. / Ask me again!",
  none = "How's the house? / Plant some berries / in the garden!",
  later = "How's the house? // With {N} badges, / I'll have more / for you.",
  laterHof = "How's the house? // Once you're in the / HALL OF FAME, I'll / have more for you.",
  -- The furniture (pull request 4).
  furniture = "Which piece shall / I deliver?",
  furnitureAsk = "The {WHAT}: / ¥{PRICE}. Shall I?",
  delivered = "Delivered! Set it / up from your / table or your PC.",
  soldOut = "You have all the / furniture I sell!",
}
Agent.FURNITURE = "FURNITURE"

-- What Nora calls each upgrade when she asks.
Agent.WHAT_SOURCE = {
  record = "A record player / for your room",
  dummy = "A practice dummy / in the basement",
  daycare = "A Day-Care in a / second basement",
  tms = "A TM counter in / the basement",
  tutor = "The TUTOR MASTER / in the basement",
  garden = "Four more plots / in the garden",
  gardener = "A gardener for / your plots",
  shop = "A catalogue clerk / in the basement",
  boutique = "Stones and held / items for him",
  trainer = "A trainer in / the basement",
  pen1 = "A finer pen for / wild visitors",
  pen2 = "A finer pen for / wild visitors",
  pen3 = "A finer pen for / wild visitors",
}

-- The advisor.  She never says a price: Nora does.
Agent.ADVISOR_SOURCE = {
  hello = "Hi! I'm the house / advisor. Ask me / about any upgrade!",
  noHouse = "Buy the house / first! Then I'll / tell you all about / its upgrades.",
  menu = "Which one shall I / explain?",
  more = "Anything else?",
  bye = "Enjoy your home!",
  bought = "You already have / this one!",
  open = "NORA can set it / up today!",
  waiting = "It needs the / CATALOGUE first.",
}

-- What each row's upgrade does.  The TRAINER's rows follow the mods
-- installed (Agent.trainerAbout).
Agent.ABOUT_SOURCE = {
  record = "A record player / for your room. // Pick the music / that plays in / your house.",
  dummy = "A practice dummy / in the basement. // "
    .. "Pick any Pokémon / you've seen and / hit it. It shows / the damage, and / it never fights / back.",
  daycare = "Your own Day-Care / in a second / basement, apart / from ROUTE 34's.",
  tms = "A TM counter in / the basement. // It sells every TM. / Stronger moves / come with more / badges.",
  tutor = "The TUTOR MASTER / in the basement. // He teaches the / tutors' moves / for free.",
  garden = "Four more plots / in your garden.",
  gardener = "A gardener in / your yard. // He waters your / plots and picks / what's ripe / for you.",
  shop = "A clerk in the / basement. // He sells what the / POKé MARTS sell. / His stock grows / with your badges.",
  boutique = "New shelves for / your clerk: / evolution stones / and held items.",
  pen = "A finer pen for / the wild Pokémon / that visit your / yard. // "
    .. "Each level makes / rare and shiny / visitors likelier.",
}

-- The TRAINER's line: a row per mod installed, NICKNAME always.
Agent.TRAINER_ROWS = {
  { mod = "gleaming_evs", words = "sets effort" },
  { mod = "gleaming_ivs", words = "does Hyper / Training" },
  { mod = "gleaming_natures", words = "brews MINT / TEA" },
}
function Agent.trainerAbout(installed)
  local parts = {}
  for _, row in ipairs(Agent.TRAINER_ROWS) do
    if installed and installed(row.mod) then parts[#parts + 1] = row.words end
  end
  local text = "A trainer in the / basement. // He "
  if #parts == 0 then return text .. "renames / Pokémon." end
  if #parts == 1 then return text .. parts[1] .. " / and renames / Pokémon." end
  return text .. table.concat(parts, ", / ") .. " / and renames / Pokémon."
end

-- The advisor's one row for the pen's three levels.
Agent.PEN = "pen"
Agent.PEN_LEVELS = { "pen1", "pen2", "pen3" }
Agent.PEN_LABEL = "GARDEN PEN"

local function compile(source)
  local out = {}
  for k, v in pairs(source) do out[k] = Agent.lines(v) end
  return out
end
Agent.TEXT = compile(Agent.SOURCE)
Agent.WHAT = Agent.WHAT_SOURCE
Agent.ADVISOR = compile(Agent.ADVISOR_SOURCE)
Agent.ABOUT = compile(Agent.ABOUT_SOURCE)

-- ¥ amounts with a comma every three digits.
function Agent.thousands(n)
  local s = tostring(math.floor(n or 0))
  return (s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end

function Agent.fill(text, fields)
  return (text:gsub("{(%u+)}", function(k)
    local v = fields[k]
    if v == nil then return "{" .. k .. "}" end
    return tostring(v)
  end))
end

-- The question for one upgrade.
function Agent.confirmText(key, price)
  return Agent.lines(Agent.fill(Agent.SOURCE.confirm, {
    WHAT = Agent.WHAT_SOURCE[key] or key, PRICE = Agent.thousands(price) }))
end

-- ------------------------------------------------------------ Nora

-- `env`: store (the mod's save), badges(), progress(), money(), spend(n),
-- cheap, yesNo(text) -> bool, menu(text, labels) -> index (0 on B),
-- setOwned(), sfx(name), number(again) (her number, when not in the phone
-- yet: `again` once the house is yours).  Answers what happened: "early", "no", "poor",
-- "sold", or the upgrades' answer (Agent.upgrades).
function Agent.nora(vm, env)
  local T = Agent.TEXT
  local offer = Upgrades.offer(env.store, env.badges(), env.money(), env.casual)
  if offer == "owned" then return Agent.upgrades(vm, env) end
  if offer == "early" then
    vm:showRaw(T.early)
    return "early"
  end
  if offer == "gift" then
    vm:showRaw(T.gift)
    env.setOwned()
    if env.sfx then env.sfx("Sfx_Transaction") end
    vm:showRaw(T.sold)
    if Upgrades.casualTrainer(env.store, env.installed) then vm:showRaw(T.casualTrainer) end
    if env.number then env.number(false) end
    return "gift"
  end
  local price = Agent.thousands(Upgrades.HOUSE_PRICE)
  if not env.yesNo(Agent.fill(T.ask, { PRICE = price })) then
    vm:showRaw(T.no)
    return "no"
  end
  if offer == "poor" then
    vm:showRaw(Agent.fill(T.poor, { PRICE = price }))
    return "poor"
  end
  env.spend(Upgrades.HOUSE_PRICE)
  env.setOwned()
  if env.sfx then env.sfx("Sfx_Transaction") end
  vm:showRaw(T.sold)
  -- Her number (pull request 11, src/NoraPhone.lua).
  if env.number then env.number(false) end
  return "sold"
end

-- Her line when nothing is on offer: the next milestone, else the house.
function Agent.laterText(later)
  local T = Agent.TEXT
  local u = later and Upgrades.LIST[later]
  if not u then return T.none end
  if u.hof then return T.laterHof end
  return Agent.fill(T.later, { N = u.badges })
end

-- The upgrades, once the house is bought.  Answers "later", "cancel",
-- "no", "poor" or "bought:<key>".
function Agent.upgrades(vm, env)
  local T = Agent.TEXT
  -- Her number, when the phone was full the day the house was bought.
  if env.number then env.number(true) end
  -- CASUAL turned on after the house was bought: the trainer comes now.
  if env.casual and Upgrades.casualTrainer(env.store, env.installed) then
    vm:showRaw(T.casualTrainer)
    vm:showRaw(T.done)
    return "casual"
  end
  local progress = env.progress()
  local open, later = Upgrades.offers(env.store, progress)
  -- FURNITURE: a row before CANCEL while she has pieces to sell.
  local furniture = env.furniture and #Catalogue.forSale(env.store, env.decos) > 0
  if #open == 0 and not furniture then
    vm:showRaw(Agent.laterText(later))
    return "later"
  end
  local labels = {}
  for i, key in ipairs(open) do labels[i] = Upgrades.LIST[key].label end
  if furniture then labels[#labels + 1] = Agent.FURNITURE end
  labels[#labels + 1] = "CANCEL"
  local pick = env.menu(T.upgrades, labels) or 0
  if furniture and pick == #open + 1 then return "furniture:" .. Agent.furniture(vm, env) end
  local key = open[pick]
  if not key then
    if #open == 0 then
      vm:showRaw(Agent.laterText(later))
      return "later"
    end
    vm:showRaw(T.notYet)
    return "cancel"
  end
  local price = Upgrades.price(key, env.cheap, env.pay)
  if not env.yesNo(Agent.confirmText(key, price)) then
    vm:showRaw(T.notYet)
    return "no"
  end
  local ok, why = Upgrades.buy(env.store, key, progress, env)
  if not ok then
    if why == "poor" then
      vm:showRaw(Agent.fill(T.poorUpgrade, { PRICE = Agent.thousands(price) }))
      return "poor"
    end
    vm:showRaw(T.notYet)
    return why
  end
  if env.sfx then env.sfx("Sfx_Transaction") end
  vm:showRaw(T.done)
  if Upgrades.opensMore(env.store, key, progress) then vm:showRaw(T.opens) end
  return "bought:" .. key
end

-- Nora's furniture (src/Catalogue.lua): one piece bought at a time, at
-- its price whatever CHEAP IMPROVEMENTS says.  Answers "soldout", "cancel",
-- "no", "poor" or the piece's id.
function Agent.furniture(vm, env)
  local T = Agent.TEXT
  local list = Catalogue.forSale(env.store, env.decos)
  if #list == 0 then
    vm:showRaw(T.soldOut)
    return "soldout"
  end
  local labels = {}
  for i, p in ipairs(list) do labels[i] = p.label end
  labels[#labels + 1] = "CANCEL"
  local p = list[env.menu(T.furniture, labels) or 0]
  if not p then
    vm:showRaw(T.notYet)
    return "cancel"
  end
  local price = Catalogue.price(p.id, env.pay)
  local ask = Agent.lines(Agent.fill(Agent.SOURCE.furnitureAsk, { WHAT = p.label, PRICE = Agent.thousands(price) }))
  if not env.yesNo(ask) then
    vm:showRaw(T.notYet)
    return "no"
  end
  local ok, why = Catalogue.buy(env.store, p.id, env)
  if not ok then
    if why == "poor" then
      vm:showRaw(Agent.fill(T.poor, { PRICE = Agent.thousands(price) }))
      return "poor"
    end
    vm:showRaw(T.notYet)
    return why
  end
  if env.sfx then env.sfx("Sfx_Transaction") end
  vm:showRaw(T.delivered)
  return p.id
end

-- ------------------------------------------------------------ the advisor

-- Her rows: every upgrade reached (bought or not) in Nora's order, the
-- pen's three levels as one row; `state` "bought", "open" or "waiting".
function Agent.advisorRows(store, progress)
  local out = {}
  for _, key in ipairs(Upgrades.ORDER) do
    if key == Agent.PEN_LEVELS[1] then
      if Upgrades.qualifies(key, progress) then
        local all = true
        for _, level in ipairs(Agent.PEN_LEVELS) do
          if not Upgrades.has(store, level) then all = false end
        end
        out[#out + 1] = { key = Agent.PEN, label = Agent.PEN_LABEL, state = all and "bought" or "open" }
      end
    elseif key ~= Agent.PEN_LEVELS[2] and key ~= Agent.PEN_LEVELS[3] and Upgrades.qualifies(key, progress) then
      local state = "open"
      if Upgrades.has(store, key) then state = "bought"
      elseif Upgrades.waiting(store, key) then state = "waiting" end
      out[#out + 1] = { key = key, label = Upgrades.LIST[key].label, state = state }
    end
  end
  return out
end

function Agent.aboutText(key, installed)
  if key == "trainer" then return Agent.lines(Agent.trainerAbout(installed)) end
  return Agent.ABOUT[key]
end

-- `env`: store, progress(), menu(text, labels), installed(id).  Answers
-- "nohouse", or "bye" and the rows explained, in order.
function Agent.advisor(vm, env)
  local A = Agent.ADVISOR
  vm:showRaw(A.hello)
  if not Upgrades.owned(env.store) then
    vm:showRaw(A.noHouse)
    return "nohouse", {}
  end
  local rows = Agent.advisorRows(env.store, env.progress())
  local labels = {}
  for i, row in ipairs(rows) do labels[i] = row.label end
  labels[#labels + 1] = "CANCEL"
  local seen, prompt = {}, A.menu
  while true do
    local row = rows[env.menu(prompt, labels) or 0]
    if not row then break end
    vm:showRaw(Agent.aboutText(row.key, env.installed))
    vm:showRaw(A[row.state])
    seen[#seen + 1] = row.key
    prompt = A.more
  end
  vm:showRaw(A.bye)
  return "bye", seen
end

return Agent
