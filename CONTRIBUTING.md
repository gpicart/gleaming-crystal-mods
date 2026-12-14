# Working on this repository

These mods are developed here, in the open: every change is a pull request to `main`. This page is the short list of rules a pull request follows.

## The rules

- **English.** Code, comments, docs, commit messages and pull requests are in English.
- **No private name or address.** Commits are made with a GitHub no-reply address (`<id>+<login>@users.noreply.github.com`), as author and as committer. Turn on "Keep my email addresses private" in GitHub's e-mail settings before your first commit.
- **No ROM and nothing extracted from one**: no ROM, save, state, cartridge, cache or game data. The player supplies their own Crystal ROM. Facts a mod needs about the games are typed by hand.
- **Never touch the engine.** Public hooks first; `Patch.wrap` (permission `engine_internals`) only where no hook exists.
- **No file over 1 MiB**, and no screenshots or mock-ups in the repository.
- **One squashed commit per pull request.** `main` takes squash merges only.
- **A feature starts with a plan.** New features are brainstormed, then written as `docs/dev/<feature>-plan.md` before any code. Bug fixes and very small changes skip this.
- **What the player sees is written down.** A change the player can notice adds its line to `CHANGELOG.md` and updates the mod's README in the same pull request.

## Layout

One folder per mod, `mods/<id>/`: `manifest.json`, `main.lua`, `src/`, `README.md` and `tests/`. A mod's tests are `mods/<id>/tests/*_test.lua`; they run on LuaJIT from the repository's root, with gen1recomp's modules taken from `.upstream/`. A mod's tests only use its own folder and the engine, never another mod's.

On a pull request the CI runs only the tests of the mods it touches (`scripts/test.sh --changed`); a change to the shared test setup (`scripts/test.sh`, `tools/upstream.sh`, `ci.yml`, `.luacheckrc`) runs them all, and a docs-only change runs none. Every push to `main` runs them all.

## Before a pull request

One command runs every check the CI makes, against the newest `main`:

    scripts/preflight.sh --title "<title>" --body-file <body.md>   # before opening it
    scripts/preflight.sh --pr <number>                             # before asking for the merge

It installs LuaJIT and luacheck when they are missing (apt), merges `origin/main` into the branch, then runs `luacheck .`, **every** suite (`scripts/test.sh`), `tools/public_check.sh` and `tools/identity_check.sh` over the branch's commits and the pull request's title and body. Run it again right before asking for a merge: other pull requests land in between, and the repository's own tests (`tests/`, the packs and the cartridges) read every mod, so a branch that passed alone can fail against the new `main`.

What usually turns a first CI run red, and how the preflight catches it:

- **luacheck**: a line over 120 characters, an unused argument or a shadowed local, often in a test or a driver. Run it; do not assume it is clean.
- **identity**: the owner's display name in the pull request's text, most often its "Requested by" line. The public name is gpicart everywhere. Pass the body to the preflight before opening the pull request.
- **a repository test after another merge**: only the full run against the newest `main` sees it.

The steps one by one, when one needs running alone:

    tools/upstream.sh                      # gen1recomp at the pinned commit, in .upstream/
    scripts/test.sh                        # every suite; --changed origin/main for a quick pass
    luacheck .                             # .luacheckrc
    tools/public_check.sh                  # English, names, ROM data, file sizes
    tools/identity_check.sh origin/main..HEAD

The CI runs the same checks on every pull request, and they must pass before it merges.

Releases are created as drafts; the owner publishes them.
