-- Approved material merges and decisions from the second duplicate review.
return {
	items = {
		-- Foliax alumina (prototypes/item.lua:364) and Muluna alumina (prototypes/item/intermediate-items.lua:20)
		-- feed each other's recipes; keep Foliax's routes while sharing the item.
		{ from = "foliax-alumina", to = "alumina", target_mod = "planet-muluna", migration = "merged-dupes-pass2.json",
			stack = "max" },
	},
	chains = {
		-- Foliax's powder is hidden by foliax-promethium (prototypes/hide.lua:29-36), while Crushing Industry's
		-- powder is conditional on crushing-industry-ore (prototypes/crushed-ores.lua:213-215). Foliax owns the
		-- shared item when visible; the hidden-participant fallback handles the reverse setting combination.
		{ kind = "items", stack = "max", members = {
			{name = "foliax-holmium-powder", mod = "foliax", holder = {stack_size = 100, weight = 2000}},
			{name = "holmium-powder", mod = "crushing-industry", holder = {stack_size = 200, weight = 2000}},
		} },
	},
	recipes = {
		-- Alumina recipes retain Foliax's routes with Muluna's shared item; scrap recycling also yields Holmium powder.
		["bauxite-plant-biomass-basic"] = {
			when_mod = "foliax", when_from = "foliax-alumina", when_kind = "items", decision = "keep",
		},
		["bauxite-plant-biomass"] = {
			when_mod = "foliax", when_from = "foliax-alumina", when_kind = "items", decision = "keep",
		},
		["bauxite-plant-biomass-advanced"] = {
			when_mod = "foliax", when_from = "foliax-alumina", when_kind = "items", decision = "keep",
		},
		["foliax-thruster-oxidizer"] = {
			when_mod = "foliax", when_from = "foliax-alumina", when_kind = "items", decision = "keep",
		},
		["foliax-aluminum-bar"] = {
			when_mod = "foliax", when_from = "foliax-alumina", when_kind = "items", decision = "keep",
		},
		["scrap-recycling-basic"] = {
			when_mod = "foliax", when_from = "foliax-alumina", when_kind = "items", decision = "keep",
		},
		["scrap-recycling-advanced"] = {
			when_mod = "foliax", when_from = "foliax-alumina", when_kind = "items", decision = "keep",
		},
		["scrap-recycling-final"] = {
			when_mod = "foliax", when_from = "foliax-alumina", when_kind = "items", decision = "keep",
		},
		-- These recipes stay conditional on the Crushing Industry powder pair when present.
		["holmium-powder"] = {
			when_mod = "crushing-industry", when_from = "holmium-powder", when_kind = "items", decision = "keep",
		},
		["holmium-solution"] = {
			when_mod = "crushing-industry", when_from = "holmium-powder", when_kind = "items", decision = "keep",
		},
		["s6x-crushed-enriched-holmium-ore"] = {
			when_mod = "IridescentIndustry", when_from = "holmium-powder", when_kind = "items", decision = "keep",
		},
		["s6xvcinv-holmium-powder"] = {
			when_mod = "Voidcraft", when_from = "holmium-powder", when_kind = "items", decision = "keep",
		},
	},
	triggers = {
		["muluna-alumina-processing"] = {when_from = "foliax-alumina", decision = "confirm"},
	},
}
