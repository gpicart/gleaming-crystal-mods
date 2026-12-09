-- A test stand-in for Gleaming Debug: `addPage`, `list` and `battle`, which
-- keep what they are handed.
return function(mod)
  mod.exports = mod.exports or {}
  local ex = mod.exports
  ex.pages, ex.lists, ex.battles = {}, {}, {}
  ex.addPage = function(page) ex.pages[page.id] = page end
  ex.list = function(spec) ex.lists[#ex.lists + 1] = spec end
  ex.battle = function(spec) ex.battles[#ex.battles + 1] = spec return true end
end
