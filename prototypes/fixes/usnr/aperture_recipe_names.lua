local display_names = require("prototypes.fixes.common.display_names")

local aperture_recipe_names = {}

local prefix = "usnr_aperture_control_"
local category = "usnr_aperture_control_category"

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

local function is_generated_name(value, locale_key, name)
	return type(value) == "table"
		and value[1] == locale_key
		and same_value(value[2], {"?", {"item-name." .. name}, name})
end

local function has_category(recipe)
	if recipe.category == category then
		return true
	end
	for _, value in ipairs(recipe.categories or {}) do
		if value == category then
			return true
		end
	end
	return false
end

local function item_prototype(name)
	local item_types = defines and defines.prototypes and defines.prototypes.item or {}
	for type_name in pairs(item_types) do
		local prototypes = data.raw[type_name]
		local item = prototypes and prototypes[name]
		if item then
			return item
		end
	end
end

-- usnr 0.0.8 data-final-fixes.lua:179-190 uses an item's localised_name or an item-name key with its id. It does not
-- look up the placed entity or equipment, and uses the same generated name for the recipe description.
function aperture_recipe_names.data_final_fixes()
	if not (mods and mods.usnr) then
		return
	end

	local recipes = data.raw.recipe or {}
	local changed = 0
	for recipe_name, recipe in pairs(recipes) do
		if recipe_name:sub(1, #prefix) == prefix and has_category(recipe) then
			local name = recipe_name:sub(#prefix + 1)
			local item = item_prototype(name)
			if item then
				local recipe_changed = false
				local localised_name = recipe.localised_name
				if type(localised_name) == "table"
					and is_generated_name(localised_name, "recipe-name.usnr_aperture_control_generated", name) then
					localised_name[2] = display_names.item(item)
					recipe_changed = true
				end
				local localised_description = recipe.localised_description
				if type(localised_description) == "table"
					and is_generated_name(localised_description, "recipe-description.usnr_aperture_control_generated", name) then
					localised_description[2] = display_names.item(item)
					recipe_changed = true
				end
				if recipe_changed then
					changed = changed + 1
				end
			end
		end
	end

	if changed > 0 then
		log("razi-protocol: usnr: " .. changed .. " aperture control recipes show the names of their items")
	end
end

return aperture_recipe_names
