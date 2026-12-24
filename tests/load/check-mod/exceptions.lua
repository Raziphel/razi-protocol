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
	-- warnings from the final asteroid spawn tables, keyed by route/orbit and asteroid prototype
	asteroid_levels = {},
	-- exchange recipe names whose final product yield is intentionally below the source recipe
	exchanges = {},
	-- Razi recipe names that intentionally return their own input without increasing it
	self_consumption = {
		["razi-skybridge-consignment-arcane-infusion-normal"] = "Foliax intentionally upgrades the receipt quality without increasing its quantity",
	},
	-- journal milestone IDs, plus campaign chapter IDs that are absent from the journal data
	journal_order = {
		["fragment-1"] = "Story-only Echoes entry follows Nuclear Power, which requires its uranium-processing marker",
		["fragment-2"] = "Story-only Echoes entry follows Moshine discovery, which requires processing-unit research",
		["fragment-3"] = "Story-only Echoes entry follows Fulgora discovery, which requires processing-unit research",
	},
	-- item names: X-recycling may return the ingredients of another recipe for X
	recycling = by_name({
		{
			reason = "known on 2026-12-02 (post-release audit, N2): the recycler took another recipe of the item; "
				.. "prototypes/fixes/common/recycling_sources.lua rebuilds it from any category since 2026-12-03; the rest is "
				.. "checked on the optional set (ESI at its source)",
			names = {
			"algite-iron-alloy", "electronic-circuit", "feron-molybdenum-alloy", "fi_gold", "fi_neodym", "fi_titan",
			"fu_lead", "gold-plate", "kr-coke", "lead-plate", "rocket-fuel", "ske_algea_clump_rare",
			"titanium-plate", "zirconia",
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
			reason = "USNR mounts this gun as built-in weaponry on lex-flying-heavyship; the player does not need the item, and "
				.. "razi removes the Aperture Control recipe that made it (prototypes/compatibility/usnr/hidden_targets.lua)",
			names = { "lex-railgun" },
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
			reason = "given by Arcanyx by script: Arcanyx_1.1.7/control.lua:426",
			names = { "s6x-curse-module" },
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
	-- technology names: no lab built before them takes all of their packs (K5)
	labs = by_name({}),
	-- "technology/pack": no recipe of the pack is available before the technology (K6)
	pack_order = by_name({}),
	-- prototype names: takes normal pipes but not steel pipes on purpose
	steel_pipes = by_name({}),
	-- recipe names: visible, disabled and not unlocked by a technology, accepted with a reason
	dead_recipes = by_name({
		{
			reason = "Voidcraft enables it from its script together with s6xvc-voidtronic-circuit (control.lua:11-13, 61-66)",
			names = { "s6xvc-advanced-circuit-coh" },
		},
		{
			reason = "enriched copies of Voidcraft's science pack variants: Igrys gives them no category its script looks for, "
				.. "and they are already hidden from Factoriopedia",
			names = {
				"igrys-s6xvc-celestial-science-pack-coh-enhanced", "igrys-s6xvc-celestial-science-pack-flx-enhanced",
				"igrys-s6xvc-esoteric-science-pack-coh-enhanced", "igrys-s6xvc-esoteric-science-pack-flx-enhanced",
				"igrys-s6xvc-void-science-pack-coh-enhanced", "igrys-s6xvc-void-science-pack-flx-enhanced",
			},
		},
		{
			reason = "with Arcanyx, Voidcraft unlocks s6x-voidworks-voidburner instead (prototypes/technology.lua:326-334)",
			names = { "s6x-voidworks-burner" },
		},
		{
			reason = "its technology s6x-glebaforming (Arcanyx prototypes/technology.lua:255-265) is not in the finished data, "
				.. "the recipe was visible before the check too, found on 2026-12-24",
			names = { "s6x-disgusting-slime-growth" },
		},
	}),
	-- Lignumis disables this technology in data and researches it after the player leaves the moon.
	-- Sources: prototypes/integrations/vanilla.lua:178, scripts/init.lua:89-93; 24 K6 findings of the optional set.
	script_researched = by_name({
		{
			reason = "Lignumis disables this technology in data (prototypes/integrations/vanilla.lua:178) and researches it "
				.. "from its script when a character first leaves Lignumis (scripts/init.lua:89-93); accepted for 24 K6 "
				.. "findings of the optional set",
			names = { "automation-science-pack" },
		},
	}),
	-- technology names: where the way to an end technology stops (reachability.lua), accepted with a reason
	reachability = by_name({}),
	-- what a script of a mod creates, so no prototype shows where it comes from; kind is entity, tile, item or fluid
	script_sources = {
		{ kind = "entity", name = "jammed-data-collector",
			reason = "Castra Prime: control.lua replaces a jammed data collector with it" },
		{ kind = "item", name = "rubia-unknown-technology",
			reason = "Rubia: placeholder technologies that a script swaps for the real ones" },
		{ kind = "item", name = "craptonite-chunk",
			reason = "Rubia: collected trashsteroids give it (insert-item effect and trashsteroid-spawning.lua)" },
		{ kind = "tile", name = "harenic-lava", reason = "Rabbasca: control.lua places the tile" },
		{ kind = "fluid", name = "planetaris-refraction-light",
			reason = "Hyarion: control.lua fills the collector's tank after a lightning strike" },
		{ kind = "entity", name = "moshine_cosmicscanner",
			reason = "Moshine: cosmicscanner-construction.lua replaces the finished stage with it" },
		{ kind = "entity", name = "rabbasca-lithium-amide",
			reason = "Rabbasca Underground: warp locations place the resource" },
		{ kind = "entity", name = "rabbasca-relicary", reason = "Rabbasca Underground: warp.lua places it" },
		{ kind = "item", name = "rabbasca-powerspike",
			reason = "Rabbasca Underground: stabilizer.lua puts it into the stabilizer" },
	},
}
