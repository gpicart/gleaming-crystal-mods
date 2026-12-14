-- The Day-Care's card (docs/dev/screens-rest-plan.md, PR 5; Gleaming
-- Crystal's DayCareCard).
--
-- New information, not a new flow: while the man or the lady talks (the
-- engine's DayCareMenu), a card at the top shows both Pokemon in their care:
-- the icon, the name and gender, the level and the levels gained, who has it
-- and the fee to take it back, and how the two get along when there are two
-- (Crystal's own four answers, DayCareMonCompatibilityText).  Outside, at
-- the egg, and with nobody in, there is no card.  The party menu covers it
-- when it is up.
--
-- The pure part (the model) works without LOVE, for the tests.
local MODULE = ...
local BagView = require((MODULE:gsub("DayCareCard$", "BagView")))
local Text = require((MODULE:gsub("DayCareCard$", "Text")))

local DayCareCard = {}

DayCareCard.TITLE = "Day-Care"
DayCareCard.WHO = { man = "Man", lady = "Lady" }
DayCareCard.EMPTY = "Empty"
-- Breeding.compatibilityText's answers, in three words at most.  A pair
-- with the same DVs ("brimming") never breeds, as 0 ("none").
DayCareCard.BONDS = { none = "Won't breed", brimming = "Won't breed", interest = "Not friendly",
  friendly = "They get along", cares = "Very friendly" }
DayCareCard.BOX = { x = 3, y = 3, w = 154, h = 47 }
DayCareCard.COLOURS = { pink = { 232, 104, 152 }, green = { 40, 168, 72 }, shadow = { 60, 64, 80 },
  male = { 48, 112, 208 }, female = { 216, 56, 48 } }

-- `K` = { Breeding (the engine's), name(mon), gender(mon) -> "male" /
-- "female" / nil, bond(man, lady) -> a compatibilityText word or nil }.
-- Answers { man = side or nil, lady = side or nil, bond = text or nil }, a
-- side being { mon, name, gender, level, grown, fee, who }; nil with nobody in.
function DayCareCard.model(save, data, K)
  local out, any = {}, false
  for _, which in ipairs({ "man", "lady" }) do
    local slot = K.Breeding.side(save, which)
    local mon = slot and slot.mon
    if mon then
      any = true
      local stored, _, grown = K.Breeding.levelGrowth(data, slot)
      out[which] = { mon = mon, name = K.name(mon), gender = K.gender and K.gender(mon) or nil,
        level = stored, grown = grown, fee = K.Breeding.retrievePrice(grown), who = DayCareCard.WHO[which] }
    end
  end
  if not any then return nil end
  if out.man and out.lady and K.bond then
    local b = K.bond(out.man.mon, out.lady.mon)
    out.bond = b and DayCareCard.BONDS[b] or nil
  end
  return out
end

-- Whether the card is up: inside.
function DayCareCard.shown(menu)
  return menu.side ~= "outside"
end

-- A name that fits `w` pixels of the small font.
local function fit(name, w)
  return BagView.SmallFont.fit(name, w)
end

-- ------------------------------------------------------------ drawing

local COL = BagView.COLOURS
local DC = DayCareCard.COLOURS
local function P() return BagView.paint end

-- ctx.icon(mon, x, y) draws the Pokemon's party icon (16x16).
function DayCareCard.draw(m, ctx)
  local p = P()
  local SmallFont = BagView.SmallFont
  local b = DayCareCard.BOX
  local x0, y0, x1 = b.x, b.y, b.x + b.w - 1
  p.fill(DC.shadow, x0 + 1, y0 + 2, b.w, b.h, 4)
  p.fill(COL.bar, x0, y0, b.w, b.h, 4)
  p.fill(COL.paper, x0 + 1, y0 + 12, b.w - 2, b.h - 13, 3)
  p.fill(COL.paper, x0 + 1, y0 + 12, b.w - 2, 3)
  local img = require((MODULE:gsub("DayCareCard$", "BagIcons"))).image("EGG")
  if img then
    p.colour(COL.white)
    love.graphics.draw(img, x0 + 4, y0 + 1)
  end
  SmallFont.print(DayCareCard.TITLE, x0 + 17, y0 + 3, COL.white)
  if m.bond then
    local text = "\xe2\x99\xa5 " .. m.bond
    local w = SmallFont.width(text) + 8
    p.fill(DC.pink, x1 - 3 - w, y0 + 2, w, 9, 3)
    SmallFont.print(text, x1 - 3 - w + 4, y0 + 3, COL.white)
  end
  for i, which in ipairs({ "man", "lady" }) do
    local x = x0 + 3 + (i - 1) * 76
    if i == 2 then p.fill(COL.rule, x - 3, y0 + 15, 1, 28) end
    local s = m[which]
    if s then
      if ctx and ctx.icon then pcall(ctx.icon, s.mon, x, y0 + 14) end
      local name = fit(s.name, 48)
      SmallFont.print(name, x + 19, y0 + 15, COL.ink)
      if s.gender == "male" or s.gender == "female" then
        SmallFont.print(s.gender == "male" and "\xe2\x99\x82" or "\xe2\x99\x80",
          x + 20 + SmallFont.width(name), y0 + 15, DC[s.gender])
      end
      local lv = ("Lv%d"):format(s.level or 1)
      SmallFont.print(lv, x + 19, y0 + 24, COL.ink)
      if (s.grown or 0) > 0 then SmallFont.print("+" .. s.grown, x + 22 + SmallFont.width(lv), y0 + 24, DC.green) end
      SmallFont.print(s.who, x, y0 + 34, COL.grey)
      local fee = "\xc2\xa5" .. s.fee
      SmallFont.print(fee, x + 70 - SmallFont.width(fee), y0 + 34, COL.ink)
    else
      SmallFont.print(DayCareCard.WHO[which], x, y0 + 34, COL.grey)
      SmallFont.print(DayCareCard.EMPTY, x + 19, y0 + 20, COL.grey)
    end
  end
  love.graphics.setColor(1, 1, 1, 1)
end

-- The name a card shows: the nickname, else the species' name, mixed case.
function DayCareCard.name(data, mon)
  local def = data and data.pokemon and data.pokemon[mon.species]
  return Text.mixedCase(mon.nickname or mon.name or (def and def.name) or mon.species or "?")
end

return DayCareCard
