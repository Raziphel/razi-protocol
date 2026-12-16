---@diagnostic disable: need-check-nil, undefined-field, assign-type-mismatch, inject-field, missing-fields
-- Covers the approved second-pass JSON merges, recipe decisions, and hidden Holmium powder fallback.
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local function read(path)
	local file = assert(io.open(path, "r"))
	local contents = file:read("*a")
	file:close()
	return contents
end

local function item(name, stack_size, hidden)
	return {type = "item", name = name, stack_size = stack_size, hidden = hidden}
end

local function entry(name, amount)
	return {type = "item", name = name, amount = amount or 1}
end

local function recipe(name, ingredients, results, extra)
	local result = {type = "recipe", name = name, ingredients = ingredients or {}, results = results or {}}
	for key, value in pairs(extra or {}) do
		result[key] = value
	end
	return result
end

local function extend(data_object, prototypes)
	for _, prototype in ipairs(prototypes) do
		data_object.raw[prototype.type] = data_object.raw[prototype.type] or {}
		data_object.raw[prototype.type][prototype.name] = prototype
	end
end

local definitions = require("prototypes.compatibility.common.merges.definitions")
local function item_pair(from)
	for _, pair in ipairs(definitions.items) do
		if pair.from == from then
			return pair
		end
	end
	return nil
end

local function recipe_decision(name)
	return definitions.recipes[name]
end

local expected_migration = [=[{
  "item": [
    ["foliax-alumina", "alumina"],
    ["fu_carbon_fiber", "carbon-fiber"],
    ["ei-rocket-control-unit", "ribbonia-rocket-control-unit"]
  ],
  "recipe": [
    ["ei-rocket-control-unit", "ribbonia-rocket-control-unit"],
    ["ei-rocket-processing-unit", "ribbonia-rocket-control-unit"]
  ]
}
]=]
check(read("migrations/merged-dupes-pass2.json") == expected_migration,
	"pass 2 JSON must contain the three approved item and two recipe migrations")
check(not read("migrations/merged-dupes-pass2.json"):find("mad%-ai"),
	"the rocket recipe migration must not add a surface condition")

local alumina = item_pair("foliax-alumina")
local carbon_fiber = item_pair("fu_carbon_fiber")
local rocket_control = item_pair("ei-rocket-control-unit")
check(alumina and alumina.to == "alumina" and alumina.target_mod == "planet-muluna"
	and alumina.migration == "merged-dupes-pass2.json" and alumina.stack == "max",
	"Foliax alumina must merge into Muluna alumina with the largest stack")
check(carbon_fiber and carbon_fiber.to == "carbon-fiber" and carbon_fiber.target_mod == "space-age"
	and carbon_fiber.migration == "merged-dupes-pass2.json" and carbon_fiber.stack == nil,
	"248k carbon fiber must use the approved Space Age owner and stack")
check(rocket_control and rocket_control.to == "ribbonia-rocket-control-unit"
	and rocket_control.migration == "merged-dupes-pass2.json" and rocket_control.stack == "max",
	"ESI rocket control units must use Ribbonia's item and the larger stack")
check(rocket_control.unlocks["ei-electricity-age"][1] == "ribbonia-rocket-control-unit"
	and rocket_control.unlocks["ei-rocket-control-unit"][1] == "ribbonia-rocket-control-unit",
	"both ESI technologies must unlock Ribbonia's rocket control recipe")

local holmium_chain
for _, chain in ipairs(definitions.chains) do
	if chain.kind == "items" and chain.members[1].name == "foliax-holmium-powder" then
		holmium_chain = chain
		break
	end
end
check(holmium_chain and holmium_chain.stack == "max" and #holmium_chain.members == 2,
	"Holmium powder must remain an ordered chain with max-stack behavior")
check(holmium_chain.members[2].name == "holmium-powder"
	and holmium_chain.members[2].holder.stack_size == 200 and holmium_chain.members[2].holder.weight == 2000,
	"the hidden Crushing Industry holder must retain its approved stack and weight")

local function has_keep(name, mod, from, kind)
	local record = recipe_decision(name)
	return type(record) == "table" and record.when_mod == mod and record.when_from == from
		and record.when_kind == kind and record.decision == "keep"
