---@diagnostic disable: missing-fields, need-check-nil, inject-field, undefined-field, assign-type-mismatch
-- Recipe decisions are audited before merges and applied after item and fluid references are renamed.
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local logs = {}
rawset(_G, "log", function(line)
	logs[#logs + 1] = line
end)
rawset(_G, "mods", {})

local function extend(_, prototypes)
	for _, prototype in ipairs(prototypes) do
		data.raw[prototype.type] = data.raw[prototype.type] or {}
		data.raw[prototype.type][prototype.name] = prototype
	end
end

local merges = require("prototypes.compatibility.common.merges.init")
local definitions = require("prototypes.compatibility.common.merges.definitions")
local merge_audit = require("prototypes.compatibility.common.merges.audit")

local function item(name, amount)
	return {type = "item", name = name, amount = amount or 1}
end

local function fluid(name, amount)
	return {type = "fluid", name = name, amount = amount or 10}
end

local function recipe(name, ingredients, results)
	return {type = "recipe", name = name, ingredients = ingredients or {}, results = results or {}}
end

local function logs_containing(fragment)
	local count = 0
	for _, line in ipairs(logs) do
		if line:find(fragment, 1, true) then
			count = count + 1
		end
	end
	return count
end

local function logs_contains(fragment)
	return logs_containing(fragment)
end

local active = {
	{kind = "items", from = "old-a", to = "new-a"},
	{kind = "items", from = "old-b", to = "new-b"},
}

local same_id_active = {
	{kind = "items", from = "ske_plutonium_238", to = "item-target"},
	{kind = "fluids", from = "ske_plutonium_238", to = "fluid-target"},
}
rawset(_G, "data", {raw = {recipe = {}}})
local same_id_context = merge_audit.prepare(same_id_active, {recipes = {
	by_kind = {when_from = "ske_plutonium_238", when_kind = "fluids", by_to = {
		["item-target"] = "keep",
		["fluid-target"] = "remove",
	}},
}, triggers = {}})
check(same_id_context.decisions.by_kind.value == "remove",
	"when_from selects a merge by kind when item and fluid ids match")

-- A missing decision is reported once, while one decision covers a recipe that touches both pairs.
rawset(_G, "data", {raw = {
	item = { ["old-a"] = {}, ["new-a"] = {}, ["old-b"] = {}, ["new-b"] = {} },
	recipe = {
		shared = recipe("shared", {item("old-a")}, {item("old-b")}),
		needs_decision = recipe("needs_decision", {item("old-a")}, {item("stone")}),
	},
	technology = {},
}, extend = extend})
local audit_definitions = {recipes = {shared = "keep"}, triggers = {}}
local warnings = merges.audit(active, audit_definitions)
check(#warnings == 1 and warnings[1]:find("recipe needs_decision reads old-a", 1, true),
	"One visible recipe without a decision should be identified")
audit_definitions.recipes.needs_decision = "keep"
warnings = merges.audit(active, audit_definitions)
check(#warnings == 0, "A keep decision should cover both pairs touched by one recipe")

-- Set validation compares every field in the old recipe, including fresh-result metadata.
data.raw.recipe.set_recipe = recipe("set_recipe", {item("old-a", 1)}, {{type = "item", name = "old-b", amount = 1}})
audit_definitions.recipes.set_recipe = {set = {
	from = {
		ingredients = {item("old-a", 2)},
		results = {{type = "item", name = "old-b", amount = 1, always_fresh = true}},
	},
	to = {ingredients = {item("new-a", 2)}, results = {item("new-b", 1)}},
}}
warnings = merges.audit(active, audit_definitions)
check(#warnings == 1 and warnings[1]:find("set_recipe set.from does not match", 1, true),
	"A set whose old recipe differs, including always_fresh, should warn")

-- Missing and unrelated recipe records are rejected; inactive when_mod records are ignored.
audit_definitions.recipes = {missing_recipe = "keep", unrelated = "keep"}
data.raw.recipe = {}
data.raw.recipe.unrelated = recipe("unrelated", {item("stone")}, {item("iron-plate")})
warnings = merges.audit(active, audit_definitions)
check(#warnings == 2 and warnings[1] < warnings[2], "Stale recipe decisions should be sorted and reported")
mods = {}
audit_definitions.recipes = {optional_recipe = {when_mod = "optional-mod", decision = "keep"}}
data.raw.recipe = {}
data.raw.recipe.optional_recipe = recipe("optional_recipe", {item("old-a")}, {item("stone")})
warnings = merges.audit(active, audit_definitions)
check(#warnings == 0, "A decision for an absent mod should not be required or checked")

-- A decision tied to a pair is inactive when that pair is not active.
data.raw.recipe.optional_recipe = recipe("optional_recipe", {item("stone")}, {item("iron-plate")})
audit_definitions.recipes = {optional_recipe = {when_from = "inactive-from", decision = "keep"}}
mods = {}
warnings = merges.audit(active, audit_definitions)
check(#warnings == 0, "A decision for an inactive pair should not be checked")
audit_definitions.recipes = {optional_recipe = {when_from = "old-a", decision = "keep"}}
warnings = merges.audit(active, audit_definitions)
check(#warnings == 1 and warnings[1]:find("optional_recipe has a decision but does not touch an active from", 1, true),
	"A decision for an active pair should be checked")
audit_definitions.recipes = {optional_recipe = {when_mod = "absent-mod", when_from = "old-a", decision = "keep"}}
warnings = merges.audit(active, audit_definitions)
check(#warnings == 0, "A missing when_mod should disable a decision that also has when_from")
data.raw.recipe = {}
audit_definitions.recipes = {absent_optional_recipe = {when_mod = "absent-mod", decision = "keep"}}
warnings = merges.audit(active, audit_definitions)
check(#warnings == 0, "A missing when_mod should not report a recipe that does not exist")
data.raw.recipe.optional_recipe = recipe("optional_recipe", {item("old-a")}, {item("stone")})
audit_definitions.recipes = {optional_recipe = {when_from = "inactive-from", decision = "keep"}}
warnings = merges.audit(active, audit_definitions)
check(#warnings == 1 and warnings[1]:find("recipe optional_recipe reads old-a", 1, true),
	"A visible recipe with an unmatched when_from should still require a decision")

-- A source recipe that makes an active from requires confirmation when its target has a craft trigger.
data.raw.recipe.shared = recipe("shared", {item("old-a")}, {item("old-b")})
data.raw.recipe = {shared = recipe("shared", {item("old-a")}, {item("old-b")})}
data.raw.technology = {target_trigger = {research_trigger = {type = "craft-item", item = "new-b"}}}
audit_definitions.recipes = {shared = "keep"}
audit_definitions.triggers = {}
warnings = merges.audit(active, audit_definitions)
check(#warnings == 1 and warnings[1]:find("target_trigger", 1, true)
	and warnings[1]:find("without confirm", 1, true), "A target craft trigger should require confirm")
audit_definitions.triggers.target_trigger = "confirm"
check(#merges.audit(active, audit_definitions) == 0, "A confirmed target trigger should pass")

data.raw.recipe = {makes_from_other_pair = recipe("makes_from_other_pair", {}, {item("old-b")})}
audit_definitions.recipes = {
	makes_from_other_pair = {when_from = "old-a", decision = "keep"},
}
audit_definitions.triggers = {}
warnings = merges.audit(active, audit_definitions)
check(#warnings == 1 and warnings[1]:find("target_trigger", 1, true)
	and warnings[1]:find("without confirm", 1, true),
	"A recipe decision conditioned on another active pair should count when checking a target trigger")

data.raw.recipe = {target_specific = recipe("target_specific", {item("old-a")}, {item("stone")})}
audit_definitions.recipes = {target_specific = {when_from = "old-a", by_to = { ["new-a"] = "keep" }}}
check(#merges.audit(active, audit_definitions) == 0, "by_to should select the decision for the active target")
local alternate_target = {{kind = "items", from = "old-a", to = "alternate-a"}}
warnings = merges.audit(alternate_target, audit_definitions)
check(#warnings == 1 and warnings[1]:find("recipe target_specific reads old-a", 1, true),
	"a missing by_to branch should leave the recipe without a decision")
audit_definitions.recipes = {target_specific = {
	when_from = "old-a", decision = "keep", by_to = {["new-a"] = "keep"},
}}
local ok, message = pcall(function()
	merges.audit(active, audit_definitions)
end)
check(not ok and tostring(message):find("both by_to and decision", 1, true),
	"by_to and decision in the same recipe record should fail data loading")

-- Active pairs exclude hidden endpoints.
data.raw.item["old-a"].hidden = true
check(#merges.active({items = {{from = "old-a", to = "new-a"}}}) == 0, "A hidden from item should not activate a pair")
data.raw.item["old-a"].hidden = nil
check(#merges.active({fluids = {{from = "old-a", to = "new-a"}}}) == 0,
	"Items with matching names should not activate a fluid pair")

-- The visible recipe and research-trigger fixtures are decided; generators and hidden recipes use rules.
mods = { ["248k-Redux"] = "2.1.53", skewer_shattered_planet = "1.0.42", Igrys = "1.5.41",
	heavy_gun_turret = "1.0.0", Krastorio2 = "2.0.0" }
local dump_data = {raw = {item = {}, fluid = {}, recipe = {}, technology = {}, furnace = {
	recycler = {crafting_categories = {"recycling"}},
}}}
for _, pair in ipairs(definitions.items) do
	dump_data.raw.item[pair.from] = {}
	dump_data.raw.item[pair.to] = {}
end
for _, chain in ipairs(definitions.chains) do
	if chain.kind == "items" then
		for _, member in ipairs(chain.members) do
			dump_data.raw.item[member.name] = {}
		end
	end
end
for _, pair in ipairs(definitions.fluids) do
	dump_data.raw.fluid[pair.from] = {}
	dump_data.raw.fluid[pair.to] = {}
end
	dump_data.raw.recipe.el_ALK = recipe("el_ALK", {item("el_ceramic", 2), item("el_aluminum", 6)}, {item("el_ALK", 3)})
	dump_data.raw.recipe.el_ceramic = recipe("el_ceramic", {fluid("steam"), item("stone", 2)}, {item("el_ceramic")})
	dump_data.raw.recipe.el_ceramic_1 = recipe("el_ceramic_1", {item("stone", 4), item("coal", 3)}, {item("el_ceramic")})
	dump_data.raw.recipe.fi_ceramic = recipe("fi_ceramic", {fluid("steam", 45), item("fi_crushed_stone", 3)}, {item("el_ceramic", 2)})
dump_data.raw.recipe.fi_crushed_stone = recipe("fi_crushed_stone", {item("stone")}, {item("fi_crushed_stone", 2)})
dump_data.raw.recipe.fi_crushed_coal = recipe("fi_crushed_coal", {item("coal")}, {item("fi_crushed_coal", 2)})
dump_data.raw.recipe.fi_flourite = recipe("fi_flourite", {fluid("el_dirty_water", 50)},
	{fluid("water", 50), item("fi_flourite")})
dump_data.raw.recipe.fi_strong_acid = recipe("fi_strong_acid", {fluid("water", 100), fluid("sulfuric-acid", 50),
	item("fi_flourite")}, {fluid("el_acidic_water", 50), fluid("fi_strong_acid", 100)})
dump_data.raw.recipe.fi_plutonium239 = recipe("fi_plutonium239", {item("fi_used_basic_fuel", 6), item("fi_solution")},
	{item("fi_plutonium239"), item("fi_waste")})
dump_data.raw.recipe.fi_uranium233 = recipe("fi_uranium233", {item("fi_used_basic_thorium_fuel", 6), item("fi_solution")},
	{item("fi_uranium233"), item("fi_waste")})
dump_data.raw.recipe.fi_thorium232 = recipe("fi_thorium232", {item("stone", 80)}, {item("fi_thorium232", 2)})
dump_data.raw.recipe["ei-charged-neutron-container-pt239"] = recipe("ei-charged-neutron-container-pt239",
	{item("ei-plutonium-239")}, {item("ei-charged-neutron-container")})
dump_data.raw.recipe["ei-fission-tech-pt239"] = recipe("ei-fission-tech-pt239",
	{item("ei-plutonium-239")}, {item("ei-fission-tech")})
dump_data.raw.recipe["ei-nitric-acid-plutonium-239-centrifuging"] = recipe(
	"ei-nitric-acid-plutonium-239-centrifuging", {fluid("ei-nitric-acid-plutonium-239")}, {item("ei-plutonium-239")})
dump_data.raw.recipe["ei-nitric-acid-uranium-235-centrifuging"] = recipe(
	"ei-nitric-acid-uranium-235-centrifuging", {fluid("ei-nitric-acid-uranium-235")}, {item("ei-plutonium-239")})
dump_data.raw.recipe.fi_advanced_fuel = recipe("fi_advanced_fuel", {item("fi_plutonium239")}, {item("fi_advanced_fuel")})
dump_data.raw.recipe.fi_atomic_bomb = recipe("fi_atomic_bomb", {item("fi_plutonium239")}, {item("atomic-bomb")})
dump_data.raw.recipe.fi_pure_fuel = recipe("fi_pure_fuel", {item("fi_plutonium239")}, {item("fi_pure_fuel")})
dump_data.raw.recipe.fi_basic_thorium_fuel = recipe("fi_basic_thorium_fuel",
	{item("fi_thorium232")}, {item("fi_basic_thorium_fuel")})
dump_data.raw.recipe.fi_advanced_thorium_fuel = recipe("fi_advanced_thorium_fuel",
	{item("fi_uranium233")}, {item("fi_advanced_thorium_fuel")})
for _, ingot in ipairs({"fu_gold_ingot", "fu_lead_ingot", "fu_neodym_ingot"}) do
	dump_data.raw.recipe[ingot] = recipe(ingot, {}, {item(ingot)})
	local metal = ingot:match("fu_(.+)_ingot")
	dump_data.raw.recipe["fu_" .. metal .. "_plate"] = recipe("fu_" .. metal .. "_plate",
		{item(ingot)}, {item("plate-product")})
end
dump_data.raw.recipe.fu_lead_ore = recipe("fu_lead_ore", {}, {item("fu_lead_ore")})
dump_data.raw.recipe.fi_refinery_coal = recipe("fi_refinery_coal", {item("fi_crushed_coal")}, {item("fi_rich_powder")})
dump_data.raw.recipe.fi_refinery_kerosene_coal = recipe("fi_refinery_kerosene_coal", {item("fi_crushed_coal")}, {item("fi_rich_powder")})
dump_data.raw.recipe.fu_carbon_fiber = recipe("fu_carbon_fiber", {item("fi_crushed_coal")}, {item("fu_carbon_fiber")})
dump_data.raw.recipe.fu_KFK = recipe("fu_KFK", {item("fu_carbon_fiber")}, {item("fu_KFK")})
dump_data.raw.recipe.gr_pcb = recipe("gr_pcb", {item("fu_carbon_fiber")}, {item("gr_pcb")})
dump_data.raw.recipe.el_grenade = recipe("el_grenade", {item("el_energy_crystal_charged"), item("grenade")},
	{item("el_grenade")})
dump_data.raw.recipe.fi_rich_powder = recipe("fi_rich_powder", {item("fi_solution"), item("fi_crushed_stone", 16),
	item("fi_crushed_coal", 10)}, {item("fi_crushed_coal", 7), item("fi_rich_powder", 3), item("fi_empty_solution")})
dump_data.raw.recipe.ske_graphite = recipe("ske_graphite", {item("coal", 2), item("carbon", 2)}, {item("ske_graphite", 2)})
dump_data.raw.recipe.ske_high_density_structure = recipe("ske_high_density_structure", {item("low-density-structure", 5),
	item("ske_graphite", 5), item("ske_prometheum_plate")}, {item("ske_high_density_structure")})
dump_data.raw.recipe.ske_prometheum_plate = recipe("ske_prometheum_plate", {item("ske_promethium_ore", 2), item("ske_graphite", 5)},
	{fluid("lava", 100), item("ske_prometheum_plate", 5)})
dump_data.raw.fluid.ske_plutonium_238 = {}
dump_data.raw.recipe.ske_plutonium_238 = recipe("ske_plutonium_238", {item("ske_plutonium_238_tiny", 10)},
	{item("ske_plutonium_238")})
dump_data.raw.recipe.ske_plutonium_238_fluid = recipe("ske_plutonium_238_fluid", {item("ske_plutonium_238")},
	{fluid("ske_plutonium_238", 100)})
dump_data.raw.recipe.ske_plutonium_238_reform = recipe("ske_plutonium_238_reform", {fluid("ske_plutonium_238", 100)},
	{item("ske_plutonium_238")})
local hydrogen_chloride_recipes = {
	"acidthrower-ammo", "acidworking-science-pack-activation", "aqua-regia", "artificial-lichen-colony",
	"artificial-muriatic-soil", "casting-lead", "casting-lead-pellets", "casting-pickled-copper",
	"casting-pickled-copper-cable", "casting-pickled-iron", "casting-pickled-iron-gear-wheel",
	"casting-pickled-iron-stick", "casting-pickled-steel", "holmium-chloride", "hydrogen-chloride",
	"hydrogen-chloride-explosives", "hydrogen-chloride-from-biter-egg", "hydrogen-chloride-from-spoilage",
	"hydrogen-chloride-lead-battery", "hydrogen-chloride-oxidation", "igrys-acidworking-science-pack-activation-enhanced",
	"inert-acidworking-science-pack", "sulfur-chloride-salt-redox", "toxic-rounds-magazine",
}
for _, name in ipairs(hydrogen_chloride_recipes) do
	local result = name == "hydrogen-chloride" and fluid("hydrogen-chloride", 50) or item("other-product")
	dump_data.raw.recipe[name] = recipe(name, {fluid("hydrogen-chloride")}, {result})
end
dump_data.raw.recipe["el_ceramic-recycling"] = recipe("el_ceramic-recycling", {item("el_ceramic")}, {item("stone")})
dump_data.raw.recipe["el_ceramic-recycling"].category = "recycling"
dump_data.raw.recipe["ceramic-recycling"] = recipe("ceramic-recycling", {item("ceramic")}, {item("sand")})
dump_data.raw.recipe["ceramic-recycling"].category = "recycling"
dump_data.raw.recipe["empty-hydrogen-chloride-barrel"] = recipe("empty-hydrogen-chloride-barrel", {item("hydrogen-chloride-barrel")},
	{fluid("hydrogen-chloride", 50), item("barrel")})
dump_data.raw.recipe["hydrogen-chloride-flaring"] = recipe("hydrogen-chloride-flaring", {fluid("hydrogen-chloride", 15)}, {})
dump_data.raw.recipe["usnr_aperture_control_ske_graphite"] = recipe("usnr_aperture_control_ske_graphite", {}, {item("ske_graphite", 100)})
dump_data.raw.recipe["umr_interface_el_ceramic_recipe"] = recipe("umr_interface_el_ceramic_recipe", {}, {item("el_ceramic")})
dump_data.raw.recipe["umr_interface_ceramic_recipe"] = recipe("umr_interface_ceramic_recipe", {}, {item("ceramic")})
dump_data.raw.recipe["hidden-ceramic-recipe"] = recipe("hidden-ceramic-recipe", {item("el_ceramic")}, {item("stone")})
dump_data.raw.recipe["hidden-ceramic-recipe"].hidden = true
dump_data.raw.technology = {
	ske_gas_giant_platform = {research_trigger = {type = "craft-item", item = "ceramic"}},
	["graphite-usage"] = {research_trigger = {type = "craft-item", item = "graphite"}},
	promethium_plate = {research_trigger = {type = "craft-item", item = "ske_graphite"}},
}
rawset(_G, "data", dump_data)
data.extend = extend
local dump_active = merges.active(definitions)
local dump_warnings = merges.audit(dump_active, definitions)
check(#dump_warnings == 0, "The supplied dump list should be fully decided: " .. table.concat(dump_warnings, "; "))

local isotope_audit_actual = {
	items = definitions.items,
	fluids = definitions.fluids,
	chains = definitions.chains,
	recipes = definitions.recipes,
	triggers = definitions.triggers,
}
definitions.items = {}
definitions.fluids = {}
definitions.chains = {
	{kind = "items", members = {
		{name = "ei-thorium-232", mod = "exotic-space-industries-razi"},
		{name = "fi_thorium232", mod = "248k-Redux"},
	}},
	{kind = "fluids", members = {
		{name = "ei-hydrofluoric-acid", mod = "exotic-space-industries-razi"},
		{name = "fi_strong_acid", mod = "248k-Redux"},
	}},
}
definitions.recipes = {fi_purify_iron = isotope_audit_actual.recipes.fi_purify_iron}
definitions.triggers = {}
mods = { ["248k-Redux"] = "2.1.53" }
data.raw = {
	item = { ["ei-thorium-232"] = {}, fi_thorium232 = {} },
	fluid = { ["ei-hydrofluoric-acid"] = {}, fi_strong_acid = {} },
	recipe = {fi_purify_iron = recipe("fi_purify_iron", {fluid("fi_strong_acid", 800), item("iron-ore", 80)},
		{item("fi_thorium232"), item("el_pure_iron", 39)})},
	technology = {},
}
local isotope_active = merges.active(definitions)
local isotope_warnings = merges.audit(isotope_active, definitions)
check(#isotope_active == 2 and #isotope_warnings == 0,
	"fi_purify_iron's fluid-chain keep decision also covers its thorium-232 output")
definitions.items = isotope_audit_actual.items
definitions.fluids = isotope_audit_actual.fluids
definitions.chains = isotope_audit_actual.chains
definitions.recipes = isotope_audit_actual.recipes
definitions.triggers = isotope_audit_actual.triggers

-- The real 248k recipe is changed only when Crushing Industry coal is selected; the ESI fallback keeps its yield.
local function exercise_fi_coal_target(target_name, expected_input_amount, expected_result_amount)
	mods = { ["248k-Redux"] = "2.1.53" }
	local all_recipes = definitions.recipes
	definitions.recipes = {}
	for _, name in ipairs({"fi_crushed_coal", "fi_refinery_coal", "fi_refinery_kerosene_coal", "fu_carbon_fiber",
		"fi_rich_powder"}) do
		definitions.recipes[name] = all_recipes[name]
	end
	local target = {
		icon = "__base__/graphics/icons/coal.png", icon_size = 64, subgroup = "raw-material", order = "b[coal]",
	}
	data.raw = {
		item = {
			fi_crushed_coal = {
				name = "fi_crushed_coal", icon = "__248k-Redux__/graphics/icons/crushed-coal.png", icon_size = 64,
			},
			[target_name] = target,
		}, fluid = {},
		recipe = {
			fi_crushed_coal = recipe("fi_crushed_coal", {item("coal")}, {item("fi_crushed_coal", 2)}),
			fi_refinery_coal = recipe("fi_refinery_coal", {item("fi_crushed_coal")}, {item("fi_rich_powder")}),
			fi_refinery_kerosene_coal = recipe("fi_refinery_kerosene_coal", {item("fi_crushed_coal")},
				{item("fi_rich_powder")}),
			fu_carbon_fiber = recipe("fu_carbon_fiber", {item("fi_crushed_coal")}, {item("other-product")}),
			fi_rich_powder = recipe("fi_rich_powder", {item("fi_solution"), item("fi_crushed_stone", 16),
				item("fi_crushed_coal", 10)}, {item("fi_crushed_coal", 7), item("fi_rich_powder", 3),
				item("fi_empty_solution")}),
		},
		technology = {}, furnace = {},
	}
	rawset(_G, "data", {raw = data.raw, extend = extend})
	local active_coal = merges.active(definitions)
	local fi_pair
	for _, pair in ipairs(active_coal) do
		if pair.from == "fi_crushed_coal" then fi_pair = pair end
	end
	check(fi_pair and fi_pair.to == target_name, "248k coal should select " .. target_name)
	local coal_warnings = merges.audit(active_coal, definitions)
	check(#coal_warnings == 0, "248k coal decisions should cover the selected target: " .. table.concat(coal_warnings, "; "))
	merges.data_final_fixes()
	local coal_recipe = data.raw.recipe.fi_crushed_coal
	check(coal_recipe.ingredients[1].name == "coal" and coal_recipe.ingredients[1].amount == expected_input_amount
		and coal_recipe.results[1].name == target_name and coal_recipe.results[1].amount == expected_result_amount,
		"248k coal recipe should retain or change its yield for " .. target_name)
	definitions.recipes = all_recipes
end

exercise_fi_coal_target("crushed-coal", 2, 3)
exercise_fi_coal_target("ei-crushed-coal", 1, 2)

-- Exercise post-rename actions with two pairs, a set mismatch, a duplicate recipe, and link cleanup.
local original = {
	items = definitions.items,
	fluids = definitions.fluids,
	recipes = definitions.recipes,
	triggers = definitions.triggers,
}
definitions.items = {
	{from = "from-a", to = "to-a", stack = "max", unlocks = {unlock = {"new-recipe"}}},
	{from = "from-b", to = "to-b"},
}
definitions.fluids = {{from = "old-fluid", to = "new-fluid", target_mod = "fluid-mod", barrels = "retire"}}
definitions.recipes = {
	["replace-both"] = {replace = "kept-recipe"},
	["set-valid"] = {set = {
		from = {ingredients = {item("from-a", 2)}, results = {item("from-b", 1)}},
		to = {ingredients = {item("to-a", 5)}, results = {item("to-b", 3)}},
	}},
	["set-invalid"] = {set = {
		from = {ingredients = {item("from-a", 2)}, results = {item("from-b", 1)}},
		to = {ingredients = {item("to-a", 5)}, results = {item("to-b", 3)}},
	}},
	["set-conflict"] = {set = {
		from = {ingredients = {item("from-a"), item("to-a"), fluid("old-fluid"), fluid("new-fluid")},
			results = {item("from-b")}},
		to = {ingredients = {item("from-a"), item("to-a"), fluid("old-fluid"), fluid("new-fluid")},
			results = {item("from-b")}},
	}},
	["set-clean-after-rename"] = {set = {
		from = {ingredients = {item("from-a"), item("to-a")}, results = {item("from-b")}},
		to = {ingredients = {item("to-a")}, results = {item("to-b")}},
	}},
	["keep-both"] = "keep",
	["remove-me"] = "remove",
	["optional-recipe"] = {when_mod = "optional-mod", decision = "keep"},
}
definitions.triggers = {}
rawset(_G, "mods", {})
logs = {}
data.raw = {
	item = {
		["from-a"] = {stack_size = 100}, ["to-a"] = {stack_size = 20},
		["from-b"] = {stack_size = 50}, ["to-b"] = {stack_size = 30},
	},
	fluid = { ["old-fluid"] = {}, ["new-fluid"] = {} },
	recipe = {
		["replace-both"] = recipe("replace-both", {item("from-a")}, {item("from-b")}),
		["kept-recipe"] = recipe("kept-recipe", {item("stone")}, {item("to-b")}),
		["set-valid"] = recipe("set-valid", {item("from-a", 2)}, {item("from-b")}),
		["set-invalid"] = recipe("set-invalid", {item("from-a", 1)}, {item("from-b")}),
		["set-conflict"] = recipe("set-conflict",
			{item("from-a"), item("to-a"), fluid("old-fluid"), fluid("new-fluid")}, {item("from-b")}),
		["set-clean-after-rename"] = recipe("set-clean-after-rename",
			{item("from-a"), item("to-a")}, {item("from-b")}),
		["keep-both"] = recipe("keep-both", {item("from-a")}, {item("from-b")}),
		["remove-me"] = recipe("remove-me", {item("from-a")}, {item("stone")}),
		["optional-recipe"] = recipe("optional-recipe", {item("from-a")}, {item("stone")}),
		["umr_interface_from-a_recipe"] = recipe("umr_interface_from-a_recipe", {}, {item("to-a")}),
		["umr_interface_to-a_recipe"] = recipe("umr_interface_to-a_recipe", {}, {item("to-a")}),
		["umr_interface_from-b_recipe"] = recipe("umr_interface_from-b_recipe", {}, {item("to-b")}),
	},
	technology = {
		replace = {effects = {{type = "unlock-recipe", recipe = "replace-both"}}},
		remove = {effects = {
			{type = "unlock-recipe", recipe = "remove-me"},
			{type = "change-recipe-productivity", recipe = "remove-me", change = 0.1},
			{type = "unlock-recipe", recipe = "keep-both"},
		}},
		unlock = {effects = {}},
		unconfirmed = {research_trigger = {type = "craft-item", item = "to-b"}},
	},
	unit = {test = {loot = {{name = "from-a", item = "from-b"}}}},
	["assembling-machine"] = {removed = {fixed_recipe = "remove-me"}},
}
merges.data_final_fixes()

local runtime_pair_data = data.raw["mod-data"] and data.raw["mod-data"]["razi-merges"]
check(runtime_pair_data and type(runtime_pair_data.data.runtime_pairs) == "table"
	and #runtime_pair_data.data.runtime_pairs == 0,
	"razi-merges should be created with an empty runtime_pairs list when no runtime pair is active")

check(data.raw.recipe["replace-both"].enabled == false and data.raw.recipe["replace-both"].hidden
	and data.raw.recipe["replace-both"].hidden_in_factoriopedia, "A replaced recipe should be disabled and hidden")
check(#data.raw.technology.replace.effects == 0, "A replaced recipe should lose its unlock")
check(logs_contains("replaced recipe replace-both") == 1, "A recipe that touches two pairs should be replaced once")
check(data.raw.recipe["set-valid"].ingredients[1].amount == 5
	and data.raw.recipe["set-valid"].results[1].name == "to-b"
	and data.raw.recipe["set-valid"].results[1].amount == 3, "A matching set should apply after renaming")
check(data.raw.recipe["set-invalid"].ingredients[1].amount == 1
	and data.raw.recipe["set-invalid"].results[1].amount == 1, "A mismatched set should not change recipe values")
check(data.raw.recipe["set-conflict"].ingredients[1].name == "from-a"
	and data.raw.recipe["set-conflict"].ingredients[2].name == "to-a"
	and data.raw.recipe["set-conflict"].ingredients[3].name == "old-fluid"
	and data.raw.recipe["set-conflict"].ingredients[4].name == "new-fluid"
	and data.raw.recipe["set-conflict"].results[1].name == "from-b",
	"A set that collides after renaming should preserve the recipe's full original composition")
local clean_set_warnings = 0
for _, line in ipairs(logs) do
	if line:find("warning: merge", 1, true) and line:find("set-clean-after-rename", 1, true) then
		clean_set_warnings = clean_set_warnings + 1
	end
end
check(clean_set_warnings == 0, "A clean set.to should not warn about a collision in the replaced source recipe")
check(data.raw.recipe["set-clean-after-rename"].ingredients[1].name == "to-a"
	and #data.raw.recipe["set-clean-after-rename"].ingredients == 1
	and data.raw.recipe["set-clean-after-rename"].results[1].name == "to-b",
	"A clean set.to should replace an old recipe even when its source composition collides after rename")
check(data.raw.recipe["remove-me"] == nil, "A remove decision should delete the recipe")
check(#data.raw.technology.remove.effects == 1 and data.raw.technology.remove.effects[1].recipe == "keep-both",
	"A removed recipe should lose unlock and productivity effects")
check(data.raw["assembling-machine"].removed.fixed_recipe == nil, "A removed recipe should clear fixed_recipe")
check(data.raw.recipe["umr_interface_from-a_recipe"] == nil
	and data.raw.recipe["umr_interface_from-b_recipe"] ~= nil, "UMR duplicates should be removed only when the target exists")
check(data.raw.item["to-a"].stack_size == 100, "stack=max should use the larger prototype stack")
check(data.raw.unit.test.loot[1].name == "to-a" and data.raw.unit.test.loot[1].item == "to-b",
	"Both loot.name and loot.item should follow item merges")
check(data.raw.technology.unlock.effects[1].recipe == "new-recipe", "Pair unlocks should be added")
check(logs_containing("warning: merge from-b -> to-b: technology unconfirmed") == 1,
	"A missing target-trigger confirmation should be logged")
check(logs_containing("set.from does not match") == 1, "A mismatched set should be warned")
check(logs_containing("recipe set-conflict") == 1
	and logs_containing("collide after renaming") == 1,
	"A set that refers to an active source and collides after renaming should be warned")

definitions.items = original.items
definitions.fluids = original.fluids
definitions.recipes = original.recipes
definitions.triggers = original.triggers

print("test_merges_audit: ok")

