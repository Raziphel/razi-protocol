---@diagnostic disable: missing-fields, need-check-nil
-- Igrys copies the science recipes before other mods finish them; the copies follow the finished recipes.
package.path = "./?.lua;./?/init.lua;" .. package.path
local support = require("tests.lua.loops_support")
local check = support.check
local enhanced_recipes = require("prototypes.compatibility.Igrys.enhanced_recipes")

local CATEGORY = "igrys-enriched-science-pack"

local function item(name, amount)
	return { type = "item", name = name, amount = amount }
end

local function fluid(name, amount, index, more)
	return { type = "fluid", name = name, amount = amount, fluidbox_index = index, optional_fluidbox_indexes = more }
end

local function machine(inputs, outputs)
	local boxes = {}
	for _ = 1, inputs do boxes[#boxes + 1] = { production_type = "input" } end
	for _ = 1, outputs do boxes[#boxes + 1] = { production_type = "output" } end
	return { crafting_categories = { CATEGORY }, fluid_boxes = boxes }
end

local function install(recipes, machines)
	for name, recipe in pairs(recipes) do
		recipe.name = name
		if name:find("^igrys%-.+%-enhanced$") then
			recipe.categories = recipe.categories or { CATEGORY }
		end
	end
	return support.install(recipes, nil, {
		fluid = { ["igrys-magic-fluid"] = {} },
		["assembling-machine"] = machines or { enhancer = machine(3, 1), other = { crafting_categories = { "crafting" } } },
	}).recipe
end

local function run(recipes, machines)
	local raw = install(recipes, machines)
	enhanced_recipes.data_final_fixes()
	return raw
end

-- Galvanization: the copy has the raw materials, the short time and a list of allowed modules.
local recipes = run({
	["galvanization-science-pack"] = {
		ingredients = { item("galvanization-research-data", 5), item("kr-blank-tech-card", 5) },
		results = { item("galvanization-science-pack", 5) }, energy_required = 20, allow_productivity = true,
	},
	["igrys-galvanization-science-pack-enhanced"] = {
		ingredients = { item("vaterite", 2), fluid("nitric-acid", 50), fluid("igrys-magic-fluid", 2) },
		results = { item("galvanization-science-pack", 5) }, energy_required = 10, allow_productivity = true,
		allowed_module_categories = { "speed" }, surface_conditions = {}, localised_name = "enhanced", subgroup = CATEGORY,
		hidden_in_factoriopedia = true,
	},
})
local result = recipes["igrys-galvanization-science-pack-enhanced"]
check(support.same(result, {
	name = "igrys-galvanization-science-pack-enhanced", categories = { CATEGORY }, localised_name = "enhanced", subgroup = CATEGORY,
	hidden_in_factoriopedia = true, surface_conditions = {}, energy_required = 20, allow_productivity = true,
	ingredients = { item("galvanization-research-data", 5), item("kr-blank-tech-card", 5), fluid("igrys-magic-fluid", 2) },
	results = { item("galvanization-science-pack", 5) },
}), "The copy takes the materials, time and modules of the finished recipe and keeps its own category and name")
check(#recipes["galvanization-science-pack"].ingredients == 2, "The original has no Magic Fluid")
check(support.logged("igrys-galvanization-science-pack-enhanced follows galvanization-science-pack: "
	.. "ingredients, energy_required, allowed_module_categories") == 1, "The log names what changed")

result.ingredients[1].amount = 1
check(recipes["galvanization-science-pack"].ingredients[1].amount == 5, "The copy shares no table with the original")
result.ingredients[1].amount = 5
support.logs = {}
enhanced_recipes.data_final_fixes()
check(#support.logs == 0, "A second pass changes nothing")

-- The pack comes out of itself, and all of it is taken out of the bonus.
recipes = run({
	["electrochemical-science-pack"] = {
		ingredients = { item("electrochemical-research-data", 5), item("kr-blank-tech-card", 5) },
		results = { item("electrochemical-science-pack", 5) },
	},
	["igrys-electrochemical-science-pack-enhanced"] = {
		ingredients = { item("kr-blank-tech-card", 5), item("electrochemical-science-pack", 5), fluid("igrys-magic-fluid", 2) },
		results = { { type = "item", name = "electrochemical-science-pack", amount = 5, ignored_by_productivity = 5 } },
		main_product = "electrochemical-science-pack",
	},
})
result = recipes["igrys-electrochemical-science-pack-enhanced"]
check(result.ingredients[1].name == "electrochemical-research-data" and result.results[1].ignored_by_productivity == nil,
	"The electrochemical copy takes research data and gains from productivity")

-- Muluna spreads the only fluid of the original over every input: the copy is right already and is not touched.
recipes = run({
	["chemical-science-pack"] = {
		ingredients = { fluid("sulfuric-acid", 50, 1, { 2, 3, 4 }) }, results = { item("chemical-science-pack", 5) },
	},
	["igrys-chemical-science-pack-enhanced"] = {
		ingredients = { fluid("sulfuric-acid", 50), fluid("igrys-magic-fluid", 2) },
		results = { item("chemical-science-pack", 5) },
	},
})
check(#support.logs == 0, "An input list for every fluid box is no difference")
check(recipes["chemical-science-pack"].ingredients[1].fluidbox_index == 1, "The original keeps its inputs")

-- Magic Fluid takes the input after the highest one the recipe names, as in Igrys.
local function cubic(index)
	return {
		["pack-cubic"] = {
			ingredients = { item("data", 4), fluid("dream", 200, index) },
			results = { item("pack", 5), { type = "item", name = "cube", amount = 1, ignored_by_productivity = 1 } },
			icon = "cubic.png", icon_size = 64,
		},
		["igrys-pack-cubic-enhanced"] = {
			ingredients = { item("ore", 4), fluid("dream", 200), fluid("igrys-magic-fluid", 2) },
			results = { item("pack", 3) }, main_product = "pack",
		},
	}
end
result = run(cubic(2))["igrys-pack-cubic-enhanced"]
check(result.ingredients[3].fluidbox_index == 3, "Magic Fluid takes the third input")
check(result.main_product == nil and result.icon == "cubic.png" and result.icon_size == 64,
	"A copy with two products and no main product takes the icon of the original")

result = run(cubic(3))["igrys-pack-cubic-enhanced"]
check(result.ingredients[1].name == "ore", "A copy that would need a fourth input stays")
check(support.logged("no machine has enough fluid inputs") == 1, "The skipped copy is logged")
result = run(cubic(3), { small = machine(3, 1), large = machine(4, 1) })["igrys-pack-cubic-enhanced"]
check(result.ingredients[1].name == "data", "One machine with four inputs is enough")

local two_outputs = cubic(2)
table.insert(two_outputs["pack-cubic"].results, fluid("hot", 1))
table.insert(two_outputs["pack-cubic"].results, fluid("steam", 1))
result = run(two_outputs)["igrys-pack-cubic-enhanced"]
check(result.ingredients[1].name == "ore", "A copy that would need a second output stays")

-- One changed flag is a difference, an empty list is not, and a spread output is reduced to one box as well.
recipes = run({
	["pack-cooling"] = {
		ingredients = { item("data", 5), fluid("cold", 10) },
		results = { { type = "item", name = "pack", amount = 6, reset_freshness_on_craft = true }, fluid("hot", 10, 1, { 2, 3 }) },
		main_product = "pack", surface_conditions = {},
	},
	["igrys-pack-cooling-enhanced"] = {
		ingredients = { item("data", 5), fluid("cold", 10), fluid("igrys-magic-fluid", 2) },
		results = { item("pack", 6), fluid("hot", 10) }, main_product = "pack",
	},
})
result = recipes["igrys-pack-cooling-enhanced"]
check(support.same(result.results,
	{ { type = "item", name = "pack", amount = 6, reset_freshness_on_craft = true }, fluid("hot", 10) }),
	"The copy takes the products of the original with one output for the fluid")
check(support.logged("igrys-pack-cooling-enhanced follows pack-cooling: results") == 1 and result.surface_conditions == nil,
	"An empty list of conditions is not a difference")
support.logs = {}
recipes["pack-cooling"].ingredients[2].amount = 20
enhanced_recipes.data_final_fixes()
check(result.ingredients[2].amount == 20 and result.ingredients[3].fluidbox_index == nil,
	"Without named inputs Magic Fluid names none")
recipes["pack-cooling"].ingredients[2].fluidbox_index = 1
enhanced_recipes.data_final_fixes()
check(result.ingredients[3].fluidbox_index == 2, "Next to a fluid in the first input Magic Fluid takes the second")

-- Fields that are not fluid boxes in the list of a machine do not count, and an icon of the copy stays.
local with_icon = cubic(2)
with_icon["igrys-pack-cubic-enhanced"].icons = { { icon = "own.png" } }
local odd = machine(3, 1)
odd.fluid_boxes.off_when_no_fluid_recipe = true
table.insert(odd.fluid_boxes, { production_type = "none" })
result = run(with_icon, { odd = odd })["igrys-pack-cubic-enhanced"]
check(result.ingredients[1].name == "data" and result.icon == nil and result.icons[1].icon == "own.png",
	"A copy with an icon keeps it")

-- Recipes that are left alone.
local function untouched(change, message)
	local set = cubic(2)
	change(set)
	local raw = install(set)
	local before = support.copy(raw)
	enhanced_recipes.data_final_fixes()
	check(support.same(raw, before) and #support.logs == 0, message)
end
untouched(function(set) set["igrys-pack-cubic-enhanced"].hidden = true end, "A hidden copy stays")
untouched(function(set) set["pack-cubic"].hidden = true end, "The copy of a hidden recipe stays")
untouched(function(set) set["pack-cubic"] = nil end, "A copy without an original stays")
untouched(function(set) set["pack-cubic"].ingredients = nil end, "An original without ingredients is not copied, as in Igrys")
untouched(function(set) set["pack-cubic"].results = { item("research-data", 5) } end,
	"The copy still makes the pack when the original makes something else")
untouched(function(set) set["igrys-pack-cubic-enhanced"].categories = { "crafting" } end,
	"A recipe of Igrys with a similar name is not a copy")

support.install({ ["igrys-a-enhanced"] = { categories = { CATEGORY } } })
enhanced_recipes.data_final_fixes()
check(#support.logs == 0, "Nothing happens without Magic Fluid")

print("test_igrys_enhanced_recipes: ok")
