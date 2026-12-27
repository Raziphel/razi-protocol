local resource_loops = {}

-- Recipe loops that make something out of nothing: the amounts, the productivity and the quality that source mods left
-- open. razi-resource-loops decides how many of them are closed:
--   open    none: the loops are as the mods wrote them;
--   closed  the loops that already run on the base productivity of a machine, and the recycling that returns more
--           than a quarter of the recipe it undoes;
--   strict  closed, and the loops that only productivity or quality modules open.
-- Each entry runs from the level named in it up. The order is the order of application: a later fix sees the result
-- of an earlier one (catalysts and container_pairs read the recipes the fixes before them left).
local presets = require("lib.difficulty.presets")

local ranks = { open = 0, closed = 1, strict = 2 }

local entries = {
	{ level = "strict", run = require("prototypes.balance.panglia_planet.panglite_recycling").data_final_fixes },
	{ level = "closed", run = require("prototypes.balance.plasma_crafter.fluoroketone_catalyst").data_final_fixes },
	{ level = "closed", run = require("prototypes.balance.common.fluoroketone_cooling").data_final_fixes },
	{ level = "closed", run = require("prototypes.balance.common.catalysts").data_final_fixes },
	{ level = "closed", run = require("prototypes.balance.PlanetAthos.lava_from_stone").data_final_fixes },
	{ level = "strict", run = require("prototypes.balance.PlanetAthos.lava_from_stone").strict_data_final_fixes },
	{ level = "closed", run = require("prototypes.balance.tenebris-prime.sulfur_from_acid").data_final_fixes },
	{ level = "closed", run = require("prototypes.balance.tenebris-prime.sulfur_from_acid").sulfur_dioxide_data_final_fixes },
	{ level = "closed", run = require("prototypes.balance.tenebris-prime.sulfur_from_acid").close_acid_loop_data_final_fixes },
	{ level = "strict", run = require("prototypes.balance.tenebris-prime.sulfur_from_acid").strict_data_final_fixes },
	{ level = "closed", run = require("prototypes.balance.secretas.solid_fuel_liquefaction").data_final_fixes },
	{ level = "closed", run = require("prototypes.balance.planet-ferrum.lubricant_reclamation").data_final_fixes },
	{ level = "strict", run = require("prototypes.balance.secretas.solid_fuel_liquefaction").strict_data_final_fixes },
	{ level = "closed", run = require("prototypes.balance.foliax.fluorine_barrels").data_final_fixes },
	{ level = "closed", run = require("prototypes.balance.common.container_pairs").data_final_fixes },
	{ level = "closed", run = require("prototypes.balance.shchierbin.crusher_productivity").data_final_fixes },
	{ level = "closed", run = require("prototypes.balance.shchierbin.lime").data_final_fixes },
	{ level = "strict", run = require("prototypes.balance.Krastorio2-spaced-out.loops").data_final_fixes },
	{ level = "closed", run = require("prototypes.balance.Krastorio2-spaced-out.loops").decorations_data_final_fixes },
	{ level = "closed", run = require("prototypes.balance.Krastorio2.crush_productivity").data_final_fixes },
	{ level = "closed", run = require("prototypes.balance.bzzirconium.loops").data_final_fixes },
	{ level = "closed", run = require("prototypes.balance.bzzirconium.matter").data_final_fixes },
	{ level = "closed", run = require("prototypes.balance.planet-ferrum.molten_iron").data_final_fixes },
	{ level = "closed", run = require("prototypes.balance.bzsilicon.loops").data_final_fixes },
	{ level = "closed", run = require("prototypes.balance.bztitanium.loops").data_final_fixes },
	{ level = "strict", run = require("prototypes.balance.bztitanium.loops").strict_data_final_fixes },
	{ level = "closed", run = require("prototypes.balance.bzcarbon.loops").data_final_fixes },
	{ level = "strict", run = require("prototypes.balance.bzcarbon.loops").strict_data_final_fixes },
	{ level = "closed", run = require("prototypes.balance.PlanetAthos.diamond_carbon").data_final_fixes },
	{ level = "strict", run = require("prototypes.balance.PlanetAthos.diamond_carbon").strict_data_final_fixes },
	{ level = "strict", run = require("prototypes.balance.planetaris-hyarion.particle_manipulation").data_final_fixes },
	{ level = "strict", run = require("prototypes.balance.corrundum.recrystallization").data_final_fixes },
	{ level = "closed", run = require("prototypes.balance.skewer_planet_vesta.h2o_water").data_final_fixes },
	{ level = "closed", run = require("prototypes.balance.skewer_shattered_planet.loops").data_final_fixes },
	{ level = "strict", run = require("prototypes.balance.skewer_shattered_planet.loops").strict_data_final_fixes },
	{ level = "closed", run = require("prototypes.balance.common.water_loop").data_final_fixes },
	{ level = "closed", run = require("prototypes.balance.planet-crucible.hydrogen").data_final_fixes },
	{ level = "closed", run = require("prototypes.balance.nulls-k2so-tweaks.matter_to_bones").data_final_fixes },
	{ level = "closed", run = require("prototypes.balance.common.wood_coal_stone").data_final_fixes },
	{ level = "closed", run = require("prototypes.balance.planetaris-hyarion.quartz_and_calcite").data_final_fixes },
	{ level = "closed", run = require("prototypes.balance.corrundum.sulfuric_acid").data_final_fixes },
	{ level = "closed", run = require("prototypes.balance.corrundum.dry_ice").data_final_fixes },
	{ level = "closed", run = require("prototypes.balance.Voidcraft.void_container").data_final_fixes },
	{ level = "closed", run = require("prototypes.balance.Krastorio2.recycling_returns").data_final_fixes },
	{ level = "closed", run = require("prototypes.balance.Cerys-Moon-of-Fulgora.static_recycling").data_final_fixes },
	{ level = "closed", run = require("prototypes.balance.crushing-industry.crushed_coal").data_final_fixes },
	{ level = "closed", run = require("prototypes.balance.Crystalline-Library.uranium_hexafluoride").data_final_fixes },
	{ level = "closed", run = require("prototypes.balance.common.productivity_caps").uranium_data_final_fixes },
	{ level = "strict", run = require("prototypes.balance.Nexus.merged_materials").data_final_fixes },
	{ level = "closed", run = require("prototypes.balance.248k-Redux.loops").data_final_fixes },
	{ level = "strict", run = require("prototypes.balance.248k-Redux.loops").strict_data_final_fixes },
	{ level = "closed", run = require("prototypes.balance.common.gold_motor_loops").data_final_fixes },
	{ level = "closed", run = require("prototypes.balance.exotic-space-industries-razi.loops").closed_data_final_fixes },
	{ level = "strict", run = require("prototypes.balance.exotic-space-industries-razi.loops").data_final_fixes },
	{ level = "strict", run = require("prototypes.balance.common.productivity_caps").data_final_fixes },
	{ level = "strict", run = require("prototypes.balance.cubium.latent_recovery_quality").data_final_fixes },
}

function resource_loops.level()
	local level = presets.effective("razi-resource-loops", "closed")
	return ranks[level] and level or "closed"
end

function resource_loops.data_final_fixes()
	local rank = ranks[resource_loops.level()]
	for _, entry in ipairs(entries) do
		if rank >= ranks[entry.level] then
			entry.run()
		end
	end
end

return resource_loops
