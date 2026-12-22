local diamond_carbon = {}
local recipe_matches = require("prototypes.balance.common.recipe_matches")

-- Arig turns carbon into graphite and compresses 20 graphite into a diamond (planetaris-arig/compat/bzcarbon.lua:45-86).
-- Nexus also makes its diamond from graphite, so that route closes Athos's carbon return even without a BZ recipe.
-- Athos returns 20 carbon per diamond, or 5 carbon and a 60% diamond on its inefficient route
-- (PlanetAthos/prototypes/diamond.lua:26-66). Their base productivity can return up to 45 carbon from 20, so close
-- Athos's recipes while a BZ diamond route exists.
local diamond_ingredients = { { type = "item", name = "diamond", amount = 1 } }
local carbon_results = { { type = "item", name = "carbon", amount = 20 } }
local inefficient_results = {
	{ type = "item", name = "carbon", amount = 5 },
	{ type = "item", name = "diamond", amount = 1, independent_probability = 0.6, ignored_by_productivity = 1 },
}

local function entry_matches(actual, expected)
	return type(actual) == "table" and (actual.type or "item") == expected.type and actual.name == expected.name
		and actual.amount == expected.amount and actual.amount_min == nil and actual.amount_max == nil
		and actual.probability == nil and actual.shared_probability == nil
		and (actual.independent_probability or 1) == (expected.independent_probability or 1)
		and actual.extra_count_fraction == nil
		and actual.ignored_by_productivity == expected.ignored_by_productivity
		and actual.ignored_by_stats == expected.ignored_by_stats
end

local function entries_match(actual, expected)
	if type(actual) ~= "table" or #actual ~= #expected then
		return false
	end

	local used = {}
	for _, wanted in ipairs(expected) do
		local found
		for index, entry in ipairs(actual) do
			if not used[index] and entry_matches(entry, wanted) then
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

local function matches_inefficient(recipe)
	return recipe ~= nil and entries_match(recipe.ingredients, diamond_ingredients)
		and entries_match(recipe.results, inefficient_results)
end

local function has_graphite_diamond_route(recipes)
	for _, ingredient in ipairs(recipes.diamond and recipes.diamond.ingredients or {}) do
		if type(ingredient) == "table" and (ingredient.type or "item") == "item" and ingredient.name == "graphite" then
			return true
		end
	end
	return false
end

function diamond_carbon.data_final_fixes()
	local recipes = data.raw.recipe or {}
	if not (recipes["planetaris-compression-bz-diamond"] or recipes["synthetic-diamond"]
		or has_graphite_diamond_route(recipes)) then
		return
	end

	local carbon = recipes["carbon-from-diamond"]
	local carbon_result = carbon and carbon.results and carbon.results[1]
	if carbon_result and recipe_matches.matches(carbon, diamond_ingredients, carbon_results) then
		carbon_result.amount = 5
		log("razi-protocol: carbon-from-diamond gives 5 carbon")
	end

	local inefficient = recipes["carbon-from-diamond-inefficient"]
	local inefficient_products = inefficient and inefficient.results or {}
	if matches_inefficient(inefficient) then
		for _, result in ipairs(inefficient_products) do
			if result.name == "diamond" then
				result.independent_probability = 0.5
				break
			end
		end
		for _, result in ipairs(inefficient_products) do
			if result.name == "carbon" then
				result.amount = 2
				break
			end
		end
		log("razi-protocol: carbon-from-diamond-inefficient gives 2 carbon and returns a diamond with 50% probability")
	end
end

function diamond_carbon.strict_data_final_fixes()
	-- PlanetAthos/prototypes/diamond.lua:26-66 returns carbon from both diamond recipes; productivity opens the graphite loop.
	local recipes = data.raw.recipe or {}
	for _, name in ipairs({ "carbon-from-diamond", "carbon-from-diamond-inefficient" }) do
		local recipe = recipes[name]
		if recipe and recipe.allow_productivity == true and recipe.maximum_productivity == nil then
			recipe.maximum_productivity = 0
			log("razi-protocol: " .. name .. " takes no productivity")
		end
	end
end

return diamond_carbon
