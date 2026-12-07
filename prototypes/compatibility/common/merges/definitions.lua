-- Each pair maps a retired prototype (`from`) to its visible replacement (`to`). The item and fluid adapters apply
-- these pairs in data-final-fixes; fluids also retire the old barrels and service recipes.
return {
	items = {
		-- 248k-Redux el_ceramic (prototypes/electronic/el_materials.lua:43): stone and steam (el_recipes.lua:1412,
		-- scripts/krastorio2/data-final-fixes.lua:310) or crushed stone (fi_recipes.lua:1616), for el_ALK. Skewer Vesta
		-- ceramic (prototypes/item.lua:246): sand and steam (recipes.lua:506), for the Vesta foundation and mesh.
		{ from = "el_ceramic", to = "ceramic" },
		-- 248k-Redux fi_crushed_stone (prototypes/fission/fi_crushed.lua:73): one stone to two (fi_recipes.lua:594).
		-- Muluna stone-crushed (prototypes/item/intermediate-items.lua:58): from regolith and two stone to three
		-- (prototypes/recipe/crusher-recipes.lua:158).
		{ from = "fi_crushed_stone", to = "stone-crushed" },
		-- Skewer Shattered ske_graphite (prototypes/item.lua:341): two coal and two carbon to two (recipes.lua:844), for
		-- the promethium plate and the high density structure. PlanetAthos graphite (prototypes/graphite.lua:5): four
		-- carbon to one, also made by bzcarbon from flake graphite.
		{ from = "ske_graphite", to = "graphite" },
	},
	fluids = {
		-- 248k's own hydrogen and oxygen (prototypes/248k_elements.lua:12, :27) are the same gases as K2's, but do not
		-- mix with them. With K2, its electrolysis already makes K2's gases (scripts/krastorio2/data-final-fixes.lua:22-163),
		-- while the boiler and charger output filters and the burner still use the 248k fluids
		-- (prototypes/fusion/fu_boiler.lua:81, :93, prototypes/electronic/el_charger.lua:74, :88, :102,
		-- prototypes/fu_burner_fluid_recipes.lua:15). Neither K2 gas has fuel value, and the 248k burner is an electric
		-- furnace that only voids its input, so this does not make either gas burnable. A save keeps these fluids in its
		-- pipes: migrations/merged-materials.json.
		{ from = "fu_hydrogen", to = "kr-hydrogen" },
		{ from = "fu_oxygen", to = "kr-oxygen" },
		-- Muria and Krastorio 2 both make hydrogen chloride under different names (Muria/prototypes/items.lua:77,
		-- Krastorio2/prototypes/fluids.lua). The two fluids do not mix. K2SO merges other shared materials into kr-
		-- names (Krastorio2-spaced-out/prototypes/final-fixes/enforce-k2-items.lua), but not hydrogen chloride. Its save
		-- migration keeps the old fluid in pipes: migrations/shared-fluids.json.
		{ from = "hydrogen-chloride", to = "kr-hydrogen-chloride" },
	},
}
