-- paracelsin-krastorio-compatibility-plus 1.2.1 replaces the implicit crafting category when it adds mechanics
-- (utils.lua:105-119, data-final-fixes.lua:167-177). Keep the K2 cell hand-craftable.
local mechanics_only_category = {}

function mechanics_only_category.data_final_fixes()
	if not (mods and mods["paracelsin-krastorio-compatibility-plus"]) then
		return
	end

	local recipe = data.raw.recipe and data.raw.recipe["kr-empty-dt-fuel-cell"]
	local categories = recipe and recipe.categories
	if type(categories) == "table" and #categories == 1 and categories[1] == "mechanics" then
		recipe.categories = {"crafting", "mechanics"}
		log("razi-protocol: kr-empty-dt-fuel-cell is crafted by hand and in the mechanical plant")
	end
end

return mechanics_only_category
