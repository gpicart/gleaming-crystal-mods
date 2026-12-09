-- The engine's radio card (src/ui/gen2/Pokegear.lua) with Gleaming's dial
-- (docs/dev/ui-plan.md, gleaming_pokegear PR 4).
--
-- The engine keeps the model: the knob (0 to 80, the save keeps it), the
-- stations each place hears, the shows, their music.  This patches:
--
--   update     on the radio, up and down jump to the next station heard
--              here (src/RadioView.lua's step) and tune it with the
--              engine's own tuneRadio; down from the lowest is OFF.  The
--              card opens on the nearest station when the knob sits on
--              dead air.  Left, right and B are the engine's and
--              src/Gear.lua's.  A on Chill or Battle Channel plays the
--              next song (src/Stations.lua).
--   drawRadio  the dial, the tuned station and Crystal's box as cards
--
-- Everything hands over to the engine with POKEGEAR CRYSTAL or after a
-- drawing error (src/Gear.lua's `active`).
local base = tostring(...):gsub("Radio$", "")
local RadioView = require(base .. "RadioView")
local Apps = require(base .. "Apps")
local Stations = require(base .. "Stations")

local Radio = {}

Radio.drawn = 0

-- The station the show is playing ("ROCKET_RADIO_3" while Team Rocket
-- holds the tower), or nil.
function Radio.show(gear)
  local radio = gear.radio
  return radio and radio.cur or nil
end

-- What the card shows for `gear`.
function Radio.view(gear)
  local row = gear:currentStation()
  local radio = gear.radio
  local lines = {}
  if row and row.station and radio then lines = { radio.top or "", radio.bottom or "" } end
  lines = Stations.cardLines(gear) or lines
  return RadioView.view(gear:stations(), gear.tuningKnob or 0, Radio.show(gear), lines)
end

-- Tunes `gear` to `knob` the engine's way.
function Radio.tune(gear, knob)
  if knob == gear.tuningKnob then return false end
  gear.tuningKnob = knob
  gear:tuneRadio()
  return true
end

function Radio.install(Patch, engine, kit, active, fail, ctx)
  local Pokegear = engine.Pokegear
  local width = kit.SmallFont.width

  Patch.wrap(Pokegear, "update", "gleaming_pokegear.radio", function(update, self, dt, ...)
    local card = self:card()
    if not (active(self) and card and card.id == "radio") then
      self.gleamingRadioOpen = nil
      return update(self, dt, ...)
    end
    local input = self.game and self.game.input
    if not input or input:wasPressed("left") or input:wasPressed("right") then return update(self, dt, ...) end
    self:ensureTuned()
    if not self.gleamingRadioOpen then
      self.gleamingRadioOpen = true
      Radio.tune(self, RadioView.snap(self:stations(), self.tuningKnob))
    end
    local delta = (input:wasPressed("up") and 1) or (input:wasPressed("down") and -1) or 0
    if delta ~= 0 then
      Radio.tune(self, RadioView.step(self:stations(), self.tuningKnob, delta))
    elseif input:wasPressed("a") then
      Stations.skip(self)
    end
    self:tickRadio()
  end)

  Patch.wrap(Pokegear, "drawRadio", "gleaming_pokegear", function(drawRadio, self, ...)
    if not active(self) then return drawRadio(self, ...) end
    local ok, err = pcall(function()
      self:ensureTuned()
      local v = Radio.view(self)
      self.gleamingRadioView = v
      local list = RadioView.screen(v, kit)
      Apps.bar(list, "radio", nil, width)
      kit.Draw.list(list, { text = ctx.text })
      Radio.drawn = Radio.drawn + 1
    end)
    if not ok then
      fail(err)
      return drawRadio(self, ...)
    end
  end)
  return true
end

return Radio
