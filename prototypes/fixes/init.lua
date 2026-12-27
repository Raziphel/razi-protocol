-- Repairs of mistakes in other mods that the player would otherwise meet: crashes, wrong values, missing data. One file
-- per repair in prototypes/fixes/<mod>/, each with a data_final_fixes(). A repair changes a
-- value only while it still has the value the source mod wrote, logs every change with "razi-protocol:" and does
-- nothing when the prototype or the mod is absent. The order below is the order of application. data-final-fixes.lua
-- calls this list after progression and difficulty passes; recipe, loop, and compatibility passes run after it.
local mod_fixes = {}

local repairs = {
	require("prototypes.fixes.common.removed_vehicle_fields"),
	require("prototypes.fixes.RenaiTransportation.hardcoded_localization"),
	require("prototypes.fixes.Arachnids_enemy.corpse_names"),
	require("prototypes.fixes.Krastorio2.roboport_mode_names"),
	require("prototypes.fixes.apia.refresh_freshness_names"),
	require("prototypes.fixes.moon-eneas.aquilo_data_card"),
	require("prototypes.fixes.pelagos.recipe_gates"),
	require("prototypes.fixes.moon-eneas.recycling_enabled"),
	require("prototypes.fixes.lignumis.stromatolite_unlock"),
	require("prototypes.fixes.exotic-space-industries-razi.dark_age_pack_unlock"),
	require("prototypes.fixes.common.recycling_hidden"),
	require("prototypes.fixes.moon-eneas.pristine_filter"),
	require("prototypes.fixes.moon-eneas.construction_drone"),
	require("prototypes.fixes.moon-eneas.lignumis_robotics"),
	require("prototypes.fixes.moon-eneas.lignumis_iron_processing"),
	require("prototypes.fixes.Cerys-Moon-of-Fulgora.roboport_pressure"),
	require("prototypes.fixes.Krastorio2.roboport_mode_conditions"),
	require("prototypes.fixes.Krastorio2.loader_insert_limits"),
	require("prototypes.fixes.planetaris-arig.surface_conditions"),
	require("prototypes.fixes.Krastorio2-spaced-out.void_crushing"),
	require("prototypes.fixes.Krastorio2-spaced-out.piercing_shotgun"),
	require("prototypes.fixes.tenebris-prime.bioluminescent_copies"),
	require("prototypes.fixes.tenebris-prime.bioluminescent_names"),
	-- After the Tenebris names above: generated recipes take the final names of their items and fluids.
	require("prototypes.fixes.248k-Redux.burn_recipe_names"),
	require("prototypes.fixes.usnr.aperture_recipe_names"),
	require("prototypes.fixes.flare_stack.flaring_names"),
	require("prototypes.fixes.Krastorio2.construction_roboport"),
	require("prototypes.fixes.Krastorio2.artillery_range"),
	require("prototypes.fixes.Krastorio2.rocket_silo_rocket_fuel"),
	require("prototypes.fixes.Krastorio2.hit_effects_visibility"),
	require("prototypes.fixes.apia.nutrients_refresh"),
	require("prototypes.fixes.apia.biosynthesizer_burnt_slot"),
	require("prototypes.fixes.Velora.training_computer_input"),
	require("prototypes.fixes.Big-Monsters.boss_spidertrons"),
	require("prototypes.fixes.Big-Monsters.clone_names"),
	require("prototypes.fixes.minimalist-rails.hidden_poles"),
	require("prototypes.fixes.k2so-cubium-compatibility-fork.galvanization_notes"),
	require("prototypes.fixes.xy-k2so-enhancements-nulls-fork.upgrade_chain"),
	require("prototypes.fixes.xy-k2so-enhancements-nulls-fork.recipe_prerequisites"),
	require("prototypes.fixes.xy-k2so-enhancements-nulls-fork.golden_science_prerequisite"),
	require("prototypes.fixes.Crystalline-Library.vaterite_prerequisite"),
	require("prototypes.fixes.slp-dyson-sphere-reworked-fork.connector_priority"),
	require("prototypes.fixes.lane-balancers.hidden_splitters"),
	require("prototypes.fixes.Aircraft-space-age.vehicle_fuel"),
	require("prototypes.fixes.planet-muluna.hard_drive_time"),
	require("prototypes.fixes.planetaris-arig.rail_support_description"),
	require("prototypes.fixes.planetaris-arig.advanced_solar_prerequisites"),
	require("prototypes.fixes.common.factoriopedia_enemies"),
	require("prototypes.fixes.RenaiTransportation.thrower_ranges"),
	require("prototypes.fixes.RenaiTransportation.thrower_hidden_base"),
	require("prototypes.fixes.planet-muluna.burner_roboport_minable"),
	require("prototypes.fixes.planet-muluna.burner_roboport_pressure"),
	require("prototypes.fixes.common.recycling_sources"),
	require("prototypes.fixes.Mini_Trains.entity_data_items"),
	require("prototypes.fixes.corrundum.bioflux_stack"),
	require("prototypes.fixes.shchierbin.vanadium_acid_steam"),
	require("prototypes.fixes.alchemy-khemia.glyph_smelting_unlock"),
	require("prototypes.fixes.planetaris-tellus.magnesium_productivity"),
	require("prototypes.fixes.flare_stack.flaring_emissions"),
	require("prototypes.fixes.Arcanyx.crushed_creation_unlock"),
	require("prototypes.fixes.PlanetAthos.stone_crushing"),
	require("prototypes.fixes.plasma_crafter.crushed_ore_melting"),
	require("prototypes.fixes.Voidcraft.crushed_prismite_sand"),
	require("prototypes.fixes.IridescentIndustry.red_only_category"),
	require("prototypes.fixes.paracelsin-krastorio-compatibility-plus.mechanics_only_category"),
	require("prototypes.fixes.Krastorio2-spaced-out.aai_industry_unlocks"),
	require("prototypes.fixes.aai-industry.lignumis_burner_assembler"),
	require("prototypes.fixes.aai-industry.burner_only_science_packs"),
	require("prototypes.fixes.lignumis.early_bullet_upgrades"),
	require("prototypes.fixes.panglia_planet.flesh_spoil_tooltip"),
	require("prototypes.fixes.Muria.lead_bolt_unlock"),
	require("prototypes.fixes.bzzirconium.lava_zircon"),
	require("prototypes.fixes.bzsilicon.silica_yield"),
	require("prototypes.fixes.PlanetsLib.vehicle_variant_items"),
	require("prototypes.fixes.VehicleWagon2.no_item_spiders"),
	require("prototypes.fixes.yi_railway.factory_wagon_slots"),
	require("prototypes.fixes.planet-rabbasca.ears_lab_inputs"),
	require("prototypes.fixes.common.machine_prerequisites"),
	require("prototypes.fixes.foliax.rigor_scrap_recycling"),
	require("prototypes.fixes.upgraded-rocket-turrets.mk4_upgrade"),
	require("prototypes.fixes.Solar-Halo.charged_recipes"),
	require("prototypes.fixes.Solar-Halo.foundation_layer"),
	require("prototypes.fixes.Moshine.raw_data_unlocks"),
	require("prototypes.fixes.common.dead_recipes"),
	require("prototypes.fixes.planet-ferrum.fabricator_modules"),
	require("prototypes.fixes.biological-machines-planet-balack.beacon_modules"),
	require("prototypes.fixes.maraxsis.tile_rules"),
	require("prototypes.fixes.common.roboport_space"),
	require("prototypes.fixes.common.asteroid_explosions_visibility"),
	-- After bioluminescent_copies, which copies fluid boxes from the original machines.
	require("prototypes.fixes.common.steel_pipe_connections"),
	-- After every repair that adds a surface condition to a machine: the E.A.R.S. copies take the final ones.
	require("prototypes.fixes.planet-rabbasca.ears_surface_conditions"),
	require("prototypes.fixes.panglia_planet.inserter_surface_conditions"),
	require("prototypes.fixes.planet-rabbasca.ears_hidden_originals"),
	-- After every repair that adds a crafting category to a machine: the E.A.R.S. copies take them too.
	require("prototypes.fixes.planet-rabbasca.ears_crafting_categories"),
	require("prototypes.fixes.Voidcraft.ears_modules"),
	require("prototypes.fixes.planet-rabbasca.ears_icon_tint"),
	-- After every repair that adds a recipe or furnace category: furnaces get enough result slots for all of them.
	require("prototypes.fixes.common.furnace_result_slots"),
	-- After hidden_splitters and upgrade_chain, which change upgrade links.
	require("prototypes.fixes.common.upgrade_loops"),
	-- After dead_recipes: an item whose only recipe it hid has no source.
	require("prototypes.fixes.common.orphan_items"),
	-- Last: the repairs above may hide technologies too.
	require("prototypes.fixes.common.hidden_prerequisites"),
}

function mod_fixes.data_final_fixes()
	for _, repair in ipairs(repairs) do
		repair.data_final_fixes()
	end
end

return mod_fixes
