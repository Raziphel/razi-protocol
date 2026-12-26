require("util")

require("prototypes.compatibility.Smart_Inserters.smart_inserters").data_final_fixes()
-- BZ Carbon against PlanetAthos and Nexus, before every Razi pass over technologies and before the Athos cycle guard.
require("prototypes.compatibility.bzcarbon.diamond_processing").data_final_fixes()
require("prototypes.compatibility.bzcarbon.vulcanus_diamond").data_final_fixes()
require("prototypes.compatibility.bzcarbon.flake_graphite").data_final_fixes()
require("prototypes.compatibility.bzcarbon.graphite_prerequisites").data_final_fixes()

-- Nauvis resource replacement recipes and research triggers follow removal of graphite-processing from steel-processing.
require("prototypes.compatibility.bzzirconium.zircon_from_sand").data_final_fixes()
require("prototypes.compatibility.bzcarbon.graphite_from_coke").data_final_fixes()
require("prototypes.compatibility.Krastorio2-spaced-out.mineral_water_recipe").data_final_fixes()

require("prototypes.industry.cards.lab_cards").data_final_fixes()
require("prototypes.compatibility.Cerys-Moon-of-Fulgora.cerys_cards").data_final_fixes()
require("prototypes.fixes.Moshine.moshine_datacells").data_final_fixes()
require("prototypes.fixes.tenebris-prime.tenebris_void_towers").data_final_fixes()
require("prototypes.technology.systems.progression")
require("prototypes.compatibility.Krastorio2-spaced-out.transceiver_endgame").data_final_fixes()
require("prototypes.compatibility.Nexus.nexus_endgame").data_final_fixes()
require("prototypes.compatibility.Nexus.nexus_hyarion_conditions").data_final_fixes()
require("prototypes.compatibility.science-tab.science_tab").data_final_fixes()
require("prototypes.fixes.Krastorio2-spaced-out.renamed_research_triggers").data_final_fixes()
require("prototypes.fixes.common.k2so_tweaks").data_final_fixes()
require("prototypes.fixes.skewer_shattered_planet.skewer_shattered_unlocks").data_final_fixes()
require("prototypes.fixes.skewer_shattered_planet.shattered_approach_names").data_final_fixes()
require("prototypes.fixes.Krastorio2-spaced-out.k2so_tech_card_cooling").data_final_fixes()
require("prototypes.fixes.maraxsis.maraxsis_trench_wind").data_final_fixes()
require("prototypes.fixes.maraxsis.submarine_toolbelt").data_final_fixes()
require("prototypes.fixes.common.progression_polish").data_final_fixes()
require("prototypes.technology.gates.vibrant_discovery_guard").data_final_fixes()
require("prototypes.balance.common.prototype_identity").data_final_fixes()
require("prototypes.fixes.common.prototype_sanity").data_final_fixes()
require("prototypes.fixes.common.research_data_surfaces").data_final_fixes()
require("prototypes.compatibility.common.enemy_homes").data_final_fixes()
require("prototypes.compatibility.common.redundant_progression").data_final_fixes()
require("prototypes.ui.logistics_cleanup").data_final_fixes()
require("prototypes.ui.renai_throwers").data_final_fixes()
require("prototypes.ui.inserter_rows").data_final_fixes()
require("prototypes.fixes.moon-eneas.eneas_gantry").data_final_fixes()
require("prototypes.fixes.common.variant_surface_conditions").data_final_fixes()
require("prototypes.compatibility.Igrys.igrys_accumulators").data_final_fixes()
require("prototypes.compatibility.heavy-trucks-autopilot.swim_water").data_final_fixes()

-- Old interstellar shortcuts go before the route reconciler runs.
require("prototypes.world.routes.legacy_routes").data_final_fixes()

-- Razi's own route network: planned routes, lengths, asteroid profiles and danger levels.
require("prototypes.world.routes.route_reconcile").data_final_fixes()

require("prototypes.fixes.ribbonia.ribbonia_starmap_icon").data_final_fixes()

