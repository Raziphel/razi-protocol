# Contributing to Razi Protocol

## Branches and release lines

| Topic | Rule |
| --- | --- |
| Release lines | `main` holds released versions, and CI publishes each merge with a releasable commit. `fix/*` branches start from `dev` and merge into `dev`; release `dev` to `main` as a patch. `feat/*` branches start from `canary` and merge into `canary`; release `canary` to `main` as a minor version. After a release, CI merges `main` into both lines. |
| Which line | Fixes for released content go to `dev`. Bugs in unreleased content go to `canary`. For a crash, a game that will not load, or save corruption, fix on `dev` and immediately open a release PR from `dev` to `main` with the `hotfix` label; the release gate runs the fast `load hotfix` check. |
| Mod list | Change dependencies in `info.json` only in `canary`. In `dev`, remove a mod only when it breaks loading. |
| New mods | Add a new mod as an optional dependency (`?`) in `canary`. Make it required (`+`) only after a targeted Load with `workflow_dispatch` and `optional-mod` succeeds and one release has shipped. |
| Batches | Keep one topic per branch, up to about 15 commits or one workday. Merge with a merge commit; do not squash. Do not mix urgent and non-urgent work, mod-list changes and code, or file moves and logic changes. |
| Stacked PRs | Keep stacks at three PRs or fewer; merge the bottom PR before starting a fourth. |
| `canary` releases | Release `canary` at least once every two weeks. Longer gaps let reverse merges accumulate conflicts. |
| Branch cleanup | Delete a branch after it is merged. Keep `main`, `dev` and `canary` protected from deletion. Do not rename old branches to `deprecated/*`; tag them as `archive/<name>` and delete the branch. |

Do not push directly or force-push to `main`, `dev` or `canary`. CI's release commits are the only direct-write exception.

## Commits and versions

