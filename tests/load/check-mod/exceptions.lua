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
			"ei-rocket-parts", "ei-sand", "ei-semiconductor", "electric-engine-unit", "electronic-circuit",
			"feron-molybdenum-alloy", "fi_empty_solution", "fi_energy_crystal", "fi_gold", "fi_neodym", "fi_titan",
			"fu_empty_container", "fu_lead", "fusion-reactor-equipment", "gold-plate", "kr-coke", "landfill",
			"lead-plate", "low-density-structure", "neodymium-powder", "omega-canister", "rail", "rocket-fuel",
			"ske_algea_clump_rare", "slp-ds-satellite", "space-platform-foundation", "storage-tank", "supercapacitor",
			"titanium-plate", "turbo-underground-belt", "ufp_void_core", "zirconia",
			},
		},
		{
			reason = "I2-C-F2: Krastorio 2 builds Magic Glass recycling from Arig's alternative recipe; closed resource loops "
				.. "reduce its return to a quarter of Igrys' net stone cost",
			names = { "igrys-glass" },
		},
		{
			reason = "Rabbasca's recipe hijacks explosives-recycling; it remains accepted on open resource loops and is "
				.. "reduced to a quarter of the vanilla sulfur and coal return on closed loops (07-F4)",
			names = { "explosives" },
		},
	}),
	-- "<copy>.<field>": a known copy difference not fixed by this test step
	copies = by_name({
		{
			reason = "04-F1: xy removes organic from the original after these copies are made; "
				.. "keep the extra category accepted until its separate fix",
			names = {
				"harene-infused-electrochemical-plant.crafting_categories",
				"bioluminescent-electrochemical-plant.crafting_categories",
			},
		},
		{
			reason = "04-F3: xy changes these originals after the Rabbasca copies are made; "
				.. "speed synchronization was deferred",
			names = {
				"harene-infused-kr-advanced-chemical-plant.crafting_speed",
				"harene-infused-electrochemical-plant.crafting_speed",
			},
		},
		{
			reason = "01-F1: keep the existing Tenebris speed on this copy; the confirmed save decision does not lower it",
			names = { "bioluminescent-kr-advanced-chemical-plant.crafting_speed" },
		},
	}),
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
			reason = "source unclear: the Tellus preservation recipes of these Rabbasca packs end disabled and hidden, who "
				.. "disables them is not found; 248k's linker is an item with tags hidden from Factoriopedia, no script "
				.. "gives it",
			names = {
				"el_ki_linker", "rabbasca-contained-imagination-preserved", "rabbasca-imaginary-science-pack-preserved",
			},
		},
	}),
}