-- Additional planet mods join their star systems and local hubs. Runs after the route
-- reconciler and before the layout, which positions the orbits they register.
require("prototypes.world.systems.optional_planets").data_final_fixes()
require("prototypes.world.systems.community_expansions").data_final_fixes()
require("prototypes.world.systems.abacayba_integration").data_final_fixes()

-- Vibrant's belt rims sit on the western edge of the system; place them before the layout reads the orbits.
require("prototypes.world.asteroids.asteroid_belt_integration").data_final_fixes()

-- Star map layout: six systems around Calidus, Deep Space to the north. Visual only (orbits, origins, ring drawing);
-- routes and unlocks are not touched. Only the Bellicos expedition is reconciled after it.
require("prototypes.world.starmap.galaxy_layout").data_final_fixes()

-- Bellicos reconciles its native positions after the general layout pass, so the
-- Aegis expedition is not moved twice.
require("prototypes.world.systems.bellicos").data_final_fixes()

-- Expedition briefings are appended to the final set of planet and location descriptions.
require("prototypes.world.systems.planet_descriptions").data_final_fixes()

-- K2SO material names and research data settle before the gates read the system cards.
require("prototypes.compatibility.Krastorio2-spaced-out.k2so_planet_integration").data_final_fixes()
-- The integration renames recipe products; repoint the research triggers that still name the old ones.
require("prototypes.fixes.Krastorio2-spaced-out.renamed_research_triggers").data_final_fixes()
-- One item and fluid per material; the pairs and their sources are in compatibility/common/merges/definitions.lua.
require("prototypes.compatibility.common.merges.init").data_final_fixes()
require("prototypes.balance.exotic-space-industries-razi.grenades").data_final_fixes()
-- K2SO turns Crushing Industry's sand output into kr-sand; retire its second stone-to-sand recipe after the merge pass.
require("prototypes.fixes.crushing-industry.duplicate_sand").data_final_fixes()
-- Muluna's crusher 2 item, recipe and the names copied from them follow the Space crusher 2 name Crushing Industry gives the building; before the Tenebris pass in prototypes.fixes.init.
require("prototypes.fixes.crushing-industry.crusher_2_name").data_final_fixes()
require("prototypes.balance.exotic-space-industries-razi.lufter").data_final_fixes()
require("prototypes.balance.exotic-space-industries-razi.advanced_bots").data_final_fixes()
require("prototypes.balance.bellicos-and-aegis.beryllium_ammo").data_final_fixes()
-- Keep 248k crushed coal's weight when it merges into ESI coal.
require("prototypes.balance.exotic-space-industries-razi.crushed_coal_weight").data_final_fixes()
require("prototypes.balance.rubia.compat_pipe").data_final_fixes()
require("prototypes.balance.exotic-space-industries-razi.gold_crushing_duplicate").data_final_fixes()

-- Set the campaign gates after the earlier compatibility passes: each system's discovery follows the
-- previous tier and costs its cards.
require("prototypes.technology.gates.seven_system_gates").data_final_fixes()
-- Ferrum's robotics science and magnets stay out of the research that Ferrum itself needs; otherwise the next pass takes
-- two packs out of the Vibrant card to break a cycle, and the cryogenic plant waits for the planet.
require("prototypes.compatibility.planet-ferrum.ferrum_progression_guard").data_final_fixes()
-- The stack inserter, the toolbelt equipment and the two belt capacity technologies are taken off Gleba's science and carbon fiber
-- research; before the gate links, which would tie a technology priced in agricultural science to the pack.
require("prototypes.technology.gates.nauvis_comforts").data_final_fixes()
require("prototypes.technology.gates.system_gate_links").data_final_fixes()

-- Transceiver activation opens the Solar System Edge and Deep Space.
-- Runs after the system cards (lab_cards) and the transceiver unlocks exist and after the
-- other compatibility passes have settled the prerequisites, before the lab inputs are deduplicated.
require("prototypes.technology.endgame.deep_space_arrival").data_final_fixes()

