local uranium_hexafluoride = {}

-- The uranium-ore and fluorine chain returns about 0.77 of its matter input through uranium-238. Two +10% stages
-- raise that to about 0.93, still below break-even. Sources: Crystalline-Library_1.0.0/prototypes/recipes.lua:193-235,
-- exotic-space-industries-razi_1.1.3/prototypes/electricity_age/fission-facility.lua:314-345.
-- Machine base productivity applies without allow_productivity, and maximum_productivity limits it.

local function matches_entry(entry, kind, name, amount, probability, always_fresh)
	if type(entry) ~= "table" or entry.type ~= kind or entry.name ~= name or entry.amount ~= amount
		or entry.amount_min ~= nil or entry.amount_max ~= nil or entry.probability ~= nil
		or entry.independent_probability ~= nil or entry.ignored_by_productivity ~= nil
		or entry.extra_count_fraction ~= nil or entry.ignored_by_stats ~= nil
		or entry.show_details_in_recipe_tooltip ~= nil or entry.catalyst_amount ~= nil
			or entry.temperature ~= nil or entry.always_fresh ~= always_fresh then
		return false
	end
	if probability then
		if type(entry.shared_probability) ~= "table" or entry.shared_probability.min ~= probability.min
			or entry.shared_probability.max ~= probability.max then
			return false
		end
		for key in pairs(entry.shared_probability) do
			if key ~= "min" and key ~= "max" then
				return false
			end
		end
		return true
	end
	return entry.shared_probability == nil
end

local function matches_entries(entries, expected)
	if type(entries) ~= "table" or #entries ~= #expected then
		return false
	end
	for index, entry in ipairs(expected) do
		if not matches_entry(entries[index], entry[1], entry[2], entry[3], entry[4], entry[5]) then
			return false
		end
	end
	return true
end

local function matches_recipe(recipe, ingredients, results)
	return matches_entries(recipe.ingredients, ingredients) and matches_entries(recipe.results, results)
end

local recipes = {
	{
		name = "uranium-fluorination",
		ingredients = {
			{"item", "uranium-ore", 10},
			{"fluid", "fluorine", 60},
		},
		results = {{"fluid", "uranium-hexafluoride", 60}},
	},
	{
		name = "uranium-hexafluoride-centrifuging",
		ingredients = {{"fluid", "uranium-hexafluoride", 10}},
		results = {
			{"item", "uranium-235", 1, {min = 0, max = 0.007}},
			{"item", "uranium-238", 1, {min = 0.007, max = 1}},
		},
	},
	{
		name = "ei-seperate-uranium",
		without_allow_productivity = true,
		ingredients = {{"fluid", "uranium-hexafluoride", 10}},
		results = {
			{"item", "uranium-235", 1, {min = 0, max = 0.007}, true},
			{"item", "uranium-238", 1, {min = 0.007, max = 1}, true},
		},
	},
}

function uranium_hexafluoride.data_final_fixes()
	for _, expected in ipairs(recipes) do
		local recipe = (data.raw.recipe or {})[expected.name]
		if recipe and (expected.without_allow_productivity or recipe.allow_productivity == true)
			and recipe.maximum_productivity == nil
			and matches_recipe(recipe, expected.ingredients, expected.results) then
			recipe.maximum_productivity = 0.1
			log("razi-protocol: " .. expected.name .. " maximum_productivity = 0.1")
		end
	end
end

return uranium_hexafluoride
