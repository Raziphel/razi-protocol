# What changes in a running save

This page covers releases that change an existing save. Back up your save before updating. Read every section after the version your save uses, up to and including the version you are installing. To report a problem in 3.7.0 or newer, run `/razi-report` and attach `script-output/razi-report.txt`.

## 3.9.0

- Arig's "Hide Hyper belts" setting is always off and hidden
- With BZ Lead, connect molten iron to foundries casting pipes, they no longer take molten lead
- Enhanced galvanization, biorecycling, biofusion and Velora packs take research data and blank tech cards
- Empty Science enhancer machines before updating, materials their new recipes do not use are lost
- Check pipes at Science enhancer machines, some recipes take fluids through other inputs
- Enhanced cubic, Velora and biofusion recipes yield as many packs as the normal ones
- Burner Roboports already built on Maraxsis stay and keep working
- Update Nexus Bosses together with Razi Protocol
- Check recycling lines after updating, some items return other ingredients
- Late technologies with new unresearched prerequisites leave the research queue
- The technology being researched loses its progress if it leaves the queue
- Finish Antimatter reactor research before updating, its progress can be lost
- Take unfinished research out of the queue before updating, some technologies have new prerequisites
- Existing installations keep their own auto-aim setting

## 3.8.1

- Khemia update rate settings are hidden and have fixed values
- With Nuclear Steps, choose the Molten lead recipe again in High energy chambers

## 3.8.0

- On Athos, set crushers to Athos stone crushing to get copper, iron and sulfur
- Lines that crush stone into crushed stone stop until Advanced stone processing is researched
- Rename the Krastorio 2 teleporters on Castra that the chat lists as rebuilt
- Crushing Industry's "Crushed ores" setting is always on and hidden
- If "Crushed ores" was off, plasma iron and copper ore melting take crushed ore
- If "Crushed ores" was off, Alumina, Prismatic emerald and prismite sand recipes take crushed inputs
- If "Crushed ores" was off, Advanced metallic asteroid crushing also returns crushed ore
- If "Crushed ores" was off, azoth, Voidcraft glass and Voidstone fragments return Crushed prismite ore
- With "Recipe loops" on Closed or Strict, recycling coke returns wood instead of carbon
- On Closed or Strict, recycling tin and gold plates returns plates instead of ore
- Check filters on coke, tin plate and gold plate recycling lines
- With 248k on Strict, remove quality modules from Structured exotic matter machines before updating
- Quality modules left in those machines are lost
- You no longer need to write down your own spoil time before updating
- If an earlier update replaced your spoil time, set it again
- Defend platforms flying to Nuclear Steps places, more asteroids appear on those routes
- Convert old materials in an assembling machine instead of by hand
- With ESI, research Electronics to keep making Dark-age technology packs
- With Eneas, Rampant imagination and warp pylon recycling stop until researched
- With Eneas and BZ Tin, recycling alloys gives no metals until Alloy separation is researched
- With Lignumis, lines that process gold stromatolite seed stop until Gold fluid handling is researched
- Steam turbine productivity levels above 5 are removed with their bonus
- With USNR, Aperture Control no longer makes E.A.R.S. versions of Assembling machine 4

## 3.7.0

### Before you update

- Update Nexus to 1.4.1 or newer and Heavy Gun Turret to 0.3.1 or newer before loading your save.
- Turn off QuingKhaos' Bioprocessing Group before loading Razi. Razi cannot load with this mod enabled.
- If you set your own spoil time modifier in 3.4.0 to 3.6.1, write it down. Razi replaces it when you load the save.

### What changes in a running save

