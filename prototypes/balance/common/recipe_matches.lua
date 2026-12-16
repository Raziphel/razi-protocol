local recipe_matches = {}

local function entries_match(actual, expected)
	if type(actual) ~= "table" or #actual ~= #expected then
		return false
	end

	local used = {}
	for _, wanted in ipairs(expected) do
		local found
		for index, entry in ipairs(actual) do
			if not used[index] and (entry.type or "item") == wanted.type and entry.name == wanted.name
				and entry.amount == wanted.amount and entry.amount_min == nil and entry.amount_max == nil
				and entry.probability == nil and entry.shared_probability == nil
				and (entry.independent_probability == nil or entry.independent_probability == 1)
				and entry.extra_count_fraction == nil then
				found = index
				break
			end
		end
		if not found then
			return false
		end
		used[found] = true
	end

	return true
end

function recipe_matches.matches(recipe, ingredients, results)
	return recipe ~= nil and entries_match(recipe.ingredients, ingredients) and entries_match(recipe.results, results)
end

return recipe_matches