See [Releases in the README](README.md#releases):

- commit subjects are conventional commits (`feat:`, `fix:`, `balance:`, `compat:`…); the type picks the version;
- never edit the version in `info.json` or write a section into `changelog.txt`: CI writes both when it releases;
- every pull request with a player-visible change adds a fragment under [`changes/`](changes/README.md); keep one topic per fragment, with one player-facing entry per line. Use the `info` type for anything players must do when updating a save. Pull requests without a player-visible change use the `no-notes` label;
- CI builds the release notes from fragments and adds mod-list changes from `info.json` without reasons. Do not include the mod list in a fragment;
- keep `release-notes.txt` comment-only in regular pull requests. In a release pull request from `dev` or `canary` to `main`, non-empty text in that file replaces the generated notes in full;
- text that players see (locale) is `fix:` or `feat:`, not `docs:`: `docs:` makes no release.

## Before a pull request

1. Use the real prototype IDs, dependencies and callers of the source mods.
2. Keep saves working: no renamed settings, quest IDs, technologies or locations without a migration.
   If a razi-owned prototype or setting name is removed or renamed, add a migration in `migrations/` and update
   `tests/load/own-names.txt` in the same pull request.
3. A change that a running save notices — `+` dependencies, minimum versions of required mods, pinned or default values of startup settings, removed recipes or crafting categories, map generation — gets a line under Unreleased in `docs/save-changes.md`, and a migration where one is possible.
4. Change the English locale, translations and tests together with the code.
5. Describe a new field of `storage` in `tools/types/storage.lua`: the check reads its type from there.
6. Run `tests/check.sh`; it runs the same checks as the `check` job in CI and needs the factorio-mod-tools toolchain and RaziLib next to this folder. For changes to prototypes, the tech tree, the starmap or the UI, also load the game with the full mod set and an existing save.

## Before a release

1. Land big changes, such as new chapters, compatibility modules or reworks of progression or the starmap, in `canary` at least a day before a `canary` release pull request. After that, merge fixes only.
2. Make a release pull request from `dev` or `canary` to `main` at a commit that passed the `Load` workflow with optional mods (`gh workflow run load.yml --ref dev` for `dev`, or `gh workflow run load.yml --ref canary` for `canary`) and a load of an existing save with the full mod set. On the push to `main`, Load runs the required and recommended mods on Normal and Nightmare with FUnit, the optional mods on Normal and the upgrades from the latest tags of three minor releases; the release job waits for that run and does not publish when it fails. If the push changes no path watched by Load, it uses the latest Load push run on `main`.
   Put the text under Unreleased in `docs/save-changes.md` into the release description.
   Leave `release-notes.txt` comment-only to use the fragments collected from pull requests. Edit it only in the release pull request when replacing the generated notes in full; do not make partial edits to the generated text.
3. For a hotfix, fix on `dev` and immediately open a release pull request from `dev` to `main` with the `hotfix` label. Keep the PR checks green and load it on an existing save before merging. On the resulting push, the gate waits for the `load hotfix` job: stable Factorio, Normal difficulty, without FUnit. The full Load still runs in parallel; if it fails or is cancelled, CI opens or updates an issue with the `hotfix-load` label. A later release whose push starts no Load run of its own needs that full Load to have passed. Review that issue; CI brings the release commits back into both lines.

## Where a file goes

| Folder | What goes there |
| --- | --- |
| `prototypes/fixes/<mod>/` | A mistake of another mod: a crash, a wrong value, a typo, missing data. `common/` when it spans several mods. The order is in `prototypes/fixes/init.lua` |
| `prototypes/compatibility/<mod>/` | Mods working together as they are meant to: homes of enemies, cards in the labs of other mods, gates |
| `prototypes/balance/<mod>/` | Amounts, prices, productivity. A recipe loop goes under `razi-resource-loops` (`prototypes/balance/resource_loops.lua`) |
| `prototypes/world/`, `technology/`, `industry/`, `difficulty/`, `ui/` | What this mod adds itself |
| `scripts/<topic>/` | The control stage, by topic. `scripts/compatibility/<mod>/` for another mod. Handlers register in `scripts/events/` |
| `scripts/world/` | Changes to existing planet and surface behavior in the control stage |
| `scripts/difficulty/` | Difficulty settings stored in a save and synchronized when its configuration changes |
| `lib/` | Read by both the data and the control stage |
| `settings/` | Settings, one file per group |

`<mod>` is the name from the `info.json` of that mod. `control.lua`, `settings.lua` and the `data*.lua` files hold only the order of calls.

Spaces in a mod name become `_` in the folder name (`prototypes/fixes/flare_stack/` for Flare Stack).

A fix says what is broken and where, with `file:line` of the other mod. Find it with `python3 tools/mod-src.py grep 'pattern' --mod MOD`; inspect context with `python3 tools/mod-src.py show MOD path`. If the author did it on purpose, it is a balance decision of this mod: it goes to `balance/`, and its comment says so. A name that replaces a translated one keeps the original as a fallback, so other languages do not fall back to English.

Past about 500 lines a file is split by meaning. Moves and splits go in their own commits, without changes to the logic, and a data dump before and after has to be identical.

## Pull requests

- The title is a conventional commit.
- The description is a short list of what changes.
- CI (`check`: Lua 5.2 syntax, luacheck, emmylua_check against the Factorio API, `changelog.txt` format, Lua tests) must be green before merging.
- `Load` (`.github/workflows/load.yml`) loads the mod with its dependencies in a headless game on Normal and Nightmare when a pull request changes code, data, settings or locale; a pull request from a fork gets no mod download and skips it. It then runs the tests of `tests/funit/`. `tests/load/run.sh` runs the same checks locally and fails on new warnings in the game log; put known lines from other mods in `tests/load/log-allowed.txt` with a reason. The last mod of the load, `tests/load/check-mod/`, fails it from 90 % of an engine limit (tile effects, trivial smokes, collision layers; recipes from 55000) and on the rules of `invariants.lua`: a recycling recipe built from another recipe of the item, an E.A.R.S. or Tenebris copy that lacks a crafting category, lab input or surface condition of its machine, a foundation tile that lets Nuclear Steps trains in, a visible item nothing the player unlocks makes. Accept a case in `tests/load/check-mod/exceptions.lua` with a reason. A nightly run also loads the optional mods of `tests/load/optional-mods.txt` on Normal; once a week, each mod in that file is loaded on its own as well. Add a mod there when razi gets code for it.

`pelagos` and `dea-dia-system` have no Factorio 2.1 release. The automated load checks exclude both mods, so their
compatibility is not covered by routine tests. When changing compatibility code for either mod, test a separate load
with that mod enabled.

## Pull requests from forks

`Load` is skipped for pull requests from forks because GitHub does not provide the mod-download secret to that run.
Before merging, push the same commit to a branch in this repository, run `Load` on that branch with
`gh workflow run load.yml --ref YOUR_BRANCH` (replace `YOUR_BRANCH` with the internal branch name), and add the run link
to the pull request.

## When a release fails

If `check` or `load gate` fails, the `release` job has not run and nothing was published. Fix the failure and rerun the
Release workflow.

If `release` fails, take the version from its log and check the tag, GitHub release and mod portal:

```bash
tag=vX.Y.Z # use the version from the Release log
git ls-remote --tags origin "refs/tags/$tag" "refs/tags/$tag^{}"
gh release view "$tag"
curl -fsS https://mods.factorio.com/api/mods/razi-protocol | jq -r '.releases[-1].version'
```

| Tag | Portal | GitHub Release | What to do |
| --- | --- | --- | --- |
| absent | absent | absent | Nothing was published. If `main` already has a `chore(release): …` commit without a tag, revert it with `git revert` in a pull request. Fix the cause and rerun Release. |
| present | absent | absent | Build the zip from the tag and upload it to the portal manually: run `git checkout vX.Y.Z`, then `git archive --prefix=razi-protocol_X.Y.Z/ -o razi-protocol_X.Y.Z.zip vX.Y.Z`. This includes the `razi-protocol_X.Y.Z/` folder and omits files marked `export-ignore`, like the release pack. On the mod page, choose **Upload new version**. Then create the GitHub Release as in the next row. Do not move or delete the tag. |
| present | present | absent | Create the GitHub Release with `gh release create vX.Y.Z razi-protocol_X.Y.Z.zip --title vX.Y.Z --notes "<the section of this version in changelog.txt>"`. |
| present | present | present | The release passed. Do not rerun Release. |

## Story text

Story text is written in `locale/en/story-*.cfg` and tried in the game in writer mode. See [docs/writing-guide.md](docs/writing-guide.md); the list of slots is [docs/story-slots.md](docs/story-slots.md), built by `lua tools/story_slots.lua --write`.

## Writing a test

- A test must be able to fail. Run a new test without the change first and see it fail.
- A mock refuses what the game refuses. If the game raises on an unknown entity, the mock raises too; a mock that answers anything hides the crash.
- Check what the game does before writing it into a test: the [API docs](https://lua-api.factorio.com/latest/) or a run in the game.
- Expected values come from the design, not from the function under test.
- Never weaken, skip or delete a test to make a fix pass. A failing test may be wrong: check its setup first, and say in the pull request if you change it.
- What only the running game shows (a real player and GUI, the prototypes as loaded) goes in `tests/funit/`, written for the FUnit mod; `tests/load/run.sh` runs it after the load check (`--no-funit` skips it).

## Design rules

1. **Source mods own their content.** Use their real prototype IDs and mechanics; patch them only on purpose, with a comment saying why.
2. **Progression is meaningful, not circular.** Every required technology stays reachable with the labs, science, routes and prerequisites that exist. An installed world is researched before the gateways of the next star system (`prototypes/technology/gates/regional_research_bridges.lua`, worlds in `prototypes/world/systems/world_roster.lua`): the worlds of Solaris and Nyxaris before Vibrant and Vespera, those of Vibrant and Vespera before Beetlejuice and Umbra, those of Beetlejuice and Umbra before Outer Frontier Mastery. A world whose research would wait for its own gateway is skipped with a line in the log, not woven. With `razi-planetary-interdependence` off nothing is woven. The exceptions, with a reason each, are in `prototypes/world/systems/optional_worlds.lua`: Balack, Skewer Shattered, Rabbasca Underground, Eneas and Nexus stay off the path, and so do the science packs of Rabbasca and those mods; research outside the path may need such packs (the choice of the mod that owns it). Ferrum is woven, and the path may need its robotics pack. Dea Dia is on the path through the Nyxaris card in every mode.
3. **Travel routes are gameplay.** The starmap stays legible; danger and asteroid exposure show real route properties.
4. **The journal is honest.** Its progress tracks real research, discovery and construction.
5. **Save compatibility comes first.**
6. **Performance is a feature.** Prefer load-time data, bounded UI work and settings for heavy behaviour.
7. **Native Factorio readability over ornament.**
8. **Compatibility fails soft.** A missing optional mod skips only the affected feature; required dependencies are explicit in `info.json`.
9. **Respect upstream authors.** Keep attribution, do not copy unlicensed textures or code.

## Avoid

- Hard dependencies on optional mods.
- Duplicating source recipes or research.
- Fake research completion or quest rewards.
- Moving a planet without updating its routes.
- UI rebuilt every tick.
- Code that is not wired in.

## Mistakes to avoid

- **A version number in names or text.** CI picks the version from the commits when a pull request lands in `main`, and nobody knows it before. No version in a branch name, a commit subject, a pull request, a changelog line or the locale: not `3.0.2`, not "release notes for 3.0.2".
- **Many commits for one change.** One change is one commit with its test inside. No commits with only a test, no commit that fixes the commit before it, no two commits with the same message. Squash before pushing.
- **Starting without a look at what is open.** Check the open pull requests and branches first: a bug may be fixed already.
- **Overriding a player's choice.** A setting that another mod gives the player stays the player's. Do not pin it.
- **A fix wider than the report.** Fix the reported case. Do not change every location in the pack, or difficulty that nobody asked to change, in passing.
- **Pushing with red tests.** Run `tests/run.sh` before every push.
- **A number that does not match its name.** `HOUR_TICKS` is 216000, not 3600. Check every time and amount against its unit.