- Matching items and fluids from different mods merge into shared items and fluids. Named logistic groups switch to them.
- Saves from 3.4.0 to 3.6.1 take the selected difficulty's spoil time modifier, even if you set your own.
- Older saves with a spoil time modifier of 1 take the difficulty's value, and other values stay.
- "Recipe loops" is Open on Easy, Closed on Normal, and Strict on Hard and Nightmare unless you changed it.
- With Exotic Space Industries (ESI), the Liquid ammonia recipe is removed. Machines set to it lose their recipe.
- With ESI, the Ammonia gas recipe is hidden. Machines keep it but stop working.
- ESI's duplicate Crushed deep gold recipe is hidden the same way if it matches the regular recipe.
- Rubia's duplicate Pipe recipe is hidden the same way if both pipe recipes use the same ingredients.
- When "Recipe loops" is Closed or Strict, Hyarion's recipe for 5 wood from 2 carbon is hidden the same way.
- With ESI, both rocket control unit recipes become Ribbonia's recipe, which has other ingredients.
- With UMR, heavy production plants lose their bulk recipes (10×, 100× and 1000×).
- E.A.R.S. electrochemical plants lose organic recipes.
- E.A.R.S. Ferrum fabricators keep only fabricator recipes. With Maraxsis, E.A.R.S. Krastorio 2 advanced chemical plants no longer filter fluids.
- With USNR installed, Aperture Control loses its recipes for Infinity glyph, Transfer zone, Lex railgun and Flying-saucer laser ammo.
- With ESI, uranium separation uses 10 uranium hexafluoride per cycle. Before, it took 100 and returned 99, so each cycle used 1.
- Making 100 mineral water from sand takes 60 sand instead of 50.
- Tenebris sulfur takes 400 sulfuric acid per sulfur on Closed and 750 on Strict.
- Skewer Lava cooling takes 500 lava instead of 5 on Closed or Strict.
- Secretas solid fuel liquefaction returns 75 heavy oil on Closed and 60 on Strict instead of 120.
- With "Recipe loops" set to Closed or Strict, several recipes lose productivity or return less, so affected lines can produce less.
- Some items recycle into the ingredients of their regular recipe instead of an alternative one.
- With Rabbasca and "Recipe loops" on Closed or Strict, recycling explosives returns coal instead of carbon.
- With AAI Loaders, Foliax loaders in existing saves become Obsidiax turbo loaders.
- Muluna space telescope research costs 1250 Deep Space cards at the base research price and needs Promethium 882 research first.
- An unfinished Outer Frontier Mastery may wait for research of a lab that accepts its cards.

### What to do

- If you wrote down your own spoil time modifier, set it again.
- With ESI, set stopped Ammonia gas machines to the Krastorio 2 ammonia recipe and check their gas supply.
- With UMR, set heavy production plants that lost a bulk recipe to the regular recipe.
- Move recipes that E.A.R.S. machines no longer accept to machines that still make them.
- If another machine lost its recipe or stopped on a hidden one, choose another recipe for it.
- With ESI, check the uranium hexafluoride supply of uranium separation and the inputs of rocket control unit lines.
- If some crushed coal stays in its old form, convert it with its conversion recipe.
- With ESI, empty old barrels of merged fluids to get the fluid back.
- For merged items and fluids, check circuit signals, machine conditions, train and platform schedules, and blueprints.
- Check mineral water, Tenebris sulfur and Skewer Lava cooling lines for enough input.
- Check that your Secretas solid fuel lines still produce enough heavy oil for downstream recipes.
- Check filters on recycling lines for changed outputs.
- If Outer Frontier Mastery is blocked, research a lab that accepts its cards.

## 3.6.0

### Before you update

- Disable Arcanyx Containment and Logistics Insights before loading Razi.

### What changes in a running save

- On Nauvis, existing resource patches stay in place, and new chunks skip resources replaced by installed mods.
- Foliax belts, underground belts and splitters slow from 90 to 60 items per second.
- Foliax belt research no longer raises bulk inserter capacity.
- Foliax Arcane Infusers stop at epic quality and no longer infuse science packs.
- With Crushing Industry and BZ Tin, regular and advanced carbonic asteroid crushing no longer return tin ore. With Cupric Asteroids, this applies to cupric asteroid crushing.
- With Crushing Industry and BZ Carbon, carbonic asteroid crushing no longer returns flake graphite, and the advanced recipe no longer returns rough diamonds.
- With Imersite Asteroids, new Fulgora chunks can have Imersite, and explored ones stay as they are.
- With BZ Tin, Fulgora scrap recycling returns tin ore.
- Technologies moved to a later Foliax chapter leave the research queue. The current level loses progress, and completed levels stay researched.
- With UMR, production machines lose base productivity.
- With UMR, heavy production plants lose recipes from other crafting categories.
- "Route length" changes routes over 1,000 km to 75% on Easy and 125% on Nightmare unless you change it.
- Crossings of asteroid belts keep their length.
- Razi no longer recommends the six BZ mods, Lignumis, 248k Redux, ESI, AAI Industry and some other mods. They stay enabled if you already have them.
- Turning off an optional mod removes its buildings, items, fluids, recipes and research.
- If you turn off BZ Titanium and BZ Carbon, uranium mining counts as researched again once uranium processing is researched.
- With Renai Transportation, throwers for other inserters lose their recipes and items. Built throwers keep working.

### What to do

- Set UMR heavy production plants that lost a recipe to one they still accept, or move the recipe to another machine.
- If your save started without BZ and you are adding BZ, set "BZ: leave other recipes alone" before loading.
- With BZ Tin, add tin ore to filters and sorting lines that handle Fulgora scrap.
- Recheck the Foliax research queue after loading.
- Check Arcane Infusers that lost their recipe.
- With Crushing Industry and BZ Tin or BZ Carbon, use the separate asteroid crushing recipes for these products.

