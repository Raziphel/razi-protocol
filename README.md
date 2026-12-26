> Players: the description, downloads and discussion are on the [mod portal page](https://mods.factorio.com/mod/razi-protocol).

# Razi Protocol

Razi Protocol changes research progression, space routes, crafting, and compatibility for *Factorio: Space Age* with Krastorio 2 Spaced Out. It organizes supported maps into seven star systems, an Aegis and Bellicos expedition, and a Deep Space endgame. Nexus and nexus-bosses are required.

## What It Changes

- Groups supported maps into Calidus, Solaris, Nyxaris, Vibrant, Vespera, Beetlejuice, and Umbra. Aegis and Bellicos form a separate expedition; Deep Space is the endgame system.
- Adds discovery technologies and eight system tech cards.
- Places supported planets and their research in the related system progression.
- Adds routes between systems and sets their asteroid danger and route conditions.
- Reworks the endgame around the Edge of Deep Space and the Krastorio 2 intergalactic transceiver. Required Nexus content includes the black-hole route, Oort Cloud, and Sol.
- Replaces Nexus omega-science progression with Deep Space card progression.
- Integrates Eneas support plus Linox, Muria, and Shchierbin into the system progression.
- Routes optional custom enemy mods onto planets that fit their theme, while suppressing default biter noise where appropriate.
- Places optional 248k Redux in the chapters: its fission, fusion and gravitation stages need the Solaris, Vibrant and Umbra cards, its purifier works only on Nauvis, its roboports stay off space platforms and its white hole no longer duplicates items.
- Places optional Exotic Space Industries (the exotic-space-industries-razi fork) in the chapters: its computer, advanced, quantum and exotic ages need the Solaris, Vibrant, Beetlejuice and Deep Space cards, Gaia is a side trip of Vibrant from Fulgora, its power buildings stay within the power of their chapter, and pack gold and lead plates melt into its molten metal.
- Places optional Mech Armor Expanded in the chapters: its MK2, MK3 and MK4 need the Vibrant, Beetlejuice and Deep Space cards, and their grids, inventory and resistances sit between mech armor and the top armor of the pack.
- Supports optional Smart Inserters: pickup and drop points of inserters can be moved from the start, without its technologies; each inserter reaches only as far as its own range, and inserter speeds, upgrades and fast-replace groups stay as without the mod.
- Supports the optional BZ mods (lead, titanium, tin, zirconium, carbon, silicon): pipes, circuits, steel, space platform foundation, sulfuric acid, plastic and scrap recycling keep their vanilla recipes, synthetic diamonds get their own technology, and the clashes with PlanetAthos, Nexus, Arig and Muria are resolved.
- Supports optional Rocket-Silo Construction: the first rocket silo is built in six stages, then the regular rocket silo recipe unlocks with Space platform. A placed construction site cannot be removed, each stage draws 75 MW, and stage changes can bring biter attacks.
- Supports optional Vehicle Wagon 2: its winch takes only the player's own vehicles, and bosses, hidden helpers and other vehicles without an item stay off the wagons, so loading them no longer crashes the game.
- Supports optional Yuoki Industries Railway (YIR) in Calidus: its trains go only where the vanilla ones go (off space platforms, or onto heavy foundation with nuclear-steps), its industrial coke gives 20 MJ instead of 35 MJ, and the vanilla locomotive keeps its stats.
- Adds Science Tab cleanup so system cards, planet science, and research-data items land in more readable groups.
- Adds Vehicles & Infrastructure as a dedicated crafting tab to reduce early Logistics bloat.
- Includes narrow compatibility fixes for K2SO enhancement/tweak mods, route assumptions, late prototype edge cases, and overlapping planet content.

## Systems and Maps

Worlds marked * use an optional or recommended mod.

- **Calidus:** Nauvis, Lignumis*, Muluna, Eneas*, Solar Halo*.
- **Solaris:** Vulcanus, Castra Prime, Arig, Hyarion, Tellus, Corrundum, Igrys.
- **Nyxaris:** Gleba, Moshine, Apia and Carnova, Panglia, Foliax, Velora, Rabbasca*, Terra Palus*, Pelagos*, Dea Dia*, Lemures*, Prosephina*, Nuclear Steps*.
- **Vibrant:** Fulgora, Cerys*, Gaia*, Ribbonia, Paracelsin, Khemia, Shchierbin*.
- **Vespera:** Muria, Athos, Aquilo, Nulla, Rubia, Maraxsis, Balack.
- **Beetlejuice:** Cubium, Linox, Secretas, Frozeta, Ferrum*.
- **Umbra:** Tenebris, Crucible, Vesta, Carna, Arcanyx, Obsidiax, Abacayba*.
- **Aegis and Bellicos:** the Aegis edges, the Warden, Bellicos.
- **Deep Space:** Edge of Deep Space, Nexus, Shattered Planet approach, Oratl* (the black hole), Oort Cloud, Sol, Shattered Planet*, Omni*.

The Aegis survey opens after the Solaris and Nyxaris discoveries. A route from each system reaches the Aegis Frontier Gate. The required path continues through the outer systems to Deep Space.

## System Cards

The mod adds one card for each of the seven star systems and one for Deep Space:

- Calidus Tech Card
- Solaris Tech Card
- Nyxaris Tech Card
- Vibrant Tech Card
- Vespera Tech Card
- Beetlejuice Tech Card
- Umbra Tech Card
- Deep Space Tech Card

## Planet Integrations

Selected integrations change planet placement or discovery progression:

- Bellicos and Aegis retain their complete internal stargate, Warden, asteroid, and pulsar route, but enter the wider campaign from Solaris and Nyxaris. Their original direct Nauvis and Fulgora links are removed to avoid bypassing Razi Protocol's chapter structure.

- Eneas stays an optional early Calidus moon branch when installed.
- Lignumis is an optional start. With the Lignumis mod enabled, a new game starts on that wooden moon of Nauvis and reaches Nauvis with its wooden rocket; without it the game starts on Nauvis as before. Added to a running game, Lignumis keeps the players where they are: the moon opens with its discovery research (10 automation science), and green circuits take its circuit boards unless its startup setting "Enable telescopic circuit recipes" is off. Lignumis CF stays incompatible: it adds the wood and steam packs to every later research.
- Every installed world is researched before the gateways of the next system, unless Planetary interdependence is Off: worlds of Solaris and Nyxaris before Vibrant and Vespera, worlds of Vibrant and Vespera before Beetlejuice and Umbra, and worlds of Beetlejuice and Umbra before Outer Frontier Mastery. Balack, Skewer Shattered, Rabbasca Underground, and Eneas stay off the required path.
- Muria is in Vespera, before Aquilo.
- Shchierbin now branches from Paracelsin instead of hanging directly off the Vibrant slipstream.
- Linox is moved into Beetlejuice as a later Cubium-side branch.

Discovery technologies and routes follow these system assignments.

## Endgame

Nexus and nexus-bosses are required. Razi Protocol replaces Nexus omega-science progression with Deep Space card progression. These technologies come before the Edge of Deep Space:

- Intergalactic Singularity Theory
- Intergalactic Singularity Test Fire
- Stable Intergalactic Singularity
- Intergalactic Signal Lock

Stable Intergalactic Singularity unlocks the transceiver recipe. Activating the transceiver completes Intergalactic Signal Lock, which the research of the Edge needs.

Optional Void Processing is still supported, but it is treated as a late Deep Space branch rather than mandatory core pack content.

## Enemy Routing

Razi Protocol supports several optional enemy packs and places each one where its author or the planet's theme says it belongs. Nauvis keeps the vanilla enemies on every difficulty, and planets with enemies of their own (Gleba, Tellus, Lemures with Dea Dia, and so on) are not touched.

How many planets carry the themed families is the `razi-enemy-habitats` startup setting. Automatic, the default, takes the step of the difficulty level; the steps add up:

| Step | Difficulty | Planets |
| --- | --- | --- |
| None | Easy | No planet. The Electric nests that their mod places on Fulgora and the Cold nests it places on Aquilo are switched off too, and with Fulgora Replicators the new map has no replicator nests (the map settings can bring them back) |
| Normal | Normal, Custom | Hyarion: Armoured. Arig: Arachnids. Moshine: Explosive. Cubium: Toxic. Frozeta: Cold. Ribbonia: Electric. Fulgora (their own planet): Electric, without Fulgora Replicators |
| Wide | Hard | Adds Panglia: Armoured. Athos: Arachnids. Cubium: Explosive. Paracelsin: Cold. Corrundum: Electric, with Fulgora Replicators |
| Widest | Nightmare | Adds Crucible: Armoured and Arachnids |

Fulgora Replicators is optional. It fills the storage islands of Fulgora with its own replicator nests, so with it installed the Electric nests leave Fulgora on every step and move to Corrundum on the wide steps; Ribbonia keeps them either way. Its own nests are never moved or switched off.

A step gives its homes to the planets that have no surface yet when it is chosen; nests that already stand stay, and on the surfaces that exist the new chunks stay free of the Armoured, Toxic and Arachnid nests of planets where they are not at home. The specialist nests (Armoured, Toxic, Arachnids) share the vanilla enemy control, so they are switched off by name on Nauvis, Terrapalus and every other planet that has that control and is not their home, on every step. A family's nests stand on the land tiles of its homes. Where Razi Protocol assigns a themed enemy faction, it also suppresses vanilla biter and worm autoplace so the custom threat actually defines the planet, and the planet carries pollution so that the nests take part in attacks. If you want original enemy behavior instead, the `razi-enable-enemy-routing` startup setting can disable the Razi routing layer.

## Crafting Cleanup

Large modpacks tend to crush the Logistics tab under belts, trains, poles, tiles, vehicles, bots, and random infrastructure from twenty different planets.

Razi Protocol keeps Logistics focused on the normal logistic core, then adds a dedicated `Vehicles & Infrastructure` tab for:

- Vehicles, trains, wagons, and spider-type hardware
- Rails, signals, train stops, ramps, and supports
- Power poles, substations, switches, lightning gear, and collectors
- Floors, landfill, scaffolding, foundations, and platform pieces

It also includes a few narrow balance passes for overlapping unlocks where two planets solve a similar problem in nearly the same way.

## Orbital Salvage

[Razi Rocket Reusability](https://mods.factorio.com/mod/razi-rocket-reusability) (at the version that `info.json` asks for) is a required mod: after a rocket launch a used rocket can drift in next to a space platform, its chunks are crushed back into rocket parts, and the Remnant Beacon draws the wrecks in. Razi Protocol leaves that mod's recipes, research and settings as they are and adds up to three optional bulk-crushing technologies on top: Precision Rocket Reclamation (Remnant Beacon and Fulgora), Cryogenic Rocket Reclamation (Aquilo) and Network Rocket Reclamation (the Precision Control Matrix and Planet Express' interplanetary trade logistics). Network Rocket Reclamation appears only when the Precision Control Matrix research exists (the Planetary interdependence startup setting is not Off) and Planet Express is installed. Each technology processes several chunks per craft, copies the native salvage outputs of the installed pack with a small handling bonus and allows no productivity. Native Rocket Chunk Processing stays available, and none of this gates a planet.

## Compatibility Focus

Razi Protocol is not just a route mod. It is also a cleanup layer for a very busy dependency stack.

It includes targeted fixes for:

- K2SO transceiver and endgame flow
- Nexus research integration
- Science Tab grouping and lab input behavior
- Vehicles & Infrastructure crafting cleanup
- `xy-k2so-enhancements-nulls-fork`
- `nulls-k2so-tweaks`
- Maraxsis placement rules on tiles of other mods
- Tellus settings that would otherwise move Maraxsis out of the intended layout
- Imersite asteroid route distribution in the late game
- Prototype load issues caused by missing place results, next-upgrade targets, or source-mod overlap assumptions

The philosophy is to patch at the seam, not to rename every source mod into something new.

## Required and Optional Mods

Nexus and nexus-bosses are required for the Deep Space progression. Other required and optional mods are listed in `info.json`. Entries marked `+` are recommended; entries marked `?` are optional. Dea Dia, Pelagos, Lignumis, Eneas, and other supported optional maps are included only when their mods are enabled.

With Nuclear Steps, rails and trains on space platforms need heavy foundation on every platform tile and cannot be placed on Cerys.

## Modpack Guidance

For the best results:

- Use the dependency list in `info.json` as the source of truth.
- Updating a save made with 2.x: [docs/updating-from-2x.md](docs/updating-from-2x.md).
- Changes to an existing save by release: [docs/save-changes.md](docs/save-changes.md).
- Install RAZI Library and Razi More Asteroids at the versions that `info.json` asks for; both are required. The library is the shared foundation used directly by Razi Protocol's data-stage compatibility code, and the asteroid mod supplies the eight asteroid families that Razi Protocol lays out across its systems.
- Install Razi Rocket Reusability at the version that `info.json` asks for; it is a required mod now, and the original Rocket Reusability is incompatible with it.
- Heavy Gun Turret is required at the version that `info.json` asks for: the heavy gun turret follows the range and physical projectile damage bonus Krastorio 2 gives the gun turret, so it is no longer weaker than the turret it is made from.
- Treat unsupported route overhauls as incompatible unless explicitly patched.
- Be cautious with collision-layer-heavy add-ons.
- Expect Razi Protocol to disagree with mods that try to define their own parallel late game.

This is especially true for large combat, terrain, water, vehicle, and planet expansions that can collectively push Factorio near its collision-layer cap.

## Releases

Releases are made by CI from `main` ([.github/workflows/release.yml](.github/workflows/release.yml), through [factorio-mod-tools](https://github.com/GreenTech-Solutions/factorio-mod-tools)): a push to `main` with releasable commits since the last tag bumps `info.json`, writes the `changelog.txt` section, uploads the zip to the mod portal and makes a GitHub release.

Before a normal release, the push to `main` runs the full Load: required and recommended mods on Normal and Nightmare with FUnit, optional mods on Normal, and upgrades from the latest tags of three minor releases. The release gate waits for that run. If the push changes no path watched by Load, the gate uses the latest Load push run on `main`.

For a hotfix, fix on `dev` and open a release PR from `dev` to `main` with the `hotfix` label. The main-branch Load run adds `load hotfix` on stable Factorio and Normal without FUnit; the release gate waits for that job while the full Load continues in parallel. A failed or cancelled full Load opens or updates an issue labeled `hotfix-load`. The nightly and weekly reports use their own labels and do not close that issue. Keep the PR checks green and load a hotfix on an existing save before merging.

Razi has two release lines: fixes go through `dev`, and new content through `canary`.

After a release, [.github/workflows/main-into-lines.yml](.github/workflows/main-into-lines.yml) merges `main` into both `dev` and `canary` automatically.

- Every pull request with a player-visible change adds a fragment under [changes/](changes/README.md); CI builds the release notes from those fragments and adds mod-list changes from `info.json`. `release-notes.txt` is reserved for a release pull request, where non-empty text replaces the generated notes.
- Commit messages, and pull request titles when squash merging, are [conventional commits](https://www.conventionalcommits.org/). `feat:` is a minor release; `fix:`, `balance:`, `compat:`, `gui:`, `graphics:`, `sound:`, `locale:`, `perf:` and `control:` are patch releases; a breaking change is a major one. `ci:`, `docs:`, `chore:`, `test:` and `refactor:` release nothing.
- Do not edit the version in `info.json` or the sections of `changelog.txt` by hand, and do not upload zips to the portal: CI does both.
- Files that stay out of the zip are marked `export-ignore` in [.gitattributes](.gitattributes).
- The portal page (title, summary, description, tags) comes from [tools/portal/](tools/portal/): edit it there and run `gh workflow run portal.yml`, or let the Release workflow update it after a release.

How to work on the mod: [contributing.md](contributing.md).

## Support

If you enjoy the mod and want to support future updates:

- Serpent's Garden community: https://serpents.garden
- Discord: https://serpents.garden/discord
- Patreon: https://www.patreon.com/cw/Raziphel
- Foundry community: https://discord.gg/Dn5p7GZpKu

## Credits

Razi Protocol exists because of the wider Factorio modding community. The planets, enemies, mechanics, art, sounds, and icons used by the pack belong to their respective authors and contributors.

Please see [Credits.txt](Credits.txt) for the full acknowledgement list. If you are a mod author and want credit wording adjusted or content removed, contact Raziphel on Discord.
