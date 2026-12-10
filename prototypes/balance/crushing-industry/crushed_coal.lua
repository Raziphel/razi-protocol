local crushed_coal = {}

local function matches_item(entry, name, amount)
	return type(entry) == "table" and entry.type == "item" and entry.name == name and entry.amount == amount
end

local function matches_main_product(product)
	return matches_item(product, "crushed-coal", 1) and product.amount_min == nil and product.amount_max == nil
		and product.extra_count_fraction == 0.5 and product.independent_probability == nil
		and product.ignored_by_productivity == nil
end

local function matches_byproduct(product, name, probability)
	return matches_item(product, name, 1) and product.amount_min == nil and product.amount_max == nil
		and product.extra_count_fraction == nil and product.independent_probability == probability
		and product.ignored_by_productivity == 1
end

local function matches_recipe(recipe)
	local ingredients = recipe.ingredients
	local results = recipe.results
	if type(ingredients) ~= "table" or #ingredients ~= 1 or not matches_item(ingredients[1], "coal", 1)
		or type(results) ~= "table" or (#results ~= 2 and #results ~= 3)
		or not matches_main_product(results[1]) or not matches_byproduct(results[2], "coal", 0.05) then
		return false
	end

	return #results == 2 or matches_byproduct(results[3], "stone", 0.02)
end

function crushed_coal.data_final_fixes()
	local recipe = (data.raw.recipe or {})["crushed-coal"]
	if not recipe or recipe.allow_productivity ~= true or recipe.maximum_productivity ~= nil or not matches_recipe(recipe) then
		return
	end

	-- The recipe yields 1.5 Crushing Industry coal (4.8 MJ) plus 5% coal (0.3 MJ), from 6 MJ coal.
	-- At +15% the recipe yields 5.82 MJ; break-even begins at +18.75%. This also limits the big crusher's +50% base
	-- productivity. Sources: crushing-industry_0.6.11/prototypes/crushed-coal.lua:27,36-50, api.lua:5-6,31-42,
	-- crushing-industry_0.6.11/prototypes/entity/entities.lua:264; Krastorio2_2.1.4/prototypes/updates/base/items.lua:41.
	recipe.maximum_productivity = 0.15
	log("razi-protocol: crushed-coal maximum_productivity = 0.15")
end

return crushed_coal
