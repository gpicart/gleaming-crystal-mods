-- Gleaming Pack: Modern Battles (docs/dev/packs-plan.md): battles as in the later games.
--
-- A pack has no code of its own.  Its manifest names every member and the
-- members' own hard dependencies, flat, so that the launcher's Dependency
-- Resolver offers each one from this repository's Release.  It has no
-- options, no save data and changes nothing in the game; this file only
-- says in the log that the pack is there.
return function(mod)
  mod.log:info("%s: a pack, no code of its own", "Gleaming Pack: Modern Battles")
end
