local dark_age_pack_unlock = {}

---@param technology data.TechnologyPrototype
---@param pack_name string
---@return boolean
local function requires_pack(technology, pack_name)
	for _, ingredient in pairs(technology.unit and technology.unit.ingredients or {}) do
		if (ingredient.name or ingredient[1]) == pack_name then
			return true
		end
	end
	return false
end

---@param name string
---@param technologies table<string, data.TechnologyPrototype>
---@param visited table<string, boolean>
---@return boolean
local function requires_pack_in_ancestry(name, technologies, visited)
	if visited[name] then
		return false
	end
	visited[name] = true
	local technology = technologies[name]
	if not technology then
		return true
	end
	if requires_pack(technology, "ei-dark-age-tech") then
		return true
	end
	for _, prerequisite in pairs(technology.prerequisites or {}) do
		if requires_pack_in_ancestry(prerequisite, technologies, visited) then
			return true
		end
	end
	return false
end

function dark_age_pack_unlock.data_final_fixes()
	local recipe = data.raw.recipe and data.raw.recipe["ei-dark-age-tech"]
	local technology = data.raw.technology and data.raw.technology.electronics
	if not recipe or not technology or recipe.enabled == false then
		return
	end

	for _, candidate in pairs(data.raw.technology or {}) do
		for _, effect in pairs(candidate.effects or {}) do
			if effect.type == "unlock-recipe" and effect.recipe == recipe.name then
				return
			end
		end
	end

	if requires_pack_in_ancestry("electronics", data.raw.technology, {}) then
		return
	end

	recipe.enabled = false
	log("razi-protocol: ei-dark-age-tech is disabled until electronics")
	technology.effects = technology.effects or {}
	technology.effects[#technology.effects + 1] = {type = "unlock-recipe", recipe = recipe.name}
	log("razi-protocol: electronics unlocks ei-dark-age-tech")
end

return dark_age_pack_unlock
