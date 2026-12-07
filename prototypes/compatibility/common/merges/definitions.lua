-- Pair fields: from/to are prototype names, target_mod owns `to`, and migration names the save migration. Fluid pairs
-- also choose barrels = "retire" (the current behavior) or "drain". Optional unlocks adds technology unlocks; stack =
-- "max" gives `to` the larger stack size. Recipe and research-trigger decisions are global tables keyed by prototype ID.
return {
	items = {
		-- 248k-Redux el_ceramic (prototypes/electronic/el_materials.lua:43): stone and steam (el_recipes.lua:1412,
		-- scripts/krastorio2/data-final-fixes.lua:310) or crushed stone (fi_recipes.lua:1616), for el_ALK. Skewer Vesta
		-- ceramic (prototypes/item.lua:246): sand and steam (recipes.lua:506), for the Vesta foundation and mesh.
		{ from = "el_ceramic", to = "ceramic", target_mod = "skewer_planet_vesta", migration = "merged-materials.json",
			stack = "max" },
		-- 248k-Redux fi_crushed_stone (prototypes/fission/fi_crushed.lua:73): one stone to two (fi_recipes.lua:594).
		-- Muluna stone-crushed (prototypes/item/intermediate-items.lua:58): from regolith and two stone to three
		-- (prototypes/recipe/crusher-recipes.lua:158).
		{ from = "fi_crushed_stone", to = "stone-crushed", target_mod = "planet-muluna", migration = "merged-materials.json" },
		-- Skewer Shattered ske_graphite (prototypes/item.lua:341): two coal and two carbon to two (recipes.lua:844), for
		-- the promethium plate and the high density structure. PlanetAthos graphite (prototypes/graphite.lua:5): four
		-- carbon to one, also made by bzcarbon from flake graphite.
		{ from = "ske_graphite", to = "graphite", target_mod = "PlanetAthos", migration = "merged-materials.json" },
	},
	fluids = {
		-- 248k's own hydrogen and oxygen (prototypes/248k_elements.lua:12, :27) are the same gases as K2's, but do not
		-- mix with them. With K2, its electrolysis already makes K2's gases (scripts/krastorio2/data-final-fixes.lua:22-163),
		-- while the boiler and charger output filters and the burner still use the 248k fluids
		-- (prototypes/fusion/fu_boiler.lua:81, :93, prototypes/electronic/el_charger.lua:74, :88, :102,
		-- prototypes/fu_burner_fluid_recipes.lua:15). Neither K2 gas has fuel value, and the 248k burner is an electric
		-- furnace that only voids its input, so this does not make either gas burnable. A save keeps these fluids in its
		-- pipes: migrations/merged-materials.json.
		{ from = "fu_hydrogen", to = "kr-hydrogen", target_mod = "Krastorio2", migration = "merged-materials.json",
			barrels = "retire" },
		{ from = "fu_oxygen", to = "kr-oxygen", target_mod = "Krastorio2", migration = "merged-materials.json",
			barrels = "retire" },
		-- Muria and Krastorio 2 both make hydrogen chloride under different names (Muria/prototypes/items.lua:77,
		-- Krastorio2/prototypes/fluids.lua). The two fluids do not mix. K2SO merges other shared materials into kr-
		-- names (Krastorio2-spaced-out/prototypes/final-fixes/enforce-k2-items.lua), but not hydrogen chloride. Its save
		-- migration keeps the old fluid in pipes: migrations/shared-fluids.json.
		{ from = "hydrogen-chloride", to = "kr-hydrogen-chloride", target_mod = "Krastorio2",
			migration = "shared-fluids.json", barrels = "retire" },
	},
	recipes = {
		["el_ALK"] = {when_mod = "248k-Redux", decision = "keep"},
		["el_ceramic"] = {when_mod = "248k-Redux", decision = "keep"},
		["el_ceramic_1"] = {when_mod = "248k-Redux", decision = "keep"},
		["fi_ceramic"] = {when_mod = "248k-Redux", decision = "keep"},
		["fi_crushed_stone"] = {when_mod = "248k-Redux", decision = {
			set = {
				from = {
					ingredients = {{type = "item", name = "stone", amount = 1}},
					results = {{type = "item", name = "fi_crushed_stone", amount = 2}},
				},
				to = {
					ingredients = {{type = "item", name = "stone", amount = 2}},
					results = {{type = "item", name = "stone-crushed", amount = 3}},
				},
			},
		}},
		["fi_rich_powder"] = {when_mod = "248k-Redux", decision = "keep"},
		["ske_graphite"] = {when_mod = "skewer_shattered_planet", decision = "keep"},
		["ske_high_density_structure"] = {when_mod = "skewer_shattered_planet", decision = "keep"},
		["ske_prometheum_plate"] = {when_mod = "skewer_shattered_planet", decision = "keep"},

		["acidthrower-ammo"] = "keep",
		["acidworking-science-pack-activation"] = "keep",
		["aqua-regia"] = "keep",
		["artificial-lichen-colony"] = "keep",
		["artificial-muriatic-soil"] = "keep",
		["casting-lead"] = "keep",
		["casting-lead-pellets"] = "keep",
		["casting-pickled-copper"] = "keep",
		["casting-pickled-copper-cable"] = "keep",
		["casting-pickled-iron"] = "keep",
		["casting-pickled-iron-gear-wheel"] = "keep",
		["casting-pickled-iron-stick"] = "keep",
		["casting-pickled-steel"] = "keep",
		["holmium-chloride"] = "keep",
		["hydrogen-chloride"] = "keep",
		["hydrogen-chloride-explosives"] = "keep",
		["hydrogen-chloride-from-biter-egg"] = "keep",
		["hydrogen-chloride-from-spoilage"] = "keep",
		["hydrogen-chloride-lead-battery"] = "keep",
		["hydrogen-chloride-oxidation"] = "keep",
		["igrys-acidworking-science-pack-activation-enhanced"] = {when_mod = "Igrys", decision = "keep"},
		["inert-acidworking-science-pack"] = "keep",
		["sulfur-chloride-salt-redox"] = "keep",
		["toxic-rounds-magazine"] = "keep",
	},
	triggers = {
		["ske_gas_giant_platform"] = "confirm",
		["graphite-usage"] = "confirm",
		["promethium_plate"] = "rename",
	},
}
