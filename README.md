# Razi Protocol

Razi Protocol is a large progression, compatibility, and starmap overhaul for *Factorio: Space Age* built around a huge Krastorio 2 Spaced Out modpack. Its goal is simple: turn a massive pile of excellent planet mods into one coherent campaign.

Instead of leaving every planet on its own island, Razi Protocol rebuilds the run into a chaptered, multi-system expedition with cleaner discovery flow, system milestone cards, routed enemy themes, better map structure, and a longer late-game path into the intergalactic transceiver finale. When Nexus is installed, its black-hole and Sol content becomes an additional Deep Space branch.

## Why It Exists

Big Space Age planet packs are fun, but they also tend to suffer from the same problems:

- Too many disconnected discovery technologies.
- Too many duplicate or overlapping routes on the starmap.
- Too many late researches that ask for walls of unrelated science packs.
- Too many endgame add-ons fighting over the same progression space.
- Too many optional enemy and compatibility mods that do not naturally land where they make thematic sense.

Razi Protocol is the layer that turns that chaos into an intentional galaxy route.

## What It Changes

- Rebuilds the starmap into named progression chapters: Calidus, Solaris, Nyxaris, Vibrant, Beetlejuice, and Deep Space, with the Aegis/Bellicos pulsar expedition south of Solaris and Nyxaris, reached from the Slip Streams of both.
- Adds system discovery technologies for the major custom systems.
- Adds system tech cards so later progression can ask for chapter mastery instead of giant science-pack soups.
- Rehomes many planets so they sit in a cleaner route and unlock order.
- Integrates optional Eneas support plus Linox, Muria, and Shchierbin directly into the intended campaign flow.
- Cleans up a large amount of route clutter from source mods that were not designed around one shared starmap.
- Reworks endgame flow around the solar-system edge and intergalactic transceiver, with an expanded black-hole route when optional Nexus is installed.
- Replaces Nexus omega-science clutter with a more readable Deep Space card-driven endgame when Nexus is present.
- Routes optional custom enemy mods onto planets that fit their theme, while suppressing default biter noise where appropriate.
- Places optional 248k Redux in the chapters: its fission, fusion and gravitation stages need the Solaris, Vibrant and Deep Space cards, its purifier works only on Nauvis, its roboports stay off space platforms and its white hole no longer duplicates items.
- Places optional Exotic Space Industries (the exotic-space-industries-razi fork) in the chapters: its computer, advanced, quantum and exotic ages need the Solaris, Vibrant, Beetlejuice and Deep Space cards, Gaia is a side trip of Vibrant from Fulgora, its power buildings stay within the power of their chapter, and pack gold and lead plates melt into its molten metal.
- Places optional Mech Armor Expanded in the chapters: its MK2, MK3 and MK4 need the Vibrant, Beetlejuice and Deep Space cards, and their grids, inventory and resistances sit between mech armor and the top armor of the pack.
- Supports optional Smart Inserters: pickup and drop points of inserters can be moved from the start, without its technologies; each inserter reaches only as far as its own range, and inserter speeds, upgrades and fast-replace groups stay as without the mod.
- Supports the optional BZ mods (lead, titanium, tin, zirconium, carbon, silicon): pipes, circuits, steel, space platform foundation, sulfuric acid, plastic and scrap recycling keep their vanilla recipes, synthetic diamonds get their own technology, and the clashes with PlanetAthos, Nexus, Arig and Muria are resolved.
- Supports optional Rocket-Silo Construction: the first rocket silo is built in six stages, then the regular rocket silo recipe unlocks with Space platform. A placed construction site cannot be removed, each stage draws 75 MW, and stage changes can bring biter attacks.
- Supports optional Vehicle Wagon 2: its winch takes only the player's own vehicles, and bosses, hidden helpers and other vehicles without an item stay off the wagons, so loading them no longer crashes the game.
- Supports optional Yuoki Industries Railway (YIR) in Calidus: its trains go only where the vanilla ones go (off space platforms, or onto heavy foundation with nuclear-steps), its industrial coke gives 20 MJ instead of 35 MJ, its u1 and u3 fuel recipes make the fuel they are named after, and the vanilla locomotive keeps its stats.
- Adds Science Tab cleanup so system cards, planet science, and research-data items land in more readable groups.
- Adds Vehicles & Infrastructure as a dedicated crafting tab to reduce early Logistics bloat.
- Includes narrow compatibility fixes for K2SO enhancement/tweak mods, route assumptions, late prototype edge cases, and overlapping planet content.

## Campaign Structure

Razi Protocol treats the galaxy like a sequence of chapters instead of a flat bucket of planets.

### Calidus

Calidus is the early foundation chapter. It covers the base Space Age setup and the first inner-system layer, including Muluna, optional Cerys, optional Eneas support, and the optional Lignumis start. This is where the pack establishes the first milestone card: Calidus Tech Card.

### Aegis and Bellicos

