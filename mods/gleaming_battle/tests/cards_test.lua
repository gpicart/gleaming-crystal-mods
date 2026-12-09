-- Gleaming Battle PR 1 (docs/dev/ui-plan.md): the two cards as draw lists,
-- their places in the voxel mod's frame, and the voxel mod's HUD draw
-- replaced (the mod's own draw with the HP boxes hidden from it, the cards
-- over it, its own draw back with BATTLE HUD CRYSTAL or after an error).
--
-- gleaming_ui's kit is a small fake here (tests/FakeKit.lua): a mod's tests
-- use only its own folder and the engine.  The real kit and the real voxel
-- mod are the driver's (tests/drivers/cards.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local kit = require("mods.gleaming_battle.tests.FakeKit")
local Cards = require("mods.gleaming_battle.src.Cards")
local Hud3d = require("mods.gleaming_battle.src.Hud3d")

local function find(list, pred)
  for _, d in ipairs(list) do if pred(d) then return d end end
  return nil
end
local function count(list, pred)
  local n = 0
  for _, d in ipairs(list) do if pred(d) then n = n + 1 end end
  return n
end

-- ---------------------------------------------------------- the enemy's card

do
  local list = Cards.enemy(kit, { name = "RATTATA", level = 3, gender = "female", shiny = true,
    status = "PSN", caught = true, pixels = 24, showLevel = true }, 4, 8)
  local card = find(list, function(d) return d.card end)
  T.eq(card and (card.x .. "," .. card.y .. "," .. card.w .. "," .. card.h), "4,8,104,24", "the enemy's card is 104x24")
  local name = find(list, function(d) return d.call == "text" and d.text == "RATTATA" end)
  T.eq(name and (name.x .. "," .. name.y), "9,10", "the name on the bar, 5 in and 2 down")
  local gender = find(list, function(d) return d.gender end)
  T.eq(gender and gender.x, 9 + 7 * 8, "the gender right after the name")
  T.eq(gender and gender.gender, "female", "the gender is the mon's")
  local star = find(list, function(d) return d.star end)
  T.eq(star and star.x, 9 + 7 * 8 + 8 + 1, "the shiny star after the gender")
  T.check(find(list, function(d) return d.caught end) ~= nil, "the caught ball before the level")
  local lv = find(list, function(d) return d.small == "Lv3" end)
  T.eq(lv and lv.x, 9 + 10, "the level after the ball")
  local hp = find(list, function(d) return d.hp end)
  T.eq(hp and hp.frac, 0.5, "the bar's fill is the battle's pixels of 48")
  T.eq(hp and (hp.x + hp.w), 4 + 104 - 6, "the bar ends 6 from the card's right")
  local badge = find(list, function(d) return d.badge end)
  T.eq(badge and badge.key, "PSN", "the status badge")
  T.eq(badge and badge.y, 8 - Cards.BADGE_RISE, "the badge rises over the card's top edge")
  T.check(find(list, function(d) return d.rim == "PSN" end) ~= nil, "with a white rim round it")

  local plain = Cards.enemy(kit, { name = "PIDGEY", level = 5, pixels = 48 }, 4, 8)
  T.eq(count(plain, function(d) return d.badge or d.rim or d.star or d.caught or d.gender end), 0,
    "no badge, star, ball or gender when there is none")
  local hidden = Cards.enemy(kit, { name = "PIDGEY", level = 5, pixels = 48, showLevel = false }, 4, 8)
  T.check(find(hidden, function(d) return d.small and d.small:match("^Lv") end) == nil,
    "no level when the battle hides it")
end

-- ---------------------------------------------------------- the player's card

