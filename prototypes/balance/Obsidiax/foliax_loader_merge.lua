local M = {}

local FOLIAX = "aai-foliax-loader"
local OWNER = "aai-obsidiax-turbo-loader"
local RECYCLING = "aai-obsidiax-turbo-loader-recycling"

local function redirect_result(recipe, from, to)
	if not recipe then return end
	for _, result in pairs(recipe.results or {}) do
		if result.type == "item" and result.name == from then result.name = to end
	end
	if recipe.result == from then recipe.result = to end
	if recipe.main_product == from then recipe.main_product = to end
end

local function hide_recipe(name)
	local recipe = data.raw.recipe and data.raw.recipe[name]
	if recipe then
		recipe.enabled = false
		recipe.hidden = true
		recipe.hidden_in_factoriopedia = true
	end
end

function M.data_final_fixes()
	if not (mods and mods.foliax and mods.obsidiax and mods["aai-loaders"]) then return end
	local loaders = data.raw["loader-1x1"] or {}
	local old, owner = loaders[FOLIAX], loaders[OWNER]
	if not (old and owner and data.raw.item and data.raw.item[FOLIAX] and data.raw.item[OWNER]) then return end

	owner.max_health = 300
	owner.speed = 0.125
	owner.energy_per_item = "9kJ"
	owner.filter_count = 5
	old.hidden = true
	old.hidden_in_factoriopedia = true
	old.next_upgrade = nil

	redirect_result(data.raw.recipe and data.raw.recipe[FOLIAX], FOLIAX, OWNER)
	for _, name in ipairs({"scrap-recycling-basic", "scrap-recycling-advanced", "scrap-recycling-final"}) do
		redirect_result(data.raw.recipe and data.raw.recipe[name], FOLIAX, OWNER)
	end

	hide_recipe("aai-foliax-loader-recycling")
	local recycling = data.raw.recipe and data.raw.recipe[RECYCLING]
	if recycling then
		recycling.ingredients = {{type = "item", name = OWNER, amount = 1}}
		recycling.results = {{type = "item", name = OWNER, amount = 1, independent_probability = 0.25}}
		---@diagnostic disable-next-line: inject-field
		recycling.result = nil
		---@diagnostic disable-next-line: inject-field
		recycling.result_count = nil
		recycling.main_product = OWNER
		recycling.allow_productivity = false
		recycling.maximum_productivity = 0
	end
end

return M