-- Make sure every system card in the price of the new gates is unlocked before the gate.
require("prototypes.technology.systems.seven_systems").data_final_fixes()

-- Planet branches of one system require each other's science. After the gates and their links, so the
-- opening choices of every system stay free.
require("prototypes.technology.gates.campaign_weave").data_final_fixes()

-- Linox, Crucible and Vesta must not need their own late science to be reached; the weave above adds
-- ancestors, so the arrival chains are cleaned after it.
require("prototypes.compatibility.linox.linox_science_guard").data_final_fixes()
require("prototypes.compatibility.common.outer_science_arrival_guard").data_final_fixes()

-- Interplanetary exchanges: the shared components first, then the exchange
-- recipes that consume them (K2SO recipe names are settled by now).
require("prototypes.industry.components.network_components").data_final_fixes()
require("prototypes.compatibility.aai-signal-transmission.aai_signal_partnerships").data_final_fixes()
require("prototypes.industry.exchanges.planet_production_exchanges").data_final_fixes()
require("prototypes.industry.exchanges.modded_planet_exchanges").data_final_fixes()

-- Handoffs between neighbouring systems, then placement of two mod technologies.
require("prototypes.technology.gates.regional_research_bridges").data_final_fixes()
require("prototypes.technology.gates.galactic_mod_research").data_final_fixes()
require("prototypes.compatibility.foliax.chapter_gates").data_final_fixes()
require("prototypes.compatibility.foliax.research_gates").data_final_fixes()
require("prototypes.compatibility.248k-Redux.chapter_gates").data_final_fixes()
require("prototypes.compatibility.248k-Redux.machine_prerequisites").data_final_fixes()
require("prototypes.compatibility.Krastorio2-spaced-out.fusion_gate").data_final_fixes()
require("prototypes.compatibility.248k-Redux.lab_inputs").data_final_fixes()
require("prototypes.compatibility.248k-Redux.magnet_tanker_tint").data_final_fixes()
require("prototypes.compatibility.exotic-space-industries-razi.chapter_gates").data_final_fixes()
require("prototypes.compatibility.exotic-space-industries-razi.resonance_synthesizer_visuals").data_final_fixes()
require("prototypes.compatibility.mech-armor-expanded.chapter_gates").data_final_fixes()
require("prototypes.compatibility.mech-armor-expanded.base_armor_links").data_final_fixes()
require("prototypes.compatibility.orbital-cannon.orbital_catapult").data_final_fixes()

-- Rocket-Silo Construction: fixed stage materials, the silo's surface conditions on every stage, and the regular silo
-- recipe from Space platform on, so only the first silo is built in stages.
require("prototypes.compatibility.Rocket-Silo-Construction.stage_ingredients").data_final_fixes()
require("prototypes.compatibility.Rocket-Silo-Construction.surface_conditions").data_final_fixes()
require("prototypes.compatibility.Rocket-Silo-Construction.first_silo").data_final_fixes()

-- Recheck after the research weaving above; only Athos-owned cyclic arrows (and the known bootstrap loops) are removed.
require("prototypes.fixes.PlanetAthos.athos_cycle_guard").repair()
require("prototypes.compatibility.slp-dyson-sphere-reworked-fork.calidus_dyson").data_final_fixes()

-- Castra's exchange, then the exchanges that return component cargo; they run
-- after the other research passes so that the research links see the final tree.
require("prototypes.industry.exchanges.first_frontier_industry").data_final_fixes()
require("prototypes.industry.components.network_components").register_premium()

-- Partnership gates need the premium exchanges registered above; Aquilo's cycle check must see the final prerequisites.
require("prototypes.technology.gates.industrial_partnership_gates").data_final_fixes()

