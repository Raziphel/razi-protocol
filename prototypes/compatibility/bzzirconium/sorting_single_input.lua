local sorting_single_input = {}

-- BZ Zirconium's two-item sorting batches can stall in single-input recyclers (bzzirconium/zirconium-recipe.lua:273-311).
local sort_recipes = {
	{
		name = "sort-stone-zircon",
		ingredient = "stone",
		primary = "zircon",
		secondary = "stone",
	},
	{
		name = "sort-zircon-stone",
		ingredient = "zircon",
		primary = "stone",
		secondary = "zircon",
	},
}

local function entry_matches(actual, expected, allow_catalyst_marker)
	if type(actual) ~= "table" then
		return false
	end
	for key, value in pairs(actual) do
		-- resource_loops' common.catalysts pass marks the returned output before the BZ cap.
		local catalyst_marker = key == "ignored_by_productivity" and allow_catalyst_marker and value == 1
		if not catalyst_marker and expected[key] ~= value
			and not (key == "type" and value == "item" and expected.type == "item") then
			return false
		end
	end
	for key, value in pairs(expected) do
		if actual[key] ~= value and not (key == "type" and value == "item" and actual[key] == nil) then
			return false
		end
	end

	return true
end

local function entries_match(actual, expected, allow_catalyst_marker)
	if type(actual) ~= "table" or #actual ~= #expected then
		return false
	end

	for index, wanted in ipairs(expected) do
		if not entry_matches(actual[index], wanted, allow_catalyst_marker and index == 2) then
			return false
		end
	end

	return true
end

local function matches_source(recipe, row)
	return recipe ~= nil and recipe.allow_productivity == nil and recipe.energy_required == 1
		and entries_match(recipe.ingredients, {
			{ type = "item", name = row.ingredient, amount = 2 },
		})
		and entries_match(recipe.results, {
			{ type = "item", name = row.primary, amount = 1 },
			{ type = "item", name = row.secondary, amount = 1, independent_probability = 0.5 },
		}, true)
end

function sorting_single_input.data_final_fixes()
	local recipes = data.raw.recipe or {}
	for _, row in ipairs(sort_recipes) do
		local recipe = recipes[row.name]
		if recipe and recipe.ingredients and recipe.results and matches_source(recipe, row) then
			recipe.ingredients[1].amount = 1
			recipe.results[1].independent_probability = 0.5
			recipe.results[2].independent_probability = 0.25
			recipe.energy_required = 0.5
			log("razi-protocol: " .. row.name .. " now uses one input item")
		end
	end
end

return sorting_single_input
