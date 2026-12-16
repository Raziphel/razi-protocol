local M = {}

local function find_pulse_damage(action)
	if type(action) ~= "table" then return nil end
	for _, effect in pairs(action.action_delivery and action.action_delivery.target_effects or {}) do
		if effect.type == "damage" and effect.damage and effect.damage.type == "explosion" then
			return effect.damage
		end
	end
	for _, child in pairs(action) do
		if type(child) == "table" then
			local damage = find_pulse_damage(child)
			if damage then return damage end
		end
	end
	return nil
end

function M.data_final_fixes()
	if not (mods and mods["exotic-space-industries-razi"] and mods["248k-Redux"]) then return end
	local projectile = data.raw.projectile and data.raw.projectile["ei-charged-grenade"]
	local damage = projectile and find_pulse_damage(projectile.action)
	if damage and damage.amount == 20 then damage.amount = 40 end

	local recipe = data.raw.recipe and data.raw.recipe["ei-charged-grenade-recycling"]
	if recipe then
		recipe.ingredients = {{type = "item", name = "ei-charged-grenade", amount = 1}}
		recipe.results = {{type = "item", name = "grenade", amount = 1, independent_probability = 0.25}}
		---@diagnostic disable-next-line: inject-field
		recipe.result = nil
		---@diagnostic disable-next-line: inject-field
		recipe.result_count = nil
		recipe.main_product = "grenade"
		recipe.allow_productivity = false
		recipe.maximum_productivity = 0
	end
	for _, name in ipairs({"el_grenade-recycling", "el_grenade-macerating"}) do
		local duplicate = data.raw.recipe and data.raw.recipe[name]
		if duplicate then
			duplicate.enabled = false
			duplicate.hidden = true
			duplicate.hidden_in_factoriopedia = true
		end
	end
end

return M
