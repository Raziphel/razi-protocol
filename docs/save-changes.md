# What an update changes in a running save

One section per release, newest first. Each line: what changes, what a player of a running game sees, what razi does
about it, what the player can do. The section of the next release is "Unreleased"; its text goes into the release
description, and the pull request from `main` into `dev` after the release renames it to the version that CI gave.

## Unreleased

Saves from 3.4.0 to 3.6.1 take the selected difficulty's spoil-time modifier, because those versions already set it
on every load. Older saves with a modifier of 1 take the selected value, because short-spoilage item prototypes are
adjusted for it, and another saved value stays as the player's choice. Later difficulty changes update a save only
while its modifier is still the last value Razi applied.

- Khaos Bioprocessing Group is incompatible with Razi Protocol. Turn it off before you update. It only moves recipes and items between crafting tabs, so the factory does not change.
- With Moshine and BZ Silicon, a save that researched the data extractor gets the raw data cell recipes on update.
- 248k gravitation research takes the Umbra card instead of the Deep Space card. Research that is done stays done.
- On update, 248k hydrofluoric acid, cold coolant, and tritium gas use ESI fluids when both mods are installed. Fluids
  in pipes, tanks, fluid wagons, machines, and pump filters move when the save loads. Temperatures above the ESI limit
  are capped. Barrels move when both fluids have a standard barrel item. If ESI is removed while 248k remains, the
  fluid returns to 248k. If both mods are removed, stored fluid is lost. Barrels from removed mods disappear. A machine
  that loses a removed mod's recipe while loading can lose its fluid before migration. Circuit signals and conditions
  are not migrated.
- In existing saves, Nexus's graphit, platin-ore and platin-plate become PlanetAthos graphite and Corrundum platinum
  ore and plate. Nexus's molten-platin recipe takes 20 platinum ore per 50 molten platinum.
- On Strict, Nexus's diamond recipe takes 20 graphite and has no productivity.
- On Strict, Nexus platinum casting allows at most +90% productivity per stage.
- On Strict, Nexus diamond recycling returns a diamond 25% of the time.
- Existing pipes and tanks containing ESI hydrogen, oxygen, nitrogen, ammonia, nitric acid, and uranium hexafluoride are
  renamed to the shared fluids. Machines using ESI's liquid-ammonia recipe stop because that recipe is removed. ESI
  barrel filling is disabled. Existing filled barrels can still be emptied into the shared fluids. ESI uranium
  separation takes 10 uranium hexafluoride per uranium, without a fluid return, and has a 10% productivity cap. The loss
  of 90% of ESI uranium hexafluoride in existing pipes and barrels is accepted.
- In existing saves, ESI sand, glass and ceramic become the matching K2 and Vesta items. Machines using ESI glass switch
  to the K2 recipe, and ESI glass research unlocks K2 glass. Crushed coal moves to the first installed mod in the
  Crushing Industry, ESI, 248k order when one is removed or Crushing Industry coal is disabled. If none remain, the coal
  is lost. UMR machines use the selected owner's recipe where available. A missing target recipe leaves the machine and
  its input inventory untouched. Coal already in a machine input can be lost when its recipe changes before Razi moves
  it. If an auto-sorted inventory cannot fit the converted coal, the old coal stays available for the hand conversion
  recipe. Fuel slots keep their previous coal in a hidden holder when 248k is selected because its coal is not fuel, so
  it keeps burning and moves to the new owner when that coal is fuel again. Razi does not migrate circuit signals,
  standalone or unnamed combinator settings, machine conditions, train or platform schedules, blueprints, active Planet
  Express runs, or inventories managed by another mod's scripts. Named logistic groups are updated as a whole, including
  combinators that use them. Production statistics are not transferred.
- ESI glass casting takes 20 molten glass per glass after the Krastorio 2 merge.
- ESI landfill takes 50 sand for one landfill after the Krastorio 2 merge.
- On update, machines using Hyarion's carbon wood, Rubia's pipe, or ESI's ammonia recipe stop. Razi leaves them
  unchanged. Reassign each machine to an available recipe.
