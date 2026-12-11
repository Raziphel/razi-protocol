-- Approved material merges and decisions from the second duplicate review.
return {
	items = {
		-- Foliax alumina (prototypes/item.lua:364) and Muluna alumina (prototypes/item/intermediate-items.lua:20)
		-- feed each other's recipes; keep Foliax's routes while sharing the item.
		{ from = "foliax-alumina", to = "alumina", target_mod = "planet-muluna", migration = "merged-dupes-pass2.json",
			stack = "max" },
	},
	chains = {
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
	},
	triggers = {
		["muluna-alumina-processing"] = {when_from = "foliax-alumina", decision = "confirm"},
	},
}