## 3.5.0

### What changes in a running save

- Razi recommends AAI Loaders, Lignumis and the six BZ mods that were optional in 3.4.0.
- Adding BZ mods to a save that started without BZ changes recipes and resource generation.

### What to do

- If your save started without BZ, update to 3.6.0 or newer before installing BZ mods.

## 3.4.0

### Before you update

- Update Factorio to 2.1.25 or newer.
- If you have Krastorio 2 teleporters or tesla coils on Castra, follow the Castra step under 3.2.1.

### What changes in a running save

- With AAI Loaders, loaders that match a Krastorio 2 tier become Krastorio 2 loaders. AAI planet loaders stay. Both need electricity.
- AAI Loaders' lubricant mode is disabled.
- With 248k Redux, hydrogen and oxygen, including filled barrels, become the Krastorio 2 ones.
- 248k ceramic and crushed stone and Skewer graphite merge with the shared items of other mods.
- Muria hydrogen chloride becomes Krastorio 2 hydrogen chloride.
- Barrel and flare recipes for old hydrogen, oxygen, hydrogen chloride, chlorine, ammonia and lithium are hidden unless another recipe still makes the fluid.
- With 248k Redux, white-hole recipes that duplicate items are disabled in existing saves.
- With Ferrum, the fabricator accepts only speed, productivity, efficiency, quality and dock modules.

### What to do

- With 248k Redux, set machines that lost a white-hole recipe to an available recipe.
- With Ferrum, remove AI control units and any modules other than speed, productivity, efficiency, quality or dock modules from fabricators.
- With AAI Loaders, connect power to all loaders.
- If a barrel or flare line for one of these fluids stops, switch it to the Krastorio 2 recipe and check that the line gets the Krastorio 2 fluid.

## 3.3.0

### Before you update

- If you have Krastorio 2 teleporters or tesla coils on Castra, follow the Castra step under 3.2.1.

### What changes in a running save

- Paracelsin galvanization research data is made in the electrochemical plant instead of the research server.

### What to do

- On Paracelsin, set up galvanization research data production in the electrochemical plant.

## 3.2.1

### Before you update

- Disable Better Aquilo before loading Razi. Razi cannot load with this mod enabled.
- If you have Krastorio 2 teleporters or tesla coils on Castra, update Castra Prime to 0.9.6 or newer. It rebuilds the ones that Razi breaks.

### What changes in a running save

- Imersite asteroid crushing research waits for the discovery of Fulgora. Unfinished research keeps its progress.
- Razi removes enemy nests from Castra once. This also breaks Krastorio 2 teleporters and tesla coils there.

### What to do

- Rename the rebuilt teleporters that the chat lists.

## 3.2.0

### What changes in a running save

- Hyarion and Foliax promethium recipes make promethium research data instead of finished cards.
- Lab-ready science cards in existing saves turn back into their science packs.
- With Crushing Industry's "Crushed ores" setting on, concrete, iron and copper melting, advanced thruster oxidizer, tungsten plate and holmium solution take ore again instead of crushed ore.
- With Crushing Industry, coal crushing is off by default.
- Hard and Nightmare give asteroids more armor by default.

### What to do

- If you use Crushing Industry coal crushing, enable it in its startup setting before loading.
- If you use Crushing Industry's "Crushed ores" setting, check concrete, iron and copper melting, advanced thruster oxidizer, tungsten plate and holmium solution lines for the new ore inputs.
- Send promethium research data from Hyarion and Foliax lines to promethium card production, which also needs blank tech cards.
- On Hard and Nightmare, check platform defenses before sending platforms out.

## 3.1.2

### Before you update

- Disable Even Distribution before loading Razi. Use the Even Distribution fork by Jhorr instead.
- From 3.1.3 on, disable Even Distribution (updated) too.

### What changes in a running save

- Quality asteroids are off on Easy and Normal, and on for Hard and Nightmare.
- On Hard and Nightmare, quality asteroid chunks can clog belts and collector filters.

### What to do

- On Hard and Nightmare, check belt and collector filters if quality chunks stop moving.

## 3.1.0

### What changes in a running save

- With "Muluna barrels by fluid" on, each barrel recipe unlocks with the research that makes its fluid available.
- With it on, some barrel recipes you already had may lock until you do that research.
- The inner edge of the Vibrant asteroid belt leads to Fulgora instead of Ribbonia.

## 3.0.0

For 2.x saves, follow [Updating a 2.x save to 3.0](updating-from-2x.md).