- ESI's duplicate gold crushing recipe is hidden. Machines using it stop on update. Razi does not reassign them. Set
  `ei-crushed-gold` in those machines.
- With Crushing Industry coal enabled, ESI and 248k recipes turn 2 coal into 3 crushed coal.
- On update, 248k gold, lead, and neodymium ingots move to ESI when both mods are installed, return to 248k if ESI is
  removed, and are lost if both mods are removed. The recipes from both mods remain available. 248k ingots already in a
  machine input can be lost when the save loads.
- On update, 248k lead ore moves to bzlead when both mods are installed, returns to 248k if bzlead is removed, and is
  lost if both mods are removed. The 248k ore item remains unobtainable from recipes, as before. Lead ore already in a
  machine input can be lost when the save loads.
- On update, Foliax alumina moves to Muluna alumina when both mods are installed. Foliax recipes remain available and
  use the shared item.
- On update, 248k carbon fiber moves to Space Age carbon fiber. Its 248k recipe remains available, and recipes that
  use either item use the shared item.
- On update, ESI rocket control units move to Ribbonia's item, and machines using either ESI rocket control recipe
  switch to Ribbonia's recipe.
- On update, holmium powder moves between Foliax and Crushing Industry when the visible owner changes. Foliax scrap
  recycling yields the visible powder. If both Foliax promethium and Crushing Industry ore crushing are disabled,
  there is no visible powder item or holder, so saved `holmium-powder` is lost. With Null's stack standardization,
  disabling Crushing Industry ore crushing also reduces Foliax powder's stack from 200 to 100.
- On update, 248k fluorite sediment moves to ESI, returns to 248k if ESI is removed, and is lost if both mods are
  removed.
- On update, Skewer plutonium-238 moves to Cerys, returns to Skewer if Cerys is removed, and is lost if both mods are removed.
  Skewer's liquid plutonium-238 does not change.
- On update, ESI and 248k plutonium-239 moves to Cerys, then to ESI or 248k if Cerys is removed, and is lost if all three
  mods are removed.
- On update, 248k uranium-233 and thorium-232 move to ESI, return to 248k if ESI is removed, and are lost if both mods are
  removed.
  Skewer's plutonium-239 and uranium-233 stay separate.
- Nauvis resource settings that a player changes while Razi keeps the resource switched off stay as set when Razi restores it.
- The opening Solaris and Nyxaris gates, and the Vulcanus, Gleba, and Moshine discoveries, now require production,
  utility, and military science research. Already researched technologies stay researched.
- The intergalactic transceiver signal now requires the research that unlocks its parts, including Foliax's
  promethium chunks. The Journal asks to build and charge the transceiver instead of researching the signal. An
  activated transceiver in an existing save still opens the signal.
- Outer Frontier Mastery now requires research for a laboratory that accepts its Beetlejuice and Umbra cards. With
  Corrundum installed, this is Pressure laboratory research; if that lab is absent, another installed lab that accepts
  all of the research packs is used when available. Completed technologies stay researched; an unfinished mastery may
  return to the research queue until its lab is researched.
- Solar orbits from SLP - Dyson Sphere Reworked and Solar Halo locations now use their research gates to set route
  danger and asteroid quality.
  Existing saves may show changed hints and asteroid quality on those solar routes.
- Routes styled by another mod in Space Route Overlay, such as Nuclear Steps' Gargante black-hole route, now keep that mod's appearance.
- With Lithium Battery installed, huge asteroids no longer spawn on the required route from Umbra to Crucible.
  Platforms on this route may encounter fewer huge asteroids in an existing save.
- With Eneas installed, the Nauvis–Eneas route now has fewer medium asteroids and remains 8,000 km long. Existing
  platforms on it may encounter fewer medium asteroids.