do
  local list = Cards.player(kit, { name = "CYNDAQUIL", level = 12, gender = "male", status = "BRN",
    pixels = 10, hp = 9, maxHp = 41, exp = 0.5 }, 50, 50)
  local card = find(list, function(d) return d.card end)
  T.eq(card and card.h, 32, "the player's card is 32 high")
  local nums = find(list, function(d) return d.nums end)
  T.eq(nums and nums.small, "9/41", "the HP numbers")
  T.eq(nums and (nums.x + kit.SmallFont.width(nums.small)), 50 + 104 - 5, "right-aligned 5 from the edge")
  local hp = find(list, function(d) return d.hp end)
  T.eq(hp and (hp.x + hp.w), nums.x - 4, "the bar stops 4 before the numbers")
  local exp = find(list, function(d) return d.exp end)
  T.eq(exp and exp.exp, math.floor((104 - 11) * 0.5 + 0.5), "the experience line half full")
  T.eq(exp and exp.y, 50 + 32 - 8, "along the card's bottom")
  local empty = Cards.player(kit, { name = "A", level = 2, pixels = 48, hp = 1, maxHp = 1, exp = 0 }, 0, 20)
  T.check(find(empty, function(d) return d.exp end) == nil, "no fill at no experience")
end

-- ---------------------------------------------------------- balls, layout, status

do
  local list = Cards.balls(kit, "enemy", 4, 8)
  local balls = find(list, function(d) return d.call == "balls" end)
  T.eq(balls and (balls.x .. "," .. balls.side), (4 + 28) .. ",enemy", "six balls centred on a short card")
  T.eq(find(list, function(d) return d.card end).h, 14, "the balls' card is 14 high")

  local L = Cards.layout(160, 136)
  T.eq(L.enemy.x .. "," .. L.enemy.y, "4,8", "the enemy's card at the top left, room for its badge")
  T.eq(L.player.x .. "," .. L.player.y, (160 - 4 - 104) .. "," .. (136 - 48 - 6 - 32),
    "the player's at the right, just over the bottom zone")
  local wide = Cards.layout(240, 136)
  T.eq(wide.player.x, 240 - 4 - 104, "in a wide frame the player's card stays at the right")

  T.eq(Cards.statusKey(kit, "paralyze", 10), "PAR", "paralyze is PAR")
  T.eq(Cards.statusKey(kit, "toxic", 10), "TOX", "toxic is TOX")
  T.eq(Cards.statusKey(kit, nil, 0), "FNT", "0 HP is FNT")
  T.eq(Cards.statusKey(kit, "doom", 10, "DM "), "DM", "a mod's status: the HUD's own tag")
  T.eq(Cards.statusKey(kit, "doom", 10, "DOOMED"), nil, "unless it is longer than a badge holds")
  T.eq(Cards.statusKey(kit, nil, 10), nil, "no status, no badge")
end

-- ---------------------------------------------------------- the voxel mod's HUD draw

-- A battle screen as Hud3d reads it.
local function screen(over)
  local s = {
    showEnemyHud = true, showPlayerHud = true, ballRows = { enemy = false, player = false },
    shownLevel = 7, shownExp = 32, battle = {},
    enemyMon = { species = "PIDGEY", level = 5, hp = 20, maxHp = 20, gender = "male" },
    playerMon = { species = "CHIKORITA", level = 7, hp = 12, maxHp = 25 },
  }
  local Class = {}
  Class.__index = Class
  function Class.statusHUDVisible() return true end
  function Class:activeMon(side) return side == "enemy" and self.enemyMon or self.playerMon end
  function Class.hudHp(_, mon) return mon.hp end
  function Class.hudHpPixels(_, mon) return math.floor(48 * mon.hp / mon.maxHp) end
  function Class.hudStatus(_, mon) return mon.status end
  function Class.statusTag() return nil end
  function Class.hudCleared() return false end
  function Class.caughtMarkerVisible() return false end
  function Class.name(_, mon) return mon.species end
  function Class.enemyHudName(_, mon) return mon.species end
  for k, v in pairs(over or {}) do s[k] = v end
  return setmetatable(s, Class)
end

-- love.graphics, enough for drawCards: draws recorded.
local G = { draws = {} }
for _, f in ipairs({ "push", "pop", "scale", "setShader", "setColor", "setBlendMode", "translate" }) do
  G[f] = function() end
