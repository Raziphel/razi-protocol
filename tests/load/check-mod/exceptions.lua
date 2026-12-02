-- Accepted findings of invariants.lua, each group with its reason. A name here stops only its own finding.

---@param groups {reason: string, names: string[]}[]
---@return table<string, string> name -> reason
local function by_name(groups)
	local map = {}
	for _, group in ipairs(groups) do
		for _, name in ipairs(group.names) do
			map[name] = group.reason
		end
	end
	return map
end

return {
	-- item names: X-recycling may return the ingredients of another recipe for X
	recycling = by_name({
		{
			reason = "known on 2026-12-02 (post-release audit, N2): the recycler took another recipe of the item; "
				.. "to be fixed by prototypes/fixes/common/recycling_sources.lua for every category, ESI at its source",
			names = {
			"advanced-circuit", "algite-iron-alloy", "atomic-bomb", "basic-gun-turret", "basic-repair-pack", "battery",
			"bm-radiation-sheilding", "burner-agricultural-tower", "burner-crusher", "desiccation-furnace", "diamond",
			"ei-advanced-semiconductor", "ei-carbon-structure", "ei-coke", "ei-crushed-iron", "ei-electronic-parts",
			"ei-fission-tech", "ei-insulated-wire", "ei-magnet", "ei-neutron-container", "ei-rocket-control-unit",
			"ei-rocket-parts", "ei-sand", "ei-semiconductor", "electric-engine-unit", "electronic-circuit", "explosives",
			"feron-molybdenum-alloy", "fi_empty_solution", "fi_energy_crystal", "fi_gold", "fi_neodym", "fi_titan",
			"fu_empty_container", "fu_lead", "fusion-reactor-equipment", "gold-plate", "igrys-glass", "kr-coke", "landfill",
			"lead-plate", "low-density-structure", "neodymium-powder", "omega-canister", "rail", "rocket-fuel",
			"ske_algea_clump_rare", "slp-ds-satellite", "space-platform-foundation", "storage-tank", "supercapacitor",
			"titanium-plate", "turbo-underground-belt", "ufp_void_core", "zirconia",
			},
		},
	}),
	-- "<copy>.<field>": a copy that may lack something of its original in that field
	copies = by_name({}),
	-- item names: visible items that no unlockable recipe makes
	unobtainable = by_name({
		{
			reason = "found on 2026-12-02; the mod names the item in its runtime scripts, so it probably gives it there "
				.. "(not checked one by one)",
			names = {
			"artillery-targeting-remote", "boiling-meteorite-cesium", "brain", "copper-wire", "craptonite-chunk",
			"ei-advanced-rocket-fuel", "ei-alien-flowers-1", "ei-alien-flowers-10", "ei-alien-flowers-11",
			"ei-alien-flowers-2", "ei-alien-flowers-3", "ei-alien-flowers-4", "ei-alien-flowers-5", "ei-alien-flowers-7",
			"ei-alien-flowers-8", "ei-alien-flowers-9", "ei-rift-stabilizer", "empty-cargo-crate",
			"flying-saucer-laser-ammo", "frozeta-advanced-processing-unit", "fu_lead_ore", "gr_cooked_crystal",
			"gr_refined_crystal", "green-wire", "jammer-interference", "juggernaut-battery-equipment",
			"juggernaut-generator-equipment", "juggernaut-tesla-defense-equipment", "kr-accelerator",
			"nexus-bosses-commander-badge", "nexus-bosses-storm-shard", "rabbasca-insanity-logistic-robot",
			"rabbasca-warp-cell", "red-wire", "rpg_amnesia_potion", "rpg_big_healing_potion", "rpg_big_xp_potion",
			"rpg_crafting_potion", "rpg_level_up_potion", "rpg_small_healing_potion", "rpg_speed_potion", "silver-plate",
			"sulfur-ore",
			},
		},
		{
			reason = "found on 2026-12-02, no source known yet: to review (hide it or give it a recipe)",
			names = {
			"bunnyhop-engine", "carna-spire-energy-core-spent", "demolisher_dna_scale", "discharge-defense-remote",
			"el_ki_linker", "eneas-lift", "ferrum-catalyzed-iron-plate", "fu_space_probe_science_item_1",
			"maf-small-atomic-rocket", "nexus-trophy-arachnid-queen", "nexus-trophy-colossus", "nexus-trophy-devourer",
			"nexus-trophy-last-commander", "nexus-trophy-plague-hulk", "nexus-trophy-rogue-spidertron",
			"nexus-trophy-storm-guardian", "nexus-trophy-twin-maws", "nexus-trophy-watcher", "notable-codex",
			"rabbasca-contained-imagination-preserved", "rabbasca-imaginary-science-pack-preserved",
			"s6x-pollution-filter-green", "ske_nanometal_plate", "unit-05", "weathered-artifact", "yir_fuel_energy",
			},
		},
	}),
}