-- Move Aquilo's foundation, fusion-reactor and legendary-quality research behind later milestones.
-- Runs after every pass that edits technology prerequisites (including the seven-systems gates, so
-- the cycle check sees the final graph) and before the lab inputs are deduplicated.
require("prototypes.technology.gates.aquilo_breakthroughs").data_final_fixes()
-- Final optional arrival pacing after shared research and science integrations.
require("prototypes.technology.gates.planet_arrival_pacing").data_final_fixes()
-- After every pass that sets the prerequisites of discoveries.
require("prototypes.technology.gates.route_gates").data_final_fixes()

-- The bridges and the staged Aquilo upgrades add prerequisites after the first pass of the arrival
-- guards; repeat them so the final prerequisite graph is clean.
require("prototypes.compatibility.linox.linox_science_guard").data_final_fixes()
require("prototypes.compatibility.common.outer_science_arrival_guard").data_final_fixes()

-- After the arrival guards and the exchanges: a technology requires the source of the material it needs.
require("prototypes.technology.gates.material_gates").data_final_fixes()
require("prototypes.compatibility.Cold_biters.research_home").data_final_fixes()

-- Runs after the arrival guards: they still move prerequisites, and this pass reads the final paths to promethium science.
require("prototypes.technology.gates.promethium_prerequisites").data_final_fixes()

-- All technology passes have run; report any cycle that is left and remove only the ones Athos owns.
require("prototypes.fixes.PlanetAthos.athos_cycle_guard").repair("after-all-razi-technology")

-- Duplicate lab inputs are normalized after every Razi compatibility module has finished.
require("prototypes.fixes.common.lab_input_dedup").data_final_fixes()

-- Recheck Abacayba's discovery gate after the late research passes; no cycles are introduced.
require("prototypes.world.systems.abacayba_integration").gate()

-- One authoritative seven-system graph, after all planet modules have run.
-- Native moon links, the original belt crossing and special source subsystems
-- have documented exceptions and are never indiscriminately wiped.
require("prototypes.world.routes.route_authority").data_final_fixes()
require("prototypes.compatibility.slp-dyson-sphere-reworked-fork.calidus_dyson").connect_calidus()
-- Solar Halo is reached from the inner Dyson orbit and makes no science packs from compute.
require("prototypes.compatibility.Solar-Halo.solar_halo").data_final_fixes()
-- Native Aegis links and asteroid fields settle after the two curated entries.
require("prototypes.world.systems.bellicos").fortify_routes()

-- Harvest-rich native asteroid belts get final spawn curves only after the approved crossings
-- and route IDs have been reconciled.
require("prototypes.world.asteroids.belt_expeditions").data_final_fixes()

-- Imersite-Asteroids' belt on routes to Aquilo: after the last route deletion.
require("prototypes.compatibility.Imersite-Asteroids.imersite_aquilo_routes").data_final_fixes()

-- Calibrate severe source-native 1,000 km shortcuts after the route reconciliation.
-- omni: the approach to OMNI is as long as the one to Nexus. Before the distance balance, which would raise the
-- source 10 000 km to its span minimum.
require("prototypes.compatibility.omni.omni").data_final_fixes()
require("prototypes.world.routes.route_distance_balance").data_final_fixes()
-- Difficulty level: the travel length of the routes, after the last pass that sets a length. Danger levels, freight
-- classes and icons below keep reading the length before it (lib/difficulty/route_length.lua).
require("prototypes.difficulty.route_length").data_final_fixes()
-- Only existing source-mod asteroid families are distributed on the final approved routes.
require("prototypes.world.asteroids.modded_asteroid_distribution").data_final_fixes()
-- Guard against later integrations adding a second named connection between
-- the same Aegis waypoints before route colouring and hazard inspection.
require("prototypes.world.systems.bellicos").dedupe_internal_routes()

-- Resolve difficulty stages for all finalized connected worlds, including
-- mod-provided outer expeditions with unknown location IDs.
require("lib.difficulty.asteroids").prepare_routes(data.raw["space-connection"])

-- The slipstreams and Eneas have no asteroids: a parked platform gets the basic chunks there. Before More Asteroids,
-- whose orbit pass adds its families next to them.
require("prototypes.world.asteroids.parked_chunks").data_final_fixes()

