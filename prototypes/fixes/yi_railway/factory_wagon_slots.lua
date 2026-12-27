-- yi_railway's purple cargo wagon recipe has seven ingredients, while its only workshop allows six.
local factory_wagon_slots = {}

local RECIPE = "yir_4acw_purple"
local MACHINE = "yir_factory_wagon"

local function contains(values, wanted)
	for _, value in ipairs(values or {}) do
		if value == wanted then
			return true
		end
	end
	return false
end

function factory_wagon_slots.data_final_fixes()
	local raw = data and data.raw or {}
	local recipe = raw.recipe and raw.recipe[RECIPE]
	local machine = raw["assembling-machine"] and raw["assembling-machine"][MACHINE]
	if not (recipe and machine and type(recipe.ingredients) == "table"
		and type(machine.ingredient_count) == "number"
		and type(machine.crafting_categories) == "table") then
		return
	end

	local category_matches = false
	for _, category in ipairs(recipe.categories or {}) do
		if contains(machine.crafting_categories, category) then
			category_matches = true
			break
		end
	end
	local needed = #recipe.ingredients
	if category_matches and needed > machine.ingredient_count then
		local old_count = machine.ingredient_count
		machine.ingredient_count = needed
		log("razi-protocol: " .. MACHINE .. " ingredient count " .. old_count .. " -> " .. needed .. " for " .. RECIPE)
	end
end

return factory_wagon_slots
