package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(value, message)
	if not value then
		error(message, 2)
	end
end

local logs = {}
rawset(_G, "log", function(message)
	logs[#logs + 1] = message
end)

local function fresh(with_recipes)
	logs = {}
	local raw = {}
	if with_recipes ~= false then
		raw.recipe = {}
	end
	rawset(_G, "data", {raw = raw})
	rawset(_G, "mods", {})
	rawset(_G, "defines", {prototypes = {item = {
		item = true,
		capsule = true,
		module = true,
		tool = true,
	}}})
	return raw
end

local function add_item(raw, name, properties, type_name)
	type_name = type_name or "item"
	raw[type_name] = raw[type_name] or {}
	local prototype = {}
	for key, value in pairs(properties or {}) do
		prototype[key] = value
	end
	raw[type_name][name] = prototype
	return prototype
end

local function item_ingredient(name, ingredient_type)
	return {type = ingredient_type, name = name, amount = 1}
end

local function recipe(category, source, result, options)
	options = options or {}
	local value = {ingredients = options.ingredients or {item_ingredient(source, "item")}}
	if category then
		value.category = category
	end
	if options.categories then
		value.categories = options.categories
	end
	if result ~= nil then
		value.results = result
	end
	return value
end

local function check_log(expected)
	check(#logs == 1, "Expected one log line, got " .. #logs)
	check(logs[1] == "razi-protocol: recipe limit: " .. expected, "Unexpected log line: " .. tostring(logs[1]))
end

local recipe_limit = require("prototypes.compatibility.common.recipe_limit")

-- An absent recipe table is a quiet no-op.
---@type any
local raw = fresh(false)
recipe_limit.data_final_fixes()
check(#logs == 0 and next(raw) == nil, "Missing recipes should not change data or log")

-- Every rule recognizes only its configured generator recipe shape.
local rule_cases = {
	{
		name = "yeet-item-parameter-0",
		category = "crapapult",
		source = "parameter-0",
		properties = {parameter = true},
		result = {},
		rule_log = "removed 1 generator recipes of parameter items",
	},
	{
		name = "cursor-item-recycling",
		category = "recycling",
		source = "cursor-item",
		properties = {flags = {"only-in-cursor"}},
		result = {{type = "item", name = "cursor-item", amount = 1}},
		rule_log = "removed 1 generator recipes of cursor-only items",
	},
	{
		name = "kr-crush-ei-emt-fuel_a_1",
		category = "kr-void-crushing",
		source = "ei-emt-fuel_a_1",
		result = {},
		rule_log = "removed 1 generator recipes of excluded families",
	},
	{
		name = "item-trashsteroid-shield-1-panglia_crushing",
		category = "panglia_crushing",
		source = "trashsteroid-shield-1",
		result = {},
		rule_log = "removed 1 generator recipes of excluded families",
	},
	{
		name = "yeet-item-overclocked-x",
		category = "crapapult",
		source = "overclocked-x",
		result = {},
		rule_log = "removed 1 generator recipes of excluded families",
	},
	{
		name = "water-barrel-arcane-infusion-normal",
		categories = {"foliax-recycling"},
		source = "water-barrel",
		result = {{type = "item", name = "water-barrel", amount = 1}},
		rule_log = "removed 1 generator recipes from fluid barrels",
		fluid = "water",
	},
	{
		name = "parameter-item-macerating",
		category = "macerating",
		source = "parameter-item",
		properties = {parameter = true},
		result = {},
		rule_log = "removed 1 generator recipes of parameter items",
	},
	{
		name = "parameter-item-fu-burn",
		category = "fu_burner_category",
		source = "parameter-item",
		properties = {parameter = true},
		result = {},
		rule_log = "removed 1 generator recipes of parameter items",
	},
}
for _, case in ipairs(rule_cases) do
	raw = fresh()
	add_item(raw, case.source, case.properties, case.source == "ei-emt-fuel_a_1" and "tool" or nil)
	if case.fluid then
		raw.fluid = {[case.fluid] = {type = "fluid", name = case.fluid}}
		raw.quality = {normal = {level = 0}}
	end
	raw.recipe[case.name] = recipe(case.category, case.source, case.result, {categories = case.categories})
	recipe_limit.data_final_fixes()
	check(raw.recipe[case.name] == nil, case.name .. " should be removed")
	check_log(case.rule_log)
end

-- An item absent from every item prototype type is left alone.
raw = fresh()
raw.recipe["missing-arcane-infusion-normal"] = recipe("foliax-recycling", "missing", {})
recipe_limit.data_final_fixes()
check(raw.recipe["missing-arcane-infusion-normal"] ~= nil and #logs == 0,
	"A recipe with no source item prototype should stay")

-- Similar recipes outside the generator definitions stay, including reverse recycling recipes.
raw = fresh()
add_item(raw, "parameter-item", {parameter = true})
add_item(raw, "water-barrel")
add_item(raw, "barrel")
add_item(raw, "fluid-barrel")
add_item(raw, "other-item")
raw.fluid = {water = {type = "fluid", name = "water"}}
raw.recipe["yeet-water-barrel"] = recipe("crapapult", "water-barrel", {
	{type = "item", name = "water-barrel", amount = 1},
})
raw.recipe["barrel-arcane-infusion-normal"] = recipe("foliax-recycling", "barrel", {
	{type = "item", name = "barrel", amount = 1},
})
raw.recipe["fluid-barrel-arcane-infusion-normal"] = recipe("foliax-recycling", "fluid-barrel", {
	{type = "item", name = "fluid-barrel", amount = 1},
})
raw.recipe["reverse-recycling"] = recipe("recycling", "parameter-item", {
	{type = "item", name = "other-item", amount = 1},
})
raw.recipe["yeet-with-result"] = recipe("crapapult", "parameter-item", {
	{type = "item", name = "other-item", amount = 1},
})
raw.recipe["usnr-aperture"] = recipe("usnr_aperture_control_category", "parameter-item", {})
raw.recipe["ordinary-crafting"] = recipe("crafting", "parameter-item", {})
raw.recipe["two-item-source"] = recipe("crapapult", "parameter-item", {}, {
	ingredients = {item_ingredient("parameter-item", "item"), item_ingredient("other-item", "item")},
})
raw.recipe["unknown-item-type"] = recipe("crapapult", "unknown-source", {})
recipe_limit.data_final_fixes()
for _, name in ipairs({
	"yeet-water-barrel",
	"barrel-arcane-infusion-normal",
	"fluid-barrel-arcane-infusion-normal",
	"reverse-recycling",
	"yeet-with-result",
	"usnr-aperture",
	"ordinary-crafting",
	"two-item-source",
	"unknown-item-type",
}) do
	check(raw.recipe[name] ~= nil, name .. " should stay")
end
check(#logs == 0, "Recipes outside the generator patterns should not log removals")

-- Duplicate recycling is removed only when a source-named recipe exists for that same generator.
raw = fresh()
add_item(raw, "kr-glass")
add_item(raw, "kr-sand")
raw.recipe["glass-recycling"] = recipe("recycling", "kr-glass", {
	{type = "item", name = "kr-glass", amount = 1},
})
raw.recipe["kr-glass-recycling"] = recipe("recycling", "kr-glass", {
	{type = "item", name = "kr-glass", amount = 1},
})
raw.recipe["sand-recycling"] = recipe("recycling", "kr-sand", {
	{type = "item", name = "kr-sand", amount = 1},
})
recipe_limit.data_final_fixes()
check(raw.recipe["glass-recycling"] == nil, "The misnamed glass recycling duplicate should be removed")
check(raw.recipe["kr-glass-recycling"] ~= nil, "The source-named glass recipe should stay")
check(raw.recipe["sand-recycling"] ~= nil, "A recipe without a duplicate should stay")
check_log("removed 1 duplicate generator recipes")

-- Infusion recipes merge to their lowest quality with the group's average crafting time.
raw = fresh()
add_item(raw, "parameter-item", {parameter = true})
add_item(raw, "x")
add_item(raw, "y")
add_item(raw, "z")
raw.quality = {
	normal = {level = 0},
	uncommon = {level = 1},
	rare = {level = 2},
	epic = {level = 3},
	legendary = {level = 4},
}
local kept_results = {{type = "item", name = "x", amount = 1, quality_change = 1}}
local kept_categories = {"foliax-recycling"}
local kept_localised_name = {"item-name.x"}
for _, step in ipairs({
	{quality = "normal", energy = 10},
	{quality = "uncommon", energy = 15},
	{quality = "rare", energy = 22.5},
	{quality = "epic", energy = 33.75},
}) do
	local name = "x-arcane-infusion-" .. step.quality
	raw.recipe[name] = {
		category = "crafting",
		categories = kept_categories,
		ingredients = {item_ingredient("x", "item")},
		results = kept_results,
		can_set_quality = true,
		localised_name = kept_localised_name,
		energy_required = step.energy,
	}
end
raw.recipe["y-arcane-infusion-normal"] = {
	category = "foliax-recycling",
	ingredients = {item_ingredient("y", "item")},
	results = {{type = "item", name = "y", amount = 1}},
	energy_required = 7,
}
raw.recipe["z-arcane-infusion-not-a-quality"] = recipe("foliax-recycling", "z", {
	{type = "item", name = "z", amount = 1},
})
raw.recipe["removed-parameter"] = recipe("crapapult", "parameter-item", {})
raw.technology = {test = {effects = {
	{type = "unlock-recipe", recipe = "removed-parameter"},
	{type = "unlock-recipe", recipe = "x-arcane-infusion-normal"},
	{type = "change-recipe-productivity", recipe = "x-arcane-infusion-epic", change = 0.1},
	{type = "unlock-space-location", space_location = "nauvis"},
	{type = "unlock-recipe", recipe = "y-arcane-infusion-normal"},
}}}
recipe_limit.data_final_fixes()
local x_recipe = raw.recipe["x-arcane-infusion-normal"]
if not x_recipe then
	error("The lowest-quality infusion recipe should stay", 2)
end
for _, quality in ipairs({"uncommon", "rare", "epic"}) do
	check(raw.recipe["x-arcane-infusion-" .. quality] == nil, quality .. " infusion should be merged away")
end
check(x_recipe.ingredients[1].quality_min == "normal" and x_recipe.ingredients[1].quality_max == "epic",
	"The kept recipe should accept the full quality range")
check(x_recipe.energy_required == 20.3125, "The kept recipe should use the average time")
check(x_recipe.results == kept_results and x_recipe.categories == kept_categories
	and x_recipe.localised_name == kept_localised_name and x_recipe.can_set_quality == true,
	"The kept recipe's output, category, name, and quality setting should stay")
check(raw.recipe["y-arcane-infusion-normal"].energy_required == 7
	and raw.recipe["y-arcane-infusion-normal"].ingredients[1].quality_min == nil,
	"A one-recipe group should stay unchanged")
check(raw.recipe["z-arcane-infusion-not-a-quality"] ~= nil,
	"An infusion with an unknown quality suffix should stay")
local effects = raw.technology.test.effects
check(#effects == 3 and effects[1].recipe == "x-arcane-infusion-normal"
	and effects[2].type == "unlock-space-location" and effects[3].recipe == "y-arcane-infusion-normal",
	"Effects for removed recipes should be removed while the remaining order stays")
check(logs[1] == "razi-protocol: recipe limit: removed 1 generator recipes of parameter items",
	"Parameter removals should use the recipe-limit prefix")
check(logs[2] == "razi-protocol: recipe limit: merged 3 arcane infusion recipes into 1",
	"Merged infusion counts should use the recipe-limit prefix")
check(logs[3] == "razi-protocol: recipe limit: removed 2 technology effects of removed recipes",
	"Technology effect removals should use the recipe-limit prefix")

print("test_recipe_limit: ok")
