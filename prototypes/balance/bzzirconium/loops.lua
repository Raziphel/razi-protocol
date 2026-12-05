local loops = {}

-- BZ Zirconium's sorting recipes return each other's ingredients at the Tellus bioassembler base productivity
-- (bzzirconium/zirconium-recipe.lua:273-311).
local sort_stone_ingredients = { { type = "item", name = "stone", amount = 2 } }
local sort_stone_results = {
	{ type = "item", name = "zircon", amount = 1 },
	{ type = "item", name = "stone", amount = 1, independent_probability = 0.5 },
}
local sort_zircon_ingredients = { { type = "item", name = "zircon", amount = 2 } }
local sort_zircon_results = {
	{ type = "item", name = "stone", amount = 1 },
	{ type = "item", name = "zircon", amount = 1, independent_probability = 0.5 },
}

local function entries_match(actual, expected)
	if type(actual) ~= "table" or #actual ~= #expected then
		return false
	end
	local used = {}
	for _, wanted in ipairs(expected) do
		local found
		for index, entry in ipairs(actual) do
			local probability = entry.independent_probability or 1
			local wanted_probability = wanted.independent_probability or 1
			if not used[index] and (entry.type or "item") == wanted.type and entry.name == wanted.name
				and entry.amount == wanted.amount and probability == wanted_probability
				and entry.amount_min == nil and entry.amount_max == nil and entry.probability == nil
				and entry.shared_probability == nil and entry.extra_count_fraction == nil then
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

local function matches(recipe, ingredients, results)
	return recipe ~= nil and recipe.allow_productivity == nil and recipe.maximum_productivity == nil
		and entries_match(recipe.ingredients, ingredients) and entries_match(recipe.results, results)
end

local function cap_recipe(recipe, name, ingredients, results)
	if matches(recipe, ingredients, results) then
		recipe.maximum_productivity = 0
		log("razi-protocol: " .. name .. " takes no productivity")
	end
end

function loops.data_final_fixes()
	local recipes = data.raw.recipe or {}
	cap_recipe(recipes["sort-stone-zircon"], "sort-stone-zircon", sort_stone_ingredients, sort_stone_results)
	cap_recipe(recipes["sort-zircon-stone"], "sort-zircon-stone", sort_zircon_ingredients, sort_zircon_results)
end

return loops
