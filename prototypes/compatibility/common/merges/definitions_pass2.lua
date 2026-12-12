-- Approved material merges and decisions from the second duplicate review.
return {
	items = {
		-- Foliax's unstacked loader becomes Obsidiax's turbo loader when both AAI entities are present.
		{from = "aai-foliax-loader", to = "aai-obsidiax-turbo-loader", target_mod = "obsidiax",
			migration = "merged-dupes-pass2-loaders.json"},
		-- Foliax alumina (prototypes/item.lua:364) and Muluna alumina (prototypes/item/intermediate-items.lua:20)
		-- feed each other's recipes; keep Foliax's routes while sharing the item.
		{ from = "foliax-alumina", to = "alumina", target_mod = "planet-muluna", migration = "merged-dupes-pass2.json",
			stack = "max" },
		-- Space Age carbon fiber is the shared item; 248k's route remains available at its measured price.
		{ from = "fu_carbon_fiber", to = "carbon-fiber", target_mod = "space-age", migration = "merged-dupes-pass2.json" },
		-- ESI's rocket control unit (computer_prototypes.lua:694) becomes Ribbonia's unit
		-- (ribbonia prototypes/entity/items.lua:39); both ESI technologies unlock the Ribbonia recipe.
		{ from = "ei-rocket-control-unit", to = "ribbonia-rocket-control-unit", target_mod = "ribbonia",
			migration = "merged-dupes-pass2.json", stack = "max",
			unlocks = {
				["ei-electricity-age"] = {"ribbonia-rocket-control-unit"},
				["ei-rocket-control-unit"] = {"ribbonia-rocket-control-unit"},
			} },
	},
	chains = {
		-- ESI owns the shared capsule; if ESI is removed, the runtime holder routes saved ESI grenades back to 248k.
		{kind = "items", members = {
			{name = "ei-charged-grenade", mod = "exotic-space-industries-razi",
				holder = {type = "capsule", stack_size = 100}},
			{name = "el_grenade", mod = "248k-Redux"},
		}},
		-- Foliax's powder is hidden by foliax-promethium (prototypes/hide.lua:29-36), while Crushing Industry's
		-- powder is conditional on crushing-industry-ore (prototypes/crushed-ores.lua:213-215). Foliax owns the
		-- shared item when visible; the hidden-participant fallback handles the reverse setting combination.
		{ kind = "items", stack = "max", members = {
			{name = "foliax-holmium-powder", mod = "foliax", holder = {stack_size = 100, weight = 2000}},
			{name = "holmium-powder", mod = "crushing-industry", holder = {stack_size = 200, weight = 2000}},
		} },
	},
	recipes = {
		-- Keep Foliax crafting and scrap routes; their results are redirected by the conditional loader balance pass.
		["aai-foliax-loader"] = {
			when_mod = "foliax", when_from = "aai-foliax-loader", when_kind = "items", decision = "keep",
		},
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
		-- Keep the 248k fiber price and its consumers when the source material is renamed.
		["fu_carbon_fiber"] = {when_mod = "248k-Redux", decision = "keep"},
		["fu_KFK"] = {
			when_mod = "248k-Redux", when_from = "fu_carbon_fiber", when_kind = "items", decision = "keep",
		},
		["gr_pcb"] = {
			when_mod = "248k-Redux", when_from = "fu_carbon_fiber", when_kind = "items", decision = "keep",
		},
		-- Keep 248k's distinct grenade recipe while its capsule joins ESI's item.
		["el_grenade"] = {
			when_mod = "248k-Redux", when_from = "el_grenade", when_kind = "items", decision = "keep",
		},
		-- ESI's two recipes both become the Ribbonia recipe; no Mad-AI surface condition is added.
		["ei-rocket-control-unit"] = {
			when_mod = "exotic-space-industries-razi", when_from = "ei-rocket-control-unit", when_kind = "items",
			decision = {replace = "ribbonia-rocket-control-unit"},
		},
		["ei-rocket-processing-unit"] = {
			when_mod = "exotic-space-industries-razi", when_from = "ei-rocket-control-unit", when_kind = "items",
			decision = {replace = "ribbonia-rocket-control-unit"},
		},
		["ei-computing-unit"] = {
			when_mod = "exotic-space-industries-razi", when_from = "ei-rocket-control-unit", when_kind = "items",
			decision = "keep",
		},
		["ei-rocket-parts"] = {
			when_mod = "exotic-space-industries-razi", when_from = "ei-rocket-control-unit", when_kind = "items",
			decision = "keep",
		},
		["ei-rocket-parts-odd-plating"] = {
			when_mod = "exotic-space-industries-razi", when_from = "ei-rocket-control-unit", when_kind = "items",
			decision = "keep",
		},
		["ei-induction-matrix-superior-converter"] = {
			when_mod = "exotic-space-industries-razi", when_from = "ei-rocket-control-unit", when_kind = "items",
			decision = "keep",
		},
	},
	triggers = {
		["muluna-alumina-processing"] = {when_from = "foliax-alumina", decision = "confirm"},
	},
}
