local M = {}

-- ESI's plate variants mirror the ingot-to-molten recipes
-- (exotic-space-industries-razi/prototypes/electricity_age/arc-furnace.lua:465-480, 513-528).
local bridges = {
	{
		recipe = "ei-molten-gold-plate",
		ingredient = "ei-gold-ingot",
		pack_item = "gold-plate",
	},
	{
		recipe = "ei-molten-lead-plate",
		ingredient = "ei-lead-ingot",
		pack_item = "lead-plate",
	},
}

local function note(message)
	if log then
		log("razi-protocol: esi: " .. message)
	end
end

local function ingredient_name(ingredient)
	if type(ingredient) ~= "table" then
		return nil
	end
	return ingredient.name
end

local function ingredient_amount(ingredient)
	if type(ingredient) ~= "table" then
		return nil
	end
	return ingredient.amount
end

local function format_ingredients(ingredients)
	if type(ingredients) ~= "table" or #ingredients == 0 then
		return "no ingredients"
	end

	local descriptions = {}
	for _, ingredient in ipairs(ingredients) do
		local name = ingredient_name(ingredient) or "unknown item"
		local amount = ingredient_amount(ingredient)
		descriptions[#descriptions + 1] = name .. " x" .. (amount and tostring(amount) or "?")
	end
	return table.concat(descriptions, ", ")
end

local function expected_ingredient(recipe, expected_name)
	local ingredients = recipe and recipe.ingredients
	if type(ingredients) ~= "table" or #ingredients ~= 1 then
		return nil
	end

	local ingredient = ingredients[1]
	local kind = type(ingredient) == "table" and ingredient.type or nil
	if ingredient_name(ingredient) == expected_name and ingredient_amount(ingredient) == 1
		and (kind == nil or kind == "item") then
		return ingredient
	end
end

function M.data_final_fixes()
	if not (mods and mods["exotic-space-industries-razi"]) then
		return
	end

	local raw = data and data.raw or {}
	local recipes = raw.recipe or {}
	local items = raw.item or {}
	for _, bridge in ipairs(bridges) do
		local recipe = recipes[bridge.recipe]
		local ingredient = expected_ingredient(recipe, bridge.ingredient)
		if not recipe then
			note(bridge.recipe .. " is missing, left as is")
		elseif not items[bridge.pack_item] then
			note(bridge.recipe .. " has no " .. bridge.pack_item .. ", left as is")
		elseif not ingredient then
			note(bridge.recipe .. " takes " .. format_ingredients(recipe.ingredients) .. ", left as is")
		else
			ingredient.name = bridge.pack_item
			recipe.hide_from_player_crafting = nil
			note(bridge.recipe .. " melts " .. bridge.pack_item)
		end
	end
end

return M
