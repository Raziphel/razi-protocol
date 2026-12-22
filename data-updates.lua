
require("prototypes.compatibility.Arachnids_enemy.arachnids_enemy")
require("prototypes.compatibility.ArmouredBiters.armoured_biters")
require("prototypes.compatibility.Cold_biters.cold_biters")
require("prototypes.compatibility.Electric_flying_enemies.electric_flying_enemies")
require("prototypes.compatibility.Explosive_biters.explosive_biters")
require("prototypes.compatibility.Fulgora_Replicators.fulgora_replicators")
require("prototypes.compatibility.Toxic_biters.toxic_biters")
-- Run source shims before the optional mods' data-final-fixes scripts.
require("prototypes.fixes.nulla.nulla_guard").data_updates()
require("prototypes.fixes.PlanetAthos.bzcarbon_diamond_cycle").data_updates()
require("prototypes.fixes.PlanetAthos.athos_cycle_guard").repair()
require("prototypes.compatibility.science-tab.science_tab").data_updates()
require("prototypes.fixes.common.k2so_tweaks").data_updates()
-- Module Category Defaults reads its list of ordinary categories in its own data-final-fixes.
require("prototypes.fixes.Voidcraft.module_category_defaults").data_updates()
require("prototypes.compatibility.Nexus.omega_recipes").data_updates()

require("prototypes.fixes.tenebris-prime.bioluminescent_references").data_updates()
-- Eneas replaces the unlocks of iron-processing in its data-final-fixes; note them first.
require("prototypes.fixes.moon-eneas.lignumis_iron_processing").data_updates()

-- BZ Carbon redefines the PlanetsLib oxygen property and its planet values in its data stage.
require("prototypes.compatibility.bzcarbon.oxygen").data_updates()
require("prototypes.compatibility.common.bz_vanilla_recipes").data_updates()
-- With BZ Tin, Fulgora gets tin ore from scrap. Before Rigor Module copies scrap-recycling in its data-final-fixes.
require("prototypes.compatibility.bztin.fulgora_scrap_tin").data_updates()

-- Star images are rendered and sprite_only parents deleted during PlanetsLib
-- data-final-fixes. Position them BEFORE that irreversible rendering pass.
require("prototypes.world.systems.calidus_sun").data_updates()
require("prototypes.world.systems.abacayba_integration").data_updates()
require("prototypes.world.starmap.galaxy_layout").data_updates()
-- Nuclear Steps orbits Gleba, which galaxy_layout has just placed.
require("prototypes.compatibility.nuclear-steps.asteroid_field").data_updates()
-- Exotic Space Industries' Gaia orbits Fulgora, which galaxy_layout has just placed.
require("prototypes.compatibility.exotic-space-industries-razi.gaia_orbit").data_updates()
-- Source starfields must be positioned before PlanetsLib's irreversible
-- sprite-only star cleanup; the Aegis orbit artwork is kept.
require("prototypes.world.systems.bellicos").data_updates()
-- Run before Smart_Inserters' data-final-fixes, which doubles speed and merges the long-handed group.
require("prototypes.compatibility.Smart_Inserters.smart_inserters").data_updates()

-- Distinct icons for items, entities and technologies that share one icon by their authors' choice. Before the
-- data-final-fixes of USNR, Rabbasca's E.A.R.S. and other mods copy item icons.
require("prototypes.ui.distinct_icons.init").data_updates()