- With “Use curated space routes” set to Off, the Solaris and Nyxaris approaches to Aegis are added when both endpoints
  exist. Existing saves can use these connections to reach the Aegis gate.
- With Lithium Battery's default 75/s speed, Promethium belts, underground belts, and splitters now run at 120/s to
  match the loader and Tenebris copy. A player-selected 90/s speed stays unchanged.
- Mineral water from sand takes 60 sand per 100 mineral water instead of 50.
- With Recipe loops set to Closed or Strict, Skewer's Lava cooling recipe takes 500 lava instead of 5. Linox's Stone
  extraction, Athos's Lava recipe and Lava cooling no longer gain productivity. On Strict, Lava cooling no longer
  accepts quality modules.
  Existing Skewer stone lines may need more lava to keep running.
- With Recipe loops set to Closed or Strict, Tenebris's Sulfur crystallization takes 400 acid per sulfur on Closed and
  750 on Strict, and gains no productivity. Corrundum's Sulfur combustion and Hydrogen sulfide combustion no longer gain
  productivity. Existing lines may produce less sulfur.
- With Recipe loops set to Closed or Strict, Igrys's Magic Glass recycling returns 1.25 stone and no Krastorio 2 glass.
  Existing recycling lines return less material.
- Recycling items with several recipes now returns ingredients from the item's regular recipe instead of an
  alternative. With BZ Carbon, recycling low-density structure and space platform foundation returns the ingredients
  of their regular recipes, without nanotubes. Existing recycling setups may return different materials.
- With Recipe loops set to Closed or Strict and BZ Zirconium installed, Sort stone for zircon and Sort zircon for stone
  no longer gain productivity.
- With BZ Zirconium installed, stone and zircon sorting use one item per craft, keep the same output rate, and no longer
  stall on an item of another quality in the recycler.
- With Recipe loops set to Closed or Strict, BZ Silicon's Maraxsis silica recipe no longer gains productivity, and
  its silica-to-matter recipe produces 0.45 matter instead of 0.65.
- With Recipe loops set to Closed or Strict and BZ Zirconium installed, converting zircon to matter yields 5 instead of
  6. Existing conversion lines may produce less matter.
- With Recipe loops set to Closed or Strict and BZ Carbon installed, its synthetic diamond recipe no longer gains
  productivity.
- With Recipe loops set to Closed or Strict, Crushing Industry's coal-crushing recipe takes at most +15% productivity,
  and 248k's recipe that merges into ESI coal takes at most +50%. On Strict, Krastorio 2 glass takes at most +200%.
  Existing lines may produce less. Without AAI Industry, glass recycled into sand now counts in production statistics.
  When 248k crushed coal merges into ESI coal, its weight remains 2 kg.
- With Recipe loops set to Closed or Strict, Secretas's Solid fuel liquefaction returns 75 heavy oil on Closed and
  60 on Strict instead of 120, and gains no productivity. Existing liquefaction lines may produce less oil.
- With Recipe loops set to Closed or Strict, Rabbasca's recipe for recycling explosives returns 0.125 each of sulfur
  and coal instead of the larger sulfur and carbon amounts. Existing recycling lines return less and yield coal
  instead of carbon.
- With Recipe loops set to Closed or Strict, Foliax fluorine barrel recipes no longer gain productivity. Existing
  fill and drain lines produce fewer filled barrels and less fluorine.
- With Recipe loops set to Closed or Strict, Krastorio 2 crushing recipes no longer gain productivity from machine
  bonuses, productivity modules or research. On Strict, Krastorio 2 sand from stone gains at most +50 % productivity.
  Existing crushers may produce less.
- E.A.R.S. electrochemical plants no longer make organic recipes. Existing plants can stop if they were using one.
  E.A.R.S. Ribbonia beacons now have the same distribution effectivity as the balanced original.
