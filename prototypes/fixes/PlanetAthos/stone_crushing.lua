local stone_crushing = {}

local RECIPE = "athos-stone-crushing"
local MULUNA_RECIPE = "stone-crushing"
local TECHNOLOGY = "planet-discovery-athos"
local RIGOR_PREFIX = "stone-crushing__rigor_module_mod__"

-- PlanetAthos 1.1.3 defines stone-crushing with Athos outputs (prototypes/stone.lua:2-29),
-- but Muluna replaces it with a stone-crushed recipe (prototypes/recipe/crusher-recipes.lua:156-162).
---@param recipe table
local function is_muluna_recipe(recipe)
	for _, result in ipairs(recipe.results or {}) do
		if result.type == "item" and result.name == "stone-crushed" then
			return true
		end
	end
	return false
end

function stone_crushing.data_final_fixes()
	local recipes = data.raw.recipe
	local technologies = data.raw.technology
	if not (mods and mods["PlanetAthos"] and mods["planet-muluna"] and recipes and technologies) then
		return
	end
	if recipes[RECIPE] then
		return
	end
	local muluna_recipe = recipes[MULUNA_RECIPE]
	if not (muluna_recipe and is_muluna_recipe(muluna_recipe)) then
		return
	end

	recipes[RECIPE] = {
		type = "recipe",
		name = RECIPE,
		icons = {
			{icon = "__base__/graphics/icons/stone.png", shift = {0, -8}, scale = 0.6},
			{icon = "__base__/graphics/icons/copper-ore.png", shift = {-14, 8}, scale = 0.3},
			{icon = "__base__/graphics/icons/iron-ore.png", shift = {0, 10}, scale = 0.3},
			{icon = "__base__/graphics/icons/sulfur.png", shift = {14, 8}, scale = 0.3},
		},
		categories = {"basic-crushing"},
		subgroup = "raw-resource",
		order = "d[stone]-b[sorted]",
		enabled = false,
		hide_from_player_crafting = true,
		allow_productivity = false,
		auto_recycle = false,
		energy_required = 2,
		surface_conditions = {{property = "gravity", min = 100}},
		ingredients = {{type = "item", name = "stone", amount = 1}},
		results = {
			{type = "item", name = "kr-sand", amount = 1, ignored_by_productivity = 1},
			{type = "item", name = "iron-ore", amount = 1, shared_probability = {min = 0, max = 0.14}},
			{type = "item", name = "copper-ore", amount = 1, shared_probability = {min = 0.22, max = 0.38}},
			{type = "item", name = "sulfur", amount = 1, shared_probability = {min = 0.38, max = 0.40}},
		},
	}
	log("razi-protocol: restored Athos stone crushing as " .. RECIPE .. " after Muluna replaced it")

	local technology = technologies[TECHNOLOGY]
	if not (technology and type(technology.effects) == "table") then
		return
	end
	local changed = false
	for index = #technology.effects, 1, -1 do
		local effect = technology.effects[index]
		local recipe_name = effect.type == "unlock-recipe" and effect.recipe
		if recipe_name == MULUNA_RECIPE or (type(recipe_name) == "string"
			and recipe_name:sub(1, #RIGOR_PREFIX) == RIGOR_PREFIX) then
			table.remove(technology.effects, index)
			changed = true
			log("razi-protocol: " .. TECHNOLOGY .. " no longer unlocks " .. recipe_name)
		end
	end
	local unlocks_athos_recipe = false
	for _, effect in ipairs(technology.effects) do
		if effect.type == "unlock-recipe" and effect.recipe == RECIPE then
			unlocks_athos_recipe = true
			break
		end
	end
	if changed or not unlocks_athos_recipe then
		table.insert(technology.effects, {type = "unlock-recipe", recipe = RECIPE})
		log("razi-protocol: " .. TECHNOLOGY .. " now unlocks " .. RECIPE)
	end
end

return stone_crushing
