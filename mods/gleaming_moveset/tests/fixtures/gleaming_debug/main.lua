-- A stand-in for Gleaming Debug in gleaming_moveset's tests: the API the
-- moveset's rows call, recording the pages, lists and battles asked for.
return function(mod)
  local api = mod.exports or {}
  mod.exports = api
  api.pages, api.lists, api.battles = {}, {}, {}
  function api.addPage(page) api.pages[page.id] = page return page end
  function api.list(opts) api.lists[#api.lists + 1] = opts return opts end
  function api.battle(opts) api.battles[#api.battles + 1] = opts return true end
  function api.touch() return "done" end
end