end

for _, name in ipairs({"bauxite-plant-biomass-basic", "bauxite-plant-biomass", "bauxite-plant-biomass-advanced",
	"foliax-aluminum-bar", "scrap-recycling-basic", "scrap-recycling-advanced", "scrap-recycling-final"}) do
	check(has_keep(name, "foliax", "foliax-alumina", "items"), name .. " must keep the Foliax alumina recipe")
end
local holmium_recipe_mods = {
	["holmium-powder"] = "crushing-industry",
	["holmium-solution"] = "crushing-industry",
	["s6x-crushed-enriched-holmium-ore"] = "IridescentIndustry",
	["s6xvcinv-holmium-powder"] = "Voidcraft",
}
for name, mod in pairs(holmium_recipe_mods) do
	check(has_keep(name, mod, "holmium-powder", "items"), name .. " must keep its Holmium recipe")
end

local fiber_recipe = recipe_decision("fu_carbon_fiber")
check(type(fiber_recipe) == "table" and fiber_recipe.when_mod == "248k-Redux"
	and fiber_recipe.when_from == nil and fiber_recipe.decision == "keep",
	"fu_carbon_fiber must use the unconditional 248k recipe decision")
check(has_keep("fu_KFK", "248k-Redux", "fu_carbon_fiber", "items")
	and has_keep("gr_pcb", "248k-Redux", "fu_carbon_fiber", "items"),
	"the two carbon fiber consumers must keep their recipes")

for _, name in ipairs({"ei-rocket-control-unit", "ei-rocket-processing-unit"}) do
	local record = recipe_decision(name)
	check(type(record) == "table" and record.when_mod == "exotic-space-industries-razi"
		and record.when_from == "ei-rocket-control-unit" and record.when_kind == "items"
		and type(record.decision) == "table" and record.decision.replace == "ribbonia-rocket-control-unit",
		name .. " must be replaced with the Ribbonia recipe")
end
for _, name in ipairs({"ei-computing-unit", "ei-rocket-parts", "ei-rocket-parts-odd-plating",
	"ei-induction-matrix-superior-converter"}) do
	check(has_keep(name, "exotic-space-industries-razi", "ei-rocket-control-unit", "items"),
		name .. " must keep its recipe with the Ribbonia item")
end
local alumina_trigger = definitions.triggers["muluna-alumina-processing"]
check(type(alumina_trigger) == "table" and alumina_trigger.when_from == "foliax-alumina"
	and alumina_trigger.decision == "confirm", "Muluna's alumina research trigger must be confirmed")
check(item_pair("fi_neodym") == nil, "N1 keeps 248k neodymium separate")

local original = {
	items = definitions.items,
	chains = definitions.chains,
	recipes = definitions.recipes,
	triggers = definitions.triggers,
}

local selected_items = {alumina, carbon_fiber, rocket_control}
local selected_recipes = {}
local recipe_names = {
	"bauxite-plant-biomass-basic", "bauxite-plant-biomass", "bauxite-plant-biomass-advanced",
	"foliax-thruster-oxidizer", "foliax-aluminum-bar", "scrap-recycling-basic", "scrap-recycling-advanced",
	"scrap-recycling-final", "holmium-powder", "holmium-solution", "s6x-crushed-enriched-holmium-ore",
	"s6xvcinv-holmium-powder", "fu_carbon_fiber", "fu_KFK", "gr_pcb", "ei-rocket-control-unit",
	"ei-rocket-processing-unit", "ei-computing-unit", "ei-rocket-parts", "ei-rocket-parts-odd-plating",
	"ei-induction-matrix-superior-converter",
}
for _, name in ipairs(recipe_names) do
	selected_recipes[name] = original.recipes[name]
end
definitions.items = selected_items
definitions.chains = {holmium_chain}
definitions.recipes = selected_recipes
definitions.triggers = { ["muluna-alumina-processing"] = original.triggers["muluna-alumina-processing"] }