Aegis and Bellicos sit south of Solaris and Nyxaris. The Aegis survey research (`discovery-aegis-outer`) needs both first-frontier discoveries and opens the Aegis Frontier Gate; one route leads to it from each Slip Stream (112,000 km from Solaris, 118,000 km from Nyxaris). The routes and the links inside Aegis carry big asteroids but no huge ones, and the danger tops out at 8. The inner Aegis and Bellicos research needs the Beetlejuice discovery. The complete source route inside Aegis remains, and the far-side Bellicos stargate is removed. Lightweight and Pulsar Science still contribute to Deep Space mastery.

### Solaris

Solaris is the first major custom-system branch. It brings Castra Prime, Arig, Hyarion, Tellus, and Corrundum into a single connected route. This is where the campaign stops feeling like vanilla Space Age and starts feeling like a true multi-system pack.

### Nyxaris

Nyxaris is the shared mid-tier chapter. It groups Nyxaris, Apia Carnova, Moshine, and Panglia into one broader progression stage, and absorbs optional Dea Dia, Pelagos and Terra Palus progression when they are installed.

### Vibrant

Vibrant is the exotic science chapter. It holds Ribbonia, Paracelsin, Muria, Aquilo, Rubia, Maraxsis, and Shchierbin. It is the point where the campaign starts leaning into stranger science packs, more specialized planets, and stronger thematic enemy placements.

### Beetlejuice

Beetlejuice is the harsh outer-system chapter. It includes Cubium, Tenebris, Crucible, Vesta, Secretas, Frozeta, and the route toward the solar-system edge. Linox also lives here now as a later side branch, instead of remaining attached to Vulcanus or Solaris.

### Deep Space

Deep Space is the final chapter. Its required route culminates in the intergalactic transceiver chain. Optional Nexus expands that chapter through the black-hole approach, black hole, Oort Cloud, and Sol, while optional Void Processing can add another late branch.

## System Cards

System cards are the backbone of the technology cleanup.

Without Razi Protocol, late-game research in a giant planet pack often becomes unreadable because every technology demands huge walls of planet-specific science packs. Razi Protocol compresses earlier system mastery into milestone cards:

- Calidus Tech Card
- Solaris Tech Card
- Nyxaris Tech Card
- Vibrant Tech Card
- Beetlejuice Tech Card
- Deep Space Tech Card

That keeps the tree readable while still preserving the feeling that every chapter matters. You still have to conquer the system. You just do not have to stare at fifteen separate science icons every time you open the tech screen.

## Planet Integrations

Several planets are not just "supported"; they are deliberately placed into the campaign.

- Bellicos and Aegis retain their complete internal stargate, Warden, asteroid, and pulsar route, but enter the wider campaign from Solaris and Nyxaris. Their original direct Nauvis and Fulgora links are removed to avoid bypassing Razi Protocol's chapter structure.

- Eneas stays an optional early Calidus moon branch when installed.
- Lignumis is an optional start. With the Lignumis mod enabled, a new game starts on that wooden moon of Nauvis and reaches Nauvis with its wooden rocket; without it the game starts on Nauvis as before. Added to a running game, Lignumis keeps the players where they are: the moon opens with its discovery research (10 automation science), and green circuits take its circuit boards unless its startup setting "Enable telescopic circuit recipes" is off. Lignumis CF stays incompatible: it adds the wood and steam packs to every later research.
- Every installed world is researched before the gateways of the next system, unless Planetary interdependence is Off: worlds of Solaris and Nyxaris (Igrys, Foliax, Velora, Rabbasca, Pelagos, Terra Palus) before Vibrant and Vespera, worlds of Vibrant and Vespera (Cerys, Khemia, Shchierbin, Athos, Nulla) before Beetlejuice and Umbra, worlds of Beetlejuice and Umbra (Ferrum, Carna, Arcanyx, Obsidiax) and Bellicos before Outer Frontier Mastery. Balack, Skewer Shattered, Rabbasca Underground, Eneas and Nexus stay off the required path.
- Muria is integrated into the Vibrant chapter ahead of Aquilo.
- Shchierbin now branches from Paracelsin instead of hanging directly off the Vibrant slipstream.
- Linox is moved into Beetlejuice as a later Cubium-side branch.

These are not cosmetic placements only. Razi Protocol also adjusts their route assumptions, discovery placement, and nearby progression gates so the starmap and tech tree tell the same story.

## Endgame Philosophy

Razi Protocol intentionally provides its own late-game structure.

When Nexus is installed, Razi Protocol hides its omega-science clutter from normal play and swaps its role into a cleaner Deep Space card-driven progression. Without Nexus, the solar-system edge still leads into the transceiver singularity sequence without leaving a missing prerequisite.

That singularity sequence is a major part of the pack identity:

- Intergalactic Singularity Theory
- Intergalactic Singularity Test Fire
- Stable Intergalactic Singularity
- Intergalactic Signal Lock

The result is a longer, cleaner, and more intentional endgame than simply unlocking the vanilla K2SO transceiver as soon as it appears.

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
- Optional Nexus omega-science replacement
- Science Tab grouping and lab input behavior
- Vehicles & Infrastructure crafting cleanup
- `xy-k2so-enhancements-nulls-fork`
- `nulls-k2so-tweaks`
- Maraxsis drill/collision edge cases
- Tellus settings that would otherwise move Maraxsis out of the intended layout
- Imersite asteroid route distribution in the late game
- Prototype load issues caused by missing place results, next-upgrade targets, or source-mod overlap assumptions

