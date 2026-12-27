# Razi Protocol guide

This guide holds the details that do not fit on the [mod page](https://mods.factorio.com/mod/razi-protocol), including every optional mod. For a save from 2.x, read [Updating a 2.x save](updating-from-2x.md).

## Star systems

Worlds marked * need an optional or recommended mod.

* **Calidus:** Nauvis, Lignumis*, Muluna, Eneas*, Solar Halo*
* **Solaris:** Vulcanus, Castra Prime, Arig, Hyarion, Tellus, Corrundum, Igrys
* **Nyxaris:** Gleba, Moshine, Apia and Carnova, Panglia, Foliax, Velora, Rabbasca*, Terra Palus*, Pelagos*, Dea Dia*, Lemures*, Prosephina*, Nuclear Steps*
* **Vibrant:** Fulgora, Cerys*, Gaia*, Ribbonia, Paracelsin, Khemia, Shchierbin*
* **Vespera:** Muria, Athos, Aquilo, Nulla, Rubia, Maraxsis, Balack
* **Beetlejuice:** Cubium, Linox, Secretas, Frozeta, Ferrum*
* **Umbra:** Tenebris, Crucible, Vesta, Carna, Arcanyx, Obsidiax, Abacayba*
* **Aegis and Bellicos:** the Aegis edges, the Warden, Bellicos
* **Deep Space:** Edge of Deep Space, Nexus, Shattered Planet approach, Oratl* (the black hole), Oort Cloud, Sol, Shattered Planet*, Omni*

## How a game goes

In **Calidus**, with Nauvis and Muluna, you reach space, settle Muluna and make the first system card. With the Lignumis mod enabled, a new game starts on Lignumis, the wooden moon of Nauvis, and you reach Nauvis with its wooden rocket.

You can open **Solaris and Nyxaris** in either order. On Vulcanus, Gleba and their neighbours you build the first big industries, and you research every world of the pair before the next systems open.

**Vibrant and Vespera** hold Fulgora, Aquilo and their neighbours. Their gateway needs partnership technologies that use goods from several planets. Fulgora, Ribbonia and Khemia lie behind the Vibrant asteroid belt, so you survey the belt and fly through it to reach them. Paracelsin and the way to Beetlejuice are on its outer side.

**Beetlejuice and Umbra** are the outer systems. Umbra's Shattered Divide is the second belt, in front of Tenebris.

The **Aegis** survey opens after Solaris and Nyxaris. Bellicos is a long flight, and you need it for Outer Frontier Mastery.

Stable Intergalactic Singularity unlocks the recipe of the Krastorio 2 intergalactic transceiver. Activate the transceiver, then research the Edge to enter **Deep Space**. The game ends with the Convergence.

## System tech cards and labs

There are eight cards, one for each system and one for Deep Space. Each card takes earlier chapter cards and the science packs of its own system. Late research spends all seven system cards.

Stronger labs accept later cards:

* **Lab:** Calidus
* **Biolab:** Solaris, Nyxaris
* **Krastorio 2 advanced lab:** Vibrant, Vespera. With Dea Dia installed, its Thermodynamics lab takes these two instead
* **Corrundum pressure laboratory, Krastorio 2 singularity lab:** Beetlejuice, Umbra
* **Omega lab:** Deep Space

## Routes and asteroids

Every route has a danger level from 1 to 10, and the star map colors it. A route's tooltip shows the largest asteroid, harvestable chunks, distance and suggested defenses. Check it before you send a platform. With the Quality asteroids setting on (the default on Hard and Nightmare), asteroids on dangerous routes can come in higher quality, and at danger 10 almost all of them are legendary.

You survey each of the two belts before you can fly through it. Both belts have their own ore and salvage.

## Planets that need each other

To discover a planet you may need science from its neighbours. Partnership technologies unlock exchange recipes that take an item from another planet and give more than the original recipe, which stays available. Set Planetary interdependence to Deep for imports 50% larger, or to Off to remove all of this.

Recipe loops that made items from nothing are closed by default, Normal included. Filling and emptying a container, for example, no longer gains from productivity. The Recipe loops setting can open them again or make the rule stricter.

Supported enemy mods get homes on planets that suit them, more of them at higher difficulty. Nauvis keeps vanilla enemies. With the optional Fulgora Replicators, Fulgora belongs to the replicators and the Electric enemies live on Ribbonia, and on Corrundum from Hard on.

## Projects and the Convergence

Projects are large goals that need building and flying on top of research. The Journal tracks them:

* **First Space Platform** and **First Voyage:** build a working platform hub, then fly it between two space locations.
* **Skybridge:** build orbital catapults at both ends of a corridor and carry a signed consignment between the two worlds.
* **Beltbreaker:** cross the Vibrant and Umbra belts by platform.
* **Dyson Sphere:** research the Dyson stages, then build satellites and receivers. The research needs Crucible science, so this comes late.
* **Transceiver:** craft the Krastorio 2 transceiver on a space platform, then build, charge and activate it on a planet. The research of the Edge of Deep Space needs it.
* **Nexus Trials:** defeat all nine Nexus bosses.
* **Ark:** send a heavy platform with at least 3 thrusters, 4 ammo turrets and 2 assembling machines to Deep Space.
* **Convergence:** the five shipments below, which win the game.

The **Convergence** is five shipments to Deep Space, each with supplies from many planets on top of its main cargo:

* **Stellar:** 24 Dyson satellites
* **Industry:** 600 rare metals
* **Deep Space:** 180 promethium science packs
* **Resonance:** 400 superconductors
* **Ignition:** 120 singularity tech cards and 80 of each system card

Before the last shipment you keep a powered radar in each of the seven systems, and Ignition waits until all nine Nexus bosses are defeated. Then the final transmission ends the game.

### For mod authors

The `razi-convergence` remote interface reports the Convergence state for a force. Call `is_won(force)` for a boolean and `won_tick(force)` for the victory tick, if available. Check for the interface and query it in `on_init`, `on_configuration_changed` and game events.

## Expedition Journal

Default shortcut: **Ctrl + Shift + J**. You can change it in Settings → Controls → Mods.

The Journal has three tabs. Quests follow each chapter, and you can pin one to the screen. Projects show the goals above with their progress, and Systems shows information from supported mods such as Planet Express and Nexus. If you would rather not see what is ahead, turn on Hide future discoveries.

## Difficulty and settings

Normal is recommended and leaves the map settings unchanged. The Difficulty setting needs a restart. A value you change by hand stays as you set it, and Custom uses only your own values. Changes to world generation reach only new areas. The map generator has a matching Razi Protocol preset for each level.

| | Easy | Normal | Hard | Nightmare |
| --- | --- | --- | --- | --- |
| Asteroid population | 65% | 100% | 130% | 130% |
| Asteroid danger | base | base | +0.75 levels | +1.5 levels |
| Research price | 100% | 100% | 125% | 175% |
| Spoilage time | 140% | 100% | 82% | 65% |
| Rocket launch cost | 70% | 100% | 130% | 165% |
| Factory speed | 115% | 100% | 100% | 100% |
| Wall strength | 125% | 100% | 90% | 78% |
| Planets with themed enemies | none | 7 | 10 (11 with Fulgora Replicators) | 11 (12) |
| Recipe loops | Open | Closed | Strict | Strict |

Themed enemies count with all supported enemy mods installed. Hard and Nightmare also put nuclear power behind Vulcanus and Gleba science.

Mod settings also change the star map look, route lines and tooltips, the crafting menu and the amount of particles.

## Performance

Razi Protocol loads a lot of graphics. If the game stops on start with "Failed to create a texture" or "Not enough video memory", change Settings → Graphics:

* Video memory usage: Low
* Texture compression: on
* Texture streaming: on
* High-quality animations: off
* If it still fails, Sprite resolution: Medium

The first start builds the sprite atlases and takes several minutes. Later starts read them from the cache.

Factorio caps how many prototypes of some kinds a game can have, for example 65,535 recipes. With an extra large mod (Textplates adds many recipes, the Real mods add smoke effects) the game can go over a cap. The error names the cap, and removing the mod you added last usually brings the game back under it.

For a slow computer, the Performance settings of Razi Protocol remove cosmetic particles and simplify route lines. That raises FPS and does nothing for UPS. Fewer asteroid fragments and Fewer outer-route hostiles also lower the number of entities, at the cost of resources and difficulty.

## Optional mods

Recommended mods (Recommended in the Dependencies tab) install and enable together with Razi Protocol, and every release is tested with them. Optional mods do not install by themselves, and you pick the ones you want. Mods that add recipes, worlds or enemies are safest in a new game. Interface mods can come and go any time.

Mods marked (heavy on graphics) load a lot of sprites. Read [Performance](#performance) before you add several of them.

Each optional mod is marked by how much Razi Protocol changes it. (in the chapters) means the mod's research, science packs or worlds are part of chapter progression. (patched) means Razi Protocol changes parts of this mod, such as recipes, research or settings, to fit the pack. (unchanged) means Razi Protocol applies no changes specific to this mod.

### Built into the chapters

* **248k Redux** (in the chapters): fission, fusion and gravitation open with the Solaris, Vibrant and Umbra cards. Its power buildings are capped at the power of their chapter. <!-- mods: 248k-Redux -->
* **Exotic Space Industries: Razi Protocol** (in the chapters): its ages follow the chapter cards and labs. Gaia is a side trip of Vibrant from Fulgora, and the alien and later age packs need it. <!-- mods: exotic-space-industries-razi -->

### New game only: they change early recipes

* **AAI Industry** (patched): burner machines and new parts, such as electric motors, in the early game. It changes the ingredients of many vanilla recipes. <!-- mods: aai-industry -->
* **BZ: Lead, Titanium, Tin, Zirconium, Graphite & Diamonds, Silica & Silicon** (patched): new ores and the recipes that use them. The new ores appear only in new chunks unless you run `/bz-regenerate`. <!-- mods: bzlead bztitanium bztin bzzirconium bzcarbon bzsilicon -->
* **Lignumis** (in the chapters): a new game starts on the wooden moon of Nauvis. Its startup settings make green circuits and other early recipes take wooden parts. <!-- mods: lignumis -->

### Worlds on the route

Unless Planetary interdependence is Off, you finish these before the gate of the next system opens.

* **Terra Palus** (in the chapters): a swamp moon of Gleba with both biters and pentapods, in Nyxaris. <!-- mods: terrapalus-updated -->
* **Shchierbin** (in the chapters): a world with vanadium, in Vibrant. <!-- mods: shchierbin -->

### Side worlds

* **Eneas** (patched): a moon above Nauvis. Its discovery is a chain of eight build and craft triggers. <!-- mods: moon-eneas -->
* **Solar Halo** (patched): a solar orbit and station, a side branch at the Dyson sphere with supercomputers and charged electrolyte. <!-- mods: Solar-Halo -->
* **Nuclear Steps** (patched): three planets, a side trip from Gleba. Its later discoveries stay locked in Razi Protocol. <!-- mods: nuclear-steps -->
* **Planet OMNI** (patched): a side branch at the Edge of Deep Space. Its discovery takes promethium science. <!-- mods: omni -->
* **Abacayba** (patched, heavy on graphics): an infested twin of Aquilo, in Umbra, with oceans of enemies. <!-- mods: Abacayba_Moon_of_Nauvis -->

### Enemies and defense

* **Fulgora Replicators** (patched, heavy on graphics): self-replicating machines take Fulgora. The Electric enemies leave it, stay on Ribbonia and also live on Corrundum from Hard on. <!-- mods: Fulgora_Replicators -->
* **Shield Projector** (unchanged, heavy on graphics): energy shields in an arc, a wall that needs only power. <!-- mods: shield-projector -->
* **Napalm Artillery** (unchanged): napalm artillery shells. <!-- mods: NapalmArtillery -->
* **Rocket Turrets Upgraded** (patched): MK1 to MK4 rocket turrets. Each tier needs its own surface conditions, and MK4 is made on a space platform. <!-- mods: upgraded-rocket-turrets -->
* **Two more Turrets** (unchanged): two vanilla-style turrets. <!-- mods: TwoMoreTurrets -->
* **Focused gun turrets** (unchanged): a gun turret with twice the range and a quarter of the angle. It uses power. <!-- mods: snouz_long_electric_gun_turret -->

### Changes to how you play

* **Rocket-Silo Construction** (patched): a rocket silo is built in six stages, each with its own materials. <!-- mods: Rocket-Silo-Construction -->
* **Robot Attrition** (unchanged): a logistic robot sometimes crashes in heavy traffic. <!-- mods: robot_attrition -->
* **RPG System** (unchanged): experience, levels and skills for your character. <!-- mods: RPGsystem -->
* **Updated Construction Drones - Forked** (unchanged): construction robots that drive on the ground. <!-- mods: Construction_Drones_Forked -->
* **AAI Signal Transmission** (patched): circuit signals between any two places, also between planets. <!-- mods: aai-signal-transmission -->
* **Biological Machines: Warp Drive** (unchanged): moves a platform to the next space location for warp power cells. <!-- mods: biological-machines-warp-drive -->
* **Quality Asteroids Expanded** (patched): asteroids of higher quality, harder and richer, on top of the danger levels. <!-- mods: Quality-Asteroids-Expanded -->
* **Frozeta: Nuclear Winter** (patched): a different progression and rewards for Frozeta. <!-- mods: frozeta-nuclear-winter -->
* **Aquilo Overhaul** (patched): a new production chain on Aquilo and in the late game. **Circular Collider Lab** adds its lab, and the lab takes system cards. <!-- mods: LithiumBattery CircularColliderLab -->

### Buildings

* **Big solar panel** (unchanged), **Asteroid Collector MK2**, **Pollution detector** <!-- mods: snouz-big-solar-panel snouz_better_asteroid_collector pollution-detector -->
* **Hypercell substation** (unchanged): a second-tier substation. <!-- mods: snouz_better_substation -->
* **Long Stack Inserter** (patched): a stack inserter with longer reach. <!-- mods: long_stack_inserter -->
* **Elevated pipes** (unchanged): pipes on pillars that pass over anything. <!-- mods: elevated-pipes -->
* **Larger Lamps** (unchanged): 2×2 lamps with wide light. <!-- mods: LargerLamps-2_0 -->

### Transport

* **Vehicle Wagon 2** (patched, heavy on graphics): carry a car or tank on a train. <!-- mods: VehicleWagon2 -->
* **Aircraft** (patched, heavy on graphics): four planes, each with its own strengths. <!-- mods: Aircraft-space-age -->
* **Heavy Trucks** (patched): half-track trucks for cargo. <!-- mods: heavy-trucks -->
* **LTN, LTN Combinator Modernized, LTN Manager** (unchanged): train stops that make a logistic network, with its tools. <!-- mods: LogisticTrainNetwork LTN_Combinator_Modernized LtnManager -->
* **SE Space Trains** (unchanged): maglev trains. <!-- mods: se-space-trains -->
* **Maglev Rails** (unchanged): straight maglev rails and a fast locomotive. The mod is a work in progress. <!-- mods: maglev-straightaways -->
* **Yuoki Industries - Railways, YIR - Americans, YIR - Uranium Power Trains, YIR - Yuoki Industries - Railroads** (patched, heavy on graphics): trains to look at. <!-- mods: yi_railway z_yira_american z_yira_UP z_yira_yuokirails -->
* **Noxys Swimming** (patched): you swim through water. <!-- mods: Noxys_Swimming-Updated -->
* **Squeak Through 2** (unchanged): you walk between buildings. <!-- mods: squeak-through-2 -->

### Look and sound

* **Real Smoke** (patched, heavy on graphics): smoke effects. It can push the game over its smoke cap, see [Performance](#performance). <!-- mods: real-smoke -->
* **Real Steam, Real Rain, Real Wind** (unchanged, heavy on graphics): steam, rain and wind effects. <!-- mods: real-steam real-rain real-wind -->
* **Tenebris plants retexture** (unchanged, heavy on graphics): new textures for the plants of Tenebris. <!-- mods: Tenebris_plants_retexture-Updated -->

### Interface

These can come and go any time.

* **Factory Planner** (unchanged): plans production lines in advance. <!-- mods: factoryplanner -->
* **FNEI** (unchanged): recipes and uses of every item. <!-- mods: FNEI -->
* **Factory Palette** (unchanged): search for items, recipes, entities and keybinds. <!-- mods: factory-palette -->
* **Stats GUI** (unchanged): evolution, playtime and other statistics next to FPS/UPS. <!-- mods: StatsGui -->
* **EvoFilter** (unchanged): `/evo`, a shorter `/evolution` that hides surfaces with nothing to show. <!-- mods: EvoFilter -->
* **Informatron** (unchanged): help pages of other mods in one window. <!-- mods: informatron -->
* **Belt Draw** (unchanged): draw belts with the mouse. <!-- mods: belt-draw -->
* **Assembler Group** (unchanged): sorts assembling machines into groups by their recipes. <!-- mods: assembler-group -->
* **Auto Deconstruct** (unchanged): marks drills on empty patches for deconstruction. <!-- mods: AutoDeconstruct -->
* **Better Victory Screen** (unchanged): statistics of the whole game on the victory screen. <!-- mods: better-victory-screen -->

### Text and translations

* **Razi Protocol: Russian for the mods, Razi Protocol - Ukrainian Translation** (unchanged): translations of the pack. <!-- mods: razi-protocol-ru razi-protocol-uk -->
* **Rubia Alt Cut** (unchanged): other descriptions for Rubia's technologies, items and recipes. <!-- mods: rubia-minus-memes -->