local raw = {item = {}, fluid = {}, recipe = {}, technology = {}, furnace = {}}
raw.item["foliax-alumina"] = item("foliax-alumina", 100)
raw.item.alumina = item("alumina", 50)
raw.item.fu_carbon_fiber = item("fu_carbon_fiber", 100)
raw.item["carbon-fiber"] = item("carbon-fiber", 200)
raw.item["ei-rocket-control-unit"] = item("ei-rocket-control-unit", 100)
raw.item["ribbonia-rocket-control-unit"] = item("ribbonia-rocket-control-unit", 50)
raw.item["foliax-holmium-powder"] = item("foliax-holmium-powder", 100)
raw.item["holmium-powder"] = item("holmium-powder", 200)
raw.item["foliax-holmium-powder"].icon = "__Foliax__/graphics/icons/holmium-powder.png"
raw.item["holmium-powder"].icon = "__crushing-industry__/graphics/icons/holmium-powder.png"
raw.item["foliax-holmium-powder"].icon_size = 64
raw.item["holmium-powder"].icon_size = 64

for _, name in ipairs({"bauxite-plant-biomass-basic", "bauxite-plant-biomass", "bauxite-plant-biomass-advanced",
	"foliax-aluminum-bar"}) do
	raw.recipe[name] = recipe(name, {}, {entry("foliax-alumina")})
end
-- Foliax 3.0.18 changed the thruster oxidizer byproduct from alumina to pyrite bars: the recipe no longer touches
-- the merge, and a decision left for it would be reported by the audit below.
raw.recipe["foliax-thruster-oxidizer"] = recipe("foliax-thruster-oxidizer", {entry("oxide-asteroid-chunk")},
	{{type = "fluid", name = "thruster-oxidizer", amount = 350}, entry("foliax-pyrite-bar", 2)})
for _, name in ipairs({"scrap-recycling-basic", "scrap-recycling-advanced", "scrap-recycling-final"}) do
	raw.recipe[name] = recipe(name, {}, {entry("foliax-alumina"), entry("holmium-powder")})
end
raw.recipe["holmium-powder"] = recipe("holmium-powder", {}, {entry("holmium-powder")})
raw.recipe["holmium-solution"] = recipe("holmium-solution", {entry("holmium-powder", 3)},
	{entry("holmium-solution", 100)})
raw.recipe["s6x-crushed-enriched-holmium-ore"] = recipe("s6x-crushed-enriched-holmium-ore", {},
	{entry("holmium-powder", 2)})
raw.recipe["s6xvcinv-holmium-powder"] = recipe("s6xvcinv-holmium-powder", {entry("holmium-powder")},
	{entry("void-flux", 20)})
raw.recipe.fu_carbon_fiber = recipe("fu_carbon_fiber", {}, {entry("fu_carbon_fiber")})
raw.recipe.fu_KFK = recipe("fu_KFK", {entry("fu_carbon_fiber")}, {entry("fu_KFK")})
raw.recipe.gr_pcb = recipe("gr_pcb", {entry("fu_carbon_fiber")}, {entry("gr_pcb")})
raw.recipe["ei-rocket-control-unit"] = recipe("ei-rocket-control-unit", {}, {entry("ei-rocket-control-unit")},
	{enabled = true})
raw.recipe["ei-rocket-processing-unit"] = recipe("ei-rocket-processing-unit", {}, {entry("ei-rocket-control-unit")},
	{enabled = true})
raw.recipe["ei-computing-unit"] = recipe("ei-computing-unit", {entry("ei-rocket-control-unit")},
	{entry("ei-computing-unit")})
raw.recipe["ei-rocket-parts"] = recipe("ei-rocket-parts", {entry("ei-rocket-control-unit")}, {entry("ei-rocket-parts")})
raw.recipe["ei-rocket-parts-odd-plating"] = recipe("ei-rocket-parts-odd-plating",
	{entry("ei-rocket-control-unit")}, {entry("ei-rocket-parts-odd-plating")})
raw.recipe["ei-induction-matrix-superior-converter"] = recipe("ei-induction-matrix-superior-converter",
	{entry("ei-rocket-control-unit")}, {entry("ei-induction-matrix-superior-converter")})