- Nexus 1.4.1 or newer is required. Update Nexus before loading a save; its current Paracelsin compatibility handles the renamed resource keys.
- With 248k-Redux installed, its ceramic stacks to the larger of the two stack sizes. Its stone crusher takes 2 stone and produces 3 crushed stone, matching Muluna.
- With USNR installed, duplicate aperture-control recipes are removed. Machines on a removed recipe switch to the remaining recipe for that product.
- With Crushing Industry installed, machines on its stone-to-sand recipe switch to Krastorio 2's `kr-sand` recipe (3 stone makes 7–8 sand).
- Lithium Battery is optional now. It stays enabled in a save that already has it; a new installation does not enable it automatically.
- With Space Route Overlay 0.3.13, Razi pins its hidden setting `SRO-use-as-library-deep` to `true` and draws the star map routes itself, so they keep the colours of their danger levels.
- With Rabbasca, Bunnyhop Engine research beyond level 8 increases jump range and weight again. Already researched continuation levels count after loading the update.
- With Paracelsin's Krastorio 2 compatibility, recipes whose only category was mechanics regain hand crafting while remaining available to the mechanical plant.
- Foliax burner biolabs accept the same system cards as the biolab, so research can run in them on existing saves.
  Foliax's own infinite research keeps its packs and its levels.
- Apia's biosynthesizer keeps the burnt result of nutrient fuel. Existing machines can retain empty bottles after the update.
- When loading an existing save, Razi restores Igrys enriched recipes from their base recipes after `igrys-science-enriching` is researched.
- In a running save, planets that are not created yet get the start area of the selected level. Surfaces that exist already and their enemies stay as they are.
- With AAI Industry, the lightweight science pack of Bellicos and Aegis can be made by assemblers on space platforms
  again; before, only burner assemblers had its recipe, and they need oxygen.
- With Renai Transportation and Smart Inserters, thrower inserters no longer show the Smart Inserters panel. Throwers
  whose pickup was already moved keep it; mining and placing such a thrower again puts the pickup back next to it.
- With USNR installed, Aperture Control loses its recipes for the infinity glyph, transfer zone, lex railgun and
  flying saucer laser ammo. An Aperture Control set to one of them in an existing save loses that recipe; choose
  another target.
- UMR bulk recipes are switched off. A save made with 1000x loses the copied recipes, and UMR heavy production
  plants set to one of them lose their recipe. Set them to the ordinary recipe again.
- Existing beryllium solar panels produce 300 kW, and 248k Solar panel 2.0 produces 120 kW on Normal and High power,
  when the save loads. Tiny Solar's tiny beryllium panel produces 11.7 kW.
- The Muluna space telescope costs 1250 Deep Space cards in place of one of every lab pack and needs Promethium 882
  research. A telescope research in progress before Promethium 882 research loses its progress and leaves the queue.
- Castra Prime 0.9.6 is the new minimum. On update it rebuilds Krastorio 2 teleporters and tesla coils on Castra that
  lost a hidden part. A rebuilt teleporter loses its name, so name it again.

## 3.6.0

If a base stops after an update from 3.4 or 3.5, check the affected machines' recipes and crafting categories. For a
save that started without BZ, the startup setting "BZ: leave other recipes alone" keeps BZ ores and recipes while BZ
does not change recipes of the game, Krastorio 2, and other mods. Set it before loading the save. Turning off an
optional mod removes its buildings, items, fluids, and research; machines using its recipes lose those recipes.

### Coming from 3.5

