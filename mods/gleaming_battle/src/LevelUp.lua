-- The level-up box (PR 4): after "X grew to level N!", Crystal's box of the
-- new stats becomes a card in Gleaming's look, in two pages as Gleaming
-- had it: first each stat as it was with what it gained ("+3" in green),
-- then, on A or B, the new stats alone; A or B again closes it.
--
--   * Mon.gainExperience (wrap): the stats before the award, kept for the
--     mon in a weak table (never on the mon, which is saved).  A jump of
--     several levels in one award is one box, from the first stats to the
--     last, as the engine has one "grew to level" line for it.
--   * BattleState:drawStatsBox (wrap): the card where Crystal's box was, on
--     the flat screen and in 3D (the voxel battle draws it through
--     drawBottom), with the wide screen's offset.
--   * BattleState:update (wrap): the first A or B that would close the box
--     turns it to the totals page instead.
local LevelUp = {}

LevelUp.ROWS = {
  { "HP", "hp" }, { "Attack", "attack" }, { "Defense", "defense" },
  { "Sp. Atk", "specialAttack" }, { "Sp. Def", "specialDefense" }, { "Speed", "speed" },
}
LevelUp.W, LevelUp.ROW_H = 84, 8
LevelUp.GAIN = { 56, 168, 80 }

-- mon -> its stats before the last award that levelled it.
LevelUp.before = setmetatable({}, { __mode = "k" })

-- A party mon's stats in the rows' keys (the HP is the max HP).
function LevelUp.statsOf(mon)
  local s = type(mon) == "table" and mon.stats or {}
  return { hp = mon and mon.maxHp or s.hp, attack = s.attack, defense = s.defense,
    specialAttack = s.specialAttack, specialDefense = s.specialDefense, speed = s.speed }
end

-- The rows: { label, old, new, gain } in the box's order.
function LevelUp.rows(old, new)
  local rows = {}
  for i, row in ipairs(LevelUp.ROWS) do
    local now = tonumber(new[row[2]]) or 0
    local was = tonumber(old[row[2]]) or now
    rows[i] = { label = row[1], old = was, new = now, gain = now - was }
  end
  return rows
end

-- The box for `mon`: its rows and page ("diff" with stats from before the
-- award, else "totals").
function LevelUp.boxFor(mon, before)
  local old = before and before[mon]
  return { mon = mon, rows = LevelUp.rows(old or LevelUp.statsOf(mon), LevelUp.statsOf(mon)),
    page = old and "diff" or "totals" }
end

-- A or B on the box: "totals" when it turns the page, "close" when it closes.
function LevelUp.press(box)
  if box and box.page == "diff" then
    box.page = "totals"
    return "totals"
  end
  return "close"
end

function LevelUp.height()
  return 12 + 2 + #LevelUp.ROWS * LevelUp.ROW_H + 2
end

-- The card's draw list at (x, y): the navy bar with the name, a row per
-- stat.  `name` mixed case.  (The level is on the Pokemon's own card.)
function LevelUp.card(kit, box, name, x, y)
  local out = {}
  local C = kit.Palette.COL
  local w, h = LevelUp.W, LevelUp.height()
  kit.Draw.card(out, x, y, w, h)
  out[#out + 1] = { rect = C.outline, x = x, y = y, w = w, h = 12, r = 4 }
  out[#out + 1] = { rect = C.outline, x = x, y = y + 7, w = w, h = 5 }
  out[#out + 1] = { call = "text", text = name, x = x + 5, y = y + 2, ink = C.white, name = name }
  local right = x + w - 6
  for i, row in ipairs(box.rows) do
    local ry = y + 12 + 2 + (i - 1) * LevelUp.ROW_H
    out[#out + 1] = { small = row.label, x = x + 6, y = ry + 1, colour = C.ink, row = row.label }
    if box.page == "diff" then
      local gain = "+" .. tostring(row.gain)
      local gw = kit.SmallFont.width(gain)
      out[#out + 1] = { small = gain, x = right - gw, y = ry + 1, colour = row.gain > 0 and LevelUp.GAIN or C.grey,
        gain = row.gain }
      local old = tostring(row.old)
      out[#out + 1] = { small = old, x = right - 22 - kit.SmallFont.width(old), y = ry + 1, colour = C.grey,
        old = row.old }
    else
      local new = tostring(row.new)
      out[#out + 1] = { small = new, x = right - kit.SmallFont.width(new), y = ry + 1, colour = C.ink,
        new = row.new }
    end
  end
  return out
end

-- Wraps Mon.gainExperience, BattleState drawStatsBox and update.  `draw`
-- (kit, state, box, ox) draws the card; it is skipped (Crystal's box) when
-- `on()` is false.  Returns whether it is in place.
function LevelUp.install(Patch, on, draw, log)
  local okM, Mon = pcall(require, "src.battle.gen2.Mon")
  local okB, BattleState = pcall(require, "src.ui.gen2.BattleState")
  if not (okM and okB and type(Mon) == "table" and type(BattleState) == "table"
      and type(Mon.gainExperience) == "function" and type(BattleState.drawStatsBox) == "function") then
    return false
  end
  local before = LevelUp.before
  Patch.wrap(Mon, "gainExperience", "gleaming_battle.levelUp", function(original, mon, ...)
    local old = type(mon) == "table" and mon.stats and LevelUp.statsOf(mon) or nil
    local result = original(mon, ...)
    if old and type(result) == "table" and (result.levels or 0) > 0 then
      before[mon] = old
    end
    return result
  end)
  Patch.wrap(BattleState, "drawStatsBox", "gleaming_battle.levelUp", function(original, self, mon, ox, ...)
    if LevelUp.failed or not on() or not mon then return original(self, mon, ox, ...) end
    local box = rawget(self, "gleamingLevelBox")
    if not box or box.mon ~= mon then
      box = LevelUp.boxFor(mon, before)
      rawset(self, "gleamingLevelBox", box)
    end
    local ok, err = pcall(draw, self, box, ox or 0)
    love.graphics.setColor(1, 1, 1, 1)
    if ok then
      LevelUp.drawn = (LevelUp.drawn or 0) + 1
      return
    end
    LevelUp.failed = true
    if log then log("level-up card off for this session, Crystal's box instead: %s", tostring(err)) end
    return original(self, mon, ox, ...)
  end)
  Patch.wrap(BattleState, "update", "gleaming_battle.levelUp", function(original, self, ...)
    local mon = self.phase == "stats-box" and self.statsBoxMon or nil
    local result = original(self, ...)
    if mon and self.statsBoxMon == nil and self.phase == "resolving" then
      local box = rawget(self, "gleamingLevelBox")
      if on() and not LevelUp.failed and box and box.mon == mon and LevelUp.press(box) == "totals" then
        self.statsBoxMon = mon
        self.phase = "stats-box"
      else
        rawset(self, "gleamingLevelBox", nil)
        before[mon] = nil
      end
    end
    return result
  end)
  return true
end

return LevelUp
