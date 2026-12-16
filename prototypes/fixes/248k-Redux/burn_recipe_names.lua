local display_names = require("prototypes.fixes.common.display_names")

local burn_recipe_names = {}

local function same_value(left, right)
	if type(left) ~= type(right) then
		return false
	end
	if type(left) ~= "table" then
		return left == right
	end
	for key, value in pairs(left) do
		if not same_value(value, right[key]) then
			return false
		end
	end
	for key in pairs(right) do
		if left[key] == nil then
			return false
		end
	end
	return true
end

local function is_generated_name(value, name)
	return type(value) == "table"
		and value[1] == "recipe-name.fu_burn_prefix"
		and same_value(value[2], {"?", {"item-name." .. name}, {"entity-name." .. name}, name})
end

-- 248k-Redux 2.1.53 scripts/electronic/el_burner.lua:11 builds each name from the item's id. It does not read the
-- item's localised_name, look up the place_result, or look up equipment, so copied Tenebris items, barrels and equipment
-- show internal names in their generated burn recipes.
function burn_recipe_names.data_final_fixes()
	if not (mods and mods["248k-Redux"]) then
		return
	end

	local recipes = data.raw.recipe or {}
	local changed = 0
	for name, item in pairs(data.raw.item or {}) do
		local recipe = recipes["fu_burn_" .. name .. "_recipe"]
		local localised_name = recipe and recipe.localised_name
		if type(localised_name) == "table" and is_generated_name(localised_name, name) then
			localised_name[2] = display_names.item(item)
			changed = changed + 1
		end
	end

	if changed > 0 then
		log("razi-protocol: " .. changed .. " burning recipes of 248k show the names of their items")
	end
end

return burn_recipe_names