- The six BZ mods, Lignumis, Abacayba, Aircraft, Fulgora Replicators, Shield Projector, Vehicle Wagon 2, and Yuoki Industries Railway are optional now. They stay enabled in a save that already has them; changing a dependency to optional does not remove its content.
- With BZ Lead and Crushing Industry, the metallic asteroid recipe that keeps iron is available again. BZ Tin and BZ Carbon outputs no longer get added to the vanilla asteroid crushing recipes. Use the BZ-specific crushing recipes for those ores.
- New Nauvis chunks no longer generate mineral water, Imersite, zircon, graphite, or ESI lead when their replacement mods are installed. Existing patches stay where they are. Imersite can generate in newly created Fulgora chunks; existing Fulgora chunks do not change. Imersite also comes from crushing imersite asteroid chunks (Imersite-Asteroids), which fly at Fulgora's orbit and on the routes to Aquilo; its research needs the discovery of Fulgora.
- With BZ Tin, Water separation (Krastorio 2) is available again once Advanced chemistry is researched, also in a save that lost it; BZ Tin switched it off as if it were an alloy separation of its own.
- With BZ Tin, Fulgora scrap recycling produces tin ore. Add tin ore to filters or sorting lines that handle scrap.
- UMR production machines no longer have their extra base productivity; UMR labs keep theirs. A UMR heavy production plant accepts only its own crafting categories. A machine using a recipe from another category loses that recipe and stops.
- Mineral water and zircon recipes now use sand, and productivity modules no longer increase their output. Check sand supply and expected output on these lines.
- Foliax belts, underground belts, splitters, and loaders run at 60 items per second. Foliax belt research no longer increases bulk inserter capacity. Its battery equipment holds 150 MJ and its solar panel produces 192 kW.
- Foliax research for robots, weapons, quality, military upgrades, promethium, and research productivity waits for the relevant planet chapter. In an existing save, affected technologies leave the research queue; the technology currently being researched loses progress for its current level. Researched levels remain.
- Arcane Infuser recipes stop at epic quality. Science packs cannot be infused; ordinary parts used by Ribbonia's maintenance station still can.
- Recipes for optical fibre can be crafted by hand and in assemblers again.
- Renai throwers remain craftable for the six base inserters. Built throwers for other inserters keep working, but their recipes and items are hidden. The thrower, ramp, cannon, train, and zipline groups are in a separate tab.
- Copies and throwers with no recipe source are hidden from new crafting. Existing built copies keep working, and stored items remain available; the upgrade planner no longer targets the hidden copies.
- USNR aperture control no longer synthesizes items hidden or removed by Razi or other mods.
- The startup setting "Route length" lets players choose 50%, 75%, 100%, 125%, or 150% for space routes longer than 1,000 km. Easy uses 75%, Normal and Hard 100%, Nightmare 125%; a value set by hand is used instead. It applies to existing saves, and a platform in flight keeps its share of the way. Crossings of the physical asteroid belts keep their lengths; asteroid danger and route icons stay the same.
- A save keeps the research price selected by its player. Razi restores the difficulty-level price only when the ESI fork reset it to 1 during an update or takeover.
- `/razi-research-price` shows the save's research price multiplier with no argument. Admins can set it to the difficulty-level price with `level` or to a value from 0.001 to 100000. It does not change the price when a save loads.
- 248k Redux, Exotic Space Industries, OMNI, Rocket-Silo Construction, Eneas, Nuclear Steps, Solar Halo, Shchierbin, Terra Palus, Quality Asteroids Expanded, AAI Signal Transmission, Auto Deconstruct, Assembler Group, Frozeta: Nuclear Winter, and the rocket turrets MK1–MK4 (upgraded-rocket-turrets) are optional now. They stay enabled in a save that already has them; a new installation does not enable them automatically.
- `aai-industry` is optional now. It stays enabled in a save that already has it; a new installation does not enable it automatically.
- Belt Visualizer, Bottleneck Lite, Chemistry tab, Filter Helper, GUI Unifier, Milestones, Module Inserter Simplified, Mining Patch Planner, P.U.M.P., Pipe Visualizer, Resource Monitor, Queue To Front, and Advanced Target Priorities are recommended information and planning mods. Sun heat and cooling, Reinforced Wall, and Promethium Belts add items or production content; Promethium Belts runs at 120 items per second. Updating Razi adds these recommendations.
- Recipes that cannot run are removed, and Foliax infusion uses one recipe per item. Arcane Infuser selects that recipe automatically. A machine set to a removed recipe has no recipe.
- ArcanyxContainment and logistics-insights are incompatible with Razi. Keep them disabled while Razi is enabled.