-- Razi More Asteroids owns the eight material families and K2SO recipes.
-- Reprofile the final surviving RP3 connections, including both Razi belts,
-- before route tooltips and quality-asteroid carrier conversion inspect them.
require("prototypes.world.asteroids.more_asteroids_integration").data_final_fixes()
-- Gate huge asteroids below route level 9 and across the LithiumBattery Crucible path before railgun research;
-- on orbits also gate the big Razi More Asteroids asteroids below level 6. Run after all spawn tables, before the
-- route tooltips and quality carriers read them.
require("prototypes.world.asteroids.huge_asteroid_gate").data_final_fixes()

require("prototypes.world.routes.route_icons").data_final_fixes()

-- Route tooltips and the star map backdrop read the final routes and orbits.
require("prototypes.world.routes.route_intel").data_final_fixes()
require("prototypes.world.starmap.starmap_background").data_final_fixes()

-- Re-assert Khemia's position in case a compatibility pass above moved it.
require("prototypes.world.starmap.galaxy_layout").confirm_critical_positions()

-- Colored route lines follow the final positions; they never change travel data.
require("prototypes.world.routes.route_highlights").data_final_fixes()

-- Every route end pulls, so a platform without thrust drifts to the nearer end instead of stopping.
require("prototypes.world.routes.route_drift").data_final_fixes()

-- Corrundum Compatibility+ removes an obsolete XY research item after some
-- endgame labs have already registered it as an input.
require("prototypes.fixes.corrundum-krastorio-compatibility-plus.corrundum_k2so_lab_inputs").data_final_fixes()
require("prototypes.fixes.corrundum-krastorio-compatibility-plus.corrundum_compat_plus").data_final_fixes()

-- Late-stage source recipes and research are final now. Keep optional bulk card manufacture,
-- then tier the system cards across the EXISTING laboratories of other mods (no new labs).
require("prototypes.industry.cards.system_card_manufacturing").data_final_fixes()
require("prototypes.compatibility.exotic-space-industries-razi.lab_inputs").data_final_fixes()
require("prototypes.compatibility.exotic-space-industries-razi.metal_bridge").data_final_fixes()
-- Remove Nauvis deposits only when their replacements survive the ESI bridge; do this before razi_map_preset reads planet controls.
require("prototypes.compatibility.common.nauvis_resources").data_final_fixes()
require("prototypes.industry.cards.system_card_laboratories").data_final_fixes()

require("prototypes.technology.endgame.convergence").data_final_fixes()
require("prototypes.technology.endgame.convergence_witness").data_final_fixes()
require("prototypes.ui.tech_tree_visibility").data_final_fixes()

