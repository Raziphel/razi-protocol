local loops = {}
local recipe_matches = require("prototypes.balance.common.recipe_matches")

-- BZ Titanium's sublimation returns stone with titanium plate (bztitanium/titanium-recipe.lua:124-145),
-- while the K2 matter loop makes 8 matter from 10 titanium ore; 6.5 closes it on Closed and 2.5 on Strict.
local matter_ingredients = { { type = "item", name = "titanium-ore", amount = 10 } }

---@param recipe table
---@param amount number
local function matches_matter_recipe(recipe, amount)
	if not recipe_matches.matches(recipe, matter_ingredients,
		{ { type = "fluid", name = "kr-matter", amount = amount } }) then
		return false
	end
	local result = recipe.results[1]
	return recipe.allow_productivity == true and result.ignored_by_productivity == amount
		and result.ignored_by_stats == amount
end

function loops.data_final_fixes()
	local recipe = (data.raw.recipe or {})["kr-titanium-ore-to-matter"]
	local results = recipe and recipe.results
	if recipe and type(results) == "table" and recipe.maximum_productivity == nil
		and matches_matter_recipe(recipe, 8) then
		local result = results[1]
		result.amount = 6.5
		result.ignored_by_productivity = 6.5
		result.ignored_by_stats = 6.5
		log("razi-protocol: kr-titanium-ore-to-matter gives 6.5 matter")
	end
end

function loops.strict_data_final_fixes()
	local recipes = data.raw.recipe or {}
	local matter = recipes["kr-titanium-ore-to-matter"]
	local matter_results = matter and matter.results
	if matter and type(matter_results) == "table" and matter.maximum_productivity == nil
		and matches_matter_recipe(matter, 6.5) then
		local result = matter_results[1]
		result.amount = 2.5
		result.ignored_by_productivity = 2.5
		result.ignored_by_stats = 2.5
		log("razi-protocol: kr-titanium-ore-to-matter gives 2.5 matter")
	end

	local sublimation = recipes["titanium-sublimation"]
	local products = sublimation and sublimation.results
	if sublimation and sublimation.allow_productivity == true and products then
		for _, product in ipairs(products) do
			if product.name == "stone" and product.amount == 1
				and product.ignored_by_productivity == nil and product.ignored_by_stats == nil then
				product.ignored_by_productivity = 1
				product.ignored_by_stats = 1
				log("razi-protocol: titanium-sublimation stone ignores productivity")
				break
			end
		end
	end
end

return loops
