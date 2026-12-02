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
				"boiling-meteorite-cesium", "brain", "craptonite-chunk", "ei-advanced-rocket-fuel", "ei-alien-flowers-1",
				"ei-alien-flowers-10", "ei-alien-flowers-11", "ei-alien-flowers-2", "ei-alien-flowers-3", "ei-alien-flowers-4",
				"ei-alien-flowers-5", "ei-alien-flowers-7", "ei-alien-flowers-8", "ei-alien-flowers-9", "ei-rift-stabilizer",
				"empty-cargo-crate", "flying-saucer-laser-ammo", "frozeta-advanced-processing-unit", "fu_lead_ore",
				"gr_cooked_crystal", "gr_refined_crystal", "jammer-interference", "juggernaut-battery-equipment",
				"juggernaut-generator-equipment", "juggernaut-tesla-defense-equipment", "kr-accelerator",
				"nexus-bosses-commander-badge", "nexus-bosses-storm-shard", "rabbasca-insanity-logistic-robot",
				"rabbasca-warp-cell", "rpg_big_healing_potion", "rpg_small_healing_potion", "silver-plate", "sulfur-ore",
			},
		},
		{
			reason = "given by a script of its mod: nexus-bosses scripts/nb_progress.lua:167 (trophies), moon-eneas "
				.. "prototypes/scripts/eneas.lua:70 and events.lua:96 (codex), Big-Monsters control.lua:799 (ammo of its "
				.. "spiders), planet-ferrum scripts/pedestal.lua:178 (an offering enables technology "
				.. "ferrum-crude-molten-iron)",
			names = {
				"ferrum-catalyzed-iron-plate", "maf-small-atomic-rocket", "nexus-trophy-arachnid-queen",
				"nexus-trophy-colossus", "nexus-trophy-devourer", "nexus-trophy-last-commander", "nexus-trophy-plague-hulk",
				"nexus-trophy-rogue-spidertron", "nexus-trophy-storm-guardian", "nexus-trophy-twin-maws",
				"nexus-trophy-watcher", "notable-codex",
			},
		},
		{
			reason = "moon-eneas places these entities by script (prototypes/scripts/eneas.lua:16-17); the item only names "
				.. "them",
			names = {
				"eneas-lift", "unit-05",
			},
		},
		{
			reason = "a bug of another mod, cosmetic: a visible item nothing makes. IridescentIndustry defines the filter "
				.. "always (prototypes/prismorphing-green.lua:66-78), its recipe only with air purification (:80-98); "
				.. "yi_railway has no recipe for it (prototypes/z_items.lua:149, only yir_fuel_energy_u1 has one); 248k "
				.. "never unlocks its recipe (prototypes/fu_recipes.lua:1250); moon-eneas gives it only in its Lignumis "
				.. "patch (prototypes/patches/lignumis-recipe.lua:72-90); Skewer Shattered Planet has no recipe for it "
				.. "(prototypes/item.lua:574)",
			names = {
				"fu_space_probe_science_item_1", "s6x-pollution-filter-green", "ske_nanometal_plate", "weathered-artifact",
				"yir_fuel_energy",
			},
		},
		{
			reason = "source unclear: the Tellus preservation recipes of these Rabbasca packs end disabled and hidden, who "
				.. "disables them is not found; 248k's linker is an item with tags hidden from Factoriopedia, no script "
				.. "gives it",
			names = {
				"el_ki_linker", "rabbasca-contained-imagination-preserved", "rabbasca-imaginary-science-pack-preserved",
			},
		},
	}),
}