end
function G.draw(canvas, x, y, _, sx) G.draws[#G.draws + 1] = { canvas = canvas, x = x, y = y, s = sx } end
love.graphics = G

do
  local s = screen()
  local seen = {}
  local r = { x = 10, y = 20, w = 480, h = 408, scale = 3 }
  local function modDraw(state)
    seen.visible = state:statusHUDVisible()
    seen.called = true
    return r
  end
  local captured = {}
  local function capture(_, key, fn)
    captured[#captured + 1] = key
    kit.drawn = {}
    fn()
    return { key = key, lists = kit.drawn }
  end
  local out = Hud3d.draw(kit, modDraw, s, {}, {}, 480, 432, capture)
  T.eq(out, r, "the mod's layout record is returned, as its own draw does")
  T.eq(seen.visible, false, "the mod's draw sees the status HUD hidden: no HP boxes, no panels")
  T.eq(s:statusHUDVisible(), true, "and the screen's own answer is back after it")
  T.eq(rawget(s, "statusHUDVisible"), nil, "with nothing left on the screen")
  T.eq(#G.draws, 2, "two cards drawn")
  local L = Cards.layout(160, 136)
  local enemy, player = G.draws[1], G.draws[2]
  T.eq(enemy.canvas.key, "gleamingBattle.enemy", "the enemy's first")
  local function at(p) return (10 + (p.x - Cards.CAPTURE_X) * 3) .. "," .. (20 + (p.y - Cards.CAPTURE_Y) * 3) end
  T.eq(enemy.x .. "," .. enemy.y, at(L.enemy), "at its place in the frame, at the mod's scale")
  T.eq(player.x .. "," .. player.y, at(L.player), "the player's at its own")
  T.eq(enemy.s, 3, "drawn at the mod's whole scale")
  local list = enemy.canvas.lists[1]
  T.check(find(list, function(d) return d.call == "text" and d.text == "Pidgey" end) ~= nil,
    "the enemy's name, in mixed case")
  T.check(find(list, function(d) return d.gender == "male" end) ~= nil, "its gender")
  local plist = player.canvas.lists[1]
  T.eq(find(plist, function(d) return d.nums end).small, "12/25", "the player's HP numbers")
  T.check(find(plist, function(d) return d.small == "Lv7" end) ~= nil, "the level the bar has reached")
  T.eq(find(plist, function(d) return d.exp end).exp, math.floor((104 - 11) * 32 / 64 + 0.5),
    "the experience the bar has reached")
end

do
  -- A trainer's balls before the send-out, the player's HUD cleared.
  G.draws = {}
  local s = screen({ showEnemyHud = false, ballRows = { enemy = true, player = false } })
  s.hudCleared = function(_, side) return side == "player" end
  local lists = {}
  local function capture(_, key, fn) kit.drawn = {}; fn(); lists[key] = kit.drawn[1]; return { key = key } end
  Hud3d.draw(kit, function() return { x = 0, y = 0, w = 160, h = 136, scale = 1 } end, s, {}, {}, 160, 144, capture)
  T.eq(#G.draws, 1, "one card: the trainer's balls")
  T.check(find(lists["gleamingBattle.enemy"], function(d) return d.call == "balls" end) ~= nil, "the balls' card")
  G.draws = {}
  local quiet = screen()
  quiet.statusHUDVisible = function() return false end
  Hud3d.draw(kit, function() return { x = 0, y = 0, w = 160, h = 136, scale = 1 } end, quiet, {}, {}, 160, 144, capture)
  T.eq(#G.draws, 0, "no card while the battle hides its status HUD (the intro)")
end

do
  -- Installed over a fake voxel library: GLEAMING, CRYSTAL, an error.
  local H = { layout = function() end }
  local modCalls = 0
  H.draw = function() modCalls = modCalls + 1; return { x = 0, y = 0, w = 160, h = 136, scale = 1 } end
  local V = { require = function(name) return name == "GoldBattleHud" and H or nil end }
  local onValue = true
  local logged = {}
  local function log(fmt, ...) logged[#logged + 1] = fmt:format(...) end
  T.eq(Hud3d.install(V, kit, function() return onValue end, log), true,
    "installs over the voxel mod's GoldBattleHud.draw")
  T.eq(Hud3d.install(V, kit, function() return true end), true, "a second install changes nothing")
  local function capture(_, key) return { key = key } end
  G.draws = {}
  H.draw(screen(), {}, {}, 160, 144, capture)
  T.eq(modCalls, 1, "the mod's own draw runs under the cards")
  T.eq(#G.draws, 2, "with the cards over it")
  onValue = false
  G.draws = {}
  H.draw(screen(), {}, {}, 160, 144, capture)
  T.eq(#G.draws, 0, "BATTLE HUD CRYSTAL: the mod's own HUD alone")
  onValue = true
  local broken = screen()
  broken.hudHp = function() error("boom") end
  modCalls = 0
  local s2 = broken
  H.draw(s2, {}, {}, 160, 144, capture)
  T.eq(#logged, 1, "an error in the cards is logged once")
  T.eq(rawget(s2, "statusHUDVisible"), nil, "and the screen keeps its own status HUD")
  G.draws = {}
  H.draw(screen(), {}, {}, 160, 144, capture)
  T.eq(#G.draws, 0, "the mod's HUD from then on")
  T.eq(Hud3d.install({ require = function() return {} end }, kit, function() return true end), false,
    "a voxel mod with no GoldBattleHud.draw: not installed")
end

do
  local s = { game = { data = { pokemon = { PIDGEY = { name = "PIDGEY" } } } } }
  T.eq(Hud3d.speciesCase(s, { species = "PIDGEY" }, "PIDGEY"), "Pidgey", "a species' own name in mixed case")
  T.eq(Hud3d.speciesCase(s, { species = "PIDGEY", nickname = "BIRDY" }, "BIRDY"), "BIRDY",
    "a nickname as the player wrote it")
end

-- gpicart (2026-12-09, tried with Onix and Lugia): the stat tags.
do
  local tags = { { label = "ATK", stage = 2 }, { label = "SPD", stage = -1 }, { label = "ACC", stage = 0 } }
  local list, w = Cards.tags(kit, tags, 10, 20)
  local a, b = find(list, function(d) return d.tag == "Atk+2" end), find(list, function(d) return d.tag == "Spd-1" end)
  T.check(a ~= nil and b ~= nil, "a pill per changed stat, none for an unchanged one")
  T.eq(a.y, 22, "on one row")
  T.eq(w, 28 + 2 + 28, "the row's width")
  local wrapped, ww = Cards.tags(kit, tags, 10, 20, 40)
  local b2 = find(wrapped, function(d) return d.tag == "Spd-1" end)
  T.eq(b2.x .. "," .. b2.y, "14," .. (22 + Cards.TAG_H + 2), "past maxW the next pill starts a new row")
  T.eq(ww, 28, "the widest row's width")
  local L = Cards.layout(160, 144)
  T.eq(L.playerTags.right, 160 - Cards.MARGIN - Cards.W - 3, "the player's tags end left of its card")
  T.eq(L.playerTags.y + Cards.TAG_H, 144 - Cards.BOTTOM_H - Cards.GAP, "along its bottom")
end

-- The flat screen: the cards keep off the pictures (Crystal's back picture
-- ends at x 64, the foe's starts at 96; the move box is 48 tall).
do
  local Flat = require("mods.gleaming_battle.src.Flat")
  local L = Flat.hudLayout(0)
  T.check(L.enemy.x + Flat.W2D <= 96, "the foe's card ends before its picture")
  T.check(L.player.x >= 64, "the player's card starts after its back picture")
  T.eq(L.player.y + Cards.PLAYER_H, 96 - 2, "the player's card just over the move box")
  T.eq(L.playerTags.limit, 3, "three of the player's tags in the menu box's empty left")
  local long = Cards.withWidth(Flat.W2D, Cards.player, kit,
    { name = "Feraligatr", gender = "male", level = 50, hp = 1, maxHp = 1 }, 66, 62)
  local name = find(long, function(d) return d.call == "text" and d.text == "Feraligatr" end)
  local mark = find(long, function(d) return d.gender end)
  T.check(mark.x + 8 <= 66 + Flat.W2D - 2, "ten letters and a gender stay on the narrow card")
  T.eq(name.x, 66 + 2, "the long name starts nearer the edge")
  local short = Cards.withWidth(Flat.W2D, Cards.player, kit, { name = "Onix", level = 5, hp = 1, maxHp = 1 }, 66, 62)
  T.eq(find(short, function(d) return d.call == "text" end).x, 66 + 5, "a short one where it always was")
end

T.finish("gleaming_battle cards")
