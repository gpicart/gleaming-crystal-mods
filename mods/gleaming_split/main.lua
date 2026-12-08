-- Gleaming Split: the physical/special split for Pokemon Crystal
-- (docs/dev/split-plan.md).
--
-- This file only loads the modules, in order.  So far that is the category
-- table alone: nothing in a battle changes yet (plan, PR 1).
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Categories = require(src .. "Categories")
  mod.gleamingSplit = { Categories = Categories }
end
