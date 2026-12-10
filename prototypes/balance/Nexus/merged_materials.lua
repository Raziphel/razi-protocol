local merged_materials = {}

-- Nexus takes 20 graphite for a diamond; Athos returns 5 carbon, or 1.25 graphite. Platinum's 20 ore make five plates,
-- and +90% at both stages returns 18.05 ore through recycling. Machine productivity applies without allow_productivity,
-- so match each recipe's form and existing maximum_productivity without checking that field.

local recipes = {
	{
		name = "diamond",
		ingredients = {
			{ type = "fluid", name = "high-energetic-photonen-fluid", amount = 2000 },
			{ type = "item", name = "graphite", amount = 10 },
		},
		results = { { type = "item", name = "diamond", amount = 1 } },
		graphite_index = 2,
		graphite_amount = 20,
		maximum_productivity = 0,
	},
	{
		name = "molten-platin",
		ingredients = {
			{ type = "item", name = "platinum-ore", amount = 20 },
			{ type = "item", name = "calcite", amount = 1 },
		},
		results = { { type = "fluid", name = "molten-platin", amount = 50 } },
		maximum_productivity = 0.9,
	},
	{
		name = "platin-plate",
		ingredients = { { type = "fluid", name = "molten-platin", amount = 10 } },
		results = { { type = "item", name = "platinum-plate", amount = 1 } },
		maximum_productivity = 0.9,
	},
}

local function matches_entries(actual, expected)
	if type(actual) ~= "table" or #actual ~= #expected then
		return false
	end
	for index, wanted in ipairs(expected) do
		local entry = actual[index]
		if type(entry) ~= "table" then
			return false
		end
		for key, value in pairs(wanted) do
			if entry[key] ~= value then
				return false
			end
		end
		for key in pairs(entry) do
			if wanted[key] == nil then
				return false
			end
		end
	end
	return true
end

local function balance_diamond_recycling(raw_recipes)
	local recipe = raw_recipes["diamond-recycling"]
	if recipe and matches_entries(recipe.ingredients, {
		{ type = "item", name = "diamond", amount = 1 },
	}) and matches_entries(recipe.results, {
		{ type = "item", name = "graphite", amount = 2, extra_count_fraction = 0.5 },
	}) then
		recipe.results = {{
			type = "item", name = "diamond", amount = 1, independent_probability = 0.25,
		}}
		log("razi-protocol: diamond-recycling returns the diamond itself")
	end
end

function merged_materials.data_final_fixes()
	local raw_recipes = data.raw.recipe or {}
	for _, expected in ipairs(recipes) do
		local recipe = raw_recipes[expected.name]
		if recipe and recipe.maximum_productivity == nil
			and matches_entries(recipe.ingredients, expected.ingredients)
			and matches_entries(recipe.results, expected.results) then
			local ingredients = recipe.ingredients
			if expected.graphite_index and type(ingredients) == "table" then
				ingredients[expected.graphite_index].amount = expected.graphite_amount
				log("razi-protocol: diamond takes 20 graphite")
			end
			recipe.maximum_productivity = expected.maximum_productivity
			log("razi-protocol: " .. expected.name .. " maximum_productivity = " .. expected.maximum_productivity)
		end
	end
	balance_diamond_recycling(raw_recipes)
end

return merged_materials