-- Optional, off by default: a few robot and nuclear technologies (and Planet Express' trade research) are tied to the
-- science of the first planets. Runs after every research and lab pass, so the lab check sees the final labs.
require("prototypes.technology.gates.distributed_industry").data_final_fixes()

-- Last starmap art passes: drop stray trail sprites left by other mods, then
-- put Razi's gate and belt-rim markers on top.
require("prototypes.world.starmap.starmap_trail_cleanup").data_final_fixes()
require("prototypes.world.starmap.location_icons").data_final_fixes()

-- Asteroid armor of the difficulty level (off on Easy and Normal). Before the quality carriers, which copy the
-- resistances of their originals.
require("prototypes.world.asteroids.asteroid_resistances").data_final_fixes()

-- Optional, off by default: hostile asteroids on the routes can spawn with quality. Runs after every
-- route and spawn-table edit so the carriers replace the final hostile entries. Resource chunks are untouched.
require("prototypes.world.asteroids.quality_asteroids").data_final_fixes()

-- Optional, off by default: asteroid and weapon effect reductions. After the quality carriers so their
-- spawn scripts are left alone.
require("prototypes.world.asteroids.asteroid_performance").data_final_fixes()

-- The deep mines and the entropic creation of Iridescent Industry and Arcanyx make ore out of nothing on any surface; Arcanyx's
-- keep-Voidcraft-on-Arcanyx condition does not reach them. After every pass that could add a recipe, before the menu pass.
require("prototypes.fixes.Arcanyx.arcanyx_from_nothing").data_final_fixes()

-- Lithium Battery hides assembling machine 4 but its belt recipes still need a machine, and adds legacy Vesta ingredients
-- that may not exist. After every pass that could add a recipe effect or ingredient, before the menu pass.
require("prototypes.fixes.LithiumBattery.lithium_battery").data_final_fixes()

-- The stack inserter and the toolbelt equipment, which technology/nauvis_comforts.lua researches on Nauvis, are made of low density
-- structure and plastic instead of Gleba's carbon fiber and jelly; their recycling and crushing return the same. After every pass that
-- could copy these recipes, before the menu pass.
require("prototypes.balance.space-age.nauvis_comfort_recipes").data_final_fixes()

-- Crushing Industry rewrites ore recipes in data-updates; restore their ore inputs after recipe-copying passes,
-- while leaving its separate crushing and enrichment routes available, before the crafting-menu pass.
require("prototypes.balance.crushing-industry.ore_recipes").data_final_fixes()
-- With BZ Lead, Crushing Industry hides the metallic asteroid crushing that keeps iron; show it again.
require("prototypes.compatibility.bzlead.asteroid_iron").data_final_fixes()
require("prototypes.compatibility.common.bz_vanilla_recipes").data_final_fixes()

-- Hyarion, Foliax and omni make promethium research data instead of cards, so every card takes a blank tech card like the Krastorio 2 chain.
-- After recipe-copying passes (Igrys), before the menu pass.
require("prototypes.balance.common.promethium_research_data").data_final_fixes()

-- The metallurgic science pack research also unlocks the oxide asteroid crushing, so calcite comes from orbit at home
-- once the player has been to Vulcanus. After the gates, which may move unlocks, before the menu pass.
require("prototypes.balance.space-age.space_calcite").data_final_fixes()
require("prototypes.balance.ribbonia.beacon").data_final_fixes()
require("prototypes.balance.planetaris-arig.solar_power").data_final_fixes()
-- Beryllium and 248k solar panels produce more than the base panel per tile.
require("prototypes.balance.common.solar_panel_power").data_final_fixes()
-- planetaris-tellus assigns the base-game name to its belt-capacity research, which has a distinct route and effect.
require("prototypes.compatibility.planetaris-tellus.belt_capacity_name").data_final_fixes()
require("prototypes.compatibility.common.distinct_localised_names").data_final_fixes()
require("prototypes.balance.foliax.rocket_silo").data_final_fixes()

-- Mech Armor Expanded: its three tiers get grids, inventory and resistances between mech armor and the armor of the
-- pack. After every mod that changes armor resistances (Krastorio 2 Spaced Out, cr-extras, maraxsis).
require("prototypes.balance.mech-armor-expanded.armor_tiers").data_final_fixes()
require("prototypes.balance.foliax.equipment").data_final_fixes()

-- Razi Rocket Reusability: three optional bulk tiers of rocket chunk processing. They copy the final results of
-- rocket-chunk-processing (the mod loads before Razi, so its Krastorio 2 Spaced Out pass has run) and the research price of
-- remnant-beacon. The copies take the already normalized native recipe, so running after the passes above is safe; before the menu pass.
require("prototypes.industry.rocket_salvage").data_final_fixes()

-- Final integrity guard: late third-party technology passes must not resurrect
-- unlocks or routes for the removed, inaccessible far-side Bellicos stargate.
require("prototypes.world.systems.bellicos").retire_far_gate()
require("prototypes.world.systems.bellicos").dedupe_internal_routes()

-- Difficulty level: rocket parts per launch on every rocket silo, crafting speed of the machines and furnaces players build, and
-- health of walls and gates, from the values the source mods defined. Normal (x1) writes nothing. Nothing after this adds a
-- machine, silo or wall; the menu pass below only reads them.
require("prototypes.difficulty.razi_launch_economy").data_final_fixes()
require("prototypes.difficulty.razi_industrial_difficulty").data_final_fixes()

-- Run only after all Razi, partner-mod and temporary recipes have settled.
-- This is a menu-only pass. No recipe is disabled or re-categorized for machines.
require("prototypes.ui.crafting_navigation").data_final_fixes()

-- Difficulty level, settings of other mods: every reader after Razi's data.lua has seen the values of the level, so the saved values
-- come back now. Then the finished prototypes of the settings that Muluna, Cerys and Biological Machines read in their own data.lua
-- are scaled from the saved value to the value of the level. Normal and Custom write nothing.
require("prototypes.difficulty.foreign_difficulty_settings").restore()
require("prototypes.difficulty.foreign_numeric_stage_effects").data_final_fixes()
require("prototypes.difficulty.muluna_power_difficulty").data_final_fixes()
require("prototypes.difficulty.biological_machines_difficulty").data_final_fixes()

-- New Game map profiles and the global map settings of the difficulty level (evolution, expansion, pollution, raids, spoilage,
-- research price, ore controls of every planet). Normal writes nothing. After every pass that adds or edits a planet or a control,
-- so no planet escapes the scaling and no later pass sees half-scaled controls.
require("prototypes.difficulty.razi_map_preset").data_final_fixes()

-- Repairs of mistakes in other mods after the progression and difficulty passes; later recipe and compatibility passes follow.
require("prototypes.compatibility.Moshine.magnet_foundry").data_final_fixes()
require("prototypes.compatibility.nuclear-steps.impossible_discoveries").data_final_fixes()
require("prototypes.compatibility.248k-Redux.purifier_nauvis").data_final_fixes()
require("prototypes.fixes.init").data_final_fixes()
require("prototypes.compatibility.nuclear-steps.molten_lead_recipe").data_final_fixes()
require("prototypes.compatibility.248k-Redux.white_hole").data_final_fixes()
-- The Arcane Infuser stops at epic and leaves science packs alone; before recipe_limit merges its steps.
require("prototypes.balance.foliax.arcane_infusion").data_final_fixes()
-- Generator recipes that can never run, and one arcane infusion recipe per item: the recipe ids are 16 bit. After the
-- repairs and the merged items, before the loops and the research copies, which read recipes and their effects.
require("prototypes.compatibility.common.recipe_limit").data_final_fixes()
-- Identical asteroid-smoke copies use the metallic prototypes; keep this after every pass that can add prototypes.
require("prototypes.compatibility.common.smoke_limit").data_final_fixes()
require("prototypes.compatibility.248k-Redux.power_caps").data_final_fixes()
require("prototypes.compatibility.exotic-space-industries-razi.power_caps").data_final_fixes()
require("prototypes.compatibility.VehicleWagon2.winch").data_final_fixes()

-- Yuoki Industries Railway: its trains and their Tenebris copies go only where the vanilla ones go, and its
-- coke gives no more energy than the coal it is made of. After the repairs, which see every copy.
require("prototypes.compatibility.yi_railway.surface_conditions").data_final_fixes()
require("prototypes.balance.yi_railway.coke_fuel").data_final_fixes()

-- UMR production machines and their Tenebris copies lose their base productivity (owner decision 2026-12-02).
require("prototypes.balance.umrFixed.base_productivity").data_final_fixes()

-- Recipe loops, as the level of razi-resource-loops decides: after the repairs, which they see in their final state.
require("prototypes.balance.resource_loops").data_final_fixes()
-- Recycling must see the final glass return set by the loop pass.
require("prototypes.fixes.Krastorio2-spaced-out.glass_recycling").data_final_fixes()
-- BZ Zirconium sorting uses one input item; run after loop caps so both fixes apply together.
require("prototypes.compatibility.bzzirconium.sorting_single_input").data_final_fixes()

-- Muluna's barrels open with the technology of their fluid, not all at once with its trigger technology. After the loops,
-- which hide the technologies they empty (the barrels must not move to a hidden one), and after the Muluna pass that
-- gathered the barrels, which a dependency always runs first.
require("prototypes.balance.planet-muluna.barrel_gates").data_final_fixes()

-- The biochamber stays needed: after the repairs, which see the categories every mod left on the plant.
require("prototypes.balance.xy-k2so-enhancements-nulls-fork.electrochemical_plant_organic").data_final_fixes()

-- Krastorio 2 biomass gets a fuel category of its own that every chemical burner but the locomotives takes, so trains no
-- longer burn the biomass their driver carries. After the repairs and every pass that adds a burner.
require("prototypes.balance.Krastorio2.biomass_fuel").data_final_fixes()

-- Minimalist Rails copies the vanilla rails before Nuclear Steps adds the Cerys condition.
require("prototypes.fixes.common.variant_surface_conditions").sync_minimal_rails()
require("prototypes.fixes.common.variant_surface_conditions").sync_itaverax_rails()

-- Planetaris Dyes: dyeing 5 stone walls makes 5 colored walls, not 10.
require("prototypes.balance.planetaris-dyes.colored_walls").data_final_fixes()

-- Infinite research continues on system cards after its fifth level. The last pass: it copies research, and the repairs
-- above change research by name.
require("prototypes.ui.distinct_icons.init").data_final_fixes_technologies()
require("prototypes.balance.corrundum.infinite_research").data_final_fixes()
require("prototypes.balance.common.infinite_research_cards").data_final_fixes()
-- The Muluna telescope costs the Deep Space card. Before the gate below, which sends research on that card through
-- the omega lab of Nexus.
require("prototypes.balance.planet-muluna.space_telescope_cost").data_final_fixes()
require("prototypes.industry.cards.deep_space_nexus_gate").data_final_fixes()

-- Foliax belts and its loader slow to the turbo speed before planet_tiers powers the loader by its speed.
require("prototypes.balance.foliax.belts").data_final_fixes()
require("prototypes.compatibility.aai-loaders.planet_tiers").data_final_fixes()
require("prototypes.balance.Obsidiax.foliax_loader_merge").data_final_fixes()
-- The Promethium belt family follows the pinned 120/s tier only at LithiumBattery's own 75/s default.
require("prototypes.compatibility.common.promethium_belt_speed").data_final_fixes()
-- After planet_tiers: the iridescent loader runs on power only from there.
require("prototypes.balance.IridescentIndustry.loader_recipe").data_final_fixes()
-- Run after every pass that hides items or recipes (aai-loaders.planet_tiers is the last), so this sees their final hidden flags.
require("prototypes.compatibility.usnr.hidden_targets").data_final_fixes()
-- The first pass over the Tenebris copies counted the synthesis recipes that the line above removes, so the copies only
-- they made are still visible.
require("prototypes.fixes.tenebris-prime.bioluminescent_copies").hide_unmade_items()

-- The prototypes of nexus-bosses (copies of enemies, the nests of Nexus, the routes of the warp drive behind the trials), as the
-- very last step: they see our final enemies and the final technologies of Nexus (data.lua says why we make them).
if mods["nexus-bosses"] then require("__nexus-bosses__/prototypes/init") end

require("prototypes.difficulty.short_spoilage").data_final_fixes()
require("prototypes.difficulty.save_settings").data_final_fixes()
-- Recycling recipes of the items whose recipes other mods change late. After every pass that changes one of those recipes.
require("prototypes.fixes.common.stale_recycling").data_final_fixes()
-- SRO 0.3.13 skips its own draw in library mode; render after every route definition has settled.
require("prototypes.compatibility.space-route-overlay.library").data_final_fixes()

-- Igrys copied the science recipes before the other mods and the passes above finished them. After every pass that changes a
-- recipe, before the icons, which read the fluids and products of the copies.
require("prototypes.compatibility.Igrys.enhanced_recipes").data_final_fixes()

-- Recycling and macerating recipes were built from the old item icons; give them the distinct ones.
require("prototypes.ui.distinct_icons.init").data_final_fixes()
