-- paracelsin-krastorio-compatibility-plus 1.2.1 adds mechanics to MECHANICS_RECIPES (data-final-fixes.lua:167-177).
-- Keep the recipes hand-craftable when mechanics is their only category.
local mechanics_only_category = {}

local MECHANICS_RECIPES = {
	"kr-teleportation-gps-module",
	"kr-inserter-parts",
	"kr-matter-stabilizer",
	"kr-empty-dt-fuel-cell",
	"kr-empty-antimatter-fuel-cell",
}

function mechanics_only_category.data_final_fixes()
	if not (mods and mods["paracelsin-krastorio-compatibility-plus"]) then
		return
	end

	local recipes = data.raw.recipe or {}
	for _, name in ipairs(MECHANICS_RECIPES) do
		local recipe = recipes[name]
		local categories = recipe and recipe.categories
		if type(categories) == "table" and #categories == 1 and categories[1] == "mechanics" then
			recipe.categories = {"crafting", "mechanics"}
			log("razi-protocol: " .. name .. " gets the crafting category back")
		end
	end
end

return mechanics_only_category