raw.technology["muluna-alumina-processing"] = {
	research_trigger = {type = "craft-item", item = "alumina", count = 20},
}
raw.technology["ei-rocket-control-unit"] = {
	prerequisites = {"ei-computer-age"},
	effects = {{type = "unlock-recipe", recipe = "ei-rocket-control-unit"}},
}
raw.technology["ei-electricity-age"] = {
	effects = {{type = "unlock-recipe", recipe = "ei-rocket-processing-unit"}},
}
raw.technology["ribbonia-tech-rocket-part"] = {
	effects = {{type = "unlock-recipe", recipe = "ribbonia-rocket-control-unit"}},
}

rawset(_G, "mods", {
	foliax = "3.0.19", ["planet-muluna"] = "1.0", ["crushing-industry"] = "0.6.11",
	IridescentIndustry = "0.4", Voidcraft = "0.8", ["248k-Redux"] = "2.1.53",
	["exotic-space-industries-razi"] = "1.1.4",
})
local logs = {}
rawset(_G, "log", function(message)
	logs[#logs + 1] = message
end)
local data_object = {raw = raw}
function data_object:extend(prototypes)
	extend(self, prototypes)
end
rawset(_G, "data", data_object)

require("prototypes.compatibility.common.merges.init").data_final_fixes()

for _, name in ipairs({"bauxite-plant-biomass-basic", "bauxite-plant-biomass", "bauxite-plant-biomass-advanced",
	"foliax-aluminum-bar"}) do
	check(not raw.recipe[name].hidden and raw.recipe[name].results[1].name == "alumina",
		name .. " must stay available and produce Muluna alumina")
end
check(not raw.recipe["foliax-thruster-oxidizer"].hidden
	and raw.recipe["foliax-thruster-oxidizer"].results[2].name == "foliax-pyrite-bar",
	"the Foliax thruster oxidizer recipe is left as Foliax makes it")
for _, name in ipairs({"scrap-recycling-basic", "scrap-recycling-advanced", "scrap-recycling-final"}) do
	check(raw.recipe[name].results[1].name == "alumina" and raw.recipe[name].results[2].name == "foliax-holmium-powder",
		name .. " must keep both merged products")
end
check(raw.recipe["holmium-solution"].ingredients[1].name == "foliax-holmium-powder",
	"the Holmium solution recipe must use Foliax powder in the full chain")
check(raw.recipe["s6x-crushed-enriched-holmium-ore"].results[1].name == "foliax-holmium-powder"
	and raw.recipe["s6xvcinv-holmium-powder"].ingredients[1].name == "foliax-holmium-powder",
	"Iridescent and Voidcraft recipes must use Foliax powder in the full chain")
check(raw.item["foliax-holmium-powder"].stack_size == 200,
	"the active Holmium chain must apply its max-stack option")
check(raw.recipe.fu_carbon_fiber.results[1].name == "carbon-fiber"
	and raw.recipe.fu_KFK.ingredients[1].name == "carbon-fiber"
	and raw.recipe.gr_pcb.ingredients[1].name == "carbon-fiber",
	"248k recipes must use the shared Space Age carbon fiber")
for _, name in ipairs({"ei-rocket-control-unit", "ei-rocket-processing-unit"}) do
	check(raw.recipe[name].hidden and raw.recipe[name].enabled == false,
		name .. " must be hidden after replacement")
end
local function has_unlock(technology, recipe_name)
	for _, effect in ipairs(technology.effects or {}) do
		if effect.type == "unlock-recipe" and effect.recipe == recipe_name then
			return true
		end
	end
	return false
end
check(has_unlock(raw.technology["ei-rocket-control-unit"], "ribbonia-rocket-control-unit")
	and has_unlock(raw.technology["ei-electricity-age"], "ribbonia-rocket-control-unit"),
	"both ESI technology unlocks must point to the Ribbonia recipe")
check(has_unlock(raw.technology["ribbonia-tech-rocket-part"], "ribbonia-rocket-control-unit")
	and raw.item["ribbonia-rocket-control-unit"].stack_size == 100,
	"Ribbonia's technology keeps its unlock and the item takes ESI's larger stack")
local warning
for _, line in ipairs(logs) do
	if line:find("warning: merge", 1, true) then warning = line end
end
check(not warning, "approved pass 2 recipes and trigger must pass the merge audit: " .. tostring(warning))

local ore_recipes = require("prototypes.balance.crushing-industry.ore_recipes")
rawset(_G, "settings", {startup = { ["crushing-industry-ore"] = {value = true} }})
raw.item["holmium-ore"] = item("holmium-ore", 50)
raw.recipe["holmium-solution"].ingredients = {entry("foliax-holmium-powder", 3), entry("stone"),
	{type = "fluid", name = "water", amount = 10}}
raw.recipe["holmium-powder"] = recipe("holmium-powder", {}, {entry("holmium-powder")})
ore_recipes.data_final_fixes()
check(raw.recipe["holmium-solution"].ingredients[1].name == "holmium-ore"
	and raw.recipe["holmium-solution"].ingredients[1].amount == 2,
	"Crushing Industry must balance Holmium solution after the powder owner changes")
check(raw.recipe["holmium-powder"].hidden,
	"Crushing Industry's Holmium powder recipe must stay hidden after balancing")

definitions.items = {}
definitions.chains = {holmium_chain}
definitions.recipes = {}
definitions.triggers = {}

local function hidden_powder_world(both_hidden)
	local world = {
		item = {
			["holmium-powder"] = item("holmium-powder", 200, both_hidden),
			["foliax-holmium-powder"] = item("foliax-holmium-powder", 100, true),
		},
		fluid = {},
		recipe = {
			["scrap-recycling-basic"] = recipe("scrap-recycling-basic", {entry("foliax-scrap", 4)},
				{entry("foliax-holmium-powder", 1)}),
			["scrap-recycling-advanced"] = recipe("scrap-recycling-advanced", {entry("foliax-scrap", 2)},
				{entry("foliax-holmium-powder", 1)}),
			["scrap-recycling-final"] = recipe("scrap-recycling-final", {entry("foliax-scrap")},
				{entry("foliax-holmium-powder", 1)}),
			["foliax-powder-consumer"] = recipe("foliax-powder-consumer", {entry("foliax-holmium-powder")},
				{entry("something-else")}),
			["hidden-powder-output"] = recipe("hidden-powder-output", {}, {entry("foliax-holmium-powder")},
				{hidden = true}),
		},
		technology = {},
	}
	local data_fixture = {raw = world}
	function data_fixture:extend(prototypes)
		extend(self, prototypes)
	end
	rawset(_G, "data", data_fixture)
	return world
end

local hidden_world = hidden_powder_world(false)
logs = {}
require("prototypes.compatibility.common.merges.init").data_final_fixes()
for _, name in ipairs({"scrap-recycling-basic", "scrap-recycling-advanced", "scrap-recycling-final"}) do
	check(hidden_world.recipe[name].results[1].name == "holmium-powder",
		name .. " must replace the hidden Foliax powder output with its visible owner")
end
check(hidden_world.recipe["foliax-powder-consumer"].ingredients[1].name == "foliax-holmium-powder",
	"the hidden-chain rule must leave recipe ingredients unchanged")
check(hidden_world.recipe["hidden-powder-output"].results[1].name == "foliax-holmium-powder",
	"the hidden-chain rule must skip hidden recipes")
local hidden_data = hidden_world["mod-data"]["razi-merges"].data
check(#hidden_data.runtime_pairs == 1 and hidden_data.runtime_pairs[1].from == "foliax-holmium-powder"
	and hidden_data.runtime_pairs[1].to == "holmium-powder" and #hidden_data.holders == 0,
	"the hidden Foliax powder must migrate to Crushing Industry without creating a holder")

local empty_world = hidden_powder_world(true)
require("prototypes.compatibility.common.merges.init").data_final_fixes()
local empty_data = empty_world["mod-data"]["razi-merges"].data
check(#empty_data.runtime_pairs == 0 and #empty_data.holders == 0,
	"when both Holmium powders are hidden, no holder or runtime migration is created")

definitions.items = original.items
definitions.chains = original.chains
definitions.recipes = original.recipes
definitions.triggers = original.triggers

print("test_merged_dupes_pass2: ok")