The philosophy is to patch at the seam, not to rename every source mod into something new.

## Main Content Stack

Razi Protocol is designed for a large content pack, not a tiny minimalist setup.

Core content in the intended experience includes:

- RAZI Library
- Razi More Asteroids
- Razi Rocket Reusability
- Krastorio2 Spaced Out
- PlanetsLib
- Muluna
- Linox
- Shchierbin
- Muria
- Dea Dia (optional)
- Corrundum
- Apia
- Moshine
- Panglia
- Pelagos (optional)
- Tenebris Prime
- Secretas
- Maraxsis
- Rubia
- Cubium
- Nexus (optional)
- Vesta
- Castra Prime
- Crucible
- Ribbonia
- Paracelsin

Dea Dia and Pelagos are supported when those mods are installed. Other optional supported branches include Nexus, Lignumis, Solar Halo, Nuclear Steps, Celestial Weather and its additions, Eneas, Cerys, Void Processing, a range of enemy packs, and a variety of quality-of-life and compatibility helpers listed in `info.json`.

With Nuclear Steps, rails and trains on a space platform need its heavy foundation on every platform tile, Muluna's and Rabbasca's included, and they stay off Cerys as without it.

Recommended mods (`+` in `info.json`; the game offers them, nothing breaks without them): Cold Biters, Explosive Biters, Imersite Asteroids, Void Processing (2.1), Science Tab, Lithium Battery, Frozeta: Nuclear Winter, Planet Express, Upgraded Rocket Turrets, Planet Ferrum, Skewer Shattered Planet, Rabbasca Underground, Secretas Orbit Patch, Rate Calculator and What Items Do I Have?

## Modpack Guidance

For the best results:

- Use the dependency list in `info.json` as the source of truth.
- Updating a save made with 2.x: [docs/updating-from-2x.md](docs/updating-from-2x.md).
- Install RAZI Library and Razi More Asteroids at the versions that `info.json` asks for; both are required. The library is the shared foundation used directly by Razi Protocol's data-stage compatibility code, and the asteroid mod supplies the eight asteroid families that Razi Protocol lays out across its systems.
- Install Razi Rocket Reusability at the version that `info.json` asks for; it is a required mod now, and the original Rocket Reusability is incompatible with it.
- Heavy Gun Turret and Heavy Gun Turret - Krastorio 2 compatibility are required: the heavy gun turret follows the range and physical projectile damage bonus Krastorio 2 gives the gun turret, so it is no longer weaker than the turret it is made from.
- Treat unsupported route overhauls as incompatible unless explicitly patched.
- Be cautious with collision-layer-heavy add-ons.
- Expect Razi Protocol to disagree with mods that try to define their own parallel late game.

This is especially true for large combat, terrain, water, vehicle, and planet expansions that can collectively push Factorio near its collision-layer cap.

## Releases

Releases are made by CI from `main` ([.github/workflows/release.yml](.github/workflows/release.yml), through [factorio-mod-tools](https://github.com/GreenTech-Solutions/factorio-mod-tools)): a push to `main` with releasable commits since the last tag bumps `info.json`, writes the `changelog.txt` section, uploads the zip to the mod portal and makes a GitHub release.

After a release, [.github/workflows/main-into-dev.yml](.github/workflows/main-into-dev.yml) opens a pull request from `main` into `dev`; merge it with a merge commit.

- Commit messages, and pull request titles when squash merging, are [conventional commits](https://www.conventionalcommits.org/); the subject becomes the changelog line as it is written. `feat:` is a minor release; `fix:`, `balance:`, `compat:`, `gui:`, `graphics:`, `sound:`, `locale:`, `perf:` and `control:` are patch releases; a breaking change is a major one. `ci:`, `docs:`, `chore:`, `test:` and `refactor:` release nothing.
- Do not edit the version in `info.json` or `changelog.txt` by hand, and do not upload zips to the portal: CI does both.
- Files that stay out of the zip are marked `export-ignore` in [.gitattributes](.gitattributes).
- The portal page (title, summary, description, tags) comes from [tools/portal/](tools/portal/): edit it there and run `gh workflow run portal.yml`.

How to work on the mod: [contributing.md](contributing.md).

## Support

If you enjoy the mod and want to support future updates:

- Razi Protocol project page: https://razisrealm.com/factorio
- Razi's Realm gaming community: https://razisrealm.com/community
- Discord: https://discord.gg/fTEtu64whV
- Patreon: https://www.patreon.com/cw/Raziphel
- Foundry community: https://discord.gg/Dn5p7GZpKu

## Credits

Razi Protocol exists because of the wider Factorio modding community. The planets, enemies, mechanics, art, sounds, and icons used by the pack belong to their respective authors and contributors.

Please see [Credits.txt](Credits.txt) for the full acknowledgement list. If you are a mod author and want credit wording adjusted or content removed, contact Raziphel on Discord.