### Coming from 3.4

The recipe, resource, UMR, and Foliax changes above also apply when their mods are installed. In 3.4, BZ, Lignumis,
Vehicle Wagon 2, and Yuoki Industries Railway were optional and were not enabled automatically; the notes about them
apply only to saves where the player enabled them.

Updating Razi adds 19 recommended mods: aai-loaders, Smart Inserters, Mech Armor Expanded, and the 16 recommended mods listed
under Coming from 3.5. These add loaders, inserter controls, armor, information, and planning tools.

Abacayba, Aircraft, Fulgora Replicators, Shield Projector, and `aai-industry` are optional now. They remain enabled in an existing
save that already has them.

The AAI loader conversion and Smart Inserters settings described under Coming from 3.3 also apply to saves from 3.4.

### Coming from 3.3

The changes listed above also apply. Updating Razi adds 15 recommended mods that were not in 3.3, and the 16 listed under
Coming from 3.5:

Existing AAI loaders are converted to Krastorio 2 loaders, which need electricity. AAI's lubricant mode is disabled.

Razi fixes Smart Inserters settings: reach follows inserter type, long inserters and their power use stay enabled, and belt chasing stays on. Range, diagonal and offset technologies are disabled.

- Production and equipment: Mech Armor Expanded, Smart Inserters, and AAI Loaders.
- Planets and moons: Cerys and Rabbasca.
- Enemies: three Krastorio 2 bridges of the enemy mods. Armoured Biters come with Balack, which now needs version 1.1.4.
- Information, logistics, and planning: Celestial Weather Additions, Visible Planets, Even Distribution, Krastorio 2 Air Purifier Helper, Barrel Fluid Icons, Mined Inserters Don't Leave Items, and Dynamic Platform Lighting.

Minimum mod versions also change: Foliax 3.0.13, Nuclear Steps 0.4.3 with renamed technologies, Castra Prime 0.9.5,
and Lithium Battery 8.2.2. Factorio 2.1.25 or newer is required.

Existing migrations convert 248k materials and Muria hydrogen chloride to Krastorio 2 materials, disable the 248k
white-hole cycle, restore the research price after an ESI reset, and remove Castra nests placed by expansion. The
Nuclear Steps and Foliax migrations also update their technology data.

### Turning off an optional mod

When a tracked recommended mod is turned off, Razi displays a chat notice listing the removed mods and what is gone:
their buildings, items, fluids, and research. Machines that used their recipes have no recipe, and recipes they
changed may be different. If Nauvis resource generation changes, a second notice applies to newly generated chunks.
Updating does not turn a disabled mod back on.

When BZ is turned off, BZ ores and BZ recipes disappear. Razi does not restore old patches or items already removed from
inventories. Uranium mining, which BZ Titanium and BZ Carbon replace, counts as researched again when Uranium processing is
researched, also in a save that turned BZ off earlier; otherwise Krastorio 2 stops the drills on uranium ore. If BZ Lead is turned off while Exotic Space Industries stays, ESI lead generates again in new Nauvis chunks.

For a save that started without BZ, the startup setting "BZ: leave other recipes alone" keeps BZ ores and recipes while
leaving vanilla, Space Age, Krastorio 2, and other mods' recipes unchanged. Set it before loading the save. Some BZ
recipes become simpler, and BZ technologies stay as BZ sets them.

With the setting, recycling `low-density-structure` and `space-platform-foundation` still returns nanotubes from BZ
recipes, as it does without the setting. Recycling `kr-coke` returns carbon and coal. Recycling `kr-silicon` returns
`kr-quartz`; without BZ, its recycling recipe returns `kr-silicon`. Planet recipes and rocks keep BZ products added by
their authors. Game, Space Age, and Krastorio 2 recipes otherwise stay as they are without BZ, including metallic
asteroid crushing and the Krastorio 2 silicon recipe.
