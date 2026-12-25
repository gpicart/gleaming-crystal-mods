# For developers

- `mods/<id>/`: one folder per mod, with its manifest, code, README and tests.
- `tools/`: `upstream.sh` (checks out the pinned gen1recomp in `.upstream/`), `public_check.sh` and `identity_check.sh` (the checks every pull request runs), `release.sh` (the Release zips; [docs/dev/releasing.md](dev/releasing.md)), `driver.sh` (runs a mod's game driver on the real game with your own ROM: Crystal, or Gold or Silver with `VERSION`), `ai_report.sh` (the trainer AI simulator: every trainer of the game against a stock team, [docs/dev/ai-baseline.md](dev/ai-baseline.md)).
- `scripts/test.sh`: runs every mod's tests on LuaJIT, after `tools/upstream.sh`.
- [CONTRIBUTING.md](../CONTRIBUTING.md): the rules a pull request follows and the checks to run before one.
- `docs/dev/`: plans and engineering notes.

gen1recomp itself is not in this repository. The mods are pinned to its release v0.4.7 (commit `b4bb287`) for tests, and `tools/upstream.sh` checks out that commit unchanged. Newer releases are accepted too, with no upper bound.
