local M = {}

-- These returned fluids feed 248k's purification and acid recipes
-- (248k-Redux/prototypes/el_recipes.lua:241-259,1097-1245,1463-1490;
-- 248k-Redux/prototypes/fi_recipes.lua:952-966; 248k-Redux/prototypes/fu_burner_fluid_recipes.lua:56-67;
-- 248k-Redux/prototypes/fu_recipes.lua:1730-1738).
local products = {
	{ recipe = "el_purify_copper", name = "el_dirty_water", amount = 50 },
	{ recipe = "el_purify_iron", name = "el_dirty_water", amount = 50 },
	{ recipe = "el_purify_stone", name = "el_dirty_water", amount = 100 },
	{ recipe = "el_purify_stone_2", name = "el_dirty_water", amount = 100 },
	{ recipe = "el_purify_stone_acidic", name = "el_dirty_water", amount = 50 },
	{ recipe = "el_purify_uranium_acidic", name = "el_dirty_water", amount = 500 },
	{ recipe = "el_dirty_water_vent", name = "water", amount = 100 },
	{ recipe = "el_dirty_water_vent_2", name = "water", amount = 100 },
	{ recipe = "fu_burn_dirty_water", name = "water", amount = 100 },
	{ recipe = "fi_strong_acid", name = "el_acidic_water", amount = 50 },
	{ recipe = "el_usage_acidic_water", name = "water", amount = 50 },
	{ recipe = "el_usage_acidic_water", name = "sulfuric-acid", amount = 100 },
}

local capped_recipes = { "gr_kovarex", "gr_kovarex_2", "fu_heat_lead" }

local function note(message)
	if log then
		log("razi-protocol: 248k: " .. message)
	end
end

local function ignore_productivity(fix)
	local recipe = (data.raw.recipe or {})[fix.recipe]
	if not recipe then
		return
	end

	for _, product in ipairs(recipe.results or {}) do
		local name = product.name or product[1]
		local amount = product.amount or product[2]
		if name == fix.name and amount == fix.amount and product.ignored_by_productivity == nil then
			product.ignored_by_productivity = amount
			note(fix.recipe .. " " .. fix.name .. " ignored_by_productivity = " .. amount)
			return
		end
	end
end

function M.data_final_fixes()
	if not (mods and mods["248k-Redux"]) then
		return
	end

	for _, fix in ipairs(products) do
		ignore_productivity(fix)
	end

	for _, name in ipairs(capped_recipes) do
		local recipe = (data.raw.recipe or {})[name]
		if recipe and recipe.maximum_productivity == nil then
			recipe.maximum_productivity = 0
			note(name .. " maximum_productivity = 0")
		end
	end
end

return M
