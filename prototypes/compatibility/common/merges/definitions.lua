-- Pair fields: from/to are prototype names, target_mod owns `to`, and migration names the save migration. Chains list
-- ordered owners for runtime merges; the first visible member is the target. Fluid pairs also choose barrels =
-- "retire" or "drain". Optional unlocks adds technology unlocks; stack = "max" gives `to` the larger stack size.
-- Recipe and research-trigger decisions are global tables keyed by prototype ID.
local function keep_248k_fluid_recipe(from)
	return {when_mod = "248k-Redux", when_from = from, when_kind = "fluids", decision = "keep"}
end

local function keep_248k_item_recipe(from)
	return {when_mod = "248k-Redux", when_from = from, when_kind = "items", decision = "keep"}
end

local definitions = {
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
		-- Nexus graphit (Nexus/prototypes/item.lua:542) is the same graphite as PlanetAthos (PlanetAthos/prototypes/graphite.lua:5).
		{ from = "graphit", to = "graphite", target_mod = "PlanetAthos", migration = "merged-nexus.json" },
		-- Nexus platinum items (Nexus/prototypes/item.lua:1052,251) match Corrundum's ore and plate
		-- (corrundum/prototypes/item.lua:36,93).
		{ from = "platin-ore", to = "platinum-ore", target_mod = "corrundum", migration = "merged-nexus.json" },
		{ from = "platin-plate", to = "platinum-plate", target_mod = "corrundum", migration = "merged-nexus.json" },
		-- ESI makes sand from stone and uses it for glass and landfill (prototypes/steam_age/steam_prototypes.lua:409-435,
		-- :488). K2 owns the target (Krastorio2/prototypes/items/items.lua:64).
		{ from = "ei-sand", to = "kr-sand", target_mod = "Krastorio2", migration = "merged-esi-materials.json",
			stack = "max" },
		-- ESI makes the same glass from sand or molten glass (prototypes/steam_age/steam_prototypes.lua:424-435,
		-- prototypes/electricity_age/electricity_prototypes.lua:845-856); its final recipe pass marks item products
		-- always fresh (scripts/data-final-updates/final-recipe-fixes.lua:159-180). K2 owns the target
		-- (Krastorio2/prototypes/items/items.lua:89).
		{ from = "ei-glass", to = "kr-glass", target_mod = "Krastorio2", migration = "merged-esi-materials.json",
			unlocks = { ["ei-glass"] = {"kr-glass"} } },
		-- ESI's steam recipes and consumers use its ceramic (prototypes/steam_age/steam_prototypes.lua:138,439-465,
		-- prototypes/computer_age/advanced-chem-plant.lua:67-78); use the largest stack among the partners.
		{ from = "ei-ceramic", to = "ceramic", target_mod = "skewer_planet_vesta", migration = "merged-esi-materials.json",
			stack = "max" },
	},
	chains = {
		-- Crushing Industry's coal is enabled by crushing-industry-coal (crushing-industry_0.6.11/prototypes/crushed-coal.lua:17-32).
		-- Null's K2SO Tweaks sets its stack to 200 by default (nulls-k2so-tweaks_2.3.2/k2so-tweaks/patches/standardize-stack-sizes.lua:89).
		-- ESI's coal is fuel and appears in its prototypes/quantum_age/quantum_prototypes.lua:289-298. 248k's coal is
		-- made with productivity in 248k-Redux_2.1.53/prototypes/fi_recipes.lua:578-590 and has no fuel properties
		-- (prototypes/fission/fi_crushed.lua:53-60). The owner order follows CI, ESI, then 248k.
		{ kind = "items", members = {
			{name = "crushed-coal", mod = "crushing-industry", holder = {
				stack_size = 200, fuel_categories = {"chemical"}, fuel_value = "3.2MJ", weight = 2000,
			}},
			{name = "ei-crushed-coal", mod = "exotic-space-industries-razi", holder = {
				stack_size = 100, fuel_categories = {"chemical"}, fuel_value = "2MJ",
			}},
			{name = "fi_crushed_coal", mod = "248k-Redux", holder = {stack_size = 100, weight = 2000}},
		} },
		-- ESI's 100-stack item (exotic-space-industries-razi/prototypes/electricity_age/electricity_prototypes.lua:89-95)
		-- serves its filter, acid, computer and quantum recipes (electricity_age/purifier.lua:559-571,
		-- electricity_age/waver-factory.lua:210-225, computer_age/computer_prototypes.lua:789-797,
		-- quantum_age/quantum_prototypes.lua:1438-1449). 248k's 50-stack, 2 kg item is
		-- 248k-Redux/prototypes/fission/fi_materials.lua:63-73; its sediment and strong-acid recipes are
		-- 248k-Redux/prototypes/fi_recipes.lua:935-968. ESI has more consumers and the larger stack, so it is first.
		-- Both hydrofluoric-acid recipes stay; 248k's strong acid also returns el_acidic_water.
		{ kind = "items", members = {
			{name = "ei-fluorite", mod = "exotic-space-industries-razi", holder = {stack_size = 100}},
			{name = "fi_flourite", mod = "248k-Redux", holder = {stack_size = 50, weight = 2000}},
		} },
		-- ESI's ingots are 100-stack items with no explicit weight (exotic-space-industries-razi_1.1.4/
		-- prototypes/electricity_age/electricity_prototypes.lua:108-134). 248k's ingots are 100-stack, 2 kg items
		-- (248k-Redux_2.1.53/prototypes/fusion/fu_materials.lua:176-213); both mods' recipes keep using the shared item.
		{ kind = "items", members = {
			{name = "ei-gold-ingot", mod = "exotic-space-industries-razi", holder = {stack_size = 100}},
			{name = "fu_gold_ingot", mod = "248k-Redux", holder = {stack_size = 100, weight = 2000}},
		} },
		{ kind = "items", members = {
			{name = "ei-lead-ingot", mod = "exotic-space-industries-razi", holder = {stack_size = 100}},
			{name = "fu_lead_ingot", mod = "248k-Redux", holder = {stack_size = 100, weight = 2000}},
		} },
		{ kind = "items", members = {
			{name = "ei-neodym-ingot", mod = "exotic-space-industries-razi", holder = {stack_size = 100}},
			{name = "fu_neodym_ingot", mod = "248k-Redux", holder = {stack_size = 100, weight = 2000}},
		} },
		-- bzlead's lead-ore has a 50 stack and 4.5 kg weight (bzlead item prototype); 248k's fu_lead_ore has
		-- a 100 stack and 4 kg weight (248k-Redux_2.1.53/prototypes/fusion/fu_lead.lua:12).
		{ kind = "items", members = {
			{name = "lead-ore", mod = "bzlead", holder = {stack_size = 50, weight = 4500}},
			{name = "fu_lead_ore", mod = "248k-Redux", holder = {stack_size = 100, weight = 4000}},
		} },
		-- Cerys plutonium-238 uses a 200 stack in the pack because of Null's K2SO Tweaks
		-- (nulls-k2so-tweaks_2.3.2/k2so-tweaks/patches/standardize-stack-sizes.lua:67). It appears across its nuclear recipes
		-- (Cerys-Moon-of-Fulgora_4.25.1/prototypes/item.lua:306-334,
		-- prototypes/recipe/recipe.lua:195, prototypes/recipe/nuclear.lua:46-98). Skewer's 50 kg item is made from tiny
		-- isotopes and used only in its item/fluid conversion recipes (skewer_shattered_planet_1.0.42/prototypes/item.lua:858-868,
		-- prototypes/recipes.lua:1873-1888, :1981-1994, :2171-2184). Cerys has the wider recipe chain.
		{ kind = "items", members = {
			{name = "plutonium-238", mod = "Cerys-Moon-of-Fulgora", holder = {stack_size = 200, weight = 10000}},
			{name = "ske_plutonium_238", mod = "skewer_shattered_planet", holder = {stack_size = 100, weight = 50000}},
		} },
		-- Cerys writes plutonium-239 into inventories (Cerys-Moon-of-Fulgora_4.25.1/scripts/atmosphere.lua:531,624);
		-- K2SO Tweaks gives it a 200 stack in the pack (nulls-k2so-tweaks_2.3.2/k2so-tweaks/patches/standardize-stack-sizes.lua:68).
		-- ESI's 100-stack item is used by its fuel, reprocessing and quantum recipes
		-- (exotic-space-industries-razi_1.1.3/prototypes/computer_age/high-temperature-reactor.lua:401-407,473-484,550-560,
		-- prototypes/quantum_age/quantum_prototypes.lua:1178,1507).
		-- 248k's item is a 20 stack at 50 kg (248k-Redux_2.1.53/prototypes/fission/fi_fuel.lua:155-163) and has its
		-- own spent-fuel recipe (prototypes/fi_recipes.lua:217-233). Cerys stays first because its script writes this
		-- item; ESI has the broader recipe chain and larger stack. Skewer stays separate because its solid isotope makes
		-- its own liquid for the uranium-235 enrichment recipe (skewer_shattered_planet_1.0.42/prototypes/recipes.lua:993-1006,2044-2048).
		{ kind = "items", members = {
			{name = "plutonium-239", mod = "Cerys-Moon-of-Fulgora", holder = {stack_size = 200, weight = 10000}},
			{name = "ei-plutonium-239", mod = "exotic-space-industries-razi", holder = {stack_size = 100}},
			{name = "fi_plutonium239", mod = "248k-Redux", holder = {stack_size = 20, weight = 50000}},
		} },
		-- ESI's 100-stack uranium-233 is used in its fuel, nitric-acid reprocessing and quantum recipes
		-- (exotic-space-industries-razi_1.1.3/prototypes/computer_age/high-temperature-reactor.lua:410-417,648-658,725-734,
		-- prototypes/quantum_age/quantum_prototypes.lua:1160,1539).
		-- 248k's item is a 20 stack at 50 kg and comes from its spent-thorium recipe
		-- (248k-Redux_2.1.53/prototypes/fission/fi_fuel.lua:144-152, prototypes/fi_recipes.lua:254-268).
		-- Skewer's item stays separate: its HEU-233 branch unlocks with isotope_working and uses uranium-233 without a
		-- surface condition (skewer_shattered_planet_1.0.42/prototypes/technology.lua:182-185, prototypes/recipes.lua:3831-3848).
		{ kind = "items", members = {
			{name = "ei-uranium-233", mod = "exotic-space-industries-razi", holder = {stack_size = 100}},
			{name = "fi_uranium233", mod = "248k-Redux", holder = {stack_size = 20, weight = 50000}},
		} },
		-- ESI's 100-stack thorium-232 and its washing recipe are in
		-- exotic-space-industries-razi_1.1.3/prototypes/computer_age/high-temperature-reactor.lua:419-426,568-583.
		-- 248k's 20-stack, 50 kg item is made by fi_thorium232 and fi_purify_iron
		-- (248k-Redux_2.1.53/prototypes/fission/fi_fuel.lua:166-174, prototypes/fi_recipes.lua:235-252,1006-1021).
		-- ESI's larger stack and HTR/quantum consumers put it first; both mods' recipes stay unchanged
		-- (exotic-space-industries-razi_1.1.3/prototypes/computer_age/high-temperature-reactor.lua:594, quantum_age/quantum_prototypes.lua:1196,1555).
		{ kind = "items", members = {
			{name = "ei-thorium-232", mod = "exotic-space-industries-razi", holder = {stack_size = 100}},
			{name = "fi_thorium232", mod = "248k-Redux", holder = {stack_size = 20, weight = 50000}},
		} },
		-- ESI's acid has a 1000-degree limit and 100-degree gas threshold
		-- (exotic-space-industries-razi/prototypes/fluids.lua:136-152). 248k's acid has a 1500-degree limit and
		-- 100 kJ heat capacity (248k-Redux/prototypes/248k_fluids.lua:344-358).
		{ kind = "fluids", members = {
			{name = "ei-hydrofluoric-acid", mod = "exotic-space-industries-razi", holder = {
				default_temperature = 15, max_temperature = 1000, gas_temperature = 100,
			}},
			{name = "fi_strong_acid", mod = "248k-Redux", holder = {
				default_temperature = 15, max_temperature = 1500, heat_capacity = "100kJ",
			}},
		} },
		-- ESI's coolant has a 1000-degree limit and 100-degree gas threshold
		-- (exotic-space-industries-razi/prototypes/fluids.lua:840-854). 248k's cold lead coolant has a 1500-degree limit
		-- and 100 kJ heat capacity (248k-Redux/prototypes/248k_fluids.lua:194-208). Hot coolant is separate.
		{ kind = "fluids", members = {
			{name = "ei-cold-coolant", mod = "exotic-space-industries-razi", holder = {
				default_temperature = 15, max_temperature = 1000, gas_temperature = 100,
			}},
			{name = "fu_lead_fluid_cold", mod = "248k-Redux", holder = {
				default_temperature = 15, max_temperature = 1500, heat_capacity = "100kJ",
			}},
		} },
		-- ESI's tritium has a 1000-degree limit and 15-degree gas threshold
		-- (exotic-space-industries-razi/prototypes/fluids.lua:705-719). 248k's tritium has 1 kJ heat capacity
		-- (248k-Redux/prototypes/248k_elements.lua:74-87). Vesta's tritium is separate.
		{ kind = "fluids", members = {
			{name = "ei-tritium", mod = "exotic-space-industries-razi", holder = {
				default_temperature = 15, max_temperature = 1000, gas_temperature = 15,
			}},
			{name = "fu_tritium", mod = "248k-Redux", holder = {
				default_temperature = 15, max_temperature = 1000, heat_capacity = "1kJ",
			}},
		} },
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
		-- ESI's gas prototypes are in exotic-space-industries-razi/prototypes/computer_age/lufter.lua:131-170; K2 owns
		-- kr-hydrogen, kr-oxygen and kr-ammonia (Krastorio2/prototypes/fluids.lua:4-160). Paracelsin owns the shared
		-- nitrogen and nitric acid targets (Paracelsin/prototypes/items.lua:58-69).
		{ from = "ei-hydrogen-gas", to = "kr-hydrogen", target_mod = "Krastorio2",
			migration = "merged-esi-chemistry.json", barrels = "drain" },
		{ from = "ei-oxygen-gas", to = "kr-oxygen", target_mod = "Krastorio2",
			migration = "merged-esi-chemistry.json", barrels = "drain" },
		{ from = "ei-nitrogen-gas", to = "nitrogen", target_mod = "Paracelsin",
			migration = "merged-esi-chemistry.json", barrels = "drain" },
		{ from = "ei-ammonia-gas", to = "kr-ammonia", target_mod = "Krastorio2",
			migration = "merged-esi-chemistry.json", barrels = "drain",
			unlocks = { ["ei-ammonia"] = {"kr-ammonia"} } },
		{ from = "ei-nitric-acid", to = "nitric-acid", target_mod = "Paracelsin",
			migration = "merged-esi-chemistry.json", barrels = "drain" },
		-- ESI's fluid and separation recipe are in exotic-space-industries-razi/prototypes/fluids.lua:386 and
		-- prototypes/electricity_age/fission-facility.lua:332-343; Crystalline owns the shared fluid
		-- (Crystalline-Library/prototypes/items.lua:85).
		{ from = "ei-uranium-hexafluorite", to = "uranium-hexafluoride", target_mod = "Crystalline-Library",
			migration = "merged-esi-chemistry.json", barrels = "drain" },
	},
	recipes = {
		["el_ALK"] = {when_mod = "248k-Redux", decision = "keep"},
		["el_ceramic"] = {when_mod = "248k-Redux", decision = "keep"},
		["el_ceramic_1"] = {when_mod = "248k-Redux", decision = "keep"},
		["fi_ceramic"] = {when_mod = "248k-Redux", decision = "keep"},
		-- Keep 248k's native fluorite and strong-acid recipes; its acid also returns el_acidic_water. Both apply only
		-- while 248k's fluorite retires into ESI's: 248k alone owns the chain and its recipe needs no decision.
		["fi_flourite"] = {
			when_mod = "248k-Redux", when_from = "fi_flourite", when_kind = "items", decision = "keep",
		},
		["fi_strong_acid"] = {
			when_mod = "248k-Redux", when_from = "fi_flourite", when_kind = "items", decision = "keep",
		},
		["fi_purify_copper"] = keep_248k_fluid_recipe("fi_strong_acid"),
		["fi_purify_iron"] = keep_248k_fluid_recipe("fi_strong_acid"),
		["fi_purify_stone"] = keep_248k_fluid_recipe("fi_strong_acid"),
		["fi_purify_uranium"] = keep_248k_fluid_recipe("fi_strong_acid"),
		["fi_solution"] = keep_248k_fluid_recipe("fi_strong_acid"),
		["fu_extract_stone"] = keep_248k_fluid_recipe("fi_strong_acid"),
		["fu_space_probe_ore"] = keep_248k_fluid_recipe("fi_strong_acid"),
		["gr_circuit"] = keep_248k_fluid_recipe("fi_strong_acid"),
		["fu_energy_crystal"] = keep_248k_fluid_recipe("fu_lead_fluid_cold"),
		["fu_exchanger_1"] = keep_248k_fluid_recipe("fu_lead_fluid_cold"),
		["fu_exchanger_2"] = keep_248k_fluid_recipe("fu_lead_fluid_cold"),
		["fu_exchanger_3"] = keep_248k_fluid_recipe("fu_lead_fluid_cold"),
		["fu_exchanger_4"] = keep_248k_fluid_recipe("fu_lead_fluid_cold"),
		["fu_heat_lead"] = keep_248k_fluid_recipe("fu_lead_fluid_cold"),
		["fu_laser_card"] = keep_248k_fluid_recipe("fu_lead_fluid_cold"),
		["fu_lead_molten"] = keep_248k_fluid_recipe("fu_lead_fluid_cold"),
		["fu_materials_magnet"] = keep_248k_fluid_recipe("fu_lead_fluid_cold"),
		["fu_materials_magnet_card"] = keep_248k_fluid_recipe("fu_lead_fluid_cold"),
		["fu_plasma_card"] = keep_248k_fluid_recipe("fu_lead_fluid_cold"),
		["fu_stelerator_1"] = keep_248k_fluid_recipe("fu_lead_fluid_cold"),
		["fu_stelerator_2"] = keep_248k_fluid_recipe("fu_lead_fluid_cold"),
		["fu_stelerator_2_neutron"] = keep_248k_fluid_recipe("fu_lead_fluid_cold"),
		["fu_stelerator_3"] = keep_248k_fluid_recipe("fu_lead_fluid_cold"),
		["fu_stelerator_3_neutron"] = keep_248k_fluid_recipe("fu_lead_fluid_cold"),
		["fu_tokamak_1"] = keep_248k_fluid_recipe("fu_lead_fluid_cold"),
		["fu_tokamak_2"] = keep_248k_fluid_recipe("fu_lead_fluid_cold"),
		["gr_magnet"] = keep_248k_fluid_recipe("fu_lead_fluid_cold"),
		["gr_plasma_cube"] = keep_248k_fluid_recipe("fu_lead_fluid_cold"),
		["fu_activator_2"] = keep_248k_fluid_recipe("fu_tritium"),
		["fu_activator_4_recipe"] = keep_248k_fluid_recipe("fu_tritium"),
		["fu_fusion_card_4"] = keep_248k_fluid_recipe("fu_tritium"),
		["fu_hydrogen"] = keep_248k_fluid_recipe("fu_tritium"),
		-- These Skewer recipes use the item side of ske_plutonium_238. The fluid with that ID stays untouched.
		["ske_plutonium_238"] = {
			when_mod = "skewer_shattered_planet", when_from = "ske_plutonium_238", when_kind = "items", decision = "keep",
		},
		["ske_plutonium_238_fluid"] = {
			when_mod = "skewer_shattered_planet", when_from = "ske_plutonium_238", when_kind = "items", decision = "keep",
		},
		["ske_plutonium_238_reform"] = {
			when_mod = "skewer_shattered_planet", when_from = "ske_plutonium_238", when_kind = "items", decision = "keep",
		},
		["fi_plutonium239"] = {
			when_mod = "248k-Redux", when_from = "fi_plutonium239", when_kind = "items", decision = "keep",
		},
		["fi_uranium233"] = {
			when_mod = "248k-Redux", when_from = "fi_uranium233", when_kind = "items", decision = "keep",
		},
		["fi_thorium232"] = {
			when_mod = "248k-Redux", when_from = "fi_thorium232", when_kind = "items", decision = "keep",
		},
		-- Keep 248k's ingot and plate recipes when their ingot is part of an active ESI chain.
		["fu_gold_ingot"] = keep_248k_item_recipe("fu_gold_ingot"),
		["fu_gold_plate"] = keep_248k_item_recipe("fu_gold_ingot"),
		["fu_lead_ingot"] = keep_248k_item_recipe("fu_lead_ingot"),
		["fu_lead_plate"] = keep_248k_item_recipe("fu_lead_ingot"),
		["fu_neodym_ingot"] = keep_248k_item_recipe("fu_neodym_ingot"),
		["fu_neodym_plate"] = keep_248k_item_recipe("fu_neodym_ingot"),
		["fu_lead_ore"] = keep_248k_item_recipe("fu_lead_ore"),
		-- ESI and 248k recipes that read or make a merged isotope stay and use the chain owner after merging.
		["ei-charged-neutron-container-pt239"] = {
			when_mod = "exotic-space-industries-razi", when_from = "ei-plutonium-239", when_kind = "items", decision = "keep",
		},
		["ei-fission-tech-pt239"] = {
			when_mod = "exotic-space-industries-razi", when_from = "ei-plutonium-239", when_kind = "items", decision = "keep",
		},
		["ei-nitric-acid-plutonium-239-centrifuging"] = {
			when_mod = "exotic-space-industries-razi", when_from = "ei-plutonium-239", when_kind = "items", decision = "keep",
		},
		["ei-nitric-acid-uranium-235-centrifuging"] = {
			when_mod = "exotic-space-industries-razi", when_from = "ei-plutonium-239", when_kind = "items", decision = "keep",
		},
		["fi_advanced_fuel"] = {
			when_mod = "248k-Redux", when_from = "fi_plutonium239", when_kind = "items", decision = "keep",
		},
		["fi_atomic_bomb"] = {
			when_mod = "248k-Redux", when_from = "fi_plutonium239", when_kind = "items", decision = "keep",
		},
		["fi_pure_fuel"] = {
			when_mod = "248k-Redux", when_from = "fi_plutonium239", when_kind = "items", decision = "keep",
		},
		["fi_basic_thorium_fuel"] = {
			when_mod = "248k-Redux", when_from = "fi_thorium232", when_kind = "items", decision = "keep",
		},
		["fi_advanced_thorium_fuel"] = {
			when_mod = "248k-Redux", when_from = "fi_uranium233", when_kind = "items", decision = "keep",
		},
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
		-- Nexus recipes stay available; the item merge repoints their graphite and platinum products and inputs.
		["graphit"] = {when_mod = "Nexus", decision = "keep"},
		["diamond"] = {when_mod = "Nexus", decision = "keep"},
		["advanced-filter"] = {when_mod = "Nexus", decision = "keep"},
		["photon-processor"] = {when_mod = "Nexus", decision = "keep"},
		["element-882-separate"] = {when_mod = "Nexus", decision = "keep"},
		["raw-matter-6"] = {when_mod = "Nexus", decision = "keep"},
		["high-energy-crystal"] = {when_mod = "Nexus", decision = "keep"},
		["platin-plate"] = {when_mod = "Nexus", decision = "keep"},
		["photonen-energy-fluid-mk1"] = {when_mod = "Nexus", decision = "keep"},
		["photonen-energy-fluid-mk2"] = {when_mod = "Nexus", decision = "keep"},
		["omega-alloy"] = {when_mod = "Nexus", decision = "keep"},
		["platin-mesh"] = {when_mod = "Nexus", decision = "keep"},
		["promethium-882-science-pack"] = {when_mod = "Nexus", decision = "keep"},
		-- Twenty ore make five plates, matching Corrundum's four-to-one ore-to-plate exchange.
		["molten-platin"] = {when_mod = "Nexus", decision = {
			set = {
				from = {
					ingredients = {
						{type = "item", name = "platin-ore", amount = 5},
						{type = "item", name = "calcite", amount = 1},
					},
					results = {{type = "fluid", name = "molten-platin", amount = 50}},
				},
				to = {
					ingredients = {
						{type = "item", name = "platinum-ore", amount = 20},
						{type = "item", name = "calcite", amount = 1},
					},
					results = {{type = "fluid", name = "molten-platin", amount = 50}},
				},
			},
		}},
		["fi_rich_powder"] = {when_mod = "248k-Redux", decision = "keep"},
		["ske_graphite"] = {when_mod = "skewer_shattered_planet", decision = "keep"},
		["ske_high_density_structure"] = {when_mod = "skewer_shattered_planet", decision = "keep"},
		["ske_prometheum_plate"] = {when_mod = "skewer_shattered_planet", decision = "keep"},

		["ei-sand"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-hydrogen"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-ammonia"] = {when_mod = "exotic-space-industries-razi", decision = {replace = "kr-ammonia"}},
		["ei-advanced-computer-age-tech"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-petroleum-reforming"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-protium"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-silicon"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-oxygen-gas"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-oxygen-gas-vent"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-alien-seed-growing"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-bio-nitric-acid"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-bio-sludge"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-dinitrogen-tetroxide"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-eu-magnet"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-liquid-oxygen"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-molten-steel-oxygen"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-monosilicon"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-nitric-acid"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-nitrogen-gas"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-nitrogen-gas-vent"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-bio-carbon-structure"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-carbon-structure"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-gluon-cavity"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-liquid-nitrogen"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-photon-cavity"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-z-boson-cavity"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-bio-rocket-fuel"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-evolved-alien-seed"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-liquid-ammonia"] = {when_mod = "exotic-space-industries-razi", decision = "remove"},
		["ei-carbon-nanotube"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-cold-coolant"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-nitric-acid-plutonium-239"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-nitric-acid-thorium-232"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-nitric-acid-uranium-233"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-nitric-acid-uranium-235"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-energy-crystal-washing"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-sand-faulty-semiconductor"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-uranium-hexafluorite"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		-- ESI returns 99 of 100 hexafluoride; after the fluid merge, separation yields nearly one uranium per unit.
		-- Use Crystalline's separation form (owner decision 2026-12-08).
		-- ESI marks its item products always_fresh in exotic-space-industries-razi/scripts/data-final-updates/final-recipe-fixes.lua:159-196.
		["ei-seperate-uranium"] = {when_mod = "exotic-space-industries-razi", decision = {
			set = {
				from = {
					ingredients = {{type = "fluid", name = "ei-uranium-hexafluorite", amount = 100}},
					results = {
						{type = "fluid", name = "ei-uranium-hexafluorite", amount = 99},
						{type = "item", name = "uranium-235", amount = 1, independent_probability = 0.0072,
							always_fresh = true},
						{type = "item", name = "uranium-238", amount = 1, independent_probability = 0.9927,
							always_fresh = true},
					},
				},
				to = {
					ingredients = {{type = "fluid", name = "uranium-hexafluoride", amount = 10}},
					results = {
						{type = "item", name = "uranium-235", amount = 1, shared_probability = {min = 0, max = 0.007},
							always_fresh = true},
						{type = "item", name = "uranium-238", amount = 1, shared_probability = {min = 0.007, max = 1},
							always_fresh = true},
					},
				},
			},
		}},
		["ei-water"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-ceramic"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-ceramic-steam-assembler"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-ceramic-water"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-cryodust"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-molten-glass"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-oxygen-difluoride"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-semiconductor"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-glass"] = {when_mod = "exotic-space-industries-razi", decision = {replace = "kr-glass"}},
		["ei-landfill-sand"] = {when_mod = "exotic-space-industries-razi", decision = {
			set = {
				from = {
					ingredients = {{type = "item", name = "ei-sand", amount = 50}},
					results = {{type = "item", name = "landfill", amount = 2, always_fresh = true}},
				},
				to = {
					ingredients = {{type = "item", name = "kr-sand", amount = 50}},
					results = {{type = "item", name = "landfill", amount = 1, always_fresh = true}},
				},
			},
		}},
		["ei-cast-glass"] = {when_mod = "exotic-space-industries-razi", decision = {
			set = {
				from = {
					ingredients = {{type = "fluid", name = "ei-molten-glass", amount = 5}},
					results = {{type = "item", name = "ei-glass", amount = 1, always_fresh = true}},
				},
				to = {
					ingredients = {{type = "fluid", name = "ei-molten-glass", amount = 20}},
					results = {{type = "item", name = "kr-glass", amount = 1, always_fresh = true}},
				},
			},
		}},
		["ei-bio-chamber"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-cavity"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-emtpy-cryo-container"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-module-base"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-battery-lithium"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-charged-grenade"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-induction-matrix-basic-coil"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-induction-matrix-basic-solenoid"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-insulated-pipe"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-module-part"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-plutonium-239-fuel"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-pre-circuit-board"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-thorium-232-fuel"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-uranium-233-fuel"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-uranium-235-fuel"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["ei-uranium-test-fuel"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		-- These decisions need an active coal pair; Crushing Industry's setting decides whether its coal is the target.
		["ei-crushed-coal"] = {when_mod = "exotic-space-industries-razi", when_from = "ei-crushed-coal", decision = {
			set = {
				from = {
					ingredients = {{type = "item", name = "coal", amount = 1}},
					results = {{type = "item", name = "ei-crushed-coal", amount = 2, always_fresh = true}},
				},
				to = {
					ingredients = {{type = "item", name = "coal", amount = 2}},
					results = {{type = "item", name = "crushed-coal", amount = 3, always_fresh = true}},
				},
			},
		}},
		["ei-bio-matter"] = {when_mod = "exotic-space-industries-razi", when_from = "ei-crushed-coal", decision = "keep"},
		["ei-carbon"] = {when_mod = "exotic-space-industries-razi", when_from = "ei-crushed-coal", decision = "keep"},
		["ei-cast-neodym-ingot"] = {when_mod = "exotic-space-industries-razi", when_from = "ei-crushed-coal", decision = "keep"},
		["ei-condensed-cryodust"] = {when_mod = "exotic-space-industries-razi", decision = "keep"},
		["fi_crushed_coal"] = {when_mod = "248k-Redux", when_from = "fi_crushed_coal", by_to = {
			["crushed-coal"] = {set = {
				from = {
					ingredients = {{type = "item", name = "coal", amount = 1}},
					results = {{type = "item", name = "fi_crushed_coal", amount = 2}},
				},
				to = {
					ingredients = {{type = "item", name = "coal", amount = 2}},
					results = {{type = "item", name = "crushed-coal", amount = 3}},
				},
			}},
			["ei-crushed-coal"] = "keep",
		}},
		["fi_refinery_coal"] = {when_mod = "248k-Redux", when_from = "fi_crushed_coal", decision = "keep"},
		["fi_refinery_kerosene_coal"] = {when_mod = "248k-Redux", when_from = "fi_crushed_coal", decision = "keep"},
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
		["s1_ammonia_chilled_plate"] = "confirm",
		["ske_gas_giant_platform"] = "confirm",
		["graphite-usage"] = "confirm",
		["catalytic-chemical-plant"] = "confirm",
		["promethium_plate"] = "rename",
		["s1_sandceramicmesh"] = "confirm",
		["zirconia-processing"] = {when_mod = "bzzirconium", decision = "confirm"},
		["condensing-agricultural-tower"] = "confirm",
		["planetaris-compression"] = "confirm",
	},
}

local pass2 = require("prototypes.compatibility.common.merges.definitions_pass2")
for _, pair in ipairs(pass2.items) do
	definitions.items[#definitions.items + 1] = pair
end
for _, chain in ipairs(pass2.chains) do
	definitions.chains[#definitions.chains + 1] = chain
end
for name, decision in pairs(pass2.recipes) do
	definitions.recipes[name] = decision
end
for name, decision in pairs(pass2.triggers) do
	definitions.triggers[name] = decision
end

return definitions
